# 别让基础设施拖慢你的智能体构建

> Don't let infrastructure slow down your agent build

> 来源：Claude Blog / Anthropic，2026-12-14
> 原文链接：https://claude.com/resources/articles/dont-let-infrastructure-slow-down-your-agent-build
> 分类：AI 工程 / 智能体生产部署

## 核心要点

- 在 15 位前沿部署工程师中，有 14 位表示项目开始时智能体所需的基础设施尚未就绪，打通数据访问或搭建生产 MCP 服务器可能耗时数月。
- 软件工程类智能体占比较高，部分原因是软件团队天然具备可读取的代码、可运行的环境和可检验结果的测试，而多数企业团队起初并不具备这些条件。
- 后端系统需通过 API 开放给智能体，且其速率限制往往按人工使用设计，难以承载多个并发的智能体工具调用，容量问题常被忽视。
- 专家难以凭空写下多年积累的判断，但能针对具体案例纠正智能体结论，因此应尽早与专家商定测试用例模式，并利用已结案的历史记录构建冻结副本作为基准真值。
- MCP 网关为智能体提供统一的受认证端点，负责身份核验、工具授权、调用日志和按凭证路由，使智能体无需逐一重配连接即可在评估数据与生产数据之间切换。
- 共享的智能体运行时能以容器化、固定版本和受控网络策略的方式规模化执行运行，确保评估环境与生产环境一致且结果可复现。
- 可观测性平台保存每次运行的执行记录及相关版本信息，既帮助工程师定位故障，也让专家审阅智能体的工作，并支撑由第二个智能体驱动的自我改进循环。
- 评估框架应能一条命令完成测试用例加载、试验启动、评分和结果写入，并可复用为模型、提示词或工具变更时的回归测试和发布门禁。
- 第一周可通过一组问题判断生产就绪程度，并明确由智能体团队、系统所有者、安全与数据治理部门及业务方分别承担相应成果。
- 在验证用例价值、单次无工具调用、仅处理静态文档或追求快速见效等情形下，并不需要一开始就搭建整套基础设施，应以真实用例驱动平台建设。

## 正文

*在我们的[“一线实践笔记”系列](https://claude.com/resources/collections/notes-from-the-field)中，Anthropic 的前线部署工程师和技术部署负责人将分享来自真实客户部署的最佳实践。*

> *In our [Notes from the Field series](https://claude.com/resources/collections/notes-from-the-field), Anthropic forward deployed engineers and technical deployment leads share best practices from real customer deployments.*

当一个智能体通过单一受治理的途径访问各系统、记录每次运行的完整记录，并在真实业务数据上取得质量评估结果时，它就具备了投入生产的条件。

> An agent is production-ready when it reaches systems through one governed route, records a transcript of every run, and has quality eval results on realistic business data.

根据我们的经验，拖慢项目进度的很少是智能体本身。延误来自其周围的基础设施，而这些基础设施通常分属多个不同的团队。我们是吃过苦头才明白这一点的：刚开始构建智能体时，我们也遇到了同样的协调问题，同样不知道该提出什么需求。这至今仍是我们最常见到的模式。

> In our experience, the agent itself is rarely what slows a project down. The delays come from the infrastructure around it, which usually belongs to several different teams. We learned this the hard way: when we started building agents, we ran into the same coordination problems and didn't know what to ask for either. It's still the pattern we see most often.

当我们向 15 位前沿部署工程师询问他们最近的部署情况时，有 14 位表示，在工作开始时，智能体所需的基础设施尚未就绪。在一个项目中，打通数据访问耗时约五个月；在另一个项目中，搭建生产环境 MCP 服务器耗时约两个月。

> When we asked 15 of our forward deployed engineers about their recent deployments, 14 said the infrastructure the agent needed wasn't in place when work began. On one project, data access took about five months; on another, production MCP servers took about two.

这个问题同样体现在人们所构建的智能体类型上。今年早些时候，我们[分析了近一百万次工具调用](https://www.anthropic.com/research/measuring-agent-autonomy)，这些调用均由智能体通过我们的公共 API 发起。其中近一半用于软件工程，而金融、销售和客户服务各自仅占百分之几。

> You can see this issue reflected in the types of agents that get built as well. Earlier this year we [analyzed nearly a million tool calls](https://www.anthropic.com/research/measuring-agent-autonomy) made by agents on our public API. Almost half were for software engineering. Finance, sales, and customer service were each only a few percent.

我们认为，部分原因在于软件团队本身就已具备智能体所需的条件：可供其读取的代码、可供其运行的环境，以及能够检验工作是否正确的测试。而在企业中，大多数团队起初并不具备这些条件。

> We think part of the reason is that software teams already have what an agent needs: code it can read, a place to run, and tests that show whether the work is right. Most teams in an enterprise don't start with these.

![Requesting dependencies early accelerates the development life cycle.](https://assets.claude.com/4656a21629720362d1cefc47ef85cabf3b28a107.png)

*图 1. 尽早请求依赖项可以加快开发生命周期。*

> *Figure 1. Requesting dependencies early accelerates the development life cycle.*

难点在于，每项需求（专家知识、生产数据、内部系统访问权限等）往往都依赖于另一个团队，这会造成组织层面的延误。这些延误不断累积，最终会让智能体投入生产的整体时间增加数月。

> The challenge is that often each requirement (expert knowledge, production data, access to internal systems, etc.) depends on another team, which creates organizational delays. This creates cumulative delays, ultimately adding months to the overall time to bring an agent to production.

在本文中，我们将介绍企业所需的主要基础设施组件，以及团队如何将它们逐一备齐，以免在第一次运行评估时才发现缺了什么。

> In this post, we describe the main pieces of infrastructure an enterprise needs and how teams can gather them so they don't discover what's missing on the first eval run.

#### 示例项目

> Sample project

在本文中，我们将以**一个协助制造商应付账款团队工作的假想智能体**为例贯穿始终。它负责调查发票异常，即与其对应的采购订单或收货记录不匹配的供应商发票。

> Throughout this post we follow **a hypothetical agent helping the accounts payable team at a manufacturer.** It investigates invoice exceptions, which are supplier invoices that don't match the purchase order or the goods receipt behind them.

对于每一个异常，它会读取全部三份单据，查阅该供应商的合同条款，判定原因（缺少收货单、运费、重复发票），并提出处理方案。

> For each exception, it reads all three documents, looks up the supplier's contract terms, decides on a cause (a missing receipt, a freight charge, a duplicate invoice), and proposes a resolution.

![The difference between a single LLM call, a workflow, and an agent.](https://assets.claude.com/08cea8a7b86ac97f75c8bb10f790209ef6c27ed4.png)

*图 2. 单次调用可以通过将其输出与预期输出进行比较来测试。工作流沿着代码中设定的路径执行，因此每一步都可以用同样的方式测试。智能体会在多个步骤中对系统执行操作，因此测试需要可供调用的工具、这些工具背后的数据，以及一种检查发生了哪些变化的方法。*

> *Figure 2. A single call can be tested by comparing its output with an expected one. A workflow follows a path set in code, so each step can be tested the same way. An agent acts on systems over many steps, so a test needs tools to call, data behind those tools, and a way to check what changed.*

#### 可用于生产环境的技术栈

> The production-ready stack

一个可用于生产环境的智能体（以及你的评估）依赖于以下几项基础设施。

> A production-ready agent (and your evals) depends on the following pieces of infrastructure.

1. **后端访问与容量**让智能体能够通过 API 调用你的系统，同时又不会使系统过载。
2. **测试用例模式与数据接入**让专家能够立即贡献首批测试用例。随后，真实数据的冻结副本会以相同的模式补充贴近实际的输入和预期输出。
3. **MCP 网关**为智能体提供了一条受治理的统一途径来访问各个系统，并决定一次调用是发往冻结副本还是生产环境。
4. **智能体运行时**以规模化方式运行你的智能体，并且在评估和生产环境中的运行方式完全一致。
5. **可观测性平台**会保存每一份对话记录，并连同生成它的各个版本一起记录下来，让专家能够阅读这些记录并指出问题所在。这既可以在评估期间使用，也可以在生产环境中使用。
6. **评估框架**会让智能体逐一执行每项任务，对结果进行评分，并报告得分。它还可以为每次发布把关，并在影子模式下为智能体评分——在该模式下，智能体与人工流程并行运行，但不做出真实决策。
7. **智能体发布 CI/CD 流水线**会在发布前针对回归评估集运行新打标签的智能体版本，只有达到你认可阈值的智能体才会被推进发布。

> 1\. **Backend access and capacity** give the agent a way to call your systems through APIs without overloading them.
> 2\. **A test case schema and data intake** let experts contribute the first test cases right away. Frozen copies of real data then add realistic inputs and expected outputs in the same schema.
> 3\. **An MCP gateway** gives the agent one governed way to reach systems, and decides whether a call goes to a frozen copy or to production.
> 4\. **An agent runtime** runs your agent at scale, the same way in evals and in production.
> 5\. **An observability platform** keeps every transcript, recorded with the versions that produced it, and lets experts read them and say what went wrong. This can be used during evaluations or in production.
> 6\. **An evaluation harness** runs every task through the agent, grades the results, and reports a score. It can also gate each release and score the agent in shadow mode, where it runs alongside the human process without making real decisions.
> 7\. **An agent release CI/CD pipeline **runs newly tagged versions of your agent against regression eval sets prior to release, only promoting agents that pass the thresholds you're comfortable with.

安全、治理和合规方面的要求同样适用。本文不会深入讨论这些内容，因为大多数企业在首次采用 Claude 时就已经解决了这些问题，而不是在构建某个特定智能体时才去处理。

> Security, governance, and compliance requirements also apply. We don't cover them in depth in this article, because most enterprises settle them when they first adopt Claude, not when they build a particular agent.

![The production-ready stack runs the agent, and expert feedback goes into the next run.](https://assets.claude.com/87bc53f46b7bfa66b735f70ec8463e203b3ae280.png)

*图 3. 生产就绪的技术栈。来自冻结副本的已结案案例被加载到测试用例模式中，与专家编写的测试用例并列（1）。评估框架接收测试用例和智能体配置（2），并在运行时中启动试验（3）。智能体的工具调用经由网关发往冻结副本（4）。对话记录存储在可观测性平台中（5），专家在该平台上对其进行审查（6），他们新增的测试用例和规则修正会进入下一轮运行（7）。后端访问权限和容量约束适用于生产路径上的线上系统。*

> *Figure 3. The production-ready stack. Closed cases from the frozen copy load into the test case schema beside the ones experts wrote (1). The evaluation harness takes the test cases and an agent config (2) and starts trials in the runtime (3). The agent's tool calls go through the gateway to the frozen copy (4). Transcripts are stored in the observability platform (5), experts review them there (6), and their new test cases and rule fixes go into the next run (7). Backend access and capacity apply to the live systems on the production route.*

#### 各组件的作用，以及缺少它们时会发生什么

> What each component does and what happens without it

##### 1. 后端访问与容量

> 1. Backend access and capacity

如果无法通过 API 访问某个系统，智能体在生产环境中就没有可调用的工具。开放这种访问权限是系统所有者的工作，视组织情况不同，可能需要数月时间。

> Without API access to a system, the agent has no tool to call in a production environment. Exposing that access is the system owner's work, and it can take months depending on the organization.

根据我们的经验，容量是一个经常被忽视的问题。这是因为大多数内部系统是为人类使用而构建的，并未通过 API 对外开放。这些服务器设有速率限制，因此人类手动点击通常没有问题，但这些限制并不足以支撑多个并发的智能体工具调用。

> In our experience, capacity is a frequently overlooked issue. This is because most internal systems are built for humans and haven't been exposed via APIs. The servers are rate limited, so a human clicking is usually fine, but the limit isn't set to support multiple concurrent agent tool calls.

##### 2. 测试用例模式与数据接入

> 2. A test case schema and data intake

在任何生产环境上线之前，你都需要对智能体进行评估。通过在真实数据上运行评测（eval），并使用它在生产环境中将采用的同一网关和运行时，你才能对它建立信心。在迭代智能体规格说明的过程中（这一过程被称为“[爬山式优化（hillclimbing）](https://claude.dev/blog/automating-eval-design-and-hillclimbing/)”），评测还为你提供了一组目标结果以及一条可据以构建的基准线。

> Before any production launch, you need to evaluate the agent. You gain confidence in it by running evals on realistic data, through the same gateway and runtime it will use in production. Evals also give you a set of target outcomes and a bar to build against as you iterate on your agent's specification in a process known as "[hillclimbing](https://claude.dev/blog/automating-eval-design-and-hillclimbing/)."

我们已在[Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)中介绍了智能体评估的许多最佳实践和运作机制，因此这里将重点关注其主要依赖项，在本例中即专家判断。

> We cover many of the best practices and mechanics of agent evals in [Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents), so here we will focus on the main dependency, which in this case is expert judgment.

这里常见的一个难点是，专家很难应要求把多年职业生涯积累的判断力用语言表达出来。以我们的例子来说，如果要求应付账款团队立即把他们所有的应付账款知识整理成文档，他们肯定会感到力不从心。不过，这样的团队能做到的是：查看某个具体的异常情况，读一读智能体得出的结论，然后说：“这不对，这家供应商的小额超支一向都是运费附加费。”

> A common challenge here is that experts can rarely put years of career judgment into words on request. In our example, if we ask the accounts payable team to immediately document all of their accounts payable knowledge, they would definitely struggle. What a team like this can do, though, is look at a specific exception, read what the agent concluded, and say "that's wrong, a small overage from this supplier is always the freight surcharge."

在 AI 应用还比较简单的时候，测试用例很容易编写。[Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents) 一文指出，从真实失败案例中提炼出 20 到 50 个简单任务，就是一个很好的起点。这一点至今依然成立。

> When AI applications were simpler, test cases were easy to write. [Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents) says that 20 to 50 simple tasks drawn from real failures is a great start. That still holds.

但随着模型能力的提升，生产环境中的智能体变得越来越复杂，其测试用例也随之变得复杂。如果没有真实的数据作为依据，专家也写不出高质量的测试用例，而这些数据往往难以获得。要汇集一份能代表业务流程的样本并不容易，你的运营团队还得手动为用例打标签。这项工作会与日常业务运营争夺时间，因此常常被推迟，而你构建好的智能体只能一直等待评估。

> But as models have improved, production agents have become more complex, and so have their test cases. An expert can't write a strong test case without realistic data to base it on, and that data is often unavailable. A representative sample of the process is hard to assemble, and your operations team has to label cases by hand. That work competes with running the business, so it gets postponed, and the agent you built waits to be evaluated.

在收集数据时，你需要与专家就数据模式（schema）达成一致。为最初五个测试用例临时拼凑的模式，往往之后还得推倒重来。接着，为团队提供一个经过认可的渠道，让他们按该格式提交测试用例。确保来自历史数据的测试与专家手写的测试用例都符合同一个连贯的测试集。

> When collecting data, you need to agree on a schema with your experts. A schema improvised for the first five test cases often has to be redone later. Then give the team an approved channel to submit test cases in that format. Make sure the tests from historical data and handwritten expert test cases conform to one coherent test set.

这通常意味着要找到企业现有的、用于记录其输入和输出的流程。例如，在应付账款业务中，一个异常出现后，由一名员工进行调查，而他们选定的处理方案会保存在同一个系统中。每一个已结案的案例都是一个现成的范例，因此测试集可以从几个手写的测试用例逐步扩展为具有代表性的样本，而无需重新设计。

> This often means discovering the process the business already uses to record its inputs and outputs. For example, in accounts payable, an exception arrives, a person investigates it, and the resolution they choose is saved in the same system. Every closed case is a worked example, so the test set grows from a few handwritten test cases to a representative sample without a redesign.

这在实践中可能很困难，尤其是在数据量庞大且涉及个人身份信息（PII）的情况下。我们建议先只处理你的流程所读写的表，并与数据所有者商定复制这些表的频率以及哪些人可以查看它们。

> This can be hard in practice, especially with large data volumes and PII. We recommend starting with only the tables your process reads and writes and agreeing with data owners on how often to copy them and who can see them.

通常，你需要与工程团队合作搭建预发布（staging）或 UAT 环境，自动创建带时间戳的后端数据副本，用于构建评测。在一次 FDE 项目中，评测数据包含客户的个人身份信息（PII），因此我们约定只在客户网络内部处理这些数据。

> Often, you must work with engineering teams to set up staging or UAT environments that automatically create time-stamped replicas of backend data needed for eval creation. On one FDE engagement, the eval data held customer PII, so we agreed to only work with it inside the customer's network.

随后，这些数据会按照预先定义的模式进行标注并转换为评估样例，这一过程通常需要领域专家提供意见和反馈。在这些样例上运行智能体时，要隐藏每个案例的处理结果以及在此之后记录的任何内容，以免智能体直接查到答案。

> The data is then labeled and transformed into eval examples according to the pre-defined schemas, often with input and feedback from subject matter experts. When you run the agent on these examples, hide each case's resolution and anything recorded after it, so the agent can't look up the answer.

![A snapshot turns past decisions into ground truth.](https://assets.claude.com/c59823b698389a4aec99004234b8c6db0b97f758.png)

*图 4. 每个已结案的案例都已包含一条输入和一项人工决策。一份冻结副本会同时保存这两者，因此在智能体出现之前，基准真值就已存在。没有这样的副本，运营团队就不得不手动重建它。*

> *Figure 4. Every closed case already holds an input and a human decision. A frozen copy captures both, so ground truth exists before the agent does. Without one, the operations team has to recreate it by hand.*

##### 3. MCP 网关

> 3. An MCP gateway

智能体通过 MCP 服务器访问你的系统。如果没有 MCP 网关，每个系统都是一项单独的集成，需要单独审批。随着智能体规模扩大，这可能会拖慢流程。你也没有一个统一的位置来控制智能体可以访问哪些数据，因此，要让它从评估阶段使用的历史数据切换到生产环境中的实时数据，就意味着必须逐一重新配置每个连接。

> An agent reaches your systems through MCP servers. Without an MCP gateway, every system is a separate integration with a separate approval. This can slow processes down as agents scale. You also have no single place to control which data the agent can reach, so moving it from historical data in evals to live data in production means reconfiguring each connection separately.

在这个完整示例中，我们的发票智能体需要调用三个 MCP 服务器：

> In the worked example, our invoice agent needs to call three MCP servers:

- **采购：**采购订单和收货单
- **发票：**发票明细行和付款状态
- **供应商主数据：**供应商详情和合同条款

> • **Purchasing:** purchase orders and goods receipts
> • **Invoices:** invoice lines and payment status
> • **Supplier master:** supplier details and contract terms

如果直接连接，每一个都需要各自的凭证、各自的安全审查和各自的审计日志。

> Connected directly, each one needs its own credential, its own security review, and its own audit log.

网关会在它们前面放置一个统一的、经过身份验证的端点。只需给智能体一个 URL，并为每个环境分别配置一份凭证，然后由网关负责核验身份、对每个工具进行授权、记录每一次调用，并根据该凭证选择路由。将每份凭证保存在公司的密钥保管库中，这样运行时会在启动时获取凭证，凭证永远不会被写入智能体的代码或配置中。

> A gateway puts one authenticated endpoint in front of all of them. Give the agent one URL and a separate credential for each environment, and let the gateway check identity, authorize each tool, log every call, and pick the route based on that credential. Keep each credential in your company's secrets vault, so the runtime fetches it at start and it is never written into the agent's code or config.

同一个网关可以服务公司内的所有 AI 工具（例如 Claude.ai），因此这项工作的收益远不止于这一个智能体。有了网关，每一次工具调用都会经过同一个节点，你可以在这里记录每次调用及其响应，并将其加入日志和对话记录中。

> The same gateway can serve every AI tool in the company, such as Claude.ai, so the work benefits far more than this one agent. Having a gateway also gives you a single point that every tool call passes through, so you can record each call and its response there and add them to your logs and transcripts.

![An MCP gateway controls access to the snapshot and to production systems.](https://assets.claude.com/f04f94c540b14291fce9bfaf0711d4e1d8b9dc79.png)

*图 5. 智能体在两种环境中发起相同的工具调用。网关负责路由调用，但决定智能体表现好坏的是其背后的工具。[为智能体编写高效的工具](https://www.anthropic.com/engineering/writing-tools-for-agents)一文对此有详细介绍。*

> *Figure 5. The agent makes the same tool call in both environments. The gateway routes calls, but the tools behind it decide how well the agent works. [Writing effective tools for agents](https://www.anthropic.com/engineering/writing-tools-for-agents) covers this in detail.*

##### 4. 智能体运行时

> 4. An agent runtime

智能体的第一个版本通常在工程师的笔记本电脑上运行。这对于演示来说没有问题。但对于发票智能体而言，100 个测试用例、每个运行五次，就已经是 500 次运行了。

> The first version of an agent usually runs on an engineer's laptop. That works for a demo. For the invoice agent, 100 test cases with five trials each is already 500 runs.

没有共享的运行时，按顺序执行几百次运行会太慢，出错之间的状态难以维护，其他人也无法复现结果。分数的意义也会打折扣，因为你测试的环境并不是你部署的环境。

> Without a shared runtime, a few hundred runs in sequence are too slow, state is hard to maintain between errors, and nobody else can reproduce the result. The score also means less, because the environment you tested is not the one you deploy.

运行时允许你固定 harness 版本、将其打包进容器，并设置带有资源限制的网络策略。在大多数企业中，该策略会让运行时的出站流量经过公司的出口代理，而该代理必须放行智能体调用的每一个主机。你的评估智能体和生产智能体都应该在这里运行。如果你不想自己构建，[Claude Managed Agents](https://platform.claude.com/docs/en/managed-agents/overview) 是一个可选方案。

> A runtime allows you to pin the harness, package it in a container, and set a network policy with resource limits. In most enterprises, that policy sends the runtime's outbound traffic through the company's egress proxy, which has to allow each host the agent calls. This is where your evaluation and production agent should run. [Claude Managed Agents](https://platform.claude.com/docs/en/managed-agents/overview) is one option if you don't want to build it yourself.

##### 5. 可观测性平台

> 5. An observability platform

没有可观测性平台，你就无法解释评估或生产环境中的失败，这也意味着你无法修复它。

> Without an observability platform, you can't explain an eval or production failure, which means you can't fix it either.

每一次智能体运行都会生成一份执行记录：其中包括智能体发起的每一次工具调用、返回的结果，以及它接下来做出的决策。可观测性平台提供了一套模式（schema），用于在整个业务范围内处理智能体执行记录。每份执行记录都可以写入持久且可检索的存储中，并附带与真实数据相关联的测试用例或 ID，以及生成该记录的所有组件的版本信息。当你发现结果存在分歧时，可以打开对应的执行记录，对其背后的智能体进行调试。

> Every agent run produces a transcript: each tool call the agent made, what came back, and what it decided next. An observability platform provides a schema for processing agent transcripts across your business. Each transcript can be written to durable and searchable storage, alongside the test case or ID associated with real data and the versions of everything that produced it. When you notice a disagreement in results, you can open the transcript and debug the agent behind it.

这里也是专家审阅智能体工作成果的地方。工程师无法判断一个异常是否得到了正确处理，而专家则不会去读原始 JSON。

> It is also where experts review the agent's work. Engineers can't judge whether an exception was resolved correctly, and experts won't read raw JSON.

在我们的许多 FDE 项目中，可观测性平台帮助我们发现了原本可能被遗漏的问题，因为它能让我们以最快的速度深入定位智能体所面临的具体问题。

> In many of our FDE engagements, an observability platform has helped us catch problems that would otherwise have been missed, because it lets us drill down into the specific problem the agent is facing as quickly as possible.

在一个项目中，智能体总是处理错案例，而它的总结里只说有些数据无法获取。追踪记录显示，负责获取这些数据的工具每次调用都会失败，原因是某个输入键需要去除首尾空白。我们只改了一行代码就修复了这个问题。

> On one engagement, the agent was getting cases wrong, and its summaries only said that some of the data wasn't available. The traces showed that the tool fetching that data was failing on every call because an input key needed to be trimmed. We fixed it with one line of code.

![A mock-up of a lightweight frontend for viewing and labeling eval runs, test cases, and transcripts.](https://assets.claude.com/057f2a666ecbe57233ed19c7d7a2828d46c67de4.png)

*图 6. 一个可观测性平台的模拟界面。每次运行都有一个分数。专家打开一次运行，选取一个失败的测试用例，阅读对话记录和智能体的推理过程，一直追溯到出错的那一步，然后给出判定并留下评论。*

> *Figure 6. A mock of an observability platform. Each run has a score. An expert opens a run, picks a failed test case, reads the transcript and the agent's reasoning down to the step that went wrong, and leaves a verdict and a comment.*

对话记录还使自我改进循环成为可能，我们部署的许多智能体都采用了这种循环。具体做法是：由第二个智能体在大量对话记录中寻找常见的失败模式，并将其中最重要的那些转化为评估。随后，它通过调整第一个智能体或其架构，在这些评估上进行爬山式优化。应将部分评估留在这个循环之外作为保留集，这样你就能判断智能体究竟是在改进还是在过拟合。[使用 Claude 自动化评估设计与爬山式优化](https://claude.dev/blog/automating-eval-design-and-hillclimbing/)介绍了如何借助 Claude Code 搭建这一流程。

> Transcripts also make self-improving loops possible, and many of the agents we deploy use one. To accomplish this, a second agent looks for common failure modes across many transcripts and turns the most important ones into evals. It then hillclimbs on those evals by adjusting the first agent or its architecture. Keep some evals out of this loop as a holdout set, so you can tell whether the agent is improving or overfitting. [Automating eval design and hillclimbing with Claude](https://claude.dev/blog/automating-eval-design-and-hillclimbing/) shows how to set this up with Claude Code.

![Stored transcripts let a second agent improve the first.](https://assets.claude.com/9e7c4f628ca6385ff68b77ec01fb26368430cf7d.png)

*图 7. 自我改进循环。第二个智能体从可观测性平台读取对话记录，将常见失败转化为评估，并利用这些评估来改进第一个智能体。*

> *Figure 7. A self-improving loop. A second agent reads transcripts from the observability platform, turns common failures into evals, and uses those evals to improve the first agent.*

可观测性平台本身也需要经过审批。会话记录包含智能体读取过的所有内容，因此合规部门会希望决定这些记录存储在哪里、谁可以查看，以及保留多长时间。审查页面展示的是同样的记录，因此必须部署在你的内部网络中，配备单点登录，并经过部署审批。

> The observability platform also needs approvals of its own. Transcripts contain whatever the agent read, so compliance will want to decide where they are stored, who can open them, and how long they are kept. The review page shows the same records, so it has to be hosted inside your network, with single sign-on and a deployment approval.

##### 6. 评估框架

> 6. An evaluation harness

评估框架（evaluation harness）会针对智能体运行你的测试用例，并以可扩展的方式对结果进行评分。

> An evaluation harness runs your test cases against the agent and scores the results in a scalable way.

没有它，评估就只能靠工程师手动逐个运行任务，再把答案粘贴到电子表格里。这种做法在规模扩大后就行不通了，而且由于每次运行的方式都略有不同，各次运行之间也不再具有可比性。

> Without it, an eval is an engineer running tasks by hand and pasting answers into a spreadsheet. That fails at scale, and runs stop being comparable because each one was done slightly differently.

评估框架会加载每个测试用例，并在智能体运行时上启动一次试验。智能体完成后，评估框架会运行评分器，并将结果写入可观测性平台。在评估期间，智能体所做的更改会被保存到日志中，而不是写入你的真实系统，评分器则检查该日志。你应该能够用一条命令完成以上所有操作。

> The evaluation harness loads each test case and starts a trial on the agent runtime. When the agent finishes, the harness runs the graders and writes the results to the observability platform. During an eval, the agent's changes are saved to a log instead of your real systems, and the graders check that log. You should be able to do all of this with one command.

我们建议在开发技术栈其余部分的同时，并行基于合成数据构建评测框架。上线之后，每当你更换模型、提示词或工具时，都可以将其复用为回归测试。

> We recommend building the harness on synthetic data in parallel with work on the rest of the stack. After launch, you can reuse it as a regression test whenever you change the model, the prompt, or a tool.

同样值得对生产环境中的运行进行抽样，并把新出现的失败案例转化为测试用例。这能为你提供新的样本，用以扩充测试集。同样，评测也需要维护，才能提供高质量的信号。当业务流程发生变化时，我们建议刷新冻结副本和测试用例。专家还应定期检查评分器是否仍以正确的方式打分。

> It's also worth sampling production runs and turning new failures into test cases. This will give you new samples to grow your test set. Equally, the evals need maintenance in order to give a high-quality signal. When the business process changes, we recommend refreshing the frozen copy and the test cases. Experts should also check regularly that the graders still score in the correct way.

#### 第一周应提出哪些需求

> What to request in week one

| 请求 | 应该提出什么要求 | 通常由谁负责 | 哪些因素会拖慢它 |
| --- | --- | --- | --- |
| 生产数据访问 | 对工作流输入和输出数据源的只读访问权限 | 业务部门 IT 团队或中央平台基础设施团队 | 获得相关团队的审批与签核 |
| 后端访问与容量 | 对智能体将调用的每个线上系统的 API 访问权限、其连接数与速率限制，以及一个副本环境，用于在首次生产运行前以突发流量和重试进行负载测试 | 系统负责人 | 暴露 API，配置副本 |
| 测试用例模式与数据接入 | 一套经各方商定的测试输入与预期答案的 schema，以及由专家编写的 5 个测试用例 | 业务发起人、专家、数据治理团队、系统负责人 | 专家可用性、数据访问审批 |
| MCP 网关 | 所有系统共用一个端点，评测和生产环境分别使用独立的服务身份和路由 | 平台、安全 | 设计身份认证，打通通往私有系统的网络路径 |
| Agent 运行时 | 运行智能体的场所（通常是沙箱化容器），以及智能体运行框架（harness）和负责启动与管理运行的基础设施 | 平台、安全 | 沙箱及其出站网络访问的安全审查 |
| 可观测性平台 | 经批准的转录文本存储方案、关于谁可以查看转录文本及其保留期限的政策，以及用于托管该平台的场所 | 合规、平台 | 判定对话记录的敏感程度，获得部署批准 |
| 评测框架 | 一名明确指定的工程师，且有时间搭建运行器和首批评分器 | 构建该智能体的团队 | 缺乏专门的工程人力 |
| 安全与合规要求 | 在设计开始之前，为智能体及其每个组件编写一份书面清单，列明信息安全、隐私和审计要求 | 安全、合规、审计 | 需求分散在多个团队之间 |

> 英文原表 / English original

| Request | What to ask for | Who usually owns it | What can slow it down |
| --- | --- | --- | --- |
| Production data access | Read-only access to workstream input and output data sources | Business unit IT or central platform infrastructure teams | Approvals and sign-offs from requisite teams |
| Backend access and capacity | API access to each live system the agent will call, its connection and rate limits, and a replica to load test with bursts and retries before the first production run | System owners | Exposing an API, provisioning the replica |
| Test case schema and data intake | An agreed schema for test inputs and expected answers, and 5 test cases written by experts | Business sponsor, experts, data governance, system owners | Expert availability, data access sign-off |
| MCP gateway | One endpoint for all systems, with a separate service identity and route for evals and for production | Platform, security | Designing authentication, opening a network path to private systems |
| Agent runtime | A place to run the agent (usually a sandboxed container), plus the agent harness and the infrastructure that starts and manages runs | Platform, security | Security review of the sandbox and its outbound network access |
| Observability platform | Approved storage for transcripts, a policy on who can see them and how long they're kept, and a place to host the platform | Compliance, platform | Deciding how sensitive the transcripts are, getting approval to deploy |
| Evaluation harness | A named engineer with time to build the runner and the first graders | The team building the agent | Lack of dedicated engineering bandwidth |
| Security and compliance requirements | A written list of the information security, privacy, and audit requirements for the agent and each component, before design starts | Security, compliance, audit | Requirements spread across several teams |

只需几个问题，就能很快看出你离生产就绪还有多远：

> A few questions tell you quickly how far from production-ready you are:

- 智能体目前能否在不触及生产环境的情况下（在评估环境中）读取真实数据？它能否获取生产数据？
- 如果你把同一个测试用例运行两次，中间相隔一周，输入会完全相同吗？
- 从评估切换到生产环境，是否需要对智能体本身做任何改动？
- 除了智能体的作者之外，其他人能否启动一次完整的评估运行？
- 是否有经批准的地点可用于部署该智能体，且其网络策略已经过审查？
- 对于上周的某个失败测试用例，你能否打开其对话记录，并指出是哪个版本的智能体产生了它？
- 你的专家是否清楚要编写多少个测试用例、采用什么格式、在什么时间之前完成？
- 你们是否有书面形式的安全与合规要求？
- 你知道每个线上系统能承载多少智能体流量吗？

> • Can the agent read realistic data today without touching prod (in an eval environment)? Can it retrieve production data?
> • If you run the same test case twice, a week apart, will the inputs be identical?
> • Does switching from eval to production require any change to the agent itself?
> • Can someone other than the agent's author start a full run of an evaluation?
> • Is there an approved place to deploy the agent, with its network policy reviewed?
> • For a failed test case from last week, can you open the transcript and name the agent version that produced it?
> • Do your experts know how many test cases to write, in what format, and by when?
> • Do you have the security and compliance requirements in writing?
> • Do you know how much agent traffic each live system can handle?

就这些成果的归属达成一致会很有帮助。我们建议一种简单的分工：构建智能体的团队负责评估框架和可观测性平台；系统所有者负责其系统前端的 MCP 服务器以及背后的容量；安全与数据治理部门负责访问控制和数据保留；业务方负责测试集，以及投入专家时间来评审结果。

> It helps to agree on the ownership of these outcomes. We suggest a simple split: the team building the agent owns the evaluation harness and the observability platform. System owners own the MCP servers in front of their systems and the capacity behind them. Security and data governance own access and retention. The business owns the test set and the expert time to review results.

我们还建议，在开始生产级构建之前，先向信息安全、隐私和审计团队了解他们的要求。

> We also recommend asking information security, privacy, and auditing teams for their requirements before you start production-grade building.

#### 当你并不需要所有这些时

> When you don't need all of this

上文所述的基础设施并非总是必须搭建。下面举几个例子，说明在哪些情况下你可能不需要一开始就把所有东西都要求到位。

> It won't always be critical to set up the infrastructure described above. Here are some examples of where you might not ask for everything up front.

- **你仍在判断这个用例是否值得投入。**先基于模拟数据构建原型，并尽快展示出来。Claude 非常擅长从原型出发逆向推导，因此我们通常建议在所有情况下都这样做。此外，一个看起来真实可信的现场演示，比任何架构图都更能说服你的团队。
- **任务只是一次不带工具的单次模型调用。**一张列出输入和预期输出的电子表格，再加一个简短的脚本就足够了。没有需要隔离的环境。
- **智能体只读取静态文档。**如果智能体处理的是静态数据，我们建议使用我们的智能体产品之一，例如 Claude Code。
- **你希望尽早取得成效。**借助[Claude.ai 中的定时任务](https://code.claude.com/docs/en/routines)或其他简单的工作流/智能体，你就能完成很多事情。如果你追求快速见效，且安全与合规风险较低，那么并不需要搭建这一整套基础设施。

> • **You're still deciding whether the use case is worth it.** Build the prototype on mock data and show it as quickly as possible. Claude is very good at working backwards from prototypes, so we generally recommend doing this in all instances. Additionally, a live demo that looks real will persuade your teams more than any architecture diagram.
> • **The task is a single model call with no tools.** A spreadsheet of inputs and expected outputs and a short script are enough. There is no environment to isolate.
> • **The agent only reads static documents.** If the agent is doing something over static data, we recommend using one of our agentic products, like Claude Code.
> • **You're looking for an early win. **You can achieve a lot with [scheduled tasks in Claude.ai](https://code.claude.com/docs/en/routines) or other simple workflows/agents. You don't need all of this infrastructure if you're looking for quick results and the security and compliance risks are low.

我们建议优先追求价值，而不是构建一个覆盖所有用例的大而全的系统。在最近的一次合作中，一位客户请我们协助搭建智能体平台基础设施。我们与对方商定，先挑选几个真实的智能体用例，再以这些用例来决定和验证平台层面的工作。

> We recommend prioritizing value over building a holistic system that covers all use cases. On one recent engagement, a customer asked us for help with agent platform infrastructure. We agreed with them to pick a few real agent use cases first, and to use those to decide and validate the platform work.

如需进一步了解，我们建议你：

> To learn more, we recommend you:

- 请阅读[《揭秘 AI 智能体评估》](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)，了解如何设计任务和评分器。
- 阅读[使用 Claude 自动化评估设计与爬山式优化](https://claude.dev/blog/automating-eval-design-and-hillclimbing/)，了解如何构建评估，并以此为基准改进你的智能体。
- 阅读[使用 MCP 构建可接入生产系统的智能体](https://claude.com/resources/articles/building-agents-that-reach-production-systems-with-mcp)，了解如何将智能体连接到内部系统。
- 如果你不想自己运维运行时，请阅读[Scaling Managed Agents](https://www.anthropic.com/engineering/managed-agents)。
- 阅读[《Anthropic 的工程师如何将想法转化为 AI 智能体》](https://claude.com/resources/articles/how-anthropics-engineers-turn-ideas-into-ai-agents)，了解我们的前沿部署工程师如何将一个智能体从构想推进到生产环境。

> • Read [Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents) for how to design tasks and graders.
> • Read [Automating eval design and hillclimbing with Claude](https://claude.dev/blog/automating-eval-design-and-hillclimbing/) for how to build evals and improve your agent against them.
> • Read [Building agents that reach production systems with MCP](https://claude.com/resources/articles/building-agents-that-reach-production-systems-with-mcp) for how to connect agents to internal systems.
> • Read [Scaling Managed Agents](https://www.anthropic.com/engineering/managed-agents) if you would rather not operate the runtime yourself.
> • Read [How Anthropic's engineers turn ideas into AI agents](https://claude.com/resources/articles/how-anthropics-engineers-turn-ideas-into-ai-agents) for how our forward deployed engineers take an agent from idea to production.

#### 致谢

> Acknowledgements

*作者：Alexander Bricken。感谢 Alex Paris、Mikaela Grace、Tobias Harrison-Noonan、Michael Segner 和 Willem Pienaar 的贡献。这项工作凝聚了 Anthropic 应用 AI 团队和前沿部署工程团队的集体努力。*

> *Written by Alexander Bricken. I'm grateful for contributions from Alex Paris, Mikaela Grace, Tobias Harrison-Noonan, Michael Segner, and Willem Pienaar. This work reflects the collective efforts of our Applied AI and Forward Deployed Engineering teams at Anthropic.*

## 术语对照

| 英文 | 中文 | 说明 |
|---|---|---|
| Forward Deployed Engineer (FDE) | 前沿部署工程师 | 驻扎在客户现场、协助其将 AI 方案落地到生产环境的工程师。 |
| MCP (Model Context Protocol) | 模型上下文协议 | 让智能体以标准化方式访问外部工具和数据源的协议。 |
| MCP Gateway | MCP 网关 | 位于多个 MCP 服务器之前的统一认证端点，负责授权、日志记录与路由。 |
| Agent Runtime | 智能体运行时 | 以规模化、可复现方式执行智能体运行的托管环境。 |
| Observability Platform | 可观测性平台 | 存储并检索智能体执行记录及版本信息、供调试与专家审阅的系统。 |
| Evaluation Harness | 评估框架 | 批量运行测试用例、对智能体结果评分并报告得分的工具。 |
| Hillclimbing | 爬山式优化 | 以评估分数为目标逐步迭代改进智能体规格的方法。 |
| Frozen Replica | 冻结副本 | 带时间戳的生产数据静态副本，用于构建可复现的评估。 |
| Ground Truth | 基准真值 | 作为评分依据的正确结果，此处来自已结案的人工决策。 |
| Shadow Mode | 影子模式 | 智能体与人工流程并行运行但不做出真实决策的评估方式。 |
| Holdout Set | 保留集 | 不参与优化循环的评估子集，用于检测过拟合。 |
| Regression Eval | 回归评估 | 在变更后重新运行以确认既有能力未退化的评估集。 |
| Transcript | 对话记录 | 记录智能体每次工具调用、返回结果及后续决策的完整运行轨迹。 |
| PII (Personally Identifiable Information) | 个人身份信息 | 可用于识别特定个人的数据，需受访问和保留限制。 |
| Egress Proxy | 出口代理 | 管控内部系统出站网络流量、仅放行许可主机的代理服务。 |
