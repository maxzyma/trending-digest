# Anthropic 的工程师如何将想法转化为 AI 智能体

> How Anthropic's engineers turn ideas into AI agents

> 来源：Claude Blog / Anthropic，2026-12-07
> 原文链接：https://claude.com/resources/articles/how-anthropics-engineers-turn-ideas-into-ai-agents
> 分类：AI 工程 / 智能体部署

## 核心要点

- 智能体原型可在几天内建成，但投入生产往往耗时更长，主要时间花在系统访问、专家审核和合规签字等周边工作上。
- 用例优先级评估设置两道检查关卡：先判断工作是否适合以智能体形态实现且具备商业价值，再确认系统、数据、人员和安全合规等构建条件是否就绪。
- 在确定智能体范围前应先排除其他方案，确定性规则、预测、优化或一次性分类任务分别更适合普通代码、ML 模型、OR 求解器或单次 API 调用。
- 探索阶段通过有领域专家和工程师参与的深度研讨会梳理现状流程和基线指标，并产出涵盖范围、护栏、评估与治理的智能体需求文档（ARD）。
- 设计阶段先重新构想引入智能体后的端到端流程，再设计智能体架构，以及由 MCP 服务器、运行时和配套基础设施组成、可供后续智能体复用的平台。
- 验收标准包括准确率目标、关键错误、人在回路检查点、权限范围、交互方式和业务指标，应在构建前与签核方书面达成一致，并在生产测试前锁定。
- 评估应尽量基于生产系统快照构建黄金数据集，保留杂乱输入、真实比例和判断依据，对评测集做版本管理并保留留出集，同时按错误代价为评分器分配权重。
- 爬坡式优化通过运行完整测试集、阅读执行轨迹、对失败聚类并修补提示词、工具或技能来迭代，必要时也修正标准答案，并应预先设定预算和停止规则。
- 智能体达标后部署到生产环境并以影子模式与现有流程并行运行，由领域专家用同一套标准评分，以积累上线证据并暴露集成问题。
- 上线后需分阶段推广并逐步减少人工审核，规划回滚触发条件、培训与变革管理，并由指定负责人持续衡量智能体、保持其与 SOP 同步。

## 正文

*在我们的“一线笔记”系列中，Anthropic 的前线部署工程师和技术部署负责人分享来自真实客户部署的最佳实践。在本文中，我们将分享* *我们与客户一起将单个智能体从构想推进到生产环境的流程。我们的目标是让* *企业能够依靠* *自己的技术和业务团队来运行这一流程。*

> *In our Notes from the Field series, Anthropic forward deployed engineers and technical deployment leads share best practices from real customer deployments. In this article, we share the process* *we run with customers to take a single agent from an idea to production. Our goal is to enable* *enterprises to run this process* *with their own technical and business teams.*

如今，企业团队只需几天就能构建出一个可运行的智能体原型。但根据我们的经验，将原型投入生产所需的时间要长得多，在受监管行业中尤其如此，而且大部分时间都花在了智能体周边的工作上，而非智能体本身。例如，工作团队需要：

> Today, an enterprise team can build a working agent prototype in days. In our experience, getting that prototype into production takes much longer, especially in regulated industries, and most of that time goes to the work around the agent rather than the agent itself. For example, the working team needs:

- 访问智能体读取和写入的系统；
- 需要领域专家投入时间来审核其输出是否正确；以及
- 获得风险与合规相关方的签字确认——一旦出现问题，他们需要对结果负责。

> • Access to the systems the agent reads from and writes to;
> • Time from subject matter experts to review whether its outputs are right; and
> • Sign-off from the risk and compliance stakeholders who own the outcome if something goes wrong.

如果没有清晰的方法论，这条路可能会让人望而生畏。

> Without a clear methodology, that path can feel daunting.

组织内各利益相关方群体往往对智能体需要做什么、上线前需要哪些证据抱有不同的预期。因此，随着问题在后期才逐渐暴露，工作团队往往会反复受挫。这些问题包括数据访问方面的缺口、不断变化的验收标准，以及直到上线前一周才进行的首次安全审查。一套可复用的行动手册能让团队预先考虑到这些环节，并保持向生产环境推进的势头。

> Stakeholder groups across the organization often have different expectations of what the agent needs to do and what evidence they need before it goes live. As a result, the working team tends to face repeated setbacks as issues surface late. These include gaps in data access, a moving acceptance bar, and a first security review the week before go-live. A repeatable playbook lets the team anticipate those steps and keep momentum toward production.

构建智能体是一门新兴学科，许多企业仍在培养这方面的运营能力。本文旨在分享我们的前沿部署工程（FDE）团队总结出的实践手册，让企业团队拥有一套从构想到投入生产的清晰步骤。

> Building agents is a new discipline, and many enterprises are still building this operational muscle. The goal of this post is to share the playbook our forward deployed engineering (FDE) team built, so that enterprise teams have a clear set of steps from idea to production.

该方法论包含五个阶段和 13 个步骤。这五个阶段是：

> The methodology has five phases and 13 steps. The phases are:

- **第 1 阶段：确定用例优先级：**判断这项工作是否适合用智能体来完成、是否值得构建，以及组织是否已做好构建它的准备。
- **第 2 阶段：探索与** **设计：**调研当前工作的实际完成方式。设计智能体架构、智能体平台以及验收标准。
- **第 3 阶段：构建、评估，并在生产环境中验证：**构建智能体原型，创建评测集，并针对这些评测不断迭代优化智能体。搭建生产环境，让智能体以生产影子模式运行，与目前负责这项工作的团队并行。
- **第 4 阶段：正式上线：**根据证据做出上线/不上线（go/no-go）决策，并完成上线签核。
- **第 5 阶段：持续运营：**全面推广该智能体，随着它逐步赢得信任而减少人工审核，并指定一名负责人持续对其进行衡量。

> • **Phase 1: Prioritize the use case:** decide whether the work is agent-shaped, whether it is worth building, and whether the organization is ready to build it.
> • **Phase 2: Discover and** **design:** run discovery on how the work is done today. Design the agent architecture, the agent platform, and the acceptance criteria.
> • **Phase 3: Build, evaluate, and prove it in production:** build an agent prototype, create the evals, and hillclimb the agent against them. Set up production and run the agent in production shadow mode alongside the team that does the work today.
> • **Phase 4: Go live:** make the go/no-go decision based on the evidence and finalize go-live sign-off.
> • **Phase 5: Sustain:** roll the agent out, reduce human review as it earns trust, and name an owner who keeps measuring it.

![The build loop of 13 steps, with a use case moving through it and out to Sustain. Each new use case starts again at Step 1 on the same platform.](https://assets.claude.com/dee3f4ced60c1544e840c51ae276f76814f047d7.gif)

#### 第一阶段：确定优先级

> Phase 1: Prioritize

在确定用例优先级之前，企业需要先明确自身的 AI 战略，以及期望在 AI 生态系统中占据的位置。成功的智能体项目始于清晰的雄心，以及公司领导层与转型办公室之间的一致认识：你希望走多远、走多快？你将如何让组织为这种类型的转型做好准备？

> Before prioritizing use cases, a company needs to define its AI strategy and its expected place in the AI ecosystem. Successful agent programs start with a clear ambition and alignment between company leadership and the transformation office: how far and how fast do you want to go, and how will you prepare your organization for that type of transformation?

**你的雄心**决定了你会优先推进哪些用例，以及这些用例离前沿有多近。**你的节奏**决定了你的方式：你可以逐步改造组织，也可以在多个地方同时推进转型，甚至可以另起炉灶，以 AI 原生的方式从零构建一个组织的镜像。

> **Your ambition** shapes the use cases you prioritize and how close to the frontier they are. **Your pace** shapes your approach: you can transform the organization piece by piece, run transformation in multiple places at once, or even spin up a mirror of the organization, built from the ground up in an AI-native way.

在本文中，我们主要关注在雄心与战略确定之后会发生什么。

> In this article, we focus mostly on what happens after ambition and strategy are defined.

##### 01 确定用例的优先级

> 01 Prioritize the use case

与我们合作的大多数企业都有几十到几百个拟议的智能体用例，而我们 FDE 团队的首要工作，就是帮助他们从这份待办清单中筛选出高价值且已具备构建条件的用例。

> Most enterprises we work with have anywhere from tens to hundreds of proposed agentic use cases, and our FDE team's first job is to help them narrow that backlog down to the use cases that are high value and ready to build.

我们让每个用例经过两道检查关卡。关卡 1 从技术和商业两个视角审视它是否适合以智能体形态来实现。关卡 2 则判断它是否已具备开始构建的条件。

> We put each use case through two checkpoints. Checkpoint 1 asks whether it is agent-shaped, through both a technical and a commercial lens. Checkpoint 2 asks whether it is ready to build.

根据这两个问题的答案，我们将该用例归入四个类别之一，其中一个类别会将该用例推进到下一阶段，即“发现与设计”（图 2）。

> Based on the two answers, we sort the use case into one of four buckets, one of which advances the use case to the next phase, Discover and design (Figure 2).

![The two prioritization checkpoints: a candidate use case passes the agent-shaped checkpoint and the readiness checkpoint to Build, or routes to Delay, Redirect or Backlog](https://assets.claude.com/8bd64984ee5a0a83df915a863d8f6de3f2059ff7.png)

##### 检查点：这个用例是否适合用智能体来实现？

> Checkpoint: is this use case agent-shaped?

一个适合用智能体来解决的好用例，既能充分利用模型的推理能力，又能为业务带来实际影响。

> A good agent-shaped use case is one that both leverages the reasoning capabilities of models and provides the business with real impact.

###### 先排除其他解决方案

> Rule out the other solutions first

在确定智能体的范围之前，我们会先考虑是否有其他方案能更好地完成这项工作。例如，如果现有的 Claude 产品已经能覆盖该任务，我们会建议从那里着手。

> Before scoping an agent, we ask whether another solution would handle the work better. For example, if an existing Claude product already covers the task, we suggest starting there.

或者，非 AI 工具可能更适合这项工作。ML 模型通常更擅长预测，OR 求解器更擅长优化，普通代码更适合完全确定性的工作流，而单次 API 调用则更适合一次性完成的分类或摘要任务。

> Or a non-AI tool may be better for the job. An ML model is often better for prediction, an OR solver for optimization, plain code for fully deterministic workflows, and a single API call for a one-pass classification or summarization task.

大多数实际流程都会混合使用多种解决方案类型。以理赔审核为例，它通常包含一些确定性步骤和少量需要判断的环节，而在这些环节之间，还穿插着大量的数据获取与格式化工作。

> Most real processes use a mix of solution types. A claim review, for example, usually has deterministic steps, a few judgment calls, and a lot of fetching and formatting in between.

因此，我们会逐个步骤地评估整个流程。在确定性规则就足以胜任的地方，我们建议直接编写代码（图 3）。一种常见的失误是：为某项工作构建了智能体，结果一旦有人把规则写下来，就会发现这项工作完全是确定性的。

> So we judge the process step by step. Where deterministic rules are enough, we recommend writing code (Figure 3). A common failure is building an agent for work that turns out to be fully deterministic once someone writes the rules down.

在排除了更简单的方案之后，我们再转向检查清单。

> Once simpler options are ruled out, we move on to the checklist.

![Deterministic workflow versus high-judgment agent](https://assets.claude.com/8bfb3bd142364ece8854019d833a6fec5f0872a9.png)

###### “这该不该做成智能体？”检查清单

> The "should this be an agent?" checklist

如果对这份清单中各项问题的回答都是肯定的，或大多是肯定的，我们建议构建智能体。

> If the answer is yes, or mostly yes, across this checklist, we advise an agent build.

技术形态：智能体能否把这项工作做好？

> Technical shape: can an agent do this work well?

商业形态：我们应该做它吗？

> Commercial shape: should we build it?

清单的两部分结合起来，即可将一个用例定位到图 4 的网格中。

> Together, the two halves of the checklist place a use case on the grid in Figure 4.

![Technical fit and commercial fit grid](https://assets.claude.com/4f0ca309353c4b211184e931b139c28ae3718531.png)

##### 检查点：该用例是否已准备好进入构建？

> Checkpoint: is the use case ready to build?

一个用例可能具备智能体的形态且很有价值，但仍未准备好投入构建。这一检查点关注构建所需的条件，并逐项确认下列各项是否已经到位或有确定的时间表。只有在此之后，才会指派专门的团队：

> A use case can be agent-shaped and valuable, but still not ready to build. This checkpoint looks at what the build will require and asks whether each of the items below is in place or has a firm date. Only then is a dedicated team assigned:

- **系统与环境：**明确列出源系统和 API，确认凭据和网络路径，并准备一个与生产环境一致的测试环境，以免后续 MCP 服务器或生产环境的工作受阻。
- **流程知识：**现行的标准作业程序（SOP）、有据可查的决策逻辑，以及经验丰富的人凭直觉处理的边缘情况。
- **数据访问：**对线上生产数据的读取权限，最好还能对其进行快照。这样团队就可以基于线上系统的快照来构建评估，而不必依赖人工挑选的历史案例，并能更快进入生产影子模式。
- **人员：**一位有权裁决争议案例的业务 DRI，每周有固定时间参与评审的领域专家（SME），一位能够构建和部署连接器的工程师，一位能够扫清障碍的高管发起人，以及已准备好采用新工作方式的团队。如果组织尚未准备好改变其工作方式，即便是能力很强的智能体，也难以产生多大影响。
- **安全与合规：**尽早明确评审路径并启动评审，使其能够与构建工作并行推进，而不是等到上线时才开始。

> • **Systems and environments:** source systems and APIs named, credentials and network paths confirmed, and a test environment that mirrors production, so neither the MCP servers nor the prod environment is blocked later.
> • **Process knowledge:** current standard operating procedures (SOPs), documented decision logic, and the edge cases experienced people handle by instinct.
> • **Data access:** read access to live production data, ideally with a way to snapshot it. This lets the team build evals from snapshots of live systems rather than hand-picked historical cases, and reach production shadow mode sooner.
> • **People:** a business DRI with the authority to settle disputed cases, SMEs with dedicated weekly time for review, an engineer who can build and deploy the connectors, an executive sponsor who can unblock, and teams that are ready to adopt the new ways of working. Even a strong agent will have little impact if the organization is not ready to change its ways of working.
> • **Security and compliance:** the review path identified and started early enough to run in parallel with the build, rather than at go-live.

根据我们的经验，一个构建项目中的大部分进度风险都集中在这份清单上。我们建议从第一天起就着手发起访问权限申请、准备环境，并启动安全与架构评审，因为这些事项往往依赖其他团队，耗时可能比构建本身还要长。

> In our experience, most of the schedule risk in a build sits in this list. We suggest starting access requests, environment provisioning, and security and architecture reviews on day one, since they often depend on other teams and can take longer than the build itself.

适合采用智能体形态但尚未准备就绪的用例会被归入“暂缓”（Delay，见图 2），并附上一份简短的待改进事项清单。通过两个检查点的用例会获得专属团队，并进入第 2 阶段：发现与设计。

> A use case that is agent-shaped but not yet ready goes to Delay (Figure 2), with a short list of what needs to change. Use cases that pass both checkpoints get a dedicated team and move on to Phase 2: Discover and design.

#### 第 2 阶段：探索与设计

> Phase 2: Discover and design

用例通过优先级评估后，下一阶段是探索与设计。探索与设计同步进行，因为二者相辅相成、互相促进。

> Once a use case has passed prioritization, the next phase is discovery and design. Discovery and design run together because each sharpens the other.

##### 02 发现用例

> 02 Discover the use case

现实情况是，在大多数企业中，关于当前工作如何开展的知识并没有被记录下来；即便有记录，也往往已经过时。这些知识掌握在实际做事、时间紧张的人手中，因此调研发现工作需要充分利用好他们的时间。

> The reality is that in most enterprises, the knowledge of how the work is done today is not written down, and where it is, it is often out of date. It sits with the time-constrained people who do the work, so discovery needs to use their time well.

在具备以下条件时，探索进展最快：

> Discovery moves fastest when you have:

- 定义明确的标准作业程序（SOP）；
- 清晰阐明的边界情况；
- 由一名业务 DRI 负责裁定相互冲突的信息；
- 拥有专门评审时间的领域专家（SME）；以及
- 供 Claude 分析的需求探索会话录音。

> • Well-defined SOPs;
> • Clearly articulated edge cases;
> • One business DRI who settles conflicting information;
> • SMEs with dedicated review time; and
> • Recordings of discovery sessions for Claude to analyze.

我们建议以一系列深度研讨会的形式开展需求发现，参与者包括业务领域专家（SME）和工程师。在这些研讨会中，我们会端到端地观察整个工作流程，记录每一个步骤以及所使用的系统和工具。

> We suggest running discovery as a series of deep-dive sessions with business subject matter experts (SMEs) and engineers. In these sessions, we observe the workflow end to end, capturing each step as well as the systems and tools used.

我们还建议记录基线指标（处理量、周期时间、错误率，以及团队所采用的任何质量衡量指标），这些指标将成为该用例的价值基线。

> We also recommend recording baseline metrics (volume, cycle time, error rate, and whatever quality measure the team uses), which become the value baseline for the use case.

这些会议会产出一份智能体需求文档（Agent Requirement Document，ARD），类似于产品需求文档。它涵盖：

> These sessions produce an Agent Requirement Document (ARD), similar to a product requirement document. It covers:

- 业务问题与影响
- 当前状态工作流
- 拟议的智能体范围
- 护栏与人工审核
- 评估与成功标准
- 安全与治理
- 角色、风险与时间线

> • Business problem and impact
> • Current-state workflow
> • Proposed agent scope
> • Guardrails and human review
> • Evaluation and success criteria
> • Security and governance
> • Roles, risks, and timeline

在需求探索阶段就把这些部分中的风险和依赖暴露出来，就能让每一项都有明确的负责人，并有时间在开发过程中同步解决。同样的问题如果到上线前一周才被发现，就会成为不受欢迎的意外，通常会导致时间线延后。

> Surfacing the risks and dependencies in each of these sections during discovery gives each one an owner and time to resolve it alongside the build. The same issues found the week before go-live are the unwelcome surprises that typically push the timeline out.

这份草稿还能尽早表明范围是否过窄而难以扩展，或过宽而在技术上难以实现。到探索阶段结束时，ARD 就成为智能体设计所依据的工作文档。

> The draft is also an early indication of whether the scope is too narrow to scale or too wide to be technically feasible. By the end of discovery, the ARD is the working document the agent design starts from.

##### 03 设计智能体架构

> 03 Design the agent architecture

智能体架构设计以发现阶段所记录的现状流程为起点。

> The agent architecture design starts from the current-state process captured in discovery.

在设计智能体之前，我们建议先重新构想整个流程：引入智能体之后，端到端的工作流应该是什么样子？有些步骤会消失，有些步骤会新增，流程本身也可能发生变化。

> Before designing the agent, we suggest reimagining the process: what should the end-to-end workflow look like with an agent in it? Some steps will go away, some will be added, and the flow itself may change.

尽早规划新流程如何与依赖它的相关工作流衔接会很有帮助。随后，目标状态会明确：智能体承担哪些步骤，哪些步骤仍由人来完成，这些人的工作方式会有哪些变化，人在哪些环节审核智能体的工作，以及智能体无法处理的案例将如何处置。

> It helps to plan early how the new process will fit with the related workflows that depend on it. The target state then sets out which steps the agent takes, which stay with people, what those people will do differently, where a person reviews the agent's work, and what happens to a case the agent cannot handle.

然后为该工作流设计智能体架构：触发条件、工具、决策点、升级路径，以及如何将工作拆分给子智能体和工具。[Building effective agents](https://www.anthropic.com/engineering/building-effective-agents) 列出了我们最先采用的可组合模式。

> Then design the agent architecture for that workflow: the triggers, the tools, the decision points, the escalation paths, and how the work splits into sub-agents and tools. [Building effective agents](https://www.anthropic.com/engineering/building-effective-agents) lists the composable patterns we reach for first.

##### 04 设计智能体平台

> 04 Design the agent platform

接下来，我们设计智能体平台，其中包括将智能体连接到公司各系统的 MCP 服务器、智能体运行所在的运行时，以及围绕它们的配套基础设施。

> Next, we design the agent platform, which includes the MCP servers that connect the agent to the company's systems, the runtime the agent runs in, and the supporting infrastructure around them.

在首次构建时，我们通常会结合具体用例来设计这些平台组件，因为脱离实际场景抽象地设计，很难把它们做对。此后，平台应当得到沿用，这样同一业务部门中的每个新智能体都能在其基础上构建，而不必重新设计。

> On a first build, we typically design these platform components alongside the use case, because they are hard to get right in the abstract. After that, the platform should carry over, so each new agent in the same business unit builds on it rather than redesigning it.

**MCP 服务器。**我们要确定架构中的每个工具如何连接到公司的系统，实际上就是设计 MCP 服务器。列出每个步骤所需的读取和写入操作，将它们归入不同的服务器（通常每个源系统对应一个服务器），并围绕智能体的任务来设计工具，而不是照搬每一个 API 端点。[为智能体编写有效的工具](https://www.anthropic.com/engineering/writing-tools-for-agents)一文对工具设计有更深入的探讨。

> **MCP servers.** We decide how each tool in the architecture connects to the company's systems, which in practice means designing the MCP servers. List the reads and writes each step needs, group them into servers (usually one per source system), and design tools around the agent's tasks rather than mirroring every API endpoint. [Writing effective tools for agents](https://www.anthropic.com/engineering/writing-tools-for-agents) goes deeper on tool design.

**Agent 运行时。**Agent 运行时是 agent 运行及其工具执行所在的沙箱环境，其设计必须考虑隔离、凭据处理和网络访问。[安全部署 AI agent](https://code.claude.com/docs/en/agent-sdk/secure-deployment) 一文对沙箱方案有更深入的探讨。

> **Agent runtime.** The agent runtime is the sandboxed environment where the agent runs and its tools execute, and its design must account for isolation, credential handling, and network access. [Securely deploying AI agents](https://code.claude.com/docs/en/agent-sdk/secure-deployment) goes deeper on sandboxing options.

**配套基础设施。**除运行时之外，平台还必须涵盖容器生命周期管理、会话状态存储和可观测性。尽早投入时间搭建这些组件，可以减少后续在生产环境配置上花费的时间。

> **Supporting infrastructure.** Alongside the runtime, the platform must cover container lifecycle management, session state storage, and observability. Investing time in setting up these components early will reduce time spent on production setup later.

运行时和基础设施可以由 Anthropic 托管（参见处于公开测试阶段的 [Claude Managed Agents](https://www.anthropic.com/engineering/managed-agents)），也可以由第三方提供商托管，或部署在你自己的基础设施中（参见 [Self-hosted Claude Managed Agents](https://platform.claude.com/docs/en/managed-agents/self-hosted)，它在保留托管式 harness 的同时让智能体在本地运行）。

> The runtime and infrastructure can be hosted by Anthropic (see [Claude Managed Agents](https://www.anthropic.com/engineering/managed-agents) in public beta), a third-party provider, or inside your own infrastructure (see [Self-hosted Claude Managed Agents](https://platform.claude.com/docs/en/managed-agents/self-hosted), which keeps the managed harness while the agent runs on premises).

根据我们的经验，团队通常并不是依据智能体本身来做决定，而是依据现有的约束条件，例如数据可以流向哪里、平台团队已经在运维哪些系统，以及交接之后由谁来维护该智能体。他们还会权衡自己希望管理多少基础设施，以及自身有能力管理多少基础设施。

> In our experience, teams usually decide based on existing constraints such as where the data can go, what the platform team already operates, and who will maintain the agent after handover, rather than on the agent itself. They also weigh how much infrastructure they want to manage, and have the capacity to manage, themselves.

##### 05 设计验收标准

> 05 Design the acceptance criteria

这是审批者评判该智能体时所依据的全部内容。它涵盖了定义智能体价值、风险和功能的最关键组成部分。评判标准包括：

> This is everything the approvers will judge the agent on. It includes the most critical components that define the agent's value, risk, and functionality. The criteria cover:

- **准确率目标：**说明其衡量方式，包括抽样覆盖范围以及回归测试的方法。
- **关键错误：**与风险和合规部门共同商定的一份简短错误清单，列出智能体绝不能犯、或者一旦出现就必须被拦截的错误。对风险类型进行分级，可让团队按风险等级分别设定准确率目标。
- **人在回路检查点**：对高风险或不可逆操作设置防护措施。
- **权限范围：**智能体可以读取哪些系统和数据、可以写入哪些系统和数据，以及哪些仍仅限人工操作。
- **交互：**智能体如何被触发、用户在哪里查看其输出，以及用户如何上报或覆盖其结果。
- **业务指标：**领先指标和滞后指标，以及各项指标将如何确立基线。

> • **Accuracy targets:** how they are measured, including sampling coverage and the approach to regression testing.
> • **Critical errors:** a short list of mistakes, agreed upon with risk and compliance, that the agent must never make or that must always be caught. Tiering types of risk allows the team to set accuracy targets per risk tier.
> • **Human-in-the-loop checkpoints**: guardrails on high-risk or irreversible actions.
> • **Entitlements:** which systems and data the agent can read, which it can write to, and what stays human-only.
> • **Interaction:** how the agent is triggered, where users see its output, and how they escalate or override it.
> • **Business metrics:** the leading and lagging measures, and how each will be baselined.

我们建议在开始构建之前，与将负责签字确认的团队以书面形式就这些标准达成一致。将具体的质量目标视为起点，并在使用真实数据开展真实实验之后再对其进行调整，因为在此之前通常很难知道能够实现什么。然后，在生产测试之前锁定这些目标，因为不断变动的标准是上线延期的常见原因（图 5）。商定的标准是上线的门槛，而不是上限：上线之后，团队仍可以继续改进智能体。

> We recommend agreeing to these criteria in writing, with the teams who will sign off on them, before the build starts. Treat specific quality targets as a starting point, and adjust them once you have run real experiments with real data, since it is often hard to know what is achievable before then. Then lock the targets before production testing, because a bar that keeps moving is a common reason a go-live is delayed (Figure 5). The agreed bar is a gate for go-live, not a ceiling: the team can continue improving the agent after it is live.

![A bar set after the results keeps moving, while a bar agreed at design time turns go-live into a go/no-go decision](https://assets.claude.com/d1be236761a1aad73031d9e9dad1f93236c5e967.gif)

#### 第三阶段：构建、评估，并在生产环境中验证

> Phase 3: Build, evaluate, and prove it in production

构建智能体的团队通常分五个步骤完成构建：

> A team building agents typically runs the build in five steps:

- 构建该智能体的原型；
- 创建用于定义“好”的标准的评估；
- 针对这些评估对智能体进行爬山式迭代优化；
- 建立生产；以及
- 让智能体以生产环境影子模式运行，与目前负责这项工作的团队并行。

> • Build a prototype of the agent;
> • Create the evals that define what good looks like;
> • Hillclimb the agent against those evals;
> • Set up production; and
> • Run the agent in production shadow mode alongside the team that does the work today.

在实践中，这些步骤会相互重叠，因为我们会持续扩充评测集，并通过生产环境影子模式不断进行[爬山式优化](https://claude.dev/blog/automating-eval-design-and-hillclimbing/)，但我们发现按这个顺序启动它们是有益的。

> In practice, the steps overlap, as we keep adding to the evals and [hillclimbing](https://claude.dev/blog/automating-eval-design-and-hillclimbing/) through production shadow mode, but we find it useful to start them in this order.

##### 06 构建智能体原型

> 06 Build the agent prototype

在这里，我们构建第零天原型，以 SOP 和 ARD 作为第一版智能体规格说明的基础。该原型整合了智能体的核心构建模块：系统提示词、记录工作如何完成的技能、用于访问公司系统的工具，以及它所依赖的知识。这些也正是团队将在爬山优化（hillclimbing）过程中不断完善的部分。

> Here we build the day zero prototype, using the SOP and the ARD as the basis of the first agent spec. The prototype brings together the agent's core building blocks: the system prompt, the skills that capture how the work is done, the tools it uses to reach company systems, and the knowledge it draws on. These are the same pieces the team will refine during hillclimbing.

在领域专家（SME）对演示给出反馈之后，我们会在选定的运行时上构建智能体的第一个可用版本。

> Once the SMEs have reacted to the demo, we build the first working version of the agent on the chosen runtime.

##### 07 创建评估

> 07 Create the evals

我们用一个黄金数据集来衡量智能体：这是一组真实案例，包含智能体看到的输入，以及这项工作应当产出的输出。

> We measure the agent against a golden dataset: a set of real cases, with the inputs the agent sees and the outputs the work should produce.

评估数据越接近生产环境越好。智能体通过学习它将实际承担的工作来提升能力；在与生产环境不同的数据上构建的时间越长，其性能处于次优状态的时间也就越长。最好的起点是：针对某一时间段内的所有案例，对智能体读取的每个生产系统做一份快照，而不是由领域专家（SME）手工挑选并导出的一组历史案例。

> The closer the eval data is to production, the better. An agent improves by learning from the work it will actually do, and the longer it is built on data that differs from production, the longer its performance will remain suboptimal. The best starting point is a snapshot of every production system the agent reads, for all cases in a period, rather than a set of past cases that SMEs pick and export by hand.

使用生产数据有两个好处。第一，它省去了一个中间步骤：团队无需先在历史离线数据上进行爬坡式优化，等智能体接触到真实数据后再返工。第二，它把搭建生产环境的工作提前到构建之前，而不是放在构建之后。

> Using production data has two benefits. First, it removes an intermediate step: the team does not need to hillclimb on historical offline data first and then rework the agent once it meets live data. Second, it front-loads the work of setting up the prod environment before the build rather than after it.

这种方法不要求领域专家（SME）编写测试用例，而是把他们的精力留给审阅智能体的输出、标出其出错之处，并用纯文本反馈它本应如何做。

> This approach avoids asking SMEs to craft test cases and instead keeps their bandwidth for reviewing the agent's output, marking where it went wrong, and giving plain-text feedback on what it should have done.

我们通常建议构建一个简单的评审界面，让领域专家（SME）无需接触代码即可完成这项工作。其背后是一套评估框架：一条命令即可让所有测试用例经过智能体运行、对结果进行评分并报告得分，从而让每一轮反馈都能与上一轮进行比较。

> We usually recommend building a simple review UI so SMEs can do this without touching code. Behind it sits an evaluation harness: one command runs every test case through the agent, grades the results, and reports a score, so each round of feedback can be compared with the last.

智能体会将这些反馈转化为针对提示词或技能的修改建议，交由工程师审核，而每一次纠正都会成为一个新的评测用例。

> An agent turns that feedback into proposed prompt or skill changes for an engineer to review, and each correction becomes a new eval case.

如果无法尽早获得实时数据的读取权限，团队可以从历史案例入手，由领域专家（SME）标注每个结果背后的推理过程。这样可以推动构建工作启动，但通常会在生产环境的影子模式阶段带来更多工作，因为历史记录偏向常见路径，且很少包含推理过程。

> If read access to live data is not available early, the team can start from historical cases, with SMEs annotating the reasoning behind each outcome. This gets the build moving, but usually creates more work in production shadow mode, because historical records lean toward the common paths and rarely include the reasoning.

合成数据听起来似乎也是个不错的变通办法，但我们不建议在早期原型之外依赖它，因为用合成数据很难达到良好的评估质量。更好的选择是经过脱敏和掩码处理的历史数据，它能保留智能体实际将要面对的结构和杂乱程度。

> Synthetic data can also sound like a good workaround, but we advise against relying on it beyond first prototypes, since it is hard to reach good eval quality with it. A better option is sanitized and masked historical data that keeps the structure and messiness the agent will actually face.

无论团队采用哪种来源来创建评测，都有几条规则始终适用：

> Whichever source the team uses to create evals, a few rules hold:

- **按智能体实际看到的样子冻结输入。**不做预清洗，也不挑挑拣拣：如果生产数据是杂乱的，评测数据也应该同样杂乱。
- **匹配生产环境的比例。**以与团队当前所见大致相同的比例，覆盖常见路径、边界情况和已知的困难变体。
- **保留判断依据，而不只是标签。**只有通过或失败、没有任何推理说明的结果，能告诉你智能体出错了，却无法提供任何有助于修复问题的上下文。
- **为评测集做版本管理并锁定。**针对一个冻结的版本进行爬坡式迭代优化，并将新用例加入下一个版本。有时某个用例会被发现是错误的，需要删除或修正，在评测集规模较小时尤其如此。出现这种情况时，在比较两次智能体运行结果之前要先把这一变化考虑进去，以确保分数的变化反映的是智能体性能的变化，而不是评测集的变化。
- **保留一个留出集。**反复修改提示词和技能，可能会让智能体针对评测集而非任务本身进行调优。请保留一组团队不用于爬坡式迭代优化的用例，并在每次发布前用它进行检验。
- **就敏感数据的处理方式达成一致。**在任何敏感数据流转之前，先确定其处理方式。

> • **Freeze inputs as the agent sees them.** No pre-cleaning or cherry-picking: if production data is messy, the eval data should be messy too.
> • **Match production proportions.** Cover common paths, edge cases, and known hard variants in roughly the same mix the team sees today.
> • **Keep the rationale, not just the label.** A pass or fail with no reasoning tells you the agent is wrong, but gives no context to help fix the issue.
> • **Version and lock the set.** Hillclimb against a frozen version and add new cases to the next one. Sometimes a case turns out to be wrong and needs to be removed or corrected, especially when the set is small. When that happens, account for it before comparing two agent runs to ensure that a score change reflects a change in agent performance and not the eval set.
> • **Keep a held-out set.** Repeated changes to prompts and skills can tune the agent to the eval set rather than the task. Keep a set of cases the team does not use for hillclimbing and check against it before each release.
> • **Agree on sensitive data handling.** Settle how sensitive data is handled before any of it moves.

接下来，我们建议将第 2 阶段的验收标准转化为评分器（grader）。评分器有两种：一种是基于代码的检查，适用于答案可以直接匹配的情况；另一种是针对需要判断的情况，由模型依据 SME 起草的评分细则打分（并由 SME 抽样审核）。

> Next, we recommend turning the acceptance criteria from Phase 2 into graders. These are either code-based checks where an answer can be matched, or a model score against an SME-drafted rubric for judgment calls (with SMEs reviewing a sample).

我们通常按照错误的代价来为各个评分器分配权重。在大多数受监管的工作流中，漏掉一个错误远比误报严重得多。我们所依据的参考资料是[Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)。

> We typically weight the graders by what an error costs. In most regulated workflows, a missed error matters far more than a false alarm. [Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents) is the reference we work from.

##### 08 针对评测持续爬坡优化

> 08 Hillclimb on the evals

我们将 hillclimbing（爬坡优化）定义为：不断迭代改进智能体指令、以提升其在某个基准测试上的任务表现，直至达到验收标准的过程。团队通常借助基于 Claude Code 的工作流来审查智能体的运行记录、识别失败模式并提出改进建议。一次典型的 hillclimbing 迭代如下：

> We refer to hillclimbing as the iterative process of refining agent instructions to improve task performance on a benchmark until it meets the acceptance criteria. The team typically leverages Claude Code-based workflows to review agent runs, identify failure modes, and propose improvements. A typical hillclimbing iteration looks like:

1. **运行完整测试集。**运行每一个用例，最好每个用例进行多次试验。
2. **阅读执行轨迹。**让领域专家（SME）查看输出结果和完整记录（包括工具调用、推理过程和中间结果），找出智能体所采取的正面步骤和负面步骤。
3. **对失败进行聚类。**团队使用 Claude Code 解析大量智能体轨迹和领域专家（SME）反馈。这有助于找出根本原因，并归纳出失败模式的聚类，例如在验证输出之前就停止，或选择了错误的工具。我们通常优先修复最常见的失败模式，而不是最近出现的个案。正是先聚类、再修补，才使智能体针对端到端工作流进行调优，而不是针对个别案例。
4. **修补基础组件。**修改系统提示词、工具或技能以消除该失效模式，然后重新运行完整测试集，确认其已得到改善且其他方面没有出现退化。

> 1\. **Run the full set.** Run every case, ideally with several trials each.
> 2\. **Read the traces.** Have SMEs look at the output and the full transcript (the tool calls, reasoning, and intermediate results) to identify the positive and negative steps the agent takes.
> 3\. **Cluster the failures.** The team uses Claude Code to parse large numbers of agent trajectories and SME feedback. This helps identify root causes and report clusters of failure modes, such as stopping before verifying the output or choosing the wrong tool. We typically fix the most common mode first, rather than the most recent case. Clustering before patching is what keeps the agent tuned to the end-to-end workflow rather than to individual cases.
> 4\. **Patch the primitives.** Change the system prompt, tools, or skills to close that failure mode, then rerun the full set to confirm it improved and that nothing else regressed.

我们修正的往往不只是智能体，还有标准答案。例如，理赔审核员可能将某个案例标注为“批准”，而智能体却正确地拒绝了它，因为相关政策已在上个季度更新。

> We often fix the ground truth as well as the agent. For example, a claims reviewer might have labeled a case "approve," while the agent correctly denied it because the policy was updated last quarter.

我们还建议发布带版本号的版本，以便清楚记录每个结果由哪个版本产生，并持续迭代，直到智能体在黄金数据集上达到验收标准。

> We also recommend shipping versioned releases so there is a clear record of which version produced which result, and continuing until the agent meets the acceptance criteria on the golden dataset.

在开始之前，团队可以为爬山式优化设定预算和停止规则，因为每一轮都要连同评分器一起运行所有用例，而长时间的智能体运行成本可能迅速累积。团队可以在爬山循环之外使用较小的用例子集进行快速检查，并把完整运行留给值得确认的改动。

> Before starting, teams may set a budget and a stop rule for hillclimbing, since each round runs every case along with the graders, and the cost of long agent runs can add up quickly. Teams can use a smaller subset of cases for quick checks outside of the hillclimb loop, and save full runs for changes worth confirming.

![The hillclimb loop of four steps, next to versioned releases rising toward the acceptance bar](https://assets.claude.com/4bc22d4badb3f1caa942eec16fba52e65434e7ec.gif)

##### 09 搭建生产环境

> 09 Set up the prod environment

一旦智能体在黄金数据集上达标，我们就会将整套技术栈推广到生产环境。内部构建团队：

> Once the agent clears the bar on the golden dataset, we promote the stack into the production environment. The internal build team:

- 将 MCP 服务器、容器和智能体运行时从测试环境部署到生产环境；
- 将每个工具重新指向生产环境的权威数据系统，并使用生产凭据；
- 将智能体与其读取数据和回写数据的周边系统（如案件管理、工单或文档存储系统）进行集成；
- 实现启动智能体的触发工作流，例如定时调度、来自上游系统的事件或用户请求；
- 部署智能体 UI，供用户和审核者查看其输出并据此采取行动；以及
- 实现验收标准中约定的智能体身份、访问控制和权限授予。

> • Deploys the MCP servers, containers, and agent runtime from the test environment into production;
> • Repoints each tool at the production systems of record with production credentials;
> • Integrates the agent with the surrounding systems it reads from and writes back to, such as case management, ticketing, or document stores;
> • Implements the trigger workflow that starts the agent, such as a schedule, an event from an upstream system, or a user request;
> • Deploys the agent UI where users and reviewers see its output and act on it; and
> • Implements the agent identity, access controls, and entitlements agreed in the acceptance criteria.

环境搭建完成后，我们建议运行一次生产环境冒烟测试，以确认智能体能够访问每一个工具，并能完整处理一个案例。

> Once the environment is set up, we recommend running a production smoke test to confirm the agent reaches every tool and can complete a case.

##### 10 在生产环境中以影子模式运行

> 10 Run in production shadow mode

生产技术栈就绪后，我们让智能体在真实案例上与现有流程并行运行，但不依据其输出采取任何行动。领域专家（SME）使用同一套评分标准，对智能体和现有流程进行评分。

> With the production stack in place, we run the agent on live cases alongside the current process, without acting on its outputs. SMEs grade the agent and the current process on the same rubric.

通过这一过程发现的任何智能体错误都会被加入黄金数据集，团队则继续进行爬山式迭代优化。影子模式还能在上线前建立对智能体的信心，衡量成本和延迟，并暴露那些在测试环境中从未出现的集成问题。

> Any agent errors found through this process are added to the golden dataset, and the team continues hillclimbing. Shadow mode also builds confidence in the agent before go-live, measures cost and latency, and surfaces the integration problems that never appear in a test environment.

#### 第 4 阶段：正式上线

> Phase 4: Go live

##### 11 完成上线签核

> 11 Finalize go-live sign-off

到了这一步，是否上线的决策应当已接近于按部就班：各相关方团队已经认可了第 2 阶段设定的标准，而针对这些标准的证据也已在第 3 阶段收集完毕。

> By this point, the go-live decision should be close to mechanical: stakeholder teams have already agreed to the criteria set in Phase 2. Evidence against those criteria has already been gathered in Phase 3.

团队记录通过/不通过（go/no-go）决策及其依据，并完成业务发起人以及所有必要治理相关方的最终签批。

> The team records the go/no-go decision with the evidence and finalizes sign-off from the business sponsor as well as any required governance stakeholders.

在这一阶段，仍有两种常见的失败模式：

> Two failure modes are still common at this phase:

- **没有单一的决策负责人。**多个利益相关方各自掌握部分决策权，导致是否推进的决定陷入停滞，没有人能够拍板。
- **运维尚未就绪。**目前还没有指定的负责人、回滚触发条件或经过培训的团队。在受监管的环境中，治理文件可能尚未体现新的流程。

> • **No single decision owner.** Several stakeholders each hold part of the decision, so go/no-go stalls with no one able to make the call.
> • **Operations are not ready.** There is no named owner, rollback trigger, or trained team yet. In regulated settings, the governance documents may not reflect the new process.

这正是尽早与合适的利益相关方就验收标准达成一致的价值所在。审批者是在用他们自己要求的证据，来确认他们自己设定的标准。

> This is where agreeing acceptance criteria early, with the right stakeholders, pays off. The approvers are confirming a bar they set with evidence they asked for.

#### 第 5 阶段：持续维护

> Phase 5: Sustain

智能体一经验收通过，最后一个阶段就是将其上线部署并保持其持续正常运行。与第 1 至第 4 阶段不同，这一阶段要到智能体退役时才会结束。

> Once the agent is signed off, the last phase is to roll it out and keep it working. Unlike Phases 1 to 4, this phase does not end until the agent is retired.

##### 12 规划发布

> 12 Plan the rollout

团队需要决定是一次性全面上线智能体，还是先针对特定案例类型上线，或者通过有时限的试点来推进。在分阶段上线中，团队会先从智能体在生产影子模式下表现最好的案例类型入手，然后再逐步扩大范围。

> Teams need to decide whether to roll an agent out all at once, for certain case types first, or through a time-boxed pilot. In a phased rollout, the team starts with the case types where the agent did best in production shadow mode and then widens the scope.

人工审核也会以同样的方式逐步缩减。在受监管的工作中，大多数智能体上线时都会由人员检查其部分或全部输出，同时与业务和风险团队就相关证据达成一致，这些证据将使他们能够转为审核更小的样本。

> Human review comes down the same way. Most agents in regulated work launch with a person checking some or all of their output, along with an agreement with the business and risk teams on the evidence that lets them move to reviewing smaller samples.

我们还建议在上线前规划好切换方案，包括如何处理已在进行中的案例，并定义足够具体的回滚触发条件，让值班人员无需开会即可据此采取行动。

> We also recommend planning the cutover before go-live, including cases already in flight, and defining a rollback trigger specific enough for whoever is on call to act on without a meeting.

团队还会培训将与该智能体协作的人员。他们需要了解它做什么、不做什么、如何升级处理，以及如何推翻它的决定。他们还需要明白，推翻它的决定是预期之中的正常操作，而不是出了问题的信号。

> The team also trains the people who will work with the agent. They need to know what it does, what it does not do, how to escalate, and how to override it. And they need to know that overriding it is expected rather than a sign that something has gone wrong.

仅靠培训是不够的，因此还要为变革管理做好规划。解释智能体如何运作，往往并不能改变人们的工作方式。针对每一类用户群体，都要说明他们为什么应该使用它：哪些事情对他们来说变得更容易，他们的日常工作会发生哪些变化，以及哪些事情仍由他们自己负责。

> Training is not enough on its own, so plan for change management too. Explaining how the agent works often does not change how people work. For each group of users, explain why they should use it: what gets easier for them, what changes in their day, and what stays with them.

##### 13 维护智能体

> 13 Maintain the agent

我们建议在智能体上线之前为其指定一名负责人，通常是该用例的技术负责人，并搭配 SME 负责人。负责人需确保运行手册、评估套件、提示词和回滚流程始终保持最新。这样，原始构建团队以外的人员也能够运行和修改该智能体。

> We recommend naming an owner for the agent before it goes live, usually the tech lead for the use case along with the SME lead. The owner keeps the runbooks, eval suite, prompts, and rollback procedure current. This allows people other than the original build team to run and change the agent.

我们还会帮助负责人将智能体纳入公司现有的发布流程，使对提示词、工具或模型的变更都像其他任何生产系统一样经过评审、通过评估套件测试，并分阶段上线。在某些情况下，我们会在构建开始之前审查这些发布流程和治理框架，并提出修改建议，使其适应智能体的构建。

> We also help the owner bring the agent into the company's existing release process, so that changes to prompts, tools, or the model are reviewed, tested against the eval suite, and rolled out in stages, as they would be for any other production system. In some cases, we review these release processes and governance frameworks ahead of the build and recommend changes to adapt them for agent building.

智能体上线后，负责人需要承担两项关键职责：

> Once the agent is live, the owners are responsible for two key things:

- **衡量智能体。**团队应对线上输出进行抽样 QA，并在每次变更（包括模型升级）时运行回归评测，同时针对漂移和单个案例成本设置告警。当审核人员发现智能体处理错误的案例时，应将其加入黄金数据集，以便下一次变更针对它进行测试。有了这套评测体系，团队就可以把模型升级当作一次例行变更，而不是一个专门的项目。
- **让智能体与 SOP 保持同步。**当某项流程发生变化时，应同步更新智能体的指令，以免智能体同时依据新旧两套指引开展工作。反过来也是一样：SME 在构建过程中做出的每项决策都应回写到 SOP 中，这样企业最终不仅能为智能体，也能为员工提供更清晰的流程规范。

> • **Measuring the agent.** They should run sampled QA on live output and regression evals on every change, including model upgrades, and set alerts on drift and on cost per case. When reviewers find a case the agent got wrong, add it to the golden dataset so the next change is tested against it. With the eval suite in place, the team can treat a model upgrade as a routine change rather than a project.
> • **Keeping the agent and the SOP in step.** When a procedure changes, update the agent's instructions at the same time, so the agent is not working from old and new guidance side by side. The same applies in reverse: each decision SMEs make during the build goes back into the SOP, so the enterprise ends up with sharper procedures for its people as well as for its agent.

#### 可重复的流程与智能体本身同样是有价值的产出

> A repeatable process is as valuable an output as the agent

生产环境中的智能体只是产出之一。其他产出包括：

> The production agent is just one output. The others are:

- 用例优先级排序检查点
- MCP 服务器
- Agent 运行时
- 评估套件
- 验收标准框架
- 运行手册
- 一支已经完整走过一轮循环、对智能体构建方法论有了更深理解的团队

> • Use case prioritization checkpoints
> • MCP servers
> • Agent runtime
> • Eval suite
> • Acceptance criteria framework
> • Runbooks
> • A team that has now been through the loop once and has a deeper understanding of the agent build methodology

经常有人问我们这需要多长时间。根据我们的经验，构建本身很少是耗时最长的环节。真正耗时的是环境搭建、系统访问权限、专家的时间安排、范围界定以及审批签字。

> We are often asked how long this takes. In our experience, the build itself is rarely the long pole. Environment setup, system access, expert availability, scope definition, and sign-off are.

团队可以通过以下方式缩短这一最耗时的环节：在启动前检查技术就绪情况，指定真正分配了时间的领域专家（SME），并事先与审批人就验收标准达成一致。

> Teams shorten this long pole by checking technical readiness before kickoff, naming SMEs with time actually allocated, and agreeing acceptance criteria with the approvers up front.

#### 其他资源

> Additional resources

- [构建高效的智能体](https://www.anthropic.com/research/building-effective-agents)：工作流与智能体，以及介于两者之间的模式。
- [规模化 Managed Agents：将“大脑”与“双手”解耦](https://www.anthropic.com/engineering/managed-agents)
- [自托管 Claude Managed Agents](https://platform.claude.com/docs/en/managed-agents/self-hosted)：如何在你自己的基础设施上运行 Claude Managed Agents。
- [Claude Agent SDK 概览](https://docs.claude.com/en/docs/agent-sdk/overview)
- [安全部署 AI 智能体](https://code.claude.com/docs/en/agent-sdk/secure-deployment)：如何对智能体进行沙箱隔离、管理凭据以及控制网络访问。
- [为智能体编写高效的工具](https://www.anthropic.com/engineering/writing-tools-for-agents)：如何设计智能体能够用好的工具。
- [定义成功标准并构建评估](https://docs.anthropic.com/en/docs/test-and-evaluate/define-success)：如何将验收标准转化为可供衡量的评估（evals）。
- [揭秘 AI 智能体的评估](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)

> • [Building effective agents](https://www.anthropic.com/research/building-effective-agents): workflows versus agents, and the patterns between them.
> • [Scaling Managed Agents: Decoupling the brain from the hands](https://www.anthropic.com/engineering/managed-agents)
> • [Self-hosted Claude Managed Agents](https://platform.claude.com/docs/en/managed-agents/self-hosted): how to run Claude Managed Agents on your own infrastructure.
> • [Claude Agent SDK overview](https://docs.claude.com/en/docs/agent-sdk/overview)
> • [Securely deploying AI agents](https://code.claude.com/docs/en/agent-sdk/secure-deployment): how to sandbox agents, manage credentials, and control network access.
> • [Writing effective tools for agents](https://www.anthropic.com/engineering/writing-tools-for-agents): how to design tools an agent can use well.
> • [Define success criteria and build evaluations](https://docs.anthropic.com/en/docs/test-and-evaluate/define-success): how to turn acceptance criteria into evals you can measure against.
> • [Demystifying evals for AI agents](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)

#### 致谢

> Acknowledgements

本文由 Abby Sticha 撰写，Giorgio Demarchi、Alex Paris、Garvan Doyle、Joe Sweeny、Alena Fedorenko 以及 Anthropic FDE 团队的其他成员亦有贡献。

> Written by Abby Sticha, with contributions from Giorgio Demarchi, Alex Paris, Garvan Doyle, Joe Sweeny, Alena Fedorenko, and the rest of Anthropic's FDE team.

## 术语对照

| 英文 | 中文 | 说明 |
|---|---|---|
| Forward Deployed Engineering (FDE) | 前沿部署工程 | 深入客户现场、协助其将技术方案落地到真实业务中的工程职能。 |
| Agent Requirement Document (ARD) | 智能体需求文档 | 类似产品需求文档，记录智能体的业务问题、范围、护栏、评估与治理要求。 |
| SOP (Standard Operating Procedure) | 标准作业程序 | 对某项工作具体执行步骤与决策逻辑的书面规范。 |
| DRI (Directly Responsible Individual) | 直接责任人 | 对某项决策或事项负最终责任并有权拍板的人。 |
| SME (Subject Matter Expert) | 领域专家 | 熟悉具体业务流程、负责审核智能体输出的专业人员。 |
| MCP server | MCP 服务器 | 基于模型上下文协议、将智能体连接到企业系统并提供工具的服务。 |
| Agent runtime | 智能体运行时 | 智能体及其工具执行所在的沙箱环境，需处理隔离、凭据和网络访问。 |
| Shadow mode | 影子模式 | 智能体在真实案例上与现有流程并行运行、但其输出不被实际采用的验证方式。 |
| Golden dataset | 黄金数据集 | 包含真实输入及其应有输出、用于衡量智能体表现的基准案例集。 |
| Hillclimbing | 爬坡式优化 | 针对固定评测集反复迭代智能体指令与组件以提升得分的过程。 |
| Grader | 评分器 | 依据代码规则或评分细则对智能体输出进行打分的评估组件。 |
| Holdout set | 留出集 | 不参与迭代优化、仅在发布前用于检验以防过拟合的测试用例集合。 |
| Human-in-the-loop | 人在回路 | 在高风险或不可逆操作处引入人工审核与确认的机制。 |
| Go/no-go decision | 上线/不上线决策 | 依据既定标准与证据判断是否正式上线的决策节点。 |
| Rollback trigger | 回滚触发条件 | 预先定义的、出现时即应撤回智能体部署的具体条件。 |
