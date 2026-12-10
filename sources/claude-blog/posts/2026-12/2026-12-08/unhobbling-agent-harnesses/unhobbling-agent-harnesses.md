# 为智能体运行框架松绑

> Unhobbling agent harnesses

> 来源：Claude Blog / Anthropic，2026-12-08
> 原文链接：https://claude.dev/blog/unhobbling-agent-harnesses/
> 分类：AI 工程 / 智能体运行框架设计

## 核心要点

- Harness 工程需要在增加结构与不妨碍 Claude 发挥之间取得平衡，过去的最佳实践在模型能力提升后可能变成反模式。
- 验证仪式、逐步审查和推理脚手架等补丁针对的是 Claude 已不存在的短板，在客服基准测试中分别带来约 23% 和约 89% 的成本增加而无性能提升。
- 固定流程指导和预设规则会限制 Claude 的判断，Claude Code 删除超过 80% 的系统提示词后编码评估未出现可测量的下降。
- 在费马大定理形式化中，用 git 和 SQL 数据库等通用工具取代 Prove2Me 平台后，Fable 5.2 早期版本自行协调团队，以三分之一的输出 token 更快完成工作。
- 用途狭窄的工具可能成为能力天花板，接口简单、用途广泛的通用工具更能被能力强的模型充分利用。
- 强制委派给预定义的子智能体会增加成本，在客服基准测试中使每张工单成本提高约 55%，而使用技能管理自身上下文的单个智能体往往表现更好。
- 过小的 token 预算和缺乏时间感会扭曲资源信号，6,000 token 预算下 Claude 只解决了班次最后五张工单的 41%，而 40,000 token 预算下为 100%。
- IMPORTANT、MUST、CRITICAL 等强化词已成为未经校准的投入信号，应改用 effort 参数控制 Claude 的投入程度。
- 总体指导建议包括对照明确完成标准检查最终工作、说明目标与原因而非规定步骤、提供通用工具、避免强制委派以及展示真实的时间与 token 限制。
- claude-api skill 提供 harness-audit 和 prompt-audit 命令用于发现并修复反模式，在植入反模式的示意测试中平均使每张工单成本降低约 23%，并建议在应用前后运行评估比较得分与成本。

## 正文

智能体运行框架需要在*增加结构*与*不妨碍 Claude 发挥*之间取得平衡。

> Agent harnesses need to balance *adding structure* with *getting out of Claude’s way*.

Harness 工程通常需要*添加结构*，例如规定性的指令，用以弥补模型的局限或修复观察到的智能体失败。但随着 Claude 的能力越来越强，重要的是要*别挡 Claude 的路*，移除那些已不再有帮助的结构（图 1）。

> Harness engineering often involves *adding structure*, such as prescriptive instructions, to patch model limitations or fix observed agent failures. But, as Claude gets more capable, it’s important to *get out of Claude’s way* by removing structure that is no longer helpful (Figure 1).

This article identifies several harness anti-patterns that hobble frontier models. We also share two commands, [harness-audit and prompt-audit](https://claude.dev/blog/unhobbling-agent-harnesses/#applying-this-guidance), in the [claude-api skill](https://github.com/anthropics/skills/tree/main/skills/claude-api) to help you find and fix them.

> This article identifies several harness anti-patterns that hobble frontier models. We also share two commands, [harness-audit and prompt-audit](https://claude.dev/blog/unhobbling-agent-harnesses/#applying-this-guidance), in the [claude-api skill](https://github.com/anthropics/skills/tree/main/skills/claude-api) to help you find and fix them.

![A conceptual plot of performance against harness structure. A newer model’s curve peaks higher and at less structure than an earlier model’s, so the harness that was just right for the earlier model now over-constrains the newer one.](https://claude.dev/media/ebe264e4cde2863fffbbba4cb478494d09aaf7e87680652af6a991194de4e697.png)

#### 修补 Claude 早已不存在的短板

> PATCHING A GAP THAT CLAUDE NO LONGER HAS

Claude 在检查自身工作和处理长周期任务方面的能力已有所提升，这使得昨天的最佳实践变成了今天的反模式。下面这些补丁如今往往只会增加成本，却带不来任何性能提升。

> Claude has gotten better at checking its work and longer-horizon tasks, which has turned yesterday’s best practices into today’s anti-patterns. The patches below now often add cost without adding any performance gains.

##### 验证仪式

> Verification rituals

早期的 Claude 模型[会在未经检查的情况下就宣称工作已完成](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents)。为了解决这一问题，harness 以规定性指令的形式增加了结构，例如“仔细复查你的工作”。

> Earlier Claude models [would call work completed without checking it](https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents). To address this, harnesses added structure in the form of prescriptive instructions like “double-check your work.”

从 Opus 5 版本开始，更先进的模型会在无需提示的情况下主动检查自己的工作。我们现在在文档中建议[移除这类仪式性的验证指令](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5#task-scope-and-over-verification)。

> More advanced models, starting with the Opus 5 release, began to check their own work without being asked. We now recommend in our documentation to [remove these types of verification ritual instructions](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5#task-scope-and-over-verification).

为了展示其负面影响，我们在一个简易的客服台基准测试上使用了一种验证仪式。当我们注入一条仪式指令，要求 Claude Opus 5.5 在任何退款或升级处理之后再次查询订单时，我们观察到由于不必要的查询，成本增加了约 23%，而性能却没有任何提升（图 2）。

> To demonstrate the negative effects, we used a verification ritual on a toy support-desk benchmark. When we injected a ritual telling Claude Opus 5.5 to look an order up again after any refund or escalation, we saw cost increase ~23% due to unnecessary lookups without any gain in performance (Figure 2).

![An agent loop in which a double-check line in the prompt adds a repeat order lookup. A bar chart shows cost per ticket rising 23%, from 1.59¢ without the ritual to 1.95¢ with it.](https://claude.dev/media/fbc53c0bfb80918044c8b98c55bfa81508b3c8929aa96e10f5ab575d0bac8a46.png)

##### 冗余的审查步骤

> Redundant review steps

早期的 Claude 模型在长周期任务上不够可靠。这一问题可以通过增加结构的 harness 来缓解，例如提示 Claude 审查*中间*动作或工作阶段，以引导其下一步决策。例如，在使用 Claude Opus 4.5 构建游戏制作工具时，[我们添加了一个评估器智能体](https://www.anthropic.com/engineering/harness-design-long-running-apps)，在每个构建阶段之后对应用进行测试。

> Earlier Claude models were less reliable at long-horizon tasks. This could be mitigated with harnesses that added structure such as prompting Claude to review *intermediate* actions or work stages to steer its next decision. For example, when building a game maker with Claude Opus 4.5, [we added an evaluator agent](https://www.anthropic.com/engineering/harness-design-long-running-apps) to test the app after each build stage.

在 Claude Opus 4.6 中，我们将这个评估器从中间构建阶段移到了对最终应用的一次性工作完成检查。现在，你可以使用 harness 功能来执行这些最终完成检查，例如 Claude Code 中的 [/goal](https://code.claude.com/docs/en/goal) 和 Claude Managed Agents（beta）中的[动态工作流](https://platform.claude.com/docs/en/managed-agents/workflow-runs)。

> With Claude Opus 4.6, we moved this evaluator from the intermediate build stages to a single work completion check of the final application. Now you can use harness features, such as [/goal](https://code.claude.com/docs/en/goal) in Claude Code and [dynamic workflows](https://platform.claude.com/docs/en/managed-agents/workflow-runs) in Claude Managed Agents (beta), to do those final completion checks.

在我们的客服工单基准测试中，检查每一次工具调用的审查器使每张工单的成本提高了约 89%，且并未提升准确率（图 3）。

> On our support-desk benchmark, a reviewer that checks every tool call raised cost per ticket by ~89% and didn’t improve accuracy (Figure 3).

![An agent loop in which a reviewer model checks every tool call before it reaches the tools. A bar chart shows cost per ticket rising 89%, from 1.81¢ without the reviewer to 3.42¢ with it.](https://claude.dev/media/4ffaa369fd941d892651004b70f10d8c18b522f423e166ba43e8d024b20b9266.png)

##### 推理脚手架

> Reasoning scaffolds

在内置思考功能出现之前，Claude 只能在其可见输出中进行推理。各类 harness 会添加结构化指令，让 Claude 在特定的 `<brainstorm>` 标签中把思考过程说出来或进行头脑风暴。后来，harness 还可以借助专门的[“think”工具](https://www.anthropic.com/engineering/claude-think-tool)，让 Claude 在工具调用之间进行思考。

> Before built-in thinking, Claude could only reason in its visible output. Harnesses added structure that told Claude to think out loud or brainstorm in specific `<brainstorm>` tags. Later, harnesses also could use dedicated [“think” tools](https://www.anthropic.com/engineering/claude-think-tool) to enable thinking between tool calls.

从 Claude 4 模型开始，[交错思考](https://platform.claude.com/docs/en/build-with-claude/extended-thinking)让 Claude 能够在工具调用之间原生地进行推理，专门的 think 工具在大多数情况下已不再必要。对于 [Opus 5.5](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-5)，要求 Claude 写出其推理过程的指令甚至可能导致请求被拒绝。

> Starting with Claude 4 models, [interleaved thinking](https://platform.claude.com/docs/en/build-with-claude/extended-thinking) let Claude reason between tool calls natively, and dedicated think tools became unnecessary in most cases. With [Opus 5.5](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-5), instructions that ask Claude to write out its reasoning may even cause a request to be declined.

#### 告诉 Claude 如何解决问题

> TELLING CLAUDE HOW TO SOLVE PROBLEMS

结构可以规定 Claude 解决问题的方式，但如今 Claude 往往能够自行找到更好的解决方案（图 4）。

> Structure can prescribe how Claude solves a problem, but now Claude can often find a better solution on its own (Figure 4).

![An agent loop with a “Fixed steps” box on the tool call. Beside it, a long five-step route and Claude’s shorter two-step path both lead from Start to Done.](https://claude.dev/media/ec7caccfe909f3a9a364a67401c5bedb1181fdc055dee8941c3e4ef58390c193.png)

##### 固定的流程指导

> Fixed process guidance

早期的 Claude 模型通常需要指导才能知道如何完成一项任务。Harness 会以代码形式加入这种结构，例如按固定步骤顺序执行的[工作流](https://www.anthropic.com/research/building-effective-agents)，或者以规则的形式加入。在我们的游戏制作工具中，Claude Opus 4.5 需要[将长时间的构建拆分为多个冲刺](https://www.anthropic.com/engineering/harness-design-long-running-apps)才能保持连贯，而 Claude Code 则使用规则来防止删除文件之类的错误。

> Earlier Claude models often needed guidance on how to do a task. Harnesses added this structure in code, such as a [workflow](https://www.anthropic.com/research/building-effective-agents) with a fixed order of steps, or as rules. In our game maker, Claude Opus 4.5 needed [long builds split into sprints](https://www.anthropic.com/engineering/harness-design-long-running-apps) to stay coherent, and Claude Code used rules to prevent mistakes such as deleting files.

对于 Claude Opus 5 和 Claude Fable 5 这类模型，Claude Code 删除了[超过 80% 的系统提示词](https://claude.dev/blog/the-new-rules-of-context-engineering-for-claude-5-generation-models/)，其中包括许多固定规则，而编码评估结果没有出现可测量的下降。这一改变把判断权从提示词转移给了 Claude。

> For models like Claude Opus 5 and Claude Fable 5, Claude Code removed [over 80% of its system prompt](https://claude.dev/blog/the-new-rules-of-context-engineering-for-claude-5-generation-models/), including many fixed rules, with no measurable loss on coding evaluations. The change moved judgment from the prompt to Claude.

例如，旧版 Claude Code 系统提示词告诉 Claude 默认避免写注释。这条规则是事先定好的，因此对于带有详尽 docstring 的代码库来说可能并不合适。取而代之的提示词则要求 Claude 匹配周围代码的“注释密度、命名和惯用写法”，于是 Claude 会根据代码库的上下文来做决定。

> For example, the old Claude Code system prompt told Claude to avoid comments by default. That rule was decided in advance, so it could be wrong for a codebase with detailed docstrings. The prompt that replaced it told Claude to match the surrounding code’s “comment density, naming, and idiom,” so Claude decided based on the codebase context.

我们对[费马大定理](https://claude.dev/blog/safely-scaling-multi-agent-teams-with-fable-5-2/)（FLT）的形式化也呈现出类似的转变。在我们的[第一次形式化](https://www.anthropic.com/research/formalizing-fermats-last-theorem)中，智能体在早期的几次尝试里都失去了对项目的掌控。我们通过改用 Prove2Me 来增加结构，这个平台负责组织智能体如何拆分和跟踪工作。随后，一个大致相当于 Claude Fable 5.1 的内部研究模型完成了证明。在[后来的一次运行](https://claude.dev/blog/safely-scaling-multi-agent-teams-with-fable-5-2/)中，我们用 git 和 SQL 数据库等通用工具取代了 Prove2Me。由 Fable 5.2 的一个早期版本自行决定如何协调团队（图 5）。团队从先前证明的部分内容出发，更快地完成了工作，且只用了三分之一的输出 token。

> Our formalizations of [Fermat’s Last Theorem](https://claude.dev/blog/safely-scaling-multi-agent-teams-with-fable-5-2/) (FLT) show a similar shift. In our [first formalization](https://www.anthropic.com/research/formalizing-fermats-last-theorem), agents lost track of the project in several early attempts. We added structure by switching to Prove2Me, a platform that organized how agents split and tracked the work. An internal research model roughly comparable to Claude Fable 5.1 then completed the proof. In a [later run](https://claude.dev/blog/safely-scaling-multi-agent-teams-with-fable-5-2/), we replaced Prove2Me with general tools, like git and a SQL database. An early version of Fable 5.2 chose how to coordinate the team (Figure 5). Starting with parts of the earlier proof, the team finished faster and used one-third of the output tokens.

![Animation of a 30-hour run. A database starts empty. The lead agent sets up tables called announce, assign, notes, subtasks and landed, and other tables follow. A team of 1,000 agents writes to the tables, shown as red lines running down from the team to each table, and reads from them, shown as green lines running down from each table to the same team. By hour 30 the count is 36,612 writes and 311,734 reads. Notes is the busiest table, with 20,625 writes and 177,177 reads.](https://claude.dev/media/af1d3ca9824305d7bb0b845d3ff4e7f001c8032361b65aaebb5c58dc5de70902.png)

##### 窄用途工具

> Narrow tools

工具决定了 Claude 能够采取哪些行动，从而塑造它解决问题的方式。功能单一的窄工具能让某个特定行动更容易被发现和使用，从而帮助能力较弱的模型。例如，消息工具为智能体提供了一种清晰的沟通方式。

> Tools shape how Claude solves a problem by determining which actions it can take. Narrow tools can help less capable models by making a specific action easy to find and use. For example, a messaging tool gives agents a clear way to communicate.

但随着 Claude 的能力不断增强，一个用途狭窄的工具可能会变成天花板，因为它能做什么是由其作者事先决定的。能力更强的模型能更好地利用通用工具，而通用工具往往将 Claude 熟悉的简单接口与广泛的用途结合在一起。

> But as Claude gets more capable, a narrow tool can become a ceiling because its author decides in advance what it can do. More capable models can make better use of general tools, which often pair a simple interface Claude understands well with a wide range of uses.

在我们的 [FLT](https://claude.dev/blog/safely-scaling-multi-agent-teams-with-fable-5-2/) 工作中，我们为智能体提供了一个共享的 SQL 数据库，而不是消息工具。Claude 创建了用于公告、任务分配、笔记、子任务和已完成工作的数据库表（图 5）。

> In our [FLT](https://claude.dev/blog/safely-scaling-multi-agent-teams-with-fable-5-2/) work, we gave agents a shared SQL database instead of a messaging tool. Claude created database tables for announcements, assignments, notes, subtasks, and finished work (Figure 5).

##### 校准失当的子智能体

> Mis-calibrated sub-agents

Harness 还可以通过拆分工作来影响 Claude 解决问题的方式。在较早的模型中，harness 有时会额外加入一些结构，将上下文拆分到预先定义的子智能体角色中，并强制执行子智能体的委派决策。

> Harnesses can also shape how Claude solves problems by dividing the work. With earlier models, harnesses sometimes added structure that split context across pre-defined sub-agent roles and enforced sub-agent delegation decisions.

Claude 在上下文管理方面已经有所提升，并且会[在没有明确指示的情况下主动委派任务给子智能体](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices#subagent-orchestration)。在多个企业部署中，我们[发现](https://claude.com/resources/articles/building-agents-when-to-fold-subagents-into-your-main-agent-loop)，使用技能来管理自身上下文的单个智能体，其表现往往优于预先定义好的专家子智能体团队。

> Claude has gotten better at context management and [delegates to sub-agents without being told](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices#subagent-orchestration). Across several enterprise deployments, we [found](https://claude.com/resources/articles/building-agents-when-to-fold-subagents-into-your-main-agent-loop) that a single agent using skills to manage its context often outperformed a pre-defined team of specialist sub-agents.

在我们的客服工单基准测试中，强制要求 Claude 将事实查证工作交给专职代理处理，而不仅仅是提供一个可用的专职代理，会使每张工单的成本提高约 55%。专职代理会自行执行查询，而 Claude 往往仍会再次查询同一笔订单（图 6）。

> On our support-desk benchmark, requiring Claude to send fact-finding to a specialist, rather than just making one available, raised cost per ticket by ~55%. The specialist ran its own lookups, and Claude often looked up the same order anyway (Figure 6).

![An agent loop in which a must-delegate line in the prompt sends work to a specialist agent that runs its own lookups, while Claude’s own lookups continue. A bar chart shows cost per ticket rising 55%, from 1.63¢ without the mandate to 2.52¢ with it.](https://claude.dev/media/1b63d7d7ed649d4c7c889027c7753d56e502d66fd4c7e447df8554612f9aa46c.png)

#### 隐藏或扭曲资源信号

> HIDING OR DISTORTING RESOURCE SIGNALS

在决定如何解决问题时，如果 Claude 知道自己有多少时间、可以投入多少资源以及需要付出多大努力，往往会更有帮助。而 harness 可能会隐藏或扭曲这些信号（图 7）。

> To decide how to solve a problem, Claude often benefits from knowing how much time it has, how much it can spend, and how hard to work. Harnesses can hide or distort these signals (Figure 7).

![Three paths from Claude to Done. A hidden limit cuts the work off, a visible limit that is too small makes Claude wrap up early, and a visible limit sized to the work lets it finish.](https://claude.dev/media/e6b4d72f3bb3bdcc1262442f44a47ff982936b86c799a14eded00bfb6804fd7e.png)

##### token 预算过小

> Undersized token budgets

Harness 可能会添加一些限制 Claude 工作产出的结构，例如固定的 token 预算。不同模型的 token 用量各不相同，为某个模型设定的预算对另一个模型来说可能过小。

> Harnesses can add structure that limits Claude’s work output, such as a fixed token budget. Token use varies by model and a budget sized for one model may be too small for another.

例如，思考功能可能会增加[每次请求的输出 token 数](https://platform.claude.com/docs/en/models/opus-5-5/migration-guide)，在 Claude Opus 4.8 及更早的 Opus 模型中默认是关闭的。而在 Opus 5.5 中，它始终处于开启状态。

> For example, thinking, which can increase output [tokens per request](https://platform.claude.com/docs/en/models/opus-5-5/migration-guide), was off by default with Claude Opus 4.8 and earlier Opus models. With Opus 5.5, it’s always on.

当预算对任务而言过小时，Claude 可能会在工作完成之前就停下来。在我们的客服工作台基准测试中，我们为一个包含 12 张工单的班次给 Claude 设定了 6,000 token 的预算，并向它展示了倒计时。

> When a budget is too small for the task, Claude may stop before the work is done. On our support-desk benchmark, we gave Claude a 6,000-token budget for a shift of 12 tickets and showed it a countdown.

并没有任何机制强制执行这一限制，但随着倒计时所剩无几，Claude 停了下来，写下了交接说明，而这些说明无人接手。在每个班次的最后五个工单中，它只解决了 41%，而在 40,000 token 预算下这一比例为 100%（图 8）。

> Nothing enforced the limit, but as the countdown ran low, Claude stopped and wrote hand-off notes that nothing picked up. It resolved only 41% of the last five tickets in each shift, compared with 100% for a 40,000-token budget (Figure 8).

![An agent loop in which a 6,000-token countdown arrives with tool results and Claude writes a hand-off note that nothing picks up. A bar chart shows late-shift tickets resolved falling 59 points, from 100% with a 40,000-token budget to 41% with a 6,000-token budget.](https://claude.dev/media/86ac4a3cbcd02a37894a06307736601a5238ccab6f9a39c66dbcd6bc27839c13.png)

##### 没有时间感

> No sense of time

Harness 可以加入一些限制 Claude 工作时长的结构，例如超时。如果没有一个时钟来显示已用时间与该限制的对比，Claude 可能会误判自己已经工作了多久。它可能会开始一项在超时前无法完成的工作，或者在仍有时间检查自己工作成果时就停了下来。

> Harnesses can add structure that limits how long Claude can work, such as a timeout. Without a clock that shows elapsed time against that limit, Claude can misjudge how long it has worked. It may start work it can’t finish before the timeout, or stop when it still has time to check its work.

当运行框架显示已用时间时，Opus 5.5 [对已用时间的响应非常灵敏](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-5#time-signals-for-multi-agent-harnesses)。这对于管理子智能体很有用，因为 Claude 需要决定如何使用分配给它的时间。有了时间预算，Claude 可以合理安排工作节奏，让更多子智能体并行工作，从而更快完成任务。

> Opus 5.5 is [highly responsive to elapsed time](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5-5#time-signals-for-multi-agent-harnesses) when a harness shows it. This is useful for managing sub-agents, where Claude has to make decisions about how to use its allotted time. With a time budget, Claude can pace its work and keep more sub-agents working in parallel to finish sooner.

##### 提升器

> Boosters

早期的模型对指令的响应度较低。为了引导 Claude 投入更多努力，harness 增加了结构化设计，其中包括 IMPORTANT、MUST 或 CRITICAL 等指令强化词。

> Earlier models were less responsive to instructions. Harnesses added structure to elicit effort from Claude, including instruction boosters like IMPORTANT, MUST, or CRITICAL.

此后，Claude 对系统提示词变得[更加敏感](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices#tool-usage)，你还可以使用[effort 参数](https://platform.claude.com/docs/en/build-with-claude/effort)来控制它投入的工作量。如今，强化措辞只是一种次要的、未经校准的投入程度信号。在我们的客服工单基准测试中，“对每张工单都格外仔细”这一提示让 Claude 在处理退款工单时额外查看了客户的退款历史，使成本增加了约 11%（图 9）。

> Claude has since become [more responsive](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices#tool-usage) to the system prompt, and you can use the [effort parameter](https://platform.claude.com/docs/en/build-with-claude/effort) to control how much work it does. Boosters are now a secondary, uncalibrated effort signal. In our support-desk benchmark, “be extra careful on every ticket” added a check of the customer’s refund history on refund tickets, raising cost about 11% (Figure 9).

![An agent loop in which a be-extra-careful line in the prompt adds a refund-history check. A bar chart shows cost per ticket rising 11%, from 1.59¢ without the booster to 1.77¢ with it.](https://claude.dev/media/51df205dfbd50998dd82112ce4bb80eca5065849fb908c0acce8e404f4d9db61.png)

#### 添加与移除结构

> ADDING AND REMOVING STRUCTURE

##### 总体指导

> Overall guidance

以下是我们目前关于如何解决和避免这些反模式的指导建议。

> Here is our current guidance for how to resolve and avoid these anti-patterns.

**验证**

> **Verification**

- 对照明确的完成标准，[对已完成的工作进行检查](https://claude.dev/blog/how-the-claude-code-team-thinks-about-verification/)。
- 将具体的验证失败信息反馈给 Claude，并限制重试次数。
- 避免冗余的验证指令或中间质量审查步骤。

> • [Run checks](https://claude.dev/blog/how-the-claude-code-team-thinks-about-verification/) on finished work against clear completion criteria.
> • Send specific verification failures back to Claude, and limit retries.
> • Avoid redundant verification instructions or intermediate quality review steps.

**努力程度**

> **Effort**

- 使用 [effort](https://platform.claude.com/docs/en/build-with-claude/effort) 控制 Claude 的投入程度。
- 避免使用强调词（IMPORTANT、MUST、CRITICAL）以及照本宣科式的推理。
- 如果结果显得流于表面，先尝试提高努力程度，再考虑添加指令。

> • Control how hard Claude works with [effort](https://platform.claude.com/docs/en/build-with-claude/effort).
> • Avoid boosters (IMPORTANT, MUST, CRITICAL) and scripted reasoning.
> • If work looks shallow, try higher effort before adding instructions.

**过程指导**

> **Process guidance**

- 向 Claude 说明目标、[背后的原因](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices#add-context-to-improve-performance)以及完成标准。
- 除非步骤的顺序或完整性至关重要，否则避免规定具体步骤。
- 删除过时的规则。
- 对于你保留的规则，要说明它们何时适用以及为什么。

> • Give Claude the goal, [the reasons behind it](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices#add-context-to-improve-performance), and completion criteria.
> • Avoid prescribing steps unless their order or completeness matters.
> • Remove outdated rules.
> • For the rules you keep, say when they apply and why.

**工具设计**

> **Tool design**

- 为 Claude 提供接口简单的通用工具（例如 shell 或 SQL）。
- 避免功能重叠、用途单一的工具。
- 保留那些能够强制执行边界、或经测试证明确实有用的窄用途工具。

> • Give Claude general tools with simple interfaces (e.g., shell or SQL).
> • Avoid overlapping, single-purpose tools.
> • Keep narrow tools that enforce a boundary or that testing shows are useful.

**多智能体**

> **Multi-agent**

- 告诉 Claude [在什么情况下值得委派给子代理](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5#controlling-subagent-spawning)。
- 避免强制委派。
- 让 Claude [按各部分所需的上下文来划分工作](https://claude.com/resources/articles/building-agents-when-to-fold-subagents-into-your-main-agent-loop)。
- 避免设置固定的子智能体角色（例如照搬组织架构的角色）。

> • Tell Claude [when sub-agent delegation is worthwhile](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5#controlling-subagent-spawning).
> • Avoid mandatory delegation.
> • Let Claude [divide work by the context each part needs](https://claude.com/resources/articles/building-agents-when-to-fold-subagents-into-your-main-agent-loop).
> • Avoid fixed sub-agent roles (e.g., roles that mirror your org chart).

**资源信号与持久化**

> **Resource signals and persistence**

- 向 Claude 展示它在规划时应考虑的实际时间和 token 限制。
- 说明是要尽快完成，还是充分利用可用的资源。
- 如果 Claude [过早停止](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-2)，请指明应避免的停止类型，但保留必需的审批环节。
- 避免为任务设置过小的资源限制，但仍应保留硬性限制作为兜底保障。

> • Show Claude the real time and token limits it should plan around.
> • Say whether to finish quickly or use the resources available.
> • If Claude [stops early](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-fable-5-2), name the kinds of stops to avoid, but keep required approvals.
> • Avoid resource limits that are too small for the task, but keep hard limits as backstops.

##### 应用这一指导原则

> Applying this guidance

我们还将这些指导整理成了一个可在 Claude Code 中运行的[skill](https://github.com/anthropics/skills/tree/main/skills/claude-api)。要审查你的 Claude Code 指令（例如 `CLAUDE.md` 和 skills），请先在终端中更新，然后在会话中运行以下命令：

> We also capture this guidance in a [skill](https://github.com/anthropics/skills/tree/main/skills/claude-api) that can be run in Claude Code. To audit your Claude Code instructions, such as `CLAUDE.md` and skills, update in your terminal, run this in a session:

```
$ claude update
$ claude
> /doctor prompt-audit
```

对于基于 [Claude Platform](https://platform.claude.com/) 构建的自定义 harness，请在你的智能体工作目录中运行以下命令，以检查提示词、工具描述或技能：

> For custom harnesses built on [Claude Platform](https://platform.claude.com/), run the following commands in your agent’s working directory to check prompts, tool descriptions, or skills:

```
$ claude update
$ claude
> /claude-api prompt-audit
```

你也可以检查 harness 代码本身是否存在反模式：

> You can also check the harness code itself for anti-patterns:

```
> /claude-api harness-audit
```

我们在客服工单基准测试中逐一植入了八种反模式，并针对每一种运行了相应的审计。平均而言，审计命令使每张工单的成本降低了约 23%（图 10）。这些模式是我们自己植入的，因此该结果仅供示意。

> We planted eight anti-patterns in our support-desk benchmark one at a time and ran the matching audit on each. On average, the audit commands reduced cost per ticket by about 23% (Figure 10). We planted these patterns ourselves, so treat this as illustrative.

![Two bar charts. Cost per ticket is 2.23 cents with the anti-patterns and 1.72 cents after the audits, down 23%. Accuracy is 99.1% with the anti-patterns and 99.9% after the audits, up 0.8 points.](https://claude.dev/media/ead32ed2119e1177324bddc8d671a485b83983c76fd2e916a39c7930a767d292.png)

我们发现这些准则总体上很有用，但它们未必适用于每一个 harness。要衡量它们对你自己的 harness 的效果，请在应用审计建议的更改之前和之后分别运行评估，并比较得分和成本。要找出你的 harness 中超出本文指导范围的问题，就让 Claude 来告诉你。

> We’ve found these guidelines to be generally useful, but they may not apply to every harness. To measure the effect on your own harness, run evals before and after applying the audits’ suggested changes, and compare score and cost. To find problems with your harness outside the scope of the guidance here, let Claude tell you.

在无人值守的运行中，为 Claude 提供一个工具，用于报告其任务或环境中的问题，例如文件缺失、凭据无效，或某个工具失败却不报错。这些报告可以揭示你原本可能忽略的 harness 问题。`/claude-api harness-audit` 会建议为尚未配备此类工具的无人值守 harness 添加该工具。如果你的项目保留了这些报告，审计会将其作为证据使用。

> In unattended runs, give Claude a tool to report problems with its task or environment, such as a missing file, a credential that doesn’t work, or a tool that fails without an error. These reports can reveal harness problems you might otherwise miss. `/claude-api harness-audit` suggests adding this tool to unattended harnesses that don’t have one. If your project keeps the reports, the audit uses them as evidence.

随着 Claude 的能力不断增强，这些指导原则以及 harness 结构的“恰到好处”区间也会随之变化。这些命令会持续更新，以反映我们当前最佳的指导建议，因此你可以继续使用这些命令，根据 Claude 的能力来校准你的提示词和 harness。

> Over time, this guidance and the “goldilocks” zone of harness structure change as Claude gets more capable. These commands are updated to capture our best, current guidance, so you can continue to use these commands to calibrate your prompts and harnesses to Claude’s capabilities.

## 术语对照

| 英文 | 中文 | 说明 |
|---|---|---|
| harness | 运行框架 | 包裹模型并为其提供指令、工具、流程与约束的智能体运行环境。 |
| anti-pattern | 反模式 | 看似合理但实际会降低效果或增加成本的常见做法。 |
| verification ritual | 验证仪式 | 要求模型反复复查工作的规定性指令，对能自主检查的模型已属冗余。 |
| long-horizon task | 长周期任务 | 需要跨越大量步骤或较长时间才能完成的任务。 |
| evaluator agent | 评估器智能体 | 专门用于测试或评审其他智能体产出的智能体。 |
| reasoning scaffold | 推理脚手架 | 引导模型在可见输出中显式写出推理过程的结构化指令。 |
| interleaved thinking | 交错思考 | 模型在工具调用之间原生进行推理的能力。 |
| think tool | think 工具 | 早期为让模型在工具调用之间思考而提供的专用工具。 |
| workflow | 工作流 | 按固定步骤顺序执行任务的代码化流程。 |
| subagent | 子智能体 | 由主智能体委派任务、拥有独立上下文的辅助智能体。 |
| token budget | token 预算 | 对模型在任务中可产出 token 数量的限制。 |
| effort parameter | effort 参数 | 用于控制 Claude 在任务上投入工作量的 API 参数。 |
| system prompt | 系统提示词 | 在会话开始时设定模型行为与规则的指令文本。 |
| skill | 技能 | 可被 Claude 按需加载的指令与资源包，用于扩展特定能力。 |
| unattended run | 无人值守运行 | 无人实时监督、由智能体自主完成的任务执行。 |
