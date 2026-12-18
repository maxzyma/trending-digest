# 迈向 AI 原生 SDLC 之路：从哪里开始、如何开始

> The path to an AI-native SDLC: where and how to start

> 来源：Claude Blog / Anthropic，2026-12-17
> 原文链接：https://claude.com/resources/articles/the-path-to-an-ai-native-sdlc-where-and-how-to-start
> 分类：软件工程 / AI 原生开发流程

## 核心要点

- 只加速 AI 辅助编码这一个环节并不够，新增的工作会在代码评审和发布证据环节积压，因此需要从整个软件开发生命周期的角度推进转型。
- 起步的前提条件包括：至少一个团队每周在实际工作中使用 Claude Code，智能体能读取代码库与工单系统，会话遥测数据被导出到现有监控系统，并有明确的直接责任人和高层倡导者。
- 在赋予智能体更多自主权之前，应先通过沙箱等手段限制其访问范围，并确保测试和构建可用一条命令运行，使 Claude 能自行验证工作成果。
- 第一步是让工程、安全、产品和发布团队就总体目标达成一致，分别设定一个速度指标和一个质量指标，例如在回滚和事故不增加的前提下提升 PR 合并效率。
- 组织应将变更划分为探索性、常规和关键三类风险等级，让审查者专注于高风险变更，并在先建立护栏和 AI 辅助审查的基础上逐步减轻对低风险变更的审查。
- 团队应利用过往引发事故的 PR、回滚、前向修复以及代码审查遗漏的缺陷构建一个小型评估集，用于检验 Claude 的工作成果。
- 第二步是梳理工作从构想到投入生产的路径，依据过去一到三个月的数据找出等待时间最长的环节，并为其明确负责人和基线。
- 第三步是将选定方案应用于一项真实变更，先以影子模式运行新智能体并与团队决策对比，在建立信任后再上线并与基线比较。
- 在速度目标达成且回滚数量保持平稳后，应将首批团队的意图格式、评审策略和审批关卡推广为统一标准，并把个人配置迁移到有明确负责人的共享技能、插件和托管设置中。
- 解决一个瓶颈后往往会出现新的瓶颈，例如测试和 CI，但每解决一个瓶颈都会使组织更接近 AI 原生软件开发生命周期。

## 正文

Claude.com 上最受欢迎的文章——[AI 原生 SDLC 实战手册](https://claude.com/resources/articles/the-ai-native-sdlc-playbook)——为企业软件开发生命周期在每个阶段（规划、设计、构建、测试、部署、维护）都由 AI 全面赋能时应呈现的样貌，提供了一份全面而实用的蓝图。其目标是确保某一阶段的提速不会因另一阶段而受阻。

> The most popular article on Claude.com, the [AI-native SDLC playbook](https://claude.com/resources/articles/the-ai-native-sdlc-playbook), lays out a comprehensive and practical blueprint for what an enterprise software development lifecycle looks like when each stage (plan, design, build, test, deploy, maintain) is fully enabled by AI. The goal is to ensure acceleration at one stage isn't bottlenecked by another.

![Animated diagram of work flowing through the six SDLC stages. Code is written in minutes at Build, then waits for days at Deploy, held up by review queues, change boards, and release windows.](https://assets.claude.com/e06aa338c47e34675821feb136bfa08c9494c038.gif)

***只加速一个环节是不够的。**AI 辅助编码让更多工作得以推进，但这些工作会在代码评审和发布证据环节积压。*

> ***Speeding up one stage isn't enough.** AI-assisted coding gets more work moving, but it backs up at code review and release evidence.*

本文基于[我们在 Anthropic 的经验](https://claude.dev/blog/solving-code-review-at-anthropic/)撰写——Anthropic 是一家行动迅速的公司——同时也借鉴了我们与正在推进雄心勃勃转型的大型受监管企业合作的经验。治理和可审计性是每个步骤中不可或缺的组成部分。

> It was written based on [our experience at Anthropic](https://claude.dev/blog/solving-code-review-at-anthropic/), which moves fast, as well as our work with large, regulated enterprises undergoing ambitious transformations. Governance and auditability were essential components within each step.

自其发布以来，有两件事促使我们对其中的指导进行扩充：

> Since its publication two things have prompted us to expand on its guidance:

1. 我们与更多团队合作过，这些团队在成熟度、技术债、预算和组织结构方面各不相同。
2. 我们推出了 [Claude Ship](https://claude.com/product/claude-ship)，并对 [Claude Security](https://claude.com/product/claude-security) 进行了重大更新，为团队提供了更多可选方案，帮助他们简化从构建到维护的整个流程。

> 1\. We've worked with more teams with different levels of maturity, tech debt, budget, and organizational structures.
> 2\. We've launched [Claude Ship](https://claude.com/product/claude-ship) and made significant updates to [Claude Security](https://claude.com/product/claude-security), which provide additional options that teams can adopt to streamline their processes from build to maintain.

原文以及免费的[Claude Academy 课程](https://academy.claude.com/courses/ai-native-sdlc-playbook)仍是理解最终形态的最佳途径——本文将更深入地探讨在这一话题上我们从技术和业务领导者那里听到最多的问题：“我们该如何起步？”

> The original article and free [Claude Academy course](https://academy.claude.com/courses/ai-native-sdlc-playbook) remain the best place to understand the final state—this article will go deeper into the question we've heard most frequently from technical and business leaders on this topic, "how do we get started?"

我们将介绍实现这一演进的前提条件，以及可帮助你确定从何处入手的三个步骤，从而让你取得有意义的进展（并在此基础上持续推进）。

> We'll cover the pre-requisites for this evolution and the three steps you can take to determine where to start so you can show meaningful progress (and continue to build on that progress).

![Diagram of three steps from first use of Claude Code to an AI-native SDLC. Before you begin: make it a team habit. Step 1: agree on your target. Step 2: find your bottleneck. Step 3: fix the bottleneck you picked. After the first change ships, clear one bottleneck, then find the next.](https://assets.claude.com/b4b0f7cccf71c3fe4de56d7b8e7e831746480565.png)

你不必一次性改变所有事情。找出工作等待时间最长的环节，先和一个团队一起解决它，然后再推进到下一个环节。我们先从前提条件说起。

> You don't have to change everything at once. Find the stage where work waits the longest, fix it with one team, then move to the next one. Let's start with the prerequisites.

#### 开始之前：前提条件

> Before you begin: the pre-requisites

当至少有一个团队满足以下所有条件时，即可开始第 1 步：

> You are ready for Step 1 when these statements are true for at least one team:

**1. 团队每周都在实际工作中使用 Claude Code**。**换句话说，构建阶段要先行启动。**如果你是首次推广 Claude Code，请让设置过程尽可能简单。[Stripe 向 1,370 名工程师部署了 Claude Code](https://claude.com/customers/stripe)，采用零配置设置，在每位开发者的机器上都能立即运行。

> **1. The team uses Claude Code on real work every week**. **In other words the build phase starts first.** If you are rolling Claude Code out for the first time, make setup easy. [Stripe deployed Claude Code to 1,370 engineers](https://claude.com/customers/stripe) with a zero-configuration setup that worked immediately on every developer's machine.

**2. 智能体能够读取和检查你的代码库与工单系统。**从一个便于 Claude 在完整上下文中行动的代码仓库入手。例如，一个拥有经过修正并已合并的仓库地图，以及一份简短、共享的 `CLAUDE.md` 的仓库。确保你能在其中追踪所有会话，以便生成评估（evals），用于后续的迭代。Claude 还应能够连接到你的编码团队所使用的工具，无论是内部工具还是第三方插件。

> **2. Agents can read and check your codebase and ticket systems.** Start with a repo where it's easier for Claude to act with full context. For example, one with a corrected and merged repo map and a short, shared `CLAUDE.md`. Make sure you can track all sessions there so you can produce evals to iterate downstream. Claude should also be able to connect to the tools your coding team uses whether internal tools or third-party plugins.

你还需要评估不同功能如何与你的技术栈配合使用。例如，[Code Review](https://claude.com/resources/articles/code-review-is-now-generally-available) 是 [Claude Ship](https://claude.com/product/claude-ship) 的一部分，它需要 GitHub 仓库以及 Claude Team 或 Enterprise 套餐。Claude Ship 不支持零数据保留（Zero Data Retention）、HIPAA 配置或客户管理的加密密钥。了解你的团队是直接使用 Claude，还是通过云服务提供商使用。确定哪些内容必须保留在你的网络内。部分功能[取决于提供商](https://code.claude.com/docs/en/feature-availability)，因此请在选择工具之前做出这一决定。

> You'll also want to review how different features work with your stack. For example, [Code Review](https://claude.com/resources/articles/code-review-is-now-generally-available) is part of [Claude Ship](https://claude.com/product/claude-ship), which needs GitHub repositories and a Claude Team or Enterprise plan. Claude Ship isn't available with Zero Data Retention, the HIPAA configuration or customer-managed encryption keys. Find out if your teams use Claude directly or through a cloud provider. Identify what must stay in your network. Some features [depend on the provider](https://code.claude.com/docs/en/feature-availability), so decide this before you choose tools.

![Animated diagram of Claude Ship. Code Review finds issues on a PR, PR Steward (beta) pushes fixes, and Claude Approvals (beta) approves under team policy until the PR is ready to merge.](https://assets.claude.com/661fd2a607b0192047ecec819716174113fd5443.gif)

**3. 将 Claude Code 会话** [遥测数据导出](https://code.claude.com/docs/en/monitoring-usage) **到你已在监控的系统中。**你可以查看每个团队的使用量、成本和工具故障情况。这些数据有助于你识别瓶颈、论证业务价值，并快速发现技术问题。

> **3. Claude Code sessions** [export telemetry](https://code.claude.com/docs/en/monitoring-usage) **to a system you already monitor.** You can see usage, cost and tool failures for each team. This data helps you identify bottlenecks, build the business case, and quickly catch technical issues.

**4. 在赋予智能体更多自主权之前，先限制它们能够访问的范围**。Claude Code 的沙箱会限制 shell 命令可以写入的位置以及可以访问的网站。在我们的内部使用中，沙箱[使权限提示减少了 84%](https://www.anthropic.com/engineering/how-we-contain-claude)。Anthropic 的工程师在远程虚拟机（VM）上编写代码，智能体在其中[只能访问经过批准的目标列表](https://claude.com/resources/articles/how-anthropic-secures-its-ai-native-software-development-lifecycle)。[《编码智能体安全企业指南》](https://claude.com/resources/articles/enterprise-guide-to-securing-coding-agents)提供了详细的最佳实践指导。

> **4. Set limits on what agents can reach before you give them more autonomy**. Claude Code's sandbox limits where shell commands can write and which sites they can reach. In our internal use, the sandbox [cut permission prompts by 84%](https://www.anthropic.com/engineering/how-we-contain-claude). Anthropic's engineers code on remote virtual machines (VMs), where agents can reach [only an approved list of destinations](https://claude.com/resources/articles/how-anthropic-secures-its-ai-native-software-development-lifecycle). [The enterprise guide to securing coding agents](https://claude.com/resources/articles/enterprise-guide-to-securing-coding-agents) provides detailed best practice guidance.

**5. 你已在技术层面为成功做好准备。**测试和构建只需一条命令即可运行，因此 Claude 能够自行检查其工作成果。如果你需要手动重复某项代码检查，就把它做成一个[验证技能](https://claude.com/resources/articles/building-verification-loops-in-claude-code-with-skills)。Claude 能够通过你的团队设计的工具（例如 [MCP 服务器](https://code.claude.com/docs/en/mcp)）查询至少一个内部系统。这让 Claude 掌握有关你的技术栈、公司和领域的内部知识。

> **5. You are set up technically for success.** Tests and the build run with one command, so Claude can check its own work. If you repeat a code check by hand, make it a [verification skill](https://claude.com/resources/articles/building-verification-loops-in-claude-code-with-skills). Claude can query at least one internal system through a tool your team designed, such as an [MCP server](https://code.claude.com/docs/en/mcp). This gives Claude the internal knowledge of your stack, company, and domain.

**6. 由一名直接责任人**（DRI）或一个特定团队负责推行工作，并且已有一位高层领导同意担任整个计划的倡导者。

> **6. A directly responsible individual** (DRI) or a specific team owns the rollout and a senior leader has agreed to serve as champion of the overall initiative.

#### 第 1 步：就总体目标达成一致

> Step 1: Agree on your overall targets

工程、安全、产品和发布团队必须围绕相同的目标和期望成果保持一致，否则各团队可能会各行其是、相互掣肘。虽然你也可以设定特定于某个阶段的目标，但整体目标有助于集中精力并明确范围。

> Engineering, security, product and release must be aligned on the same targets and desired outcomes or teams can start working at cross purposes. While you can also have stage specific goals, overall targets help focus efforts and scope.

##### 设定可衡量的目标

> Set goals you can measure

速度和质量各选一个指标。前者用于找出瓶颈，后者则确保速度的提升不是以牺牲最终产出的完整性为代价换来的。

> Pick one number for speed and one for quality. The first identifies the bottleneck and the second ensures additional speed doesn't come from reducing the integrity of the final output.

Claude Code 团队的目标是：在回滚或事故不增加的前提下，让[大多数 PR 在至多一人参与（包括作者本人）的情况下合并](https://claude.dev/blog/solving-code-review-at-anthropic/)。

> The target for the Claude Code team was for [most PRs to merge with at most one person involved](https://claude.dev/blog/solving-code-review-at-anthropic/) (inclusive of the author) without an increase in reverts or incidents.

从 6 月到 9 月，合并到 Claude Code 代码库的 PR 数量增加了一倍多，而需要回滚的比例下降了 40% 以上。

> From June to September, merged PRs to the Claude Code codebase more than doubled while the share we had to revert fell by more than 40%.

[Intercom](https://www.intercom.com/blog/ai-is-approving-our-pull-requests-heres-how-we-made-it-safe) 采用的速度和质量指标略有不同：研发部门全员平均合并的 PR 数量，以及破坏性代码变更导致的停机时间。

> [Intercom](https://www.intercom.com/blog/ai-is-approving-our-pull-requests-heres-how-we-made-it-safe) used slightly different speed and quality metrics: averaged PRs merged for everyone in R&D and downtime from breaking code changes.

##### 设定你的风险等级

> Set your risk levels

每个组织在衡量和容忍风险方面都会有不同的做法。这是至关重要的一步，因为它与质量目标一样，会对你能够消除哪些瓶颈形成必要的约束。

> Each organization will have different approaches to measuring and tolerating risk. This is an essential step because, like a quality target, it creates a necessary constraint on what bottlenecks you can remove.

请一位资深工程师和你的控制负责人将近期的变更分为三类清单，并说明理由：探索性变更、常规变更和关键变更。理想情况下，这些判断应基于对行业法规和影响范围的审查，以及过往事故、问题、回滚和向前修复的数据。

> Ask a senior engineer and your control owner to sort recent changes into three lists with rationale: exploration, routine, and critical. These ideally should be decisions driven from a review of industry regulations and the scope of the impact as well as from data on past incidents, issues, reverts, and fix forwards.

说句显而易见的话：如果团队不努力让更多变更朝着需要更少人工审批的方向推进，瓶颈就会一直存在。这应当成为明确提出的目标。然而，一个常见的误解是，这意味着要让企业承担更多风险。

> At the risk of stating the obvious, if the team doesn't work to move more changes toward requiring fewer human approvals then the bottlenecks will remain. This should be the stated goal. The common misconception, however, is that this means having the enterprise take on more risk.

如果每项变更都接受同等程度的审查，瓶颈就会一直存在。目标是让审查者把精力集中在风险最高的变更上，并在数据支持的情况下，逐步减轻对低风险变更的审查。

> If every change gets the same level of review, the bottleneck will remain. The goal is to focus reviewers on the changes that carry the most risk, and to lighten review on lower-risk changes as your data supports it.

要实现这一点，首先要建立更强的防护措施。在减少审批之前，先设置护栏来监控变更，并利用 AI 减轻审查人员的负担（例如借助代码审查）。

> Getting there starts with stronger safeguards. Put guardrails in place to monitor changes, and use AI to reduce the burden on reviewers (e.g. with code review) before you reduce approvals.

正如[《我们的 PR 每 45 天翻一番：代码审查是如何跟上的》](https://claude.dev/blog/our-prs-doubled-every-45-days/)一文所述，Claude Code 团队使用了一个分类器，根据他们对产品和风险的描述来识别高风险变更（目前你可以使用处于 beta 阶段的 [Claude Approvals](https://code.claude.com/docs/en/approvals-classifiers) 来实现这一点）。他们还做出了一些设计选择，例如开始精简 Claude Code CLI 的启动路径，从而将风险隔离在更小的组件中。

> As described in [Our PRs doubled every 45 days. Here's how code review kept up](https://claude.dev/blog/our-prs-doubled-every-45-days/), the Claude Code team used a classifier to identify risky changes based on their description of the product and risks (you can use [Claude Approvals](https://code.claude.com/docs/en/approvals-classifiers) for this currently in beta). They also made design choices like starting to reduce the Claude Code CLI's startup path to isolate risk in smaller components.

![Diagram of three risk tiers for a team's code, from lower to higher risk. Exploration, such as prototypes and throwaway scripts: people review the output. Routine, such as small, well-tested changes: people review test results and findings. Critical, such as payments and authentication: people review every step, spec to release.](https://assets.claude.com/e1f48a39ea7300e27e9cc7cde17a246f550807f7.png)

##### 构建一个小型评测集

> Build a small eval set

评估（eval）是为你的团队定义正确结果的测试用例。可以在你的代码仓库中寻找它们。我们[构建审查器的评估集](https://claude.dev/blog/solving-code-review-at-anthropic/#how-we-make-the-reviewer-better)时，使用的是过去引发过事故的 PR，以及对应的回滚和前向修复。熟悉相关代码的工程师逐一确认了每个缺陷。[/eval-builder](https://code.claude.com/docs/en/eval-builder)（beta）可以帮助你基于自己的 PR 构建评估集。从以下内容开始：

> Evals are test cases that define correct results for your team. Look for them in your repos. We [built our reviewer's eval set](https://claude.dev/blog/solving-code-review-at-anthropic/#how-we-make-the-reviewer-better) from past PRs that caused incidents, with their reverts and fix-forwards. Engineers who knew the code confirmed each bug. [/eval-builder](https://code.claude.com/docs/en/eval-builder) (beta) can help you build one from your own PRs. Start with:

- 事故、回滚与前向修复
- 代码审查遗漏的缺陷
- 发现了真实问题的评审意见

> • Incidents, reverts and fix-forwards
> • Bugs that review missed
> • Review comments that found real problems

如果你保存了会话记录，可以让 Claude 读取这些记录，并询问工程师实际上是如何使用你想要评估的技能或工作流的。它能够提取出人们交给它的任务、人们在哪些地方纠正了它，以及其中涉及的模型、设置和成本。这些纠正之处正好可以作为很好的测试用例。

> If you save session transcripts, point Claude at them and ask how engineers actually used the skill or workflow you want to evaluate. It can pull out the tasks people gave it, where they corrected it, and which models, settings, and costs were involved. The corrections make good test cases.

先用一个小样本作为你的第一个评估集。用你自己的代码和审阅者来检验 Claude 的工作成果。这一步要尽量简短。

> Use a small sample as your first eval set. Test Claude's work against your own code and reviewers. Keep this step short.

##### 指定你的负责人

> Assign your owners

大多数组织需要：

> Most organizations need:

- **一名高管发起人**，负责工程、安全与保障工作。此人是优先级事项的 DRI（直接负责人），并为所有团队确定统一的方法。
- **一名产品负责人**，负责规格说明和意图。意图阐明要构建什么。
- **一位技术负责人**，负责编写评审策略。
- **安全负责人，**从一开始就参与。Claude Code 的[安全工具](https://code.claude.com/docs/en/claude-security)可在你现有扫描器之外额外运行。即使你无法使用我们的托管产品，这些实践依然适用。你可以自行运行 /security-review 以及开源的安全审查 GitHub Action。
- **一名平台工程师和一名发布或变更经理**，负责构建并运行审批关卡。

> • **An executive sponsor** for engineering, security and assurance. This person is the DRI for priorities and agrees to one approach for all teams.
> • **A product owner** for the specs and the intent. The intent states what to build.
> • **A tech lead** who writes the review policy.
> • **A security lead,** from the start. Claude Code's [security tools](https://code.claude.com/docs/en/claude-security) run in addition to your current scanners. If you can't use our managed products, the practices still apply. You can run /security-review and the open-source security review GitHub Action yourself.
> • **A platform engineer and a release or change manager** who build and run the approval gates.

#### 第 2 步：找到你的瓶颈

> Step 2: Find your bottleneck

完成这一步后，你应当已经确定了一个瓶颈，并为其明确了负责人和基线。

> At the end of this step, you should have identified one bottleneck with an owner and a baseline.

##### 梳理你的现状，找出最长的等待环节

> Map your current state and find your longest wait

梳理团队所产出工作从构想到投入生产的路径。收集过去一到三个月内每个阶段的数据。

> Identify the path from idea to production for the work produced by the team. Gather data from the last month to three months at each stage.

| 阶段 | 测量从……开始的时间 | 数据来源 |
| --- | --- | --- |
| 计划 | 请求创建 → 需求获批 | 追踪器 |
| 设计 | 需求已批准 → 规格已批准 | 问题跟踪器或设计文档 |
| 构建与测试 | 可以开始构建 → PR 已可供审查 | Tracker 与 PR 历史 |
| 部署：CI | 从 CI 触发到最终结果，包括排队时间和重跑 | CI 历史记录 |
| 部署：评审 | PR 准备好接受审查 → 完成所需的审批 | PR 历史 |
| 部署：发布 | PR 合并 → 在生产环境上线 | PR 历史记录和部署日志 |
| 维护 | 发现问题 → 直接在生产环境中在线修复 | 事件跟踪系统与部署日志 |

> 英文原表 / English original

| Stage | Measure the time from… | Data source |
| --- | --- | --- |
| Plan | Request created → requirements approved | Tracker |
| Design | Requirements approved → spec approved | Tracker or design docs |
| Build and test | Ready to build → PR ready for review | Tracker and PR history |
| Deploy: CI | CI triggered → final result, including queue time and reruns | CI history |
| Deploy: review | PR ready for review → required approvals complete | PR history |
| Deploy: release | PR merged → live in production | PR history and deployment logs |
| Maintain | Problem detected → fix live in production | Incident tracker and deployment logs |

找出等待时间最长的环节。确保它有一位愿意承担的负责人，并且每周都为此预留了时间。

> Identify the stage with the longest wait. Make sure it has a willing owner with time reserved each week.

![Chart asking which stage to fix first. Of one change's 20 days, 15 were spent waiting: Plan 2 days, Design 2 days, Build no wait, Test 1 day, Deploy review 7 days (the longest wait), and Deploy release 3 days. A second column shows how much agents do at each stage on a crawl, walk, run scale, with Deploy review moving up one level.](https://assets.claude.com/6e87fe684a0d638014ae2a7f9205b4af408c9d37.png)

然后确定你当前所处的成熟度阶段以及期望达到的最终状态。一般来说：

> Then determine what maturity stage you are at currently and your desired end state. Generally:

- **爬行阶段**：由人来编写提示词
- **走**：由人审批
- **运行**：由人设定限制和/或策略

> • **Crawl**: People prompt
> • **Walk**: People approve
> • **Run**: People set limits and/or policies

##### 诊断问题，规划你的 AI 原生解决方案

> Diagnose the issue and plan your AI native solution

![Diagram of who does what in an AI-native SDLC. Claude drafts the intent, writes the spec, plans then writes code, runs tests and fixes failures, reviews every PR, and diagnoses incidents. A person accepts the intent, signs off the spec, approves the plan, checks the results, approves the PR and release, and decides what to fix. Production issues feed back into planning.](https://assets.claude.com/518503145eb631ee8c3c81c423694f0600216e79.png)

各个阶段及解决方案的实现细节可参见[AI 原生 SDLC 实践手册](https://claude.com/resources/articles/the-ai-native-sdlc-playbook)，但从宏观层面来看：

> The implementation details of each stage and solution can be found in the [AI-native SDLC playbook](https://claude.com/resources/articles/the-ai-native-sdlc-playbook), but at a high level:

| 阶段 | 常见问题 | 建议的学习路径 |
| --- | --- | --- |
| 计划 | 各类想法，包括来自客户和一线的想法，往往在产品负责人做出决策之前就丢失了上下文或陷入停滞。 | 爬行阶段：产品负责人与 Claude 协作起草 PRD。行走阶段：有人请 Claude 使用受治理的技能起草 intent.md，并由产品负责人接受或关闭。奔跑阶段：你的产品组织定义意图应有的形式，并将该定义作为插件分发。随着产品负责人引入业务背景和需求，Claude 会自动起草 intent.md，并将其合并到 git 仓库的功能分支中，供 Claude Code 作为单一事实来源进行参考。 |
| 设计 | 在规划阶段与设计阶段之间，时间和细节不断流失。安全、合规、品牌或用户体验评估耗时漫长，而问题仍会在流程后期冒出来。团队在拿出任何可供试用的东西之前，就花了太多时间争论某样东西应该如何运作。 | 爬行阶段：工程师与 Claude 协作撰写设计文档。安全、合规和隐私影响评估则单独进行。行走阶段：Claude 以已获批准的 intent.md 为触发条件，编写一份涵盖需求与设计的 spec.md。在编写 spec 的过程中，Claude 会应用由安全、合规和隐私团队维护的策略。奔跑阶段：对于 Claude Code，我们现在更多地在 PR 和原型中进行规划，而更少依赖设计文档。许多内部用户会试用这些原型，我们则根据他们的反馈采取行动。如果 Claude 将某次发布评为低风险，团队可以自行批准其项目的安全审查。 |
| 构建 | 工程师必须指导并批准每一个步骤，因此一次只能管理少数几项任务。代码质量和一致性参差不齐。 | 爬行阶段：在编写任何代码之前，工程师先与 Claude 商定方案，包括哪些文件会被修改、要运行哪些测试。在 Claude 工作过程中，工程师会审查每一处编辑和每一条命令。行走阶段：Claude 在自动模式下依据 spec.md 进行构建，并借助共享的技能、钩子以及维护良好的 CLAUDE.md。奔跑阶段：工程师同时运行多个会话，每个会话都在你设定的限制范围内拥有各自独立的环境，并且对“完成”有清晰的定义。 |
| 测试 | 缺陷发现得太晚，因此人们不得不多次检查 Claude 的工作成果。 | 爬行：工程师在发起 PR 之前会做一些检查，但这些检查既不一致，也不成体系。行走：CLAUDE.md 要求 Claude 在宣布工作完成之前运行构建、测试和 lint。Claude 会修复发现的任何问题并展示结果。如果 Claude 卡住或需要做出决策，工程师再介入。奔跑：在发起 PR 之前，Claude 还会借助各种技能运行验证循环，例如用 /code-review 查找 bug，用 /verify 检查改动在应用中是否正常工作。评估（Evals）使用真实任务来表明，对 Claude 配置的改动究竟让它的工作变得更好还是更差。 |
| 部署 | CI 耗时很长，原因是它运行了超出必要数量的测试，或者作业需要等待可用的机器。PR 的数量多到人们审查不过来。 | 爬行阶段：CI 在每个 PR 上运行相同的测试。工程师手动并借助 Claude 评审同事的 PR。作者修改后，再请求新一轮评审。行走阶段：Claude 协助诊断 CI 失败，并依据团队的 REVIEW.md 评审每个 PR。工程师运行 /ship 之类的斜杠命令来创建 PR，并让 Claude 处理评审意见和未通过的检查。每个 PR 都由一位代码所有者批准。一个 hook 会拦截 Claude 的 Bash 部署命令，直到发布经理批准为止。奔跑阶段：团队使用测试影响分析来决定每个 PR 上运行哪些测试。PR Steward（beta）负责处理评审反馈和未通过的 CI 检查。Claude Approvals（beta）依据团队设定的规则和风险等级，决定每项变更需要由谁批准，以及何时可由 Claude 批准。 |
| 维护 | 紧急事件需要等待有人响应。新的漏洞会在两次扫描之间被发现。 | 爬行阶段：人们在告警和事件出现时逐一响应。安全扫描在发布或审计之前运行。行走阶段：当某项指标超出其正常范围时，一个脚本会以只读权限启动 Claude。Claude 进行调查并撰写一份 intent.md，随后由服务负责人或值班工程师决定是立即修复问题、安排修复还是忽略它。Claude Security（beta）定期扫描代码，核查其发现的问题，并提出补丁供人员审查。奔跑阶段：对于严重问题，Claude 可以发起一个 PR 供审查，或启动一个预先批准的运行手册。Claude Tag 是在 Slack 中最先响应事件的一方。人们对其进行指导并授权其操作。团队每修复一个事件、每发现一类漏洞，都会为其添加一项评估。 |

> 英文原表 / English original

| Stage | Common issues | Suggested progression |
| --- | --- | --- |
| Plan | Ideas, including those from customers and the field, lose context or stall before product owners can decide on them. | Crawl : A product owner works with Claude to draft a PRD. Walk : A person asks Claude to draft intent.md using a governed skill. Accepted or closed by the product owner. Run : Your product organization defines what an intent looks like, and distributes the definition as a plugin. The intent.md is automatically drafted by Claude as the product owner brings in business context and requirements, and is merged into the feature branch of the git repository for Claude Code to reference as a source of truth. |
| Design | Time and detail is lost between the plan and design stages. Security, compliance, brand or UX assessments are lengthy and issues still arise later in the process. Teams spend too long debating how something should work before they have anything to try. | Crawl : An engineer works with Claude to produce a design doc. Security, compliance, and privacy impact assessments are separate. Walk : Claude uses the accepted intent.md as a trigger to write one spec.md covering requirements and design. Claude applies policies maintained by security, compliance and privacy teams as it writes the spec. Run : For Claude Code, we now plan more in PRs and prototypes and less in design docs. Many internal users try the prototypes, and we act on their feedback. If Claude rates a launch low risk, the team can approve its own project security review. |
| Build | Engineers have to guide and approve each step, so they can only manage a few tasks at once. Code quality and consistency vary. | Crawl: An engineer agrees the approach with Claude before any code is written, including which files will change and which tests to run. They review each edit and command as Claude works. Walk: Claude builds from spec.md in auto mode using shared skills, hooks, and a well-maintained CLAUDE.md Run: Engineers run several sessions at once , each in its own environment within the limits you set , with a clear definition of done. |
| Test | Defects are found late so people have to check Claude's work multiple times. | Crawl : Engineers run some checks before opening a PR but it's not consistent or systemic. Walk : CLAUDE.md tells Claude to run the build, tests and lint before saying the work is done. Claude fixes any problems and shows the results. Engineers step in if Claude gets stuck or needs a decision. Run : Before a PR opens, Claude also uses verification loops with skills like /code-review to find bugs and /verify to check that the change works in the app. Evals use real tasks to show whether changes to Claude's setup make its work better or worse. |
| Deploy | CI takes long because it runs more tests than necessary or jobs wait for available machines. There are more PRs than people can review. | Crawl: CI runs the same tests on every PR. An engineer reviews their peer's PR manually and with Claude. Authors revise, then ask for another review. Walk: Claude helps diagnose CI failures and reviews every PR using the team's REVIEW.md . Engineers run a slash command like /ship to open a PR and have Claude work on review comments and failed checks. A code owner approves every PR. A hook blocks Claude’s Bash deploy commands until a release manager approves. Run: Teams use test impact analysis to choose which tests to run on each PR. PR Steward (beta) works on review feedback and failed CI checks. Claude Approvals (beta) uses rules and risk levels set by the team to decide who needs to approve each change and when Claude can approve it. |
| Maintain | Urgent incidents wait for someone to respond. New vulnerabilities are found between scans. | Crawl: People respond to alerts and incidents as they come in. Security scans run before releases or audits. Walk: When a metric goes outside its normal range, a script starts Claude with read-only access. Claude investigates and writes an intent.md , then the service owner or on-call engineer decides whether to fix the problem now, schedule it or dismiss it. Claude Security (beta) scans code regularly, checks its findings and suggests patches for people to review. Run: For serious problems, Claude can open a PR for review or start a pre-approved runbook. Claude Tag is the first to respond to incidents in Slack. People guide it and authorize its actions. Teams add an eval for each incident they fix and each type of vulnerability they find. |

#### 第 3 步：解决你选定的瓶颈

> Step 3: Fix the bottleneck you picked

使用你自己的代码和控制措施，将所选方案应用于一项真实的变更。完成这一步后，该变更已上线到生产环境，你可以将结果与基线进行比较。

> Apply the solution you chose to one real change using your own code and controls. At the end of this step, the change is in production and you can compare results to your baseline.

##### 为新流程做好准备

> Prepare for the new process

一种做法是举办一场工作坊，让团队一起构建一个功能。以下事项请尽早着手，因为其中一些所需的时间比工作坊本身还长：

> One option is a workshop where your team builds a feature together. Start these items early, because some take longer than the workshop:

请在研讨会前两天一起核对这份清单。如果缺少文档或测试用例，就更换用例。研讨会期间你将没有时间去创建它们。

> Check this list together two days before the workshop. If documents or test cases are missing, change the use case. You won't have time to create them during the workshop.

##### 执行变更

> Run the change

按照第 2 步中针对你所选阶段的推进路线执行。先手动提示每个步骤，再将运行可靠的步骤自动化。在强制执行某项策略之前，先把它写成一个 skill。对于每条没有例外的规则，都使用一个 hook。

> Follow the progression in Step 2 for the stage you picked. Prompt each step by hand, then automate the steps that work reliably. Write a policy as a skill before you enforce it. Use a hook for each rule that has no exceptions.

![Diagram of three ways to test an agent before you automate. By hand: you prompt each step, until it catches your past bugs. In shadow: Claude reviews without acting, until it misses nothing serious your reviewers catch. Automated: Claude reviews before you approve, and you pause if reverts rise.](https://assets.claude.com/5203a5b59b0831064286980f2756027c94051433.png)

**先以影子模式运行新的智能体：**

> **Run a new agent in shadow mode first:**

1. 在你的评测集上对它进行评分。
2. 让它评估实时变更，但不采取任何行动。
3. 将它的输出与你的团队所做的决策进行对比。

> 1\. Grade it on your eval set.
> 2\. Let it assess live changes without taking action.
> 3\. Compare its output with your team's decisions.

在 Anthropic，新的 AI 审查器会[先以影子模式启动](https://claude.com/resources/articles/how-anthropic-secures-its-ai-native-software-development-lifecycle)，由人工批准其评论，直到大家信任该审查器为止。[Claude Approvals](https://code.claude.com/docs/en/claude-ship)（beta）提供了一种仅观察模式，用途与此相同。在你的第一项变更上线后，影子模式仍可继续运行。每当你更改规则、技能或模型时，都应重新运行评估集。

> At Anthropic, new AI reviewers [start in shadow mode](https://claude.com/resources/articles/how-anthropic-secures-its-ai-native-software-development-lifecycle), and people approve their comments until they trust the reviewer. [Claude Approvals](https://code.claude.com/docs/en/claude-ship) (beta) has an observe-only mode for the same purpose. Shadow mode can continue after your first change ships. Run the eval set again when you change a rule, a skill or the model.

##### 比较与扩展

> Compare and expand

将你的结果与基线进行对比，并记录差距。然后，如果在保持回滚数量平稳的同时达到了速度目标，再增加更多团队。

> Compare your results to the baseline and record the gaps. Then add more teams if you hit your speed target while keeping reverts flat.

![Two-by-two grid for checking whether the pilot worked after 30 days live. Ships in 15 days with revert rate not up: roll out to more teams. Ships in 15 days with revert rate up: add tests for missed bugs. Takes longer with revert rate not up: recheck the bottleneck. Takes longer with revert rate up: back to shadow mode.](https://assets.claude.com/0cfe6b77599c42167eff7cd77a8772832b014395.png)

**推广首批团队的标准。**当首批团队就某个框架达成一致后，领导者应予以支持，并帮助新团队采用它。如果没有统一的标准，各团队就会采用不同的方法。

> **Share the standard from your first teams.** When they agree on a framework, leaders should support it and help new teams adopt it. Without one standard, teams use different methods.

所有团队统一采用相同的意图格式、评审策略和审批关卡。在这些限制范围内，各团队自行决定工作方式，并可对标准提出修改建议。

> Use the same intent format, review policy and approval gates for all teams. Inside those limits, teams choose how they work and propose changes to the standard.

把你学到的东西记录在全公司都能使用的地方。为此，要把私人笔记本电脑上的配置迁移到共享的技能、插件和托管设置中。

> Record what you learned where the whole company can use it. To do this, move private laptop setups into shared skills, plugins and managed settings.

为共享插件指定明确的负责人。我们建议由来自不同团队的两到三名工程师负责审批内容并保持其及时更新。至少要[指定一人负责管理设置和插件](https://claude.com/resources/articles/how-claude-code-works-in-large-codebases-best-practices-and-where-to-start)。[托管设置](https://code.claude.com/docs/en/plugins/org)可以为所有人安装这些插件。

> Give shared plugins clear owners. We suggest two or three engineers from different teams, who approve the content and keep it current. At minimum, [give one person authority over settings and plugins](https://claude.com/resources/articles/how-claude-code-works-in-large-codebases-best-practices-and-where-to-start). [Managed settings](https://code.claude.com/docs/en/plugins/org) can install the plugins for everyone.

#### 这一切辛苦换来的回报是什么？一个新的瓶颈。

> Your reward for all this hard work? A new bottleneck.

解决了一个瓶颈之后，往往又会出现新的瓶颈。我们的副首席信息安全官（Deputy CISO）[写道](https://claude.com/resources/articles/how-anthropic-secures-its-ai-native-software-development-lifecycle)，根据他的经验，对于进行这一转变的工程团队来说，测试和 CI 是最令人头疼的瓶颈。

> After you fix one bottleneck, a new one often appears. Our Deputy CISO [writes](https://claude.com/resources/articles/how-anthropic-secures-its-ai-native-software-development-lifecycle) that, in his experience, test and CI is the most painful bottleneck for engineering teams that make this change.

但这并不意味着你的努力白费了。每解决一个瓶颈，你就离完成向 AI 原生 SDLC 的演进更近一步。

> That doesn't mean your work was for naught. Each bottleneck is one step closer to completing your evolution to an AI-native SDLC.

#### 致谢

> Acknowledgements

*感谢 Andrei Korchagin、Bernard Park、Morgan Westlee Lunt、Tom Deaney 和 Akshay Surve 对本指南的审阅与贡献。*

> *Thanks to Andrei Korchagin, Bernard Park, Morgan Westlee Lunt, Tom Deaney and Akshay Surve for reviewing and contributing to this guide.*

---

#### 附录：常见问题

> Addendum: frequent questions

##### 我们已经在其他工具中跟踪工作了。必须把所有内容都迁移到 git 里的 markdown 吗？

> We already track work in other tools. Do we have to move everything to markdown in git?

不需要。你可以将现有工具与 Markdown 结合使用。对于每一项产物（例如规格说明或工单），选定一个唯一的事实来源，并将两份副本相互链接。先从每条记录链接到其对应的提交开始。

> No. You can use your current tools and markdown together. For each artifact, such as a spec or a ticket, choose one source of truth and link the two copies. Start with a link from each record to its commit.

##### 我们终有一天会不再阅读代码吗？

> Will we ever stop reading code?

对某些代码来说，大概是的。如今很少有工程师阅读汇编，有些源代码也可能走上同样的道路。没有放之四海而皆准的做法——每个组织和团队都应根据自身需求来决定。

> For some code, probably. Few engineers read assembly today, and some source code can go the same way. There is no one size fits all—each organization and team should decide based on its needs.

##### 我们如何让代码库便于智能体阅读和检查？

> How do we make our codebase easy for agents to read and check?

智能体需要两样东西：一是关于你代码的上下文，二是确定性的检查（例如测试和 lint 规则），用来判断它们的工作是否正确。请根据你的代码库类型选择合适的方法。

> Agents need two things. They need context about your code, and they need deterministic checks, such as tests and lint rules, that show if their work is correct. Pick the approach for your type of codebase.

对于团队经常修改的现代应用，可以让 Claude 阅读代码仓库并起草这份地图。仓库负责人对其进行修正并合并，以供后续步骤使用。这份地图应包括：

> For modern apps that your team changes often, ask Claude to read the repo and draft the map. The repo owner corrects and merges it for use in later steps. The map should include:

- 代码的主要部分
- 如何构建和测试各个部分
- 团队的约定
- 新工程师的常见问题

> • The main areas of the code
> • How to build and test each area
> • The team's conventions
> • Common problems for new engineers

对于遗留应用和单体仓库（monorepo）来说，仅有一张地图可能还不够。请将最新的技术与非技术文档保存在 Claude 能够访问的地方，例如 wiki。这些文档可以包括：

> A map may not be enough for legacy apps and monorepos. Keep current technical and non-technical documentation where Claude can access it, such as a wiki. This can include:

- API 文档
- 业务规则与逻辑
- 关键工作流如何运行

> • API documentation
> • Business rules and logic
> • How key workflows run

还要测一下你的测试命令需要运行多长时间。如果超过大约两分钟，就为你打算修改的部分找出一个运行更快的测试子集。

> Also measure how long your test command takes. If yours takes more than about two minutes, find a faster subset for the area you plan to change.

##### 我们的代码库已有几十年历史，该从哪里着手？

> Our codebase is decades old. Where do we start?

这是我们遇到的最棘手的情况。不要从你最脆弱的系统入手。先从一项小任务开始，比如测试覆盖、值班问题分诊或一次迁移。我们的[AI 驱动代码现代化准备指南](https://claude.com/resources/articles/how-to-prepare-for-ai-driven-code-modernization-projects)介绍了更大规模的工作。

> This is the hardest case we see. Don't start on your most fragile system. Start with a small task, such as test coverage, on-call triage or one migration. Our guide to [preparing for AI-driven code modernization](https://claude.com/resources/articles/how-to-prepare-for-ai-driven-code-modernization-projects) covers the larger job.

##### 我们有一个非常庞大的 monorepo。Claude Code 能在上面正常工作吗？

> We have one very large monorepo. Will Claude Code work on it?

可以，但较大的仓库需要更仔细的配置：

> Yes, but a larger repo needs more careful setup:

- 先从一个包或子系统入手。从该目录启动 Claude，这样它会加载本地的 `CLAUDE.md` 以及共享的根文件。
- 为每个区域分别配置测试和 lint 命令。
- 禁止读取生成的代码和第三方引入（vendored）的代码。
- 添加一个代码智能插件，让 Claude 无需扫描文件即可查找符号。
- 如果某项改动跨越多个包，应先做规划，并在同一个会话中完成。
- 为共享的初始化设置指定唯一的归属方。

> • Start with one package or subsystem. Launch Claude from that directory, so it loads the local `CLAUDE.md` and the shared root file.
> • Give each area its own test and lint commands.
> • Prevent reads of generated and vendored code.
> • Add a code intelligence plugin, so Claude can find symbols without a file scan.
> • If a change crosses packages, plan it first and keep it in one session.
> • Give the shared setup one owner.

[大型代码库指南](https://code.claude.com/docs/en/large-codebases)中列出了相关设置。[我们关于大型代码库的文章](https://claude.com/resources/articles/how-claude-code-works-in-large-codebases-best-practices-and-where-to-start)介绍了推广部署和归属管理。

> The [large codebase guide](https://code.claude.com/docs/en/large-codebases) has the settings. [Our post on large codebases](https://claude.com/resources/articles/how-claude-code-works-in-large-codebases-best-practices-and-where-to-start) covers rollout and ownership.

##### 我们的工作分散在许多代码仓库和工具中。Claude 如何找到它所需要的内容？

> Our work is in many repos and tools. How does Claude find what it needs?

在调整审查流程之前，先将 Claude 连接到变更所涉及的系统：

> Before you adjust review, connect Claude to the systems that a change uses:

1. 拿一个真实的变更为例，列出所有包含该变更相关信息的地方，例如代码仓库、问题跟踪系统和设计文档。
2. 让 Claude 按照你当前的访问权限规则查询每个位置。
3. 用你的资深工程师能够回答的问题来测试 Claude。如果答案有误，就修复工具或删除旧文档。

> 1\. Take one real change. List each place that has information about it, such as repos, the tracker and design documents.
> 2\. Let Claude query each place under your current access rules.
> 3\. Test Claude with questions your senior engineers can answer. If an answer is wrong, fix the tool or remove the old document.

##### 如果一次变更横跨多个服务和团队，该怎么办？

> What if one change spans several services and teams?

为规格说明指定唯一的负责人。每个团队编写一份子规格说明，链接到该规格说明，并写明本团队的职责。在开始构建之前，对比各子规格说明，找出遗漏和重叠之处。[实践手册](https://claude.com/resources/articles/the-ai-native-sdlc-playbook)建议，只有当意图横跨多个代码仓库时，才设立专门的意图仓库。

> Give the spec one owner. Each team writes a sub-spec that links to the spec and states the team's responsibility. Compare the sub-specs for gaps and overlaps before the build starts. The [playbook](https://claude.com/resources/articles/the-ai-native-sdlc-playbook) suggests a dedicated intent repo only when intent spans many repos.

## 术语对照

| 英文 | 中文 | 说明 |
|---|---|---|
| SDLC (Software Development Lifecycle) | 软件开发生命周期 | 软件从规划、设计、构建、测试、部署到维护的完整过程。 |
| Bottleneck | 瓶颈 | 工作流程中等待时间最长、限制整体吞吐量的环节。 |
| Eval | 评估（评测集） | 为团队定义正确结果的一组测试用例，用于检验智能体输出质量。 |
| Telemetry | 遥测数据 | 自动采集的使用量、成本和故障等运行数据，用于监控与分析。 |
| Sandbox | 沙箱 | 限制命令可写入位置和可访问网络目标的隔离执行环境。 |
| DRI (Directly Responsible Individual) | 直接责任人 | 对某项事务结果负最终责任的唯一指定人员。 |
| Rollback | 回滚 | 将已发布的变更撤回到先前稳定版本的操作。 |
| Forward fix | 前向修复 | 不撤回变更、而是通过发布新修复来解决生产问题的做法。 |
| Shadow mode | 影子模式 | 让新系统观察并评估真实变更但不实际执行操作，以便与人工决策对比。 |
| Approval gate | 审批关卡 | 变更进入下一阶段或生产环境前必须通过的审批检查点。 |
| MCP (Model Context Protocol) server | MCP 服务器 | 按模型上下文协议向模型暴露内部工具和数据的服务。 |
| Hook | 钩子 | 在特定事件触发时自动执行的脚本，用于强制执行无例外的规则。 |
| Skill | 技能 | 封装可复用指令或流程的模块，可供智能体按需调用。 |
| Managed settings | 托管设置 | 由组织统一下发和管理、可为所有成员安装插件与配置的设置。 |
| Monorepo | 单体仓库 | 将多个项目或包存放在同一个版本控制仓库中的代码组织方式。 |
