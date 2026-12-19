# 防御者现在就该着手的七个安全项目

> Seven security projects for defenders to start now

> 来源：Claude Blog / Anthropic，2026-12-18
> 原文链接：https://claude.com/resources/articles/seven-security-projects-defenders-start-now
> 分类：网络安全 / 安全运营与防御体系建设

## 核心要点

- 攻击者可在约三个小时内从窃取一个开发者令牌发展到完全控制云环境，防御者应对事件的时间窗口已大幅缩短，因此需要尽早启动需要跨团队投入的长期安全项目。
- 应构建智能体可用的可观测性体系：将边缘设备、虚拟机监控程序、SaaS、构建系统和 AI 智能体的日志接入统一管道，规范化为通用模式，并为智能体提供源代码、资产清单和服务归属等上下文，同时为其分配独立身份并将日志内容视为不可信输入。
- 应由智能体持续维护一份完整、实时的资产全景图，记录每项资产的功能、负责人、所存数据及其连接关系，并保存带版本的离线备份、严格限制访问权限。
- 基础设施应具备韧性与灵活性：将不可变备份置于独立管理域、对服务间请求实施零信任式认证授权、默认拒绝出站流量，并通过基础设施即代码、短期凭据和预建应急开关实现快速替换与恢复。
- 缩短漏洞修补周期的关键在于改变流程而非要求员工加速，包括自动分派负责人、基于可利用性和可达性确定优先级、预先批准常规变更类别、建设自动化测试与快速回滚能力，并在实际运行系统上验证修复。
- 面向互联网系统的严重漏洞应在补丁发布后 24 小时内修补，对于尚无补丁可用的情况，应预先确定可在数小时内实施的缓解措施，并将供应商的修复时效写入合同。
- 应让 AI 安全审查成为每个拉取请求的必经环节，先以建议模式试运行并调优，再设为必需检查；同时在每个代码仓库中维护随代码变更同步更新的威胁模型。
- 事件响应计划应针对更快发生、相互交叠的事件进行设计，预先划定可自动执行、可由值班人员独自采取及需要升级的遏制措施，由智能体承担证据收集和时间线梳理，而重大决策仍由人负责。
- 应为响应工具失效做好准备，包括带外通信渠道、紧急访问账户和离线运行手册，并邀请法务、公关和高管参与包含多起并发事件及供应商被入侵场景的桌面推演。
- 向后量子密码学的迁移应尽快启动，先由智能体协助盘点应用、基础设施和供应商中的密码学使用情况，再按风险优先级推进，并朝加密敏捷性方向演进；完成迁移有赖于其他六个项目打下的基础。

## 正文

在[first post (opens in new tab)](https://claude.com/resources/articles/giving-defenders-the-advantage-in-the-ai-transition) in our series *Giving defenders the advantage, *we covered six steps defenders can take right away to find and close security gaps. Most of them are within a security team's reach in days or weeks. Now we’re sharing the work that requires more investment.

> In the [first post (opens in new tab)](https://claude.com/resources/articles/giving-defenders-the-advantage-in-the-ai-transition) in our series *Giving defenders the advantage, *we covered six steps defenders can take right away to find and close security gaps. Most of them are within a security team's reach in days or weeks. Now we’re sharing the work that requires more investment.

这些项目需要投入时间和预算，其中许多还需要获得安全团队以外其他团队的支持。它们都不是什么新想法，但真正发生变化的是：一旦出现问题，防御者所拥有的时间已大不相同。在我们 9 月发布的[威胁情报报告（在新标签页中打开）](https://www.anthropic.com/threat-intelligence-report-september-2026)中，我们描述了一起入侵事件：攻击者从窃取一个开发者令牌开始，仅用大约三个小时就获得了云环境的完全管理控制权。

> These projects take time and budget, and many need buy-in from teams beyond security. None of them are new ideas, but what has changed is how much time defenders have when something goes wrong. In our September [threat intelligence report (opens in new tab)](https://www.anthropic.com/threat-intelligence-report-september-2026), we described a compromise that went from one stolen developer token to full administrative control of a cloud environment in roughly three hours.

我们知道，大多数安全团队已经在全力修复漏洞，一份需要跨越多个季度的项目清单可能会让人望而生畏。根据我们的经验，过去常常让此类项目陷入停滞的大量工作，如今都可以交给 AI 来承担，我们会在下文各部分中具体指出。每个项目都有一个你现在就可以迈出的第一步，而且每个项目一旦落地，都会让日常工作变得更加轻松。

> We know most security teams are already deep in fixing vulnerabilities, and a list of multi-quarter projects may feel daunting. In our experience, AI can now take on much of the work that used to stall projects like these, and we point out where in the sections below. Each project has a first step you can take now, and each makes the routine work easier once it's in place.

#### 1. 构建智能体可以使用的可观测性

> 1. Build observability that agents can use

*第一步：挑选* *在事故发生后第一个小时内你需要解答的 10 个问题，并记录如今回答每个问题各需要多长时间。*

> *The first step: Pick* *the 10 questions you would need answered in the first hour of an incident, and time how long each takes today.*

这个身份在过去 30 天内访问过哪些资源？哪些主机与这个地址通信过？这项服务归谁所有，如果关停它，会有哪些东西出问题？

> What did this identity touch in the last 30 days? Which hosts talked to this address? Who owns this service, and what breaks if we turn it off?

在我们的[上一篇文章（在新标签页中打开）](https://claude.com/resources/articles/giving-defenders-the-advantage-in-the-ai-transition)中，我们建议集中收集日志、将日志保留远超 90 天的时间，并为智能体提供只读访问权限。更长期的工作则是让这些数据变得完整且易于访问。

> In our [previous post (opens in new tab)](https://claude.com/resources/articles/giving-defenders-the-advantage-in-the-ai-transition), we recommended collecting logs centrally, keeping them well beyond 90 days, and giving agents read-only access. The longer project is making that data complete and accessible.

Mandiant 报告称，攻击者会[刻意针对（在新标签页中打开）](https://cloud.google.com/blog/topics/threat-intelligence/m-trends-2026) VPN 和路由器等边缘及核心网络设备，而这些设备通常缺乏端点检测与响应（EDR）遥测。请将这些设备的日志，连同虚拟机监控程序、SaaS 应用、构建系统以及你自己的 AI 智能体的日志，一并接入同一条管道。

> Mandiant reports that attackers [deliberately target (opens in new tab)](https://cloud.google.com/blog/topics/threat-intelligence/m-trends-2026) edge and core network devices such as VPNs and routers, which typically lack endpoint detection and response (EDR) telemetry. Bring logs from those devices, along with hypervisors, SaaS applications, build systems, and your own AI agents, into the same pipeline.

接下来，要让数据易于理解和分析。在可能的情况下，将事件规范化为通用模式（例如 [OCSF（在新标签页中打开）](https://ocsf.io/)），同步时钟并以 UTC 记录事件，并为用户、主机和工作负载使用一致的标识符。记录每个字段的含义。智能体和新入职的分析师一样，可能会因为一个未加说明的字段而得出错误的结论。

> Then make the data easy to understand and analyze. When possible, normalize events to a common schema such as [OCSF (opens in new tab)](https://ocsf.io/), synchronize clocks and record events in UTC, and use consistent identifiers for users, hosts, and workloads. Document what each field means. An agent, like a new analyst, may draw the wrong conclusion from an undocumented field.

日志能告诉你发生了什么，却无法告诉你这件事是否重要。应让智能体能够读取分析师脑中掌握的那些上下文：源代码、资产清单、服务归属、网络拓扑、变更记录以及过往的事件报告。这些访问权限合在一起，对攻击者而言极具价值，因此应为每个智能体分配独立的身份，仅允许其访问所需的数据源，并将其从日志中读取的内容视为不可信输入。在 Anthropic，人类分析师可以用自然语言查询[所有安全关键日志（在新标签页中打开）](https://claude.com/resources/articles/how-anthropic-uses-claude-cybersecurity)，且每次调查都可审计，精确查明 Claude 检查过哪些内容。

> Logs say what happened, but not whether it matters. Give agents read access to the context analysts carry in their heads: source code, asset inventory, service ownership, network topology, change records, and past incident reports. That combined access would be valuable to an attacker, so give each agent its own identity, limit it to the sources it needs, and treat what it reads in logs as untrusted input. At Anthropic, human analysts can query [all security-critical logs (opens in new tab)](https://claude.com/resources/articles/how-anthropic-uses-claude-cybersecurity) in natural language, and each investigation can be audited for exactly what Claude examined.

请记住，日志本身也可能被入侵或篡改。对可观测性基础设施的保护力度，至少应与对最关键系统的保护力度相当；同时还要准备好备用方案，以应对其遭到入侵或变得不可信的情况。

> Remember that logs themselves can be compromised or altered. Protect your observability infrastructure at least as strongly as your most critical systems, and have backup plans for what happens if it’s compromised or becomes untrustworthy.

#### 2. 构建持续更新的资产全景图

> 2. Build an evergreen estate map

*第一步：从上周的告警中挑选 10 台主机、10 项服务或 10 个云账户，逐一在你的资产清单中查找。统计其中有多少项已被登记、有当前负责人、描述了* *该资产的功能，并标明了它们与哪些对象相连。*

> *The first step: Pick 10 hosts, services, or cloud accounts from last week's alerts and look each one up in your asset inventory. Count how many are listed, have a current owner, describe the* *asset’s function, and show what they connect to.*

许多资产清单不完整、已经过时，或者智能体难以访问。这会在遭受攻击时耗费时间：响应人员必须先弄清楚被攻陷的系统是什么、它能访问哪些资源，然后才能采取行动。如果响应人员事先就掌握了这些答案，就能更快地采取行动。

> Many asset inventories are incomplete, out of date, or not easily accessible by an agent. That costs time during an attack, when responders have to work out what a compromised system is and what it can reach before they can act. Responders who already have those answers can act much faster.

为了随时能给出这些答案，请建立一份完整且实时更新的资产清单。其中应包括攻击者可能攻击、可用来入侵或可用来在组织内部横向移动的一切资产。除服务器和工作站外，务必涵盖网络设备和运营技术（OT）设备。对于每项资产，记录它是什么、归谁负责、有何用途、存有哪些数据，以及它与其他一切资产如何连接。对于 OT，CISA 及其合作伙伴发布的[资产清单指南（在新标签页中打开）](https://www.ic3.gov/CSA/2025/250813.pdf)是一个很好的起点。

> To have those answers ready, build a complete, current map of your assets. Include anything an attacker could target, use to get in, or use to move laterally within your organization. Make sure to include network and operational technology (OT) devices as well as servers and workstations. For each asset, record what it is, who owns it, what it does, what data it holds, and how it connects to everything else. For OT, the [asset inventory guidance (opens in new tab)](https://www.ic3.gov/CSA/2025/250813.pdf) from CISA and its partners is a good place to start.

让智能体负责维护这张地图，使其始终保持最新，从而在环境变化时依然准确。它们可以整合来自云账户、身份提供商、EDR、网络扫描和代码仓库的数据，并将调查过程中获得的信息更新到地图中。

> Keep the map evergreen by having agents maintain it, so that it stays accurate as your environment changes. They can reconcile data from cloud accounts, identity providers, EDR, network scans, and code repositories, and update the map with what is learned during investigations.

你无需自建或采购复杂的系统。智能体可以创建这份映射图，并将其存储在你已有的基础设施上，例如云对象存储、git 仓库或数据库。如果你已经有资产清单系统，请确保它以足够的细节覆盖每一种资产类型，并且智能体可以访问。请在核心基础设施之外的地方保存一份带版本的映射图备份。务必保护好这份映射图，并限制哪些人和哪些系统可以读取它，因为它可能会为攻击者指明下一步的攻击方向。

> You don’t need to build or buy a complex system. An agent can create the map and store it on infrastructure you already have, such as a cloud object store, a git repository, or a database. If you already have an inventory system, make sure it covers every asset type in enough detail and is accessible to agents. Keep a versioned backup copy of the map in a place outside your core infrastructure. Secure the map and limit who and what can read it, because it could show an attacker where to go next.

#### 3. 设计具备韧性与灵活性的基础设施

> 3. Design infrastructure for resilience and flexibility

*第一步：选择一项关键服务，弄清楚在不使用生产环境身份提供商、也不使用任何可能被入侵者掌握的凭据的情况下，从零开始重建它需要多长时间。*

> *The first step: Choose one critical service and find out how long it takes to rebuild from scratch, without using your production identity provider or any credential an intruder could hold.*

总会有一些攻击得手，因此目标是限制入侵者能够深入的范围，并缩短你恢复所需的时间。

> Some attacks will get through, so the goal is to limit how far an intruder can go and how long it takes you to recover.

攻击者同样深谙此道。Mandiant 发现，勒索软件运营者正在[积极攻击（在新标签页中打开）](https://services.google.com/fh/files/misc/m-trends-2026-executive-edition-en.pdf)备份基础设施、身份服务和虚拟化管理平面。应将不可变备份置于独立的管理域中，并使用不依赖生产目录的凭据，同时定期测试完整恢复。

> Attackers understand this, too. Mandiant found ransomware operators [actively targeting (opens in new tab)](https://services.google.com/fh/files/misc/m-trends-2026-executive-edition-en.pdf) backup infrastructure, identity services, and virtualization management planes. Keep immutable backups in a separate administrative domain, with credentials that don't depend on your production directory, and test full restores on a schedule.

为了限制影响范围，我们[建议（在新标签页中打开）](https://claude.com/blog/preparing-your-security-program-for-ai-accelerated-offense)团队对服务之间的每一个请求都进行认证和授权，就像它来自互联网一样。按工作负载身份隔离服务，以网络分段作为兜底防线，并默认拒绝出站流量，使被攻陷的主机几乎无处发送数据。对你部署的智能体也要坚持同样的标准：为它们分配独立的身份、严格限定的权限，并将其置于沙箱之中。

> To limit the blast radius, we [recommend (opens in new tab)](https://claude.com/blog/preparing-your-security-program-for-ai-accelerated-offense) that teams authenticate and authorize every request between services as if it came from the internet. Isolate services by workload identity, with network segmentation as a backstop, and deny egress by default so that a compromised host has few places to send data. Hold the agents you deploy to the same standard, with their own identities, narrow permissions, and a sandbox.

灵活性与加固同样重要。如果你的基础设施以代码定义，并基于已知可信的镜像构建，那么在收集到调查所需的证据之后，你就可以直接替换可疑主机，而不必对其进行清理。如果凭据是短期有效的，并且轮换已经自动化，你就能迅速完成轮换。对于签名密钥、CA 根证书以及由第三方持有的机密，要单独制定计划。预先构建并测试你在紧急情况下会需要的各种开关，例如切断某个供应商的访问权限、禁用某项功能，或让某项服务以降级模式运行。

> Flexibility matters as much as hardening. If your infrastructure is defined in code and built from known-good images, you can replace a suspect host instead of cleaning it, once you’ve captured the evidence you need to investigate. If credentials are short-lived and rotation is automated, you can rotate quickly. Plan separately for signing keys, CA roots, and secrets held by third parties. Build and test the switches you would want in an emergency, such as cutting off a vendor's access, disabling a feature, or running a service in a degraded mode.

对于无法重建的遗留系统，应将其隔离、密切监控，并为替换定下日期。那些曾经因成本过高而难以立项的迁移，如今[值得重新考虑（在新标签页中打开）](https://claude.com/resources/articles/how-to-prepare-for-ai-driven-code-modernization-projects)，因为模型在阅读旧代码、为其编写文档、补写缺失的测试，以及确保迁移或重写通过测试等方面的效率越来越高。

> For legacy systems that can't be rebuilt, isolate them, monitor them closely, and put a date on their replacement. Migrations that were once too expensive to justify are [worth considering again (opens in new tab)](https://claude.com/resources/articles/how-to-prepare-for-ai-driven-code-modernization-projects), because models are increasingly efficient at reading old code, documenting it, writing the tests it lacks, and ensuring a migration or rewrite passes the tests.

#### 4. 缩短漏洞与补丁的处置周期

> 4. Shorten vulnerability and patch timelines

*第一步：选取你最近的 20 个严重漏洞，梳理从披露到在生产环境中完成经验证的修复之间，时间都花在了哪里。把实际投入工作的小时数，与等待负责人、审批、测试环境或维护窗口所耗费的天数区分开来。*

> *The first step: Take your last 20 critical vulnerabilities and map where the time went between disclosure and a verified fix in production. Separate the hours spent working from the days spent waiting for an owner, an approval, a test environment, or a maintenance window.*

在 Verizon 最新发布的[《数据泄露调查报告》（在新标签页中打开）](https://www.verizon.com/business/resources/T343/reports/2026-dbir-data-breach-investigations-report.pdf)中，2025 年各组织仅完全修复了其环境中发现的 CISA 已知被利用漏洞的 26%，低于前一年的 38%。完全解决的中位时间从 32 天增加到 43 天。我们在[Project Glasswing（在新标签页中打开）](https://www.anthropic.com/research/glasswing-initial-update)中也观察到了同样的压力：其进展受限于漏洞得到验证、披露和修补的速度。

> In Verizon's latest [Data Breach Investigations Report (opens in new tab)](https://www.verizon.com/business/resources/T343/reports/2026-dbir-data-breach-investigations-report.pdf), organizations fully remediated only 26% of the CISA Known Exploited Vulnerabilities found in their environments in 2025, down from 38% the year before. The median time to full resolution rose from 32 days to 43. We observed the same pressure in [Project Glasswing (opens in new tab)](https://www.anthropic.com/research/glasswing-initial-update), where progress was limited by how quickly vulnerabilities could be verified, disclosed, and patched.

![Flowchart: 60,727 candidate findings, 5,279 reported to maintainers, and 1,424 patched as of December 5, 2026.](https://assets.claude.com/d584c1f54d5e73898d7934ad7ac60cd8cc4d490d.png)

*截至 2026 年 12 月 5 日，Claude 模型已在开源软件中发现 60,727 个候选漏洞。Anthropic 已向维护者报告其中 5,279 个，已有 1,424 个得到修复。* *[来源（在新标签页中打开）](https://red.anthropic.com/2026/cvd/)。*

> *As of December 5, 2026, Claude models had surfaced 60,727 candidate vulnerabilities in open-source software. Anthropic had reported 5,279 of them to maintainers, and 1,424 had been patched.* *[Source (opens in new tab)](https://red.anthropic.com/2026/cvd/).*

我们建议在补丁发布后 24 小时内修补面向互联网系统中的严重漏洞，并在数天内修补其他已被利用或可被触达的漏洞。补丁并不是实现这一目标的唯一途径。正如我们在[上一篇文章（在新标签页中打开）](https://claude.com/resources/articles/giving-defenders-the-advantage-in-the-ai-transition)中所述，有时仅凭配置或安全态势的变更就能缓解漏洞。

> We recommend patching critical flaws in internet-facing systems within 24 hours of a patch’s release, and other exploited or reachable vulnerabilities within days. A patch isn't the only way to get there. As we described in our [previous post (opens in new tab)](https://claude.com/resources/articles/giving-defenders-the-advantage-in-the-ai-transition), a configuration or security posture change can sometimes mitigate a vulnerability on its own.

很少有组织能靠要求员工加快工作速度来实现这一目标。必须改变的是流程本身：

> Few organizations can get there by asking people to work faster. The process has to change:

- 为每一项资产和每一个代码仓库指定负责人，以便发现的问题能够自动分派。
- 应根据漏洞在你所在环境中的被利用情况和可达性来确定优先级，可参考 [EPSS（在新标签页中打开）](https://www.first.org/epss/)和 [SSVC（在新标签页中打开）](https://www.cisa.gov/resources-tools/resources/stakeholder-specific-vulnerability-categorization-ssvc)等输入，而不是仅依据 [CVSS（在新标签页中打开）](https://www.first.org/cvss/)评分。
- 就预先批准的变更类别达成一致，例如操作系统更新、依赖项的安全修复以及基础镜像重建，并允许这些变更直接发布，无需经过变更委员会等缓慢的流程。 
- 对于常规的依赖更新，应锁定版本，并在采用新版本前等待一段合理的时间，以免自动发布已被攻陷的软件包。升级前，使用软件成分分析（SCA）工具扫描依赖项中的已知风险。
- 投资建设自动化测试、金丝雀发布和快速回滚能力。团队之所以迟迟不愿打补丁，是因为担心引发故障，而解决这一问题的办法，就是让发现和撤销一个有问题的补丁变得低成本。我们在上文推荐的韧性建设工作在这里至关重要：如果你能够快速回滚或重建，就可以放心地让智能体发布更多补丁。
- 请在实际运行的系统上验证修复效果。工单已关闭并不能证明漏洞已经消除。

> • Assign every asset and repository an owner, so that findings route automatically.
> • Prioritize by exploitation and reachability in your environment, using inputs like [EPSS (opens in new tab)](https://www.first.org/epss/) and [SSVC (opens in new tab)](https://www.cisa.gov/resources-tools/resources/stakeholder-specific-vulnerability-categorization-ssvc), rather than by [CVSS (opens in new tab)](https://www.first.org/cvss/) score alone.
> • Agree on classes of change that are pre-approved, such as OS updates, security fixes to dependencies, and base image rebuilds, and let them ship without slow processes like change boards. 
> • For routine dependency updates, pin versions and wait a reasonable period of time before adopting a new release, so that you don’t automatically ship a compromised package. Use a Software Composition Analysis (SCA) tool to scan dependencies for known risks before upgrading.
> • Invest in automated tests, canary deployments, and fast rollback. Teams hesitate to patch because they fear an outage, and the way to fix that is to make a bad patch cheap to catch and undo. The resilience work we recommend above is vital here: if you can roll back or rebuild quickly, you can confidently let agents ship more patches.
> • Verify the fix on the running system. A closed ticket is not evidence that the vulnerability is gone.

AI 可以在每个阶段提供帮助：对发现的问题进行去重和验证、补写缺失的测试，并提出修复方案。先从低风险系统入手，衡量修复方案的有效率，再根据证据逐步扩大范围。

> AI can help at each stage, by deduplicating and validating findings, writing the missing tests, and proposing fixes. Start with low-risk systems, measure how often the fixes hold, and widen the scope as the evidence supports it.

![The defender's loop: a threat model and sandbox feed a cycle of discovery, verification, triage, and patching.](https://assets.claude.com/247c4574829e2a236980f8b5e585a5e326069ef1.png)

*一次性投入构建威胁模型和沙箱，即可支撑发现、验证、分诊和修补的循环往复。[来源（在新标签页中打开）](https://claude.com/resources/articles/using-llms-to-secure-source-code)。*

> *A one-time investment in a threat model and a sandbox supports a repeating cycle of discovery, verification, triage, and patching. [Source (opens in new tab)](https://claude.com/resources/articles/using-llms-to-secure-source-code).*

有时也会出现根本没有补丁可用的情况。VulnCheck 发现，在 2025 年首次被确认遭到利用的漏洞中，[近 29%（在新标签页中打开）](https://www.vulncheck.com/blog/state-of-exploitation-2026)在其 CVE 发布当天或之前就已遭到攻击。请提前确定哪些缓解措施可以在数小时内实施，无论是禁用某项功能、限制访问，还是让系统下线。询问你的供应商发布修复的速度有多快，并将答案写入合同。

> There will also be times when no patch exists. VulnCheck found that [nearly 29% (opens in new tab)](https://www.vulncheck.com/blog/state-of-exploitation-2026) of the vulnerabilities first known to be exploited in 2025 were under attack on or before the day their CVE was published. Decide ahead of time which mitigations you can apply within hours, whether that is disabling a feature, restricting access, or taking a system offline. Ask your vendors how quickly they ship fixes, and write the answer into your contracts.

#### 5. 对每一次变更都要求进行 AI 安全审查和威胁建模

> 5. Require AI security review and threat modeling on every change

*第一步：取你自己代码中最近发现的 10 个漏洞，让智能体对引入这些漏洞的拉取请求进行审查。*它能发现的漏洞数量，就说明了强制审查本可以避免多少这类工作。

> *The first step: Take the last 10 vulnerabilities found in your own code and run an agent's review against the pull requests that introduced them. *The number it catches shows how much of that work a required review could have prevented.

今年 4 月，我们建议[在 CI 中加入 AI 代码审查（在新标签页中打开）](https://claude.com/blog/preparing-your-security-program-for-ai-accelerated-offense)，并在出现高置信度安全问题时阻止合并。让智能体的安全审查成为每个拉取请求的必经环节，包括由其他智能体编写的拉取请求，并将基础设施即代码和流水线配置纳入审查范围。先在少数几个代码仓库上以建议模式运行，持续调优，直到开发者信任其发现结果，然后再将其设为必需检查，并提供一条有记录可查的例外处理路径。

> In April, we recommended [adding AI code review to CI (opens in new tab)](https://claude.com/blog/preparing-your-security-program-for-ai-accelerated-offense) and blocking merges on high-confidence security findings. Make an agent's security review mandatory on every pull request, including the ones other agents write, and include infrastructure as code and pipeline configuration. Run it in advisory mode on a few repositories first and tune it until developers trust the findings, then make it a required check with a logged path for exceptions.

在每个代码仓库中维护一份威胁模型，并在任何影响它的变更所在的同一个拉取请求中同步更新。许多团队只在设计阶段做一次威胁建模，随着代码不断变化，这份文档就会逐渐过时。如果你还没有威胁模型，[Claude Security 插件（在新标签页中打开）](https://claude.com/marketplace/plugins/claude-security)（测试版）可以读取你的代码，并为你起草一个版本供你审阅。

> Keep a threat model in each repository, and update it in the same pull request as any change that affects it. Many teams threat model once at design time, and the document goes stale as the code changes. If you don't have one yet, the [Claude Security plugin (opens in new tab)](https://claude.com/marketplace/plugins/claude-security) (beta) can read your code and draft a version for you to review.

智能体可以将每一项变更与该模型进行比对，标记出模型尚未覆盖的新入口点、数据流、依赖项或信任边界，然后起草更新内容供作者审批。一个保持最新的威胁模型还能为负责审查的智能体提供上下文，帮助其判断哪些发现是重要的。

> An agent can compare each change against the model and flag a new entry point, data flow, dependency, or trust boundary that it doesn't cover, then draft the update for the author to approve. A current threat model also gives the reviewing agent the context to tell which findings matter.

#### 6. 为更快发生、相互交叠的事件做好规划

> 6. Plan for faster, overlapping incidents

*第一步：列出* *事件响应计划中需要人工执行的步骤。针对每一步，思考它能否提前决定、委派给值班人员，或者由智能体预先准备好，让人只需批准或驳回即可。*

> *The first step: List the steps* *in your incident response plan that need a person to act. For each one, ask whether it could be decided in advance, delegated to whoever is on call, or prepared by an agent so that a person only has to approve or reject it.*

许多预案都假定一次只会发生一起事件，并且有一两天的时间来组织应对。在 Palo Alto Networks Unit 42 调查的案例中，[最快的四分之一案例（在新标签页中打开）](https://www.paloaltonetworks.com/resources/research/unit-42-incident-response-report)里，攻击者从初始访问到数据外泄仅用了 72 分钟。CrowdStrike 发现，2025 年犯罪入侵者从最先攻陷的系统横向移动到另一系统[平均耗时 29 分钟（在新标签页中打开）](https://www.crowdstrike.com/en-us/press-releases/2026-crowdstrike-global-threat-report/)，最快的仅需 27 秒。一条低严重性告警，可能在还没有人打开工单之前就已演变成严重事件。

> Many plans assume one incident at a time and a day or two to get organized. In the [fastest quarter of cases (opens in new tab)](https://www.paloaltonetworks.com/resources/research/unit-42-incident-response-report) investigated by Palo Alto Networks Unit 42, attackers went from initial access to data exfiltration in 72 minutes. CrowdStrike found that criminal intruders took [29 minutes on average (opens in new tab)](https://www.crowdstrike.com/en-us/press-releases/2026-crowdstrike-global-threat-report/) in 2025 to move from the first system they compromised to another, and the fastest took 27 seconds. A low-severity alert can become a serious incident before anyone has opened the ticket.

预先确定并记录哪些遏制措施可以自动执行、哪些可由值班响应人员独自采取、哪些需要升级处理。撤销会话或隔离笔记本电脑很容易撤回，适合实现自动化。关停创收系统则是一项业务决策，应由业务方在事件发生之前做出，并记录相应的阈值。

> Decide and document which containment actions can run automatically, which the on-call responder can take alone, and which need an escalation. Revoking a session or isolating a laptop is easy to reverse and is a good candidate for automation. Shutting down a revenue system is a business decision, and the business should make it before the incident, with the thresholds recorded.

尽可能提前做好准备，确保这对高管来说是一个容易做出的决定，而不需要进一步斟酌。智能体非常适合收集证据、梳理时间线和起草更新。但重大的遏制决策、信息披露以及对客户的沟通内容，仍应由人来负责。

> Do what you can in advance to make sure this is an easy call for an executive, rather than requiring further deliberation. Agents are well suited to gathering evidence, building timelines, and drafting updates. People should still own the major containment calls, disclosure, and what you tell customers.

要为响应所依赖的工具失效做好准备。建立带外通信渠道、紧急访问（break-glass）账户，并准备好运行手册和联系人名单的离线副本。提前与事件响应公司和外部法律顾问签订服务协议，并清楚掌握各项通报时限。如果 AI 是你响应流程的一部分，请确认它已获准处理事件数据，并立即在 Anthropic 的网络安全验证计划（Cyber Verification Program）中申请[防御访问权限（在新标签页中打开）](https://www.anthropic.com/news/cyber-verification-program)。

> Plan for losing the tools you respond with. Set up out-of-band communications, break-glass accounts, and offline copies of your runbooks and contact lists. Put retainers in place with an incident response firm and outside counsel, and know your notification deadlines. If AI is part of your response, confirm that it is approved for incident data and apply for [Defense Access (opens in new tab)](https://www.anthropic.com/news/cyber-verification-program) in Anthropic’s Cyber Verification Program now.

与参与事件响应的关键人员一起开展演练。在之前的一份指南中，我们建议进行一次[同一周内发生五起事件（在新标签页中打开）](https://claude.com/blog/preparing-your-security-program-for-ai-accelerated-offense)的桌面推演，我们至今仍认为这是合适的演练方式。请让法务、公关传播部门以及需要做出艰难决策的高管参与其中，并加入一个关键供应商或你的身份提供商遭到入侵的场景。[CISA 的桌面推演资料包（在新标签页中打开）](https://www.cisa.gov/resources-tools/services/cisa-tabletop-exercise-packages)和 [NIST SP 800-61 Rev. 3（在新标签页中打开）](https://csrc.nist.gov/pubs/sp/800/61/r3/final)都是很好的起点。

> Hold a practice exercise with the key personnel involved in incident response. In an earlier guide, we suggested a tabletop with [five incidents in the same week (opens in new tab)](https://claude.com/blog/preparing-your-security-program-for-ai-accelerated-offense), and we still think it's the right exercise. Include legal, communications, and the executives who would have to make the hard calls, and add a scenario where a key supplier or your identity provider is the one compromised. [CISA's tabletop packages (opens in new tab)](https://www.cisa.gov/resources-tools/services/cisa-tabletop-exercise-packages) and [NIST SP 800-61 Rev. 3 (opens in new tab)](https://csrc.nist.gov/pubs/sp/800/61/r3/final) are good places to start.

#### 7. 加快向后量子密码学迁移

> 7. Accelerate the move to post-quantum cryptography

*第一步：为你的后量子密码学（PQC）**迁移指定负责人并启动资产清点，同时涵盖密钥交换和签名。*

> *The first step: Name an owner for your post-quantum cryptography (PQC)* *migration and start the inventory, covering both key exchange and signatures.*

本月早些时候，美国政府敦促各组织尽快迁移到 NIST 的后量子标准，我们与业内其他机构一道[大力支持（在新标签页中打开）](https://www.anthropic.com/news/joint-statement-post-quantum-cryptography)这一指导意见。我们[与 OpenAI 的联合声明（在新标签页中打开）](https://www.anthropic.com/news/joint-statement-cryptography)提供了更多背景信息，其中包括我们计划将自身的迁移工作提前到 2027 年上半年完成，关键系统则会更早完成。

> Earlier this month, the US government urged organizations to move to NIST's post-quantum standards as soon as possible, and we joined others in the industry in [strongly supporting (opens in new tab)](https://www.anthropic.com/news/joint-statement-post-quantum-cryptography) that guidance. Our [joint statement with OpenAI (opens in new tab)](https://www.anthropic.com/news/joint-statement-cryptography) has more background, including our plan to move our own migration up to the first half of 2027, with critical systems finishing earlier.

[美国国家安全局（NSA）的指南（在新标签页中打开）](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/)是为国家安全系统编写的，但对任何安全团队而言都是一个很好的起点。首先，盘点你在应用程序、基础设施和供应商中使用密码学的所有位置，然后评估风险、确定优先级并实施变更。智能体可以承担大部分搜索工作，通过扫描代码和配置来查找密码库、算法和证书，并且能够随着系统的变化持续更新这份清单。

> The [NSA's guidance (opens in new tab)](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/) is written for National Security Systems, but it is a good starting point for any security team. Start with an inventory of where you use cryptography across your applications, infrastructure, and suppliers, then assess the risk, prioritize, and make changes. Agents can do much of the searching by scanning code and configurations for cryptographic libraries, algorithms, and certificates, and they can keep the inventory current as your systems change.

NIST 关于[加密敏捷性（在新标签页中打开）](https://csrc.nist.gov/pubs/cswp/39/upd1/considerations-for-achieving-crypto-agility/final)的论文介绍了如何着手过渡到无需大规模返工即可替换算法的系统，这是个好主意。你的大部分密码学组件存在于你购买的产品中，因此也要向供应商询问他们的时间表。

> NIST's paper on [crypto agility (opens in new tab)](https://csrc.nist.gov/pubs/cswp/39/upd1/considerations-for-achieving-crypto-agility/final) covers how to approach a transition to systems that can swap algorithms without major rework, which is a good idea. Much of your cryptography lives in products you buy, so ask your vendors for their timelines as well.

这项工作依赖于本文中的其他项目。完善的资产清单、自动化的证书与密钥轮换，以及快速且安全的生产上线路径，都能缩短迁移周期。

> This work depends on the other projects in this post. A good inventory, automated certificate and key rotation, and a fast, safe path to production all make the migration shorter.

#### 现在就启动这些

> Kick these off now

所有这些项目都需要时间，这正是现在就要启动它们的原因。为每个项目指定一名负责人、一项预算条目和一个需要跟踪的指标：

> All of these projects will take time, which is the reason to start them now. Give each one a named owner, a budget line, and a metric to track:

1. **可观测性：**回答你那 10 个事故问题需要多长时间。
2. **资产地图：**拥有已验证负责人且近期有更新的资产所占比例。
3. **韧性：**从零开始重建一项关键服务所需的时间。
4. **补丁修复：**从漏洞披露到修复方案在生产环境中经验证生效的中位时间。
5. **安全审查：**要求必须经过智能体审查且具备最新威胁模型的代码仓库所占比例。
6. **事件响应：**在你最近一次真实事件或实战演练中，从首次告警到完成遏制所用的时间。
7. **PQC：**已纳入密码资产清单的系统所占比例。

> 1\. **Observability: **how long it takes to answer your 10 incident questions.
> 2\. **Estate map:** the share of assets with a verified owner and a recent update.
> 3\. **Resilience:** how long it takes to rebuild a critical service from scratch.
> 4\. **Patching:** the median time from disclosure to a verified fix in production.
> 5\. **Security review:** the share of repositories with a required agent review and a current threat model.
> 6\. **Incident response:** the time from first alert to containment in your last real incident or live exercise.
> 7\. **PQC:** the share of your systems covered by a cryptographic inventory.

衡量你目前所处的位置，即使这些数字可能不尽如人意，也要把结果与你的领导层和董事会分享。在申请预算时，你自己的基线数据通常是最有力的证据。

> Measure where you stand today, even if you won’t like the numbers, and share the results with your leadership and board. Your own baseline is usually the most useful evidence in a budget request.

我们依然乐观地认为，从长远来看，AI 将[有利于防御方（在新标签页中打开）](https://www.anthropic.com/news/anthropic-cyber-mission)。智能体能发挥多大作用，取决于它们能获取哪些数据，以及你能否安全地发布变更；这七个项目正致力于同时改进这两方面。

> We remain optimistic that AI will [favor defense (opens in new tab)](https://www.anthropic.com/news/anthropic-cyber-mission) in the long run. How much agents can help depends on the data they can reach and how safely you can ship changes, and these seven projects aim to improve both.

*我们希望了解您在所在组织中做过哪些尝试、哪些有效哪些无效，以及您在哪些方面仍需要支持。请联系您的客户团队，或发送邮件至 [cyber-defenders@anthropic.com](mailto:cyber-defenders@anthropic.com)。*

> *We'd like to hear what you've tried in your organization, what has and hasn't worked, and where you still need support. Reach out to your account team or write to us at [cyber-defenders@anthropic.com](mailto:cyber-defenders@anthropic.com).*

## 术语对照

| 英文 | 中文 | 说明 |
|---|---|---|
| Observability | 可观测性 | 通过日志、指标和追踪等数据理解系统内部状态与行为的能力。 |
| EDR (Endpoint Detection and Response) | 端点检测与响应 | 在终端设备上持续监控、检测并响应威胁的安全技术。 |
| OCSF (Open Cybersecurity Schema Framework) | 开放网络安全模式框架 | 用于统一安全事件数据格式的开源通用模式标准。 |
| Lateral Movement | 横向移动 | 攻击者在攻陷初始系统后向网络内其他系统扩散的行为。 |
| Operational Technology (OT) | 运营技术 | 用于监控和控制工业设备、物理流程的硬件与软件系统。 |
| Immutable Backup | 不可变备份 | 写入后在保留期内无法被修改或删除的备份，用于抵御勒索软件等破坏。 |
| Infrastructure as Code (IaC) | 基础设施即代码 | 以代码形式定义和管理基础设施配置，使其可版本化、可重复构建。 |
| EPSS (Exploit Prediction Scoring System) | 漏洞利用预测评分系统 | 估计某个漏洞在未来一段时间内被实际利用概率的评分模型。 |
| SSVC (Stakeholder-Specific Vulnerability Categorization) | 利益相关方特定漏洞分类 | 基于决策树、结合具体环境和利益相关方来确定漏洞处置优先级的方法。 |
| CVSS (Common Vulnerability Scoring System) | 通用漏洞评分系统 | 用于评估漏洞技术严重程度的标准化评分体系。 |
| Software Composition Analysis (SCA) | 软件成分分析 | 识别软件中第三方和开源组件及其已知风险的分析技术。 |
| Canary Release | 金丝雀发布 | 先向一小部分用户或系统发布变更以验证稳定性，再逐步全面推广的发布方式。 |
| Threat Modeling | 威胁建模 | 系统化识别系统入口点、数据流和信任边界并分析潜在威胁的过程。 |
| Break-glass Account | 紧急访问账户 | 仅在常规访问机制失效等紧急情况下启用的高权限备用账户。 |
| Post-Quantum Cryptography (PQC) | 后量子密码学 | 能够抵御量子计算机攻击的密码算法体系。 |
| Crypto Agility | 加密敏捷性 | 系统无需大规模返工即可替换密码算法的能力。 |
