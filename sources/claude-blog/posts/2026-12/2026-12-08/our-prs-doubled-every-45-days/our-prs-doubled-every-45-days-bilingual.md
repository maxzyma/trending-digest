# 我们的 PR 数量每 45 天翻一番，代码审查是如何跟上节奏的

> Our PRs doubled every 45 days. Here's how code review kept up.

> 来源：Claude Blog / Anthropic，2026-12-08
> 原文链接：https://claude.dev/blog/our-prs-doubled-every-45-days/
> 分类：软件工程 / 代码审查与开发者体验

## 核心要点

- PR 提交速度超过处理速度后，一些团队开始互相盖章批准，另一些团队则积压了数周的待审工作，而仅加入 AI 审查者无法消除人工审批这一瓶颈。
- Claude Approvals 是一个确定性系统，能按细粒度的变更类型应用审批策略，并只在 PR 意图或结构发生足够大的变化时才要求重新审批。
- 由于代码评审意见主观且不一致，团队改用事故、公开问题、回滚、前向修复和金丝雀发布失败等结果数据构建评估集。
- 在该数据集上优化后的 Code Review 到 9 月底能在评估中捕获接近 80% 的真实事故，并通过减少评论噪声和聚焦新改动来降低评审轮次。
- 判断变更是否需要人工审查时，复杂的多向量决策树精确率过低，而描述系统特性后让模型判断的简单分类器效果更好，并借助历史数据和保留集在上线前验证。
- 低风险且信号全绿的变更只需一人把关，涉及计费、用户数据、安全、凭据或合规的部分仍需人工参与，无法放行之处则促使团队重新审视设计，例如缩减 CLI 启动路径。
- 到 11 月初，主要代码仓库中 96% 的变更在至多一名人工审核下合入，约三分之一完全未经人工审核即合入。
- 外循环每天依据可靠性、事故和回滚等数据迭代分类器，6 月到 10 月间回滚率下降约三分之二，而合入变更数增至七倍多，API 可用性也有所提升。
- 统一的跨产品风险分类效果不佳，因此改为默认顶层策略加嵌套策略文件的联邦式管理，允许团队自定义风险、架构、决策和紧急通道等分类器。
- PR Steward 负责处理合并冲突和失败测试，并围绕 main 分支协调更新，但本身不批准也不合并任何变更，整个开发者体验被作为需要评测与防护措施支撑的实证问题来对待。

## 正文

#### 今年早些时候，我们遇到了一个问题

> EARLIER THIS YEAR, WE HAD A PROBLEM

我们提交 PR 的速度超过了处理它们的速度，变更不断积压。

> We were opening PRs faster than we could clear them. Changes were piling up.

我们观察到，人们为应对这一挑战，形成了以下两种模式之一：

> We saw people develop one of two patterns to address this challenge:

- **一些团队开始互相为对方的变更盖章批准。**我们在 Slack 上设有专门的盖章频道，大家会在里面发布自己的 PR，互相帮忙解除阻塞。
- **其他团队则坚守了评审关**。他们积压了数周的待审工作，这种状况难以为继。

> • **Some teams started stamping changes for each other.** We had stamp channels on Slack, where people would post their PRs and unblock each other.
> • **Other teams held the line on review**. They had weeks of backlog, and it wasn't sustainable.

这并非 Anthropic 独有的问题。我们的客户也一直遇到这个问题，即便他们已经部署了 AI 代码审查。

> This is not a problem unique to Anthropic. Our customers have been running into it, even with AI code review in place.

一项[针对 655 家企业的哈佛研究](https://fion.ac/jellyfish.pdf)发现，编码智能体使拉取请求（pull request）的数量有所增加，但从提交到获批的时间也随之延长。而这些企业中已有 79% 采用了 AI 代码审查工具。

> A [Harvard study of 655 firms](https://fion.ac/jellyfish.pdf) found that coding agents raised the number of pull requests while the time from submission to approval went up. And 79% of those firms had already adopted AI code review tools.

根据我的经验，仅仅加入一个 AI 审查者是不够的。如果每项变更仍需由人来批准，那么人依然是瓶颈。

> In my experience, adding an AI reviewer alone is not enough. If a person still has to approve every change, people are still the limit.

Claude Code 和 Claude 应用的 PR 数量大约每 45 天翻一番。按照这个速度，任何依赖人工逐一审查所有内容的方法都将跟不上。

> PRs for Claude Code and the Claude apps were doubling roughly every 45 days. At that rate, any approach that relies on humans looking at everything will not keep up.

今年 10 月，我们分享了[Claude Code 团队如何进行代码审查](https://claude.dev/blog/solving-code-review-at-anthropic/)。本文是续篇：我们如何判断哪些变更需要人工审查，哪些做法行之有效，哪些没有奏效。

> In October, we shared [how the Claude Code team does code review](https://claude.dev/blog/solving-code-review-at-anthropic/). This is the next chapter: how we decide which changes need a human, what worked, and what did not.

#### 让 PR 审批可调节

> MAKING PR APPROVAL TUNABLE

我们首先想要的，是一种能够自动控制 PR 审批策略的方法。

> The first thing we wanted was a way to control the PR approval policy automatically.

让人工审查每一处变更是不可持续的。但我们也觉得自己还没有准备好让代码完全不经人工审查。我们担心最终的结果。这一变化对可靠性意味着什么？对产品质量呢？对用户满意度呢？对性能呢？

> Having humans look at every change was not sustainable. But we also did not feel that we were ready to have no humans look at the code at all. We were worried about our outcomes. What would this change mean for reliability? For the quality of the product? For user satisfaction? For performance?

我们此前构建了一系列 GitHub 工作流和机器人，各自负责检查 PR 的不同方面。但我们意识到，它们之间的相互作用让工程师更难了解到底发生了什么，也让中央 DevEx 团队更难判断哪些方面需要关注。

> We had previously built a collection of GitHub workflows and bots, each looking at a different aspect of the PR. But we realized the interaction between them was making it harder for our engineers to know what was happening, and for central DevEx teams to know which areas needed attention.

因此，我们需要一种具备适应性的策略，能够帮助我们从噪声中提取信号。

> So we needed a policy that was adaptable and could let us extract signal from noise.

我们最终打造出来的成果就是 [Claude Approvals](https://claude.com/product/claude-ship)，目前处于 beta 阶段。它是一个确定性系统，会对每一项变更运行一组特定的检查，并确定应由谁来批准该变更。这可以是人工审批、代码审查，或我们关心的任何其他信号。

> What we ended up creating became [Claude Approvals](https://claude.com/product/claude-ship), now in beta. It is a deterministic system that runs a certain set of checks on every change and defines who should approve it. That could be a human approval, code review, or any other signal we care about.

关键在于它是细粒度的。我们不只是说“这个文件是敏感的”，而是可以讨论允许对这个文件做出哪些类型的更改。我们构建了分类器来检测特定的更改，然后在此之上应用审批策略。

> The part that matters is that it is fine-grained. Instead of just saying “this file is sensitive,” we can talk about what kind of changes are allowed to be made to this file. We built classifiers to detect specific changes, and then applied an approval policy on top.

我们早期在这方面遇到的一个常见问题是，同一个 PR 会经历多轮审查，这意味着一个人必须多次批准同一个 PR。

> One of the common problems we had early on with this is that the same PR would go through multiple iterations of review, which meant a person would have to approve the same PR multiple times.

所以我们把它变得更简单了。Claude Approvals 能够判断 PR 的意图或结构是否发生了足够大的变化、需要重新审批，而不是在每次推送后都盲目地要求重新审批。

> So we made it simpler. Claude Approvals can detect whether the intent or the shape of the PR has changed enough to require a reapproval, rather than blindly asking for one after every push.

这大大改善了我们工程师的工作体验。你可以批准一个 PR，在评论中写明你希望做出的修改，然后放心地让这个 PR 合入，无需再看一遍——只要后续的修改不超出你评论的范围，也不引入风险或扩大范围。

> That has improved the quality of life of our engineers significantly. You can approve a PR, leave a comment with the changes you want, and trust that the PR will land without you having to take another look, as long as the changes that follow stay within your comments and do not add risk or scope.

#### 通过观察结果来识别安全的变更

> IDENTIFYING SAFE CHANGES BY LOOKING AT OUTCOMES

这一机制落地之后，我们便开始着手判断哪些变更是安全的，哪些不是。

> Once we had that in place, we started trying to identify what is a safe change and what is not.

我们最初考察的是代码评审意见。但事实证明这并不实用，因为代码评审意见可能带有主观性。它们往往也不够一致、不够全面，因此很难在此基础上构建评估。

> We originally looked at code review comments. That did not turn out to be useful because code review comments can be subjective. They also tend to not be consistent or exhaustive, so it is hard to build an eval on top of them.

我们转而关注的是结果：那些对用户造成影响的问题。这类问题的好处在于，它们通常有唯一的事实来源。我们能够判断一次变更是否安全。

> What we did instead is look at outcomes: issues that had user impact. The nice quality of these is that they usually have a single source of truth. We can tell whether a change was safe or not.

于是，我们梳理了过去 12 个月的所有活动，并收集了：

> So we went through all of our activity over the last 12 months and collected:

- **事故。**每一起影响用户的事故，都追溯到引发它的变更。
- **公开问题。**用户在 GitHub 上报告的、热度正在上升或获得多位用户回应的问题。
- **回滚。**全部都是。
- **前向修复（Fix-forwards）。**用于修复我们自身引入的回归问题的变更。
- **应用特定信号。**对于 Claude Code CLI，我们设有金丝雀发布。每当某个金丝雀版本未能晋升为稳定版时，我们都会将其视为一个数据点，并检查阻碍其晋升的那些变更。

> • **Incidents.** Every incident that impacted users, tracked down to the changes that caused it.
> • **Public issues.** What users reported on GitHub that was trending, or got reactions from multiple users.
> • **Reverts.** All of them.
> • **Fix-forwards.** Changes that fixed regressions we had introduced.
> • **App-specific signals.** For the Claude Code CLI we have a canary release. Every time we failed to promote a canary to stable, we took that as a data point and looked at the changes that blocked it.

有了这个数据集之后，我们开始构建评估，用来检验我们的流水线是否捕捉到了正确的内容。

> Once we had this data set, we started building our eval to test whether our pipeline was catching the right things or not.

#### 让代码评审中的“绿灯”真正有意义

> GETTING CODE REVIEW TO WHERE GREEN MEANS SOMETHING

有了评估集之后，我们希望代码审查能够发现其中的大部分问题。如果某个 PR 的代码审查结果为绿色（通过），我们希望能有把握地认为，这个 PR 很可能没有 bug。

> With our eval set in hand, we wanted code review to catch the majority of these issues. If it was green on a PR, we wanted to be confident there was a high probability that the PR was bug free.

于是我们构建了 [Code Review](https://claude.com/product/code-review)，并在该数据集上对其进行了优化。我们还构建了其他公开数据集，并用业界现有的基准进行了测试。到 9 月底，Code Review 已能在我们的评估中捕获接近 80% 的真实事故。

> So we built [Code Review](https://claude.com/product/code-review) and optimized it on that data set. We also built other public data sets, and tested against the benchmarks that are available in the industry. By the end of September, Code Review was catching close to 80% of the real incidents in our eval.

我们着力改进的另一件事，是一个 PR 在合入之前要经历多少轮评审和修复。我们在这方面投入了大量时间，我们的[十月文章](https://claude.dev/blog/solving-code-review-at-anthropic/)对此有详细介绍。

> The other thing we worked on is how many rounds of review and fixes a PR goes through before it can land. We spent a lot of time on that, and our [October post](https://claude.dev/blog/solving-code-review-at-anthropic/) covers a lot of it.

这是双向的。我们修改了编码规范，更清晰地说明我们的期望，帮助 Claude 第一次就做对；同时我们也优化了审查器，让它给出更少但更有用的评论。

> This was a two-way street. We changed our coding standards to be more clear about what we expect to help Claude get it right the first time, and we optimized the reviewer to give fewer, more useful comments.

对审查器所做的调整本身就是产品的一部分。例如，Code Review 默认跳过草稿。它还会针对某种模式给出反馈，而不是针对该模式的每一处出现逐一评论。我们还让 Code Review 专注于重要问题，而非细枝末节或早已存在的问题。在后续几轮审查中，它会聚焦于新的改动，不会重新打开已经关闭的问题。

> The changes to the reviewer are part of the product. For example, Code Review skips drafts by default. It also gives feedback on the pattern, instead of on every instance of it. We also had Code Review focus on important issues rather than nits or pre-existing issues. And later rounds focus on the new changes, without reopening findings that were already closed.

评审轮次减少后，我们的工程师不必再时刻盯着 PR，也不用反复查看是什么阻碍了它的合入。最终，他们等待 PR 合入的时间更短了。

> With fewer rounds, our engineers do not have to babysit a PR, or keep checking on what is blocking it. Ultimately, they wait less for a PR to land.

#### 决定哪些内容需要人工审核

> DECIDING WHAT NEEDS HUMAN REVIEW

当我们拿到的指标让我们确信 Code Review 是一个不错的基础构件之后，接下来的问题是：哪些变更可以在没有额外人工审查的情况下安全合入，哪些则不行？

> Once we had metrics that convinced us Code Review was a good building block, the next question was: which changes are safe for us to land without additional humans looking at them, and which are not?

需要先说明一些背景：我们会对代码变更运行一项[额外的安全扫描](https://code.claude.com/docs/en/claude-security)，它能发现一些我们的缺陷检测工具通常捕捉不到的深层问题。我们还构建了一组分类器，用于识别任何变更的风险及其影响范围。

> Some background to keep in mind: we run an [additional security scan](https://code.claude.com/docs/en/claude-security) on changes, which captures some of the deeper issues that are not typically caught by our bug finder. We also built a set of classifiers that identify the risk and the scope of impact of any change.

我们的第一次尝试过于复杂。我们构建了一棵多向量决策树。它会考察哪些文件有风险、进行总体风险分析、查看变更本身以及变更的规模，并试图综合所有这些因素来得出决策。召回率还不错，问题出在精确率上：我们把太多安全的变更标记成了问题。它过于严格了。

> Our first attempt was too complicated. We had a multi-vector decision tree. It looked at which files were risky, a general risk analysis, the change itself, the size of the change, and tried to use all of these to lead to a decision. The recall was fine. The problem was the precision: we were flagging too many safe changes as issues. It was too strict.

有意思的是，效果最好的反而是一个简单得多的方案。我们描述自己的系统：它是什么样的产品、风险在哪里，以及我们认为哪些地方的修复成本很高。然后，我们让一个分类器请模型帮我们判断，这项变更是否需要额外的人工介入。

> What worked best, interestingly, was a much simpler solution. We describe our system: what kind of product it is, where the risks are, and where we feel the cost of fixing is high. And then we had a classifier ask the model to help us figure out if this change needs additional human input or not.

由于我们是在历史数据上调优和测试分类器的，并预留了一部分数据作为保留集，因此在生产环境中启用任何这些功能之前，我们已经相当有把握。我们可以用同一个分类器去处理过去一年的 PR，其输出能够很好地反映它上线后的实际表现。

> Because we tuned and tested our classifiers on historic data, with a set held out, we had a lot of confidence before enabling any of this in production. We could run the same classifier on the PRs from the last year, and the output was a good indicator of what it would do.

这使我们能够将变更分为两组：高风险变更和较低风险变更。

> That allowed us to split changes into two sets, high risk and lower risk.

对于风险较低的变更，我们依靠各项信号来判断。如果信号全部为绿色，变更只需一名人工参与即可合入，也就是说只需经过一个人的审查。这个人通常就是最初指示 Claude 构建该变更的人。一旦所有信号都变为绿色，他们会查看代码，确认可以安全合入，然后点击合并。

> For the lower risk ones we relied on our signals. If they are green, the change goes in with one human in the loop, which means it has been looked at by just one person. Usually that is the person who instructed Claude to build the change in the first place. Once all the signals are green, they look at the code, decide that it is safe to land, and click merge.

代码的其他部分我们保持不变，因此对这些部分的改动需要两名人员参与把关。

> We kept the other parts of the code so changes require two humans in the loop.

##### 从一到零

> From one to zero

下一步是：如何让大部分代码的评审做到零人工审批？我们开始梳理在哪些地方要求人工审批，以及为什么要这样做。我们为什么要设置这些风险等级？

> The next step was: how can we get review down to zero human approvals for the majority of the code? We started looking at where we were requiring human approvals, and why. Why did we have these risk levels?

其中有些是有道理的。有些风险是由影响范围决定的、与生俱来的：任何涉及计费、处理用户数据、安全、登录或管理凭据的事情都是如此。

> Some of it made sense. Some risks are inherent because of the scope of impact: anything that has to do with billing, handling user data, security, logging in, or managing credentials.

其中一部分原因也在于合规。和我们的许多客户一样，我们也必须遵守行业监管规定，有些流程始终需要人工参与。

> Some of it is also compliance. Like many of our customers, we have industry regulations we must follow, and some paths always need a person.

我们观察到，绝大多数变更并不会涉及这些部分。因此，我们把重点放在其余所有部分上，着手在不提高事故率的前提下，尽可能减少人工审查时间。

> Our observation was that the vast majority of changes do not touch these parts. So we focused on everything else, and set out on a path to minimize human review time without raising the incident rate.

在风险较低的地方，我们允许这样做，**同时仍设置一个监控，一旦目标指标失控就会触发告警。**在我们无法做出这一决定的地方，这促使我们去审视系统的设计。为什么这项变更的风险比我们想象的更高？通常这意味着我们的设计需要重新审视。

> Where the risk was low, we allowed it, **while still having a monitor that goes off whenever our target metrics go off the rails.** Where we couldn't make that decision, it got us to look at the design of the system. Why is this change riskier than we thought? Usually it meant that our design needed to be revisited.

Claude Code CLI 的启动流程就是一个例子。在自动更新生效之前，从启动时的崩溃中恢复的代价，要远高于从后续出现的 bug 中恢复。

> An example is the Claude Code CLI startup sequence. The cost of recovering from a crash on startup, before auto-update kicks in, is significantly higher than recovering from a bug later on.

但把我们的大部分组件都放在启动路径中加载，也让其他代码变得有风险。你大部分代码中的任何一个异常，都可能导致启动时崩溃。

> But loading most of our components in the startup path made other code risky too. Every exception in most of your code can result in a crash on startup.

因此，解决方案是重新审视启动路径，将其限定在启动应用程序所必需的最小组件集合内，在此之后再按常规方式处理异常。我们着手进行了其中一些设计变更，从而得以将风险隔离到规模显著更小的组件中。

> So the solution is to revisit the startup path, tie it down to the smallest set of pieces that are required to start the application, and handle exceptions normally after that. We embarked on some of these design changes, and that allowed us to isolate the risk into significantly smaller components.

帮助我们实现更多自动化审批的另一个因素是赢得用户信任。即使在我们启用 Claude Approvals、允许 PR 在零人工审批的情况下合并之后，我们仍然看到有人在请求代码评审，并在有人评审之前阻止自己的变更合并。我们由此认识到，支持该策略落地的工具只是整个拼图的一部分。

> The other part that was helpful in getting us to more automated approvals was gaining user trust. Once we enabled Claude Approvals to allow PRs with zero human approvals, we still saw people requesting code reviews, and blocking their own changes until someone had reviewed them. What we learned is that the tools to enable the policy were only part of the puzzle.

剩下的就是团队逐步建立对这个系统的信任，而这需要时间。下一节关于外循环的内容将说明我们是如何建立起这种信任的。

> The rest was the team building trust in the system, and that took time. The next section on the outer loop explains how we built that trust.

到 11 月初，我们在 Web 与桌面端、移动端以及 CLI 代码仓库中的变更有 96% 在至多一名人工审核的情况下合入，而在政策允许的范围内，约三分之一的变更完全未经人工审核即合入。

> By early November, 96% of our changes across our web and desktop, mobile and CLI repos went in with one human or fewer, and about a third went in with no human review at all, where policy allows.

#### 外循环：检验质量是否保持稳定

> THE OUTER LOOP: CHECKING THAT QUALITY HOLDS

这一切中最重要的问题是：我们如何确保不会导致质量、可靠性和用户满意度的下降？随着时间推移，这又该如何实现？

> The most important questions in all of this are: how do we make sure that we are not causing degradation in quality, reliability, and user satisfaction? And how does that work over time?

于是，我们在原有循环之上又构建了一层循环，如下所示。

> So we built a loop on top of our loop, as you can see below.

我们每天都会查看自己关心的数据：可靠性、事故、缺陷、回滚，也就是我前面提到的所有那些结果。我们用这些数据来指导分类器，由它们判断哪些变更无需额外的人工监督即可安全合入、哪些不行，并且我们会持续迭代这些分类器。

> Every day we look at data we care about: reliability, incidents, bugs, reverts, all of the outcomes I mentioned earlier. We use that data to guide our classifiers that decide what changes are safe to land without additional human oversight and what is not, and we keep iterating on them.

我们已经建立了评估基线，能够在出现问题时提醒我们。一旦出现问题，我们就会去查看具体问题，并更新我们的分类器。

> We have established eval baselines that tell us when there is a problem. When there is, we go look at the problem and update our classifiers.

**从 6 月到 10 月，我们回滚变更的比率下降了约三分之二，而合入的变更数量却增加到原来的七倍多。**

> **From June to October, the rate at which we revert changes went down by about two thirds, while we landed more than seven times as many changes.**

过去三个月里，Claude 聊天 API 的可用性从 99.76% 提升到了 99.988%，Claude Code API 则从 99.82% 提升到了 99.985%。这背后凝聚了许多团队的大量工作，但关键在于，合入更多变更并没有妨碍这些工作。

> Over the last three months, availability of the Claude chat API went from 99.76% to 99.988%, and the Claude Code API from 99.82% to 99.985%. A lot of work from a lot of teams went into that, but the key point is that landing more changes did not get in the way of that work.

正是外层循环，让我们在优化内部流水线的同时，得以维持质量与用户体验方面的不变量。也正是它，赢得了内部用户的信任。

> The outer loop is what allowed us to maintain the invariants around quality and user experience while we were optimizing our internal pipeline. It is also what built trust with our internal users.

#### 让团队自行编写策略

> LETTING TEAMS WRITE THEIR OWN POLICIES

我们最初使用单一策略和单一的一组分类器，覆盖了 Web 和桌面端、移动端以及 CLI 代码仓库。后来我们发现，跨产品的统一风险分类行不通，尤其是当产品形态不同时，例如 CLI 或桌面应用、API 或后端服务。它要么过于严格，要么过于宽松。

> We started with a single policy and a single set of classifiers that covered our web and desktop, mobile and CLI repos. Then we discovered that cross-cutting risk classification does not work, especially when the product is different, e.g. a CLI or a desktop app, an API or a backend service. It is either too strict or too loose.

于是我们做了改变。现在，我们有一套覆盖大部分代码的默认策略。各个项目和团队再根据自己交付的内容及交付方式，覆盖其中的部分风险分类。而由于我们的中心策略依然存在，我们可以确保所有项目中对策略或分类器的变更都遵循相同的流程。

> So we changed it. Now we have a default policy that covers most of our code. Projects and teams then override some of these risk classifications, based on what they ship and how they ship it. And since our central policy is still in place, we can ensure that changes to a policy or a classifier follow the same process across all projects.

拥有一个能让我们按文件夹、按产品或面向整个组织快速定义策略的系统，带来了极大的便利。它让各团队能够对自己的系统形成洞察，并自行决定各自的策略。

> Having a system that lets us quickly define policies, per folder, per product, or for the whole org, was a great boon. It let teams build their own insights into their systems and decide their own policies.

我们见过人们为以下用途构建自定义分类器：

> We have seen people build custom classifiers for:

- **风险。**如果这项改动是错的，后果可能有多严重？
- **架构。**这个系统（或系统的这一部分）需要维护哪些不变量？
- **决策。**这个 PR 中是否有需要由人来做出的决策？
- **紧急通道。**此 PR 是否属于正在进行的事件响应的一部分？如果是，我们可以放宽合入前需要遵守的部分规则。

> • **Risk.** How bad could it be if this change is wrong?
> • **Architecture.** What are the invariants that this system, or this part of it, needs to maintain?
> • **Decisions.** Is there a decision being made in this PR that needs a human?
> • **Break glass.** Is this PR part of an ongoing incident response? If so, we can relax some of the rules that apply before landing.

这也让我们能够实现联邦式管理。Claude Approvals 支持嵌套的策略文件，因此不存在一个所有人都必须遵守的单一策略，但确实有一个现成的默认顶层策略。

> It also lets us federate. Claude Approvals supports nested policy files, so there is no single policy that everybody has to abide by, but there is an existing default top-level policy.

我们的安全团队使用了这一做法的一个变体，借此设置审批策略，从而快速合入大批漏洞修复。

> Our security team uses a variation of this that allows them to set Approval policies to get large swath of vulnerability fixes in quickly.

这一点很有帮助，因为如果没有办法快速审查和合并修复，这些修复就会不断堆积，我们的工程团队可能会疲于处理它们。

> This is helpful because without a way to quickly review and merge fixes, those fixes can stack up, and our engineering teams can get bogged down processing them.

#### 从批准到合并

> FROM APPROVAL TO MERGE

当然，PR 获得批准并不意味着流程的结束。下一步是从批准走到合并。

> Getting a PR approved is not the end of the process of course. The next step is to get from approval to merge.

为此，我们构建了一个名为 [PR Steward](https://code.claude.com/docs/en/pr-steward) 的工具，目前处于 beta 阶段。它的任务是让 PR 达到可合入的状态，而无需人工全程盯守。

> For that, we built a tool we call [PR Steward](https://code.claude.com/docs/en/pr-steward), now in beta. Its job is to get a PR ready to land without a human having to babysit it.

如果出现合并冲突，它会替你处理。如果测试失败，它也会替你处理。它的设计原则是自己不批准、也不合并任何内容。

> If there is a merge conflict, it works on it for you. If a test failed, it works on it for you. It is designed not to approve or merge anything itself.

它还会围绕 main 分支进行协调。如果 main 恰好被某个变更破坏，它会等到 main 修复后再更新其余分支，而不是让每个分支各自设法去修复它。

> It also coordinates around main. If main happens to be broken by a change, it waits until main is fixed and then updates the rest of the branches, instead of every branch trying to figure out how to fix it.

而合入代码只是故事的一半。为了保持 main 分支健康，并每周将数万个变更发布到生产环境，我们也不得不优化合入和发布流程。这本身就是一个很大的话题，我们将在后续文章中分享我们是如何做到的。

> And landing is only half of the story. Keeping main healthy and getting tens of thousands of changes a week out to production pushed us to optimize our land and release flows too. That is a big story by itself, and we will share how we did it in a follow-up post.

#### 将开发者体验作为一个实证问题来研究

> FOCUSING ON DEVELOPER EXPERIENCE AS AN EMPIRICAL PROBLEM

人们信任系统来合入变更，只有在需要进行真正的代码审查时才会介入。他们关注的是这样的问题：这是该解决的正确问题吗？这是正确的方法吗？有哪些约束条件和权衡取舍？

> People trust the system to land changes, and they are involved when they have to do actual code review. Questions like: is this the right problem to solve? Is this the right approach? What are the constraints and the trade-offs?

他们不必再去主动请求代码评审、为其中一些评审据理力争、一直盯着修复直到完成，也不必一直等到测试全部通过才能合入。在安全且合理的情况下，这一流程的很大一部分现在都由系统替他们管理。

> They do not have to go ask for code reviews, argue for some of these reviews, babysit the fixes until they are done, and keep waiting until tests are green to land. A lot of that process is now managed for them, when it is safe and when it makes sense.

以下是网页版 claude.ai 中的样子：

> Here is what that looks like for claude.ai on the web:

| 中位时间 | 大约三个月前 | 11 月初 |
| --- | --- | --- |
| 等待审批 | 5 小时 | 2 小时 |
| 落地到生产环境 | 11 小时 | 4 小时 |
| 首次推送到生产环境 | 21 小时 | 8 小时 |

> 英文原表 / English original

| Median time | About three months ago | Early November |
| --- | --- | --- |
| Waiting for approval | 5 hours | 2 hours |
| Landing to production | 11 hours | 4 hours |
| First push to production | 21 hours | 8 hours |

审批只是其中的一部分。持续部署以及更快、更可靠的评审也包含在内。

> Approvals is one part of that. Continuous deployment and faster, more reliable review are in there too.

我们之所以能取得这些成果，部分原因在于我们以实证的方式对待开发者体验。我们从结果和数据两个角度来审视这个问题。

> We achieved these results in part by taking an empirical approach to the developer experience. We looked at the problem in terms of outcomes, and in terms of numbers.

我们不会指望系统中的任何单一组件包揽一切，或者理所当然地正常运行。我们通过评测（evals）来测试这些组件，并基于历史数据对其进行调优，从而建立起对它们的信心。然后，我们确保每个部分都有某种防护措施，这样就能知道整个系统在朝着正确的方向推进。

> We are not trusting any single piece of the system to do everything, or to just work. We built confidence in these pieces by testing them through evals and tuning them against historic data. And then we make sure that every part has some sort of guard around it, so that we know the whole system is moving in the right direction.

## 术语对照

| 英文 | 中文 | 说明 |
|---|---|---|
| Pull Request (PR) | 拉取请求 | 开发者请求将代码变更合入目标分支并接受审查的协作机制。 |
| Code Review | 代码审查 | 在代码合入前检查其正确性、质量与风险的流程。 |
| Approval Policy | 审批策略 | 规定某类变更需由谁、以何种条件批准才能合入的规则。 |
| Classifier | 分类器 | 根据输入特征将变更划入特定类别（如风险等级）的模型或程序。 |
| Eval | 评估 | 用标注数据集系统性检验模型或流水线表现的测试方法。 |
| Holdout Set | 保留集 | 在调优过程中不参与训练、仅用于最终验证效果的数据子集。 |
| Precision | 精确率 | 被判定为阳性的结果中真正为阳性的比例。 |
| Recall | 召回率 | 所有真实阳性中被成功识别出来的比例。 |
| Rollback | 回滚 | 撤销已部署变更、恢复到先前版本的操作。 |
| Fix-forward | 前向修复 | 通过提交新变更而非回退来修复已引入回归问题的做法。 |
| Canary Release | 金丝雀发布 | 先向小范围用户发布新版本以验证稳定性，再逐步推广的发布方式。 |
| Blast Radius | 影响范围 | 某项变更出错时可能波及的系统与用户范围。 |
| Invariant | 不变量 | 系统在任何变更下都必须始终保持成立的性质或约束。 |
| Merge Conflict | 合并冲突 | 不同分支对同一代码区域做出不兼容修改时产生的冲突。 |
| Developer Experience (DevEx) | 开发者体验 | 开发者在构建、审查与交付软件过程中的整体效率与感受。 |
