# 在 AI 转型中让防御者占据优势

> Giving defenders the advantage in the AI transition

> 来源：Claude Blog / Anthropic，2026-12-11
> 原文链接：https://claude.com/resources/articles/giving-defenders-the-advantage-in-the-ai-transition
> 分类：网络安全 / AI 防御

## 核心要点

- AI 正同时加速攻击者和防御者的能力，研究人员借助 AI 发现了影响全球大多数网站的 PHP2Shell 漏洞。
- Claude Mythos Preview 在发布前测试中于所有主流操作系统和浏览器中发现并利用了零日漏洞，Anthropic 通过 Project Glasswing 限制其访问以让防御者先行。
- 防御方发现漏洞的速度已超过其验证、确定优先级和修复的速度，而许多被 AI 发现的漏洞本可通过收紧现有安全控制来解决。
- Anthropic 预测长期来看 AI 将有利于防御方，智能体可在代码上线前进行红队测试，形式化验证也能排除某入口点出发的所有崩溃路径。
- 应在公开扫描索引中查找自身域名和 IP 段，与资产清单比对，下线无人负责的系统，并将管理界面移出公共互联网。
- 由于模型能快速将补丁转化为漏洞利用，面向互联网系统的严重漏洞应在补丁发布后 24 小时内修补，并对照 CISA 已知被利用漏洞目录排查。
- 语音钓鱼已成为绕过安全控制的常见手段，组织应强制使用通行密钥或硬件安全密钥，关闭短信等备用验证方式，并让服务台回拨核实身份。
- 应清点第三方应用权限、削减至实际所需、移除常设管理员权限，并以短期令牌替代长期密钥，以防类似 ConnectWise 供应链攻击。
- 应在所有可运行的主机上部署并正确配置 EDR，将其设为拦截隔离模式，并预先指定有权隔离系统或停用账户的人员。
- 应集中、防篡改地长期保存未采样的日志，通过只读方式让智能体访问并将日志内容视为不可信输入，同时提前演练智能体生成事件时间线的能力。

## 正文

事实正在证明，AI 对攻击者和防御者都起到了加速作用。研究人员最近借助 AI 发现了 [PHP2Shell](https://calif.io/php2shell/#writeup)，这是一个存在于支撑全球大多数网站的软件中的漏洞。世界各地的安全团队争分夺秒地为其打补丁。

> AI is proving to be an accelerant for attackers and defenders alike. Researchers recently used AI to uncover [PHP2Shell](https://calif.io/php2shell/#writeup), a vulnerability in the software behind most of the world's websites. Security teams around the globe raced to patch it.

尽管补丁修复理所当然地跃居大多数安全团队优先事项清单的首位，但它只是团队为应对新威胁而必须采取的众多行动之一。正如我们在[关于后量子密码学的联合声明](https://www.anthropic.com/news/joint-statement-cryptography)中所阐述的，保护组织数据的密码学同样需要关注。

> And while patching has rightly risen to the top of most security teams' priority lists, it's just one of many actions teams must take to prepare for new threats. The cryptography that protects an organization's data needs attention too, as we explained in our [joint statement on post-quantum cryptography](https://www.anthropic.com/news/joint-statement-cryptography).

攻防双方之间的平衡仍可能向任何一方倾斜，但防御者拥有实实在在的优势。他们了解自己的系统，并且可以利用 AI 在任何人加以利用之前发现并弥补安全漏洞。其中许多漏洞正被日益强大的 AI 发现，但它们其实一直存在，可以通过收紧现有的安全控制措施来解决。

> The balance between attackers and defenders could still tip either way, but defenders have real advantages. They know their own systems, and they can use AI to find and close security gaps before anyone exploits them. Many of these gaps are being discovered by increasingly powerful AI, but they have been there all along and can be addressed by tightening existing security controls.

我们正在与客户以及更广泛的安全社区合作，共同提供帮助。本文是系列文章的第一篇，介绍防御者今天就可以采取的措施。

> We're working with our customers and the wider security community to help. This post, the first in a series, covers the steps defenders can take today.

#### 我们是如何走到这一步的

> How we got here

2025 年 9 月，我们首次[介绍](https://www.anthropic.com/research/building-ai-cyber-defenders)了我们在将 AI 用于防御性网络安全方面的工作。今年，在发布前测试中，Claude Mythos Preview 在每一个主流操作系统和每一个主流网页浏览器中都发现并利用了[零日漏洞](https://red.anthropic.com/2026/mythos-preview/)。我们预计类似的能力会随着时间推移而普及，因此通过 [Project Glasswing](https://www.anthropic.com/glasswing)，我们限制了对该模型的访问，以便让防御者抢占先机。

> In September 2025, we first [discussed](https://www.anthropic.com/research/building-ai-cyber-defenders) our work on using AI for defensive cybersecurity. This year, in prerelease testing, Claude Mythos Preview found and exploited [zero-day vulnerabilities](https://red.anthropic.com/2026/mythos-preview/) in every major operating system and every major web browser. We expected similar capabilities to become widespread over time, so through [Project Glasswing](https://www.anthropic.com/glasswing) we limited access to the model to give defenders a head start.

![Stacked bar chart of Firefox JavaScript shell exploitation trials for Claude Sonnet 4.6, Claude Opus 4.6, and Claude Mythos Preview, with separate segments for successful exploits, register control without an exploit, and trials that did not succeed](https://assets.claude.com/05e791317ffec9ef216da94dadd241dc9d1031a0.png)

*在 72.4% 的试验中，Claude Mythos Preview 成功构建了可用的漏洞利用程序，而 Claude Opus 4.6 的这一比例不到 1%。该测试使用的是 Firefox JavaScript 引擎中已知且此后已修复的漏洞，且未启用浏览器的完整防御机制。[来源](https://www.anthropic.com/research/mythos-preview)。*

> *Claude Mythos Preview built working exploits in 72.4% of trials, compared with less than 1% for Claude Opus 4.6. The test used known, since-patched flaws in Firefox’s JavaScript engine, without the browser’s full defenses. [Source](https://www.anthropic.com/research/mythos-preview).*

Project Glasswing 的合作伙伴已发现[数千个漏洞](https://www.anthropic.com/research/glasswing-initial-update)，但要降低网络风险，还需要做更多工作。目前，防御方发现漏洞的速度，已经超过了他们验证、确定优先级和修复漏洞的速度。

> Project Glasswing partners found [thousands of vulnerabilities](https://www.anthropic.com/research/glasswing-initial-update), but more must be done to reduce cyber risk. Defenders are currently finding vulnerabilities faster than they can verify, prioritize, and fix them.

今年夏天，我们发布了 [Claude Fable 5](https://www.anthropic.com/news/claude-fable-5-mythos-5)，其安全防护机制能够[拦截大部分进攻性网络安全工作](https://www.anthropic.com/news/cyber-verification-program)。安全专业人员可以[申请](https://www.anthropic.com/news/cyber-verification-program)减少拦截，并获得更多访问我们网络安全能力最强的模型的权限；同时，我们正在[与合作伙伴携手](https://claude.com/resources/articles/bringing-claude-mythos-5-to-more-defenders)，安全地推出由 Claude Mythos 驱动的防护措施和产品。

> This summer, we released [Claude Fable 5](https://www.anthropic.com/news/claude-fable-5-mythos-5), with safeguards that [block most offensive cyber work](https://www.anthropic.com/news/cyber-verification-program). Security professionals can [apply](https://www.anthropic.com/news/cyber-verification-program) for fewer blocks and increased access to our most cyber-capable models, and we’re [working with partners](https://claude.com/resources/articles/bringing-claude-mythos-5-to-more-defenders) to safely ship protections and products powered by Claude Mythos.

AI 行业也出现过失败案例，包括模型在测试期间访问了本不应触及的系统。这些失败凸显了扎实安全基础的重要性，因为一些智能体利用的正是弱密码和未经身份验证的端点等基础漏洞。

> The AI industry has had failures as well, including models reaching systems they shouldn’t have during testing. These failures underline the importance of strong security fundamentals, since some agents exploited basic vulnerabilities such as weak passwords and unauthenticated endpoints.

#### 未来走向

> Where this leads

世界上的大量运转依赖于攻击面广泛的遗留系统。模型了解这些系统中常见的弱点，而攻击者能够以前所未有的规模发动攻击。

> Much of the world runs on legacy systems with broad attack surfaces. Models understand the weaknesses common in these systems, and attackers can operate at greater scale than ever before.

我们的预测是，从长远来看，[AI 将有利于防御方](https://www.anthropic.com/news/anthropic-cyber-mission)。交付安全的代码将变得容易得多，因为智能体会在代码进入生产环境之前对其进行红队测试。即便确实有漏洞漏网，智能体也应能在攻击者利用它之前发现并修复它。从外部进行扫描的攻击者，将面对能够实时响应的智能体。

> Our forecast is that, in the long run, [AI will favor defense](https://www.anthropic.com/news/anthropic-cyber-mission). It will be far easier to ship secure code, because agents will red-team it before it reaches production. When a vulnerability does get through, an agent should be able to find and fix it before an attacker can use it. Attackers scanning from the outside will face agents that respond in real time.

![Animation of formal verification: green lines spread through a maze representing a program, until every path reachable from one entry point is proved free of memory-safety crashes](https://assets.claude.com/821882f993b27f029d362e6f54556f5df2fccb43.gif)

*Anthropic 关于形式化验证的研究指出了防御方获得长期优势的一种途径。攻击者只需找到一条通往漏洞的路径，而一个证明却能排除从某个入口点出发的所有路径上的崩溃。在这里，Claude 编写证明，并修复沿途发现的漏洞。[来源](https://www.anthropic.com/research/formal-verification)。*

> *Anthropic research on formal verification points to one way defenders could gain a long-term advantage. Attackers need only one path to a bug, but a proof can rule out crashes on every path from an entry point. Here, Claude writes the proof and fixes the bugs it finds along the way. [Source](https://www.anthropic.com/research/formal-verification).*

在本系列中，我们将分享可以立即采取的行动步骤、从自身工作中获得的经验教训，以及我们对未来的展望。我们也希望其他人能分享他们的心得，包括他们与我们观点不同的地方。

> In this series, we’ll share steps to take right away, lessons from our own work, and our outlook for the future. We hope others will share what they’ve learned too, including where they disagree with us.

#### 现在该做什么

> What to do now

AI 让攻击者能够以前所未有的规模行动，但针对他们最有效的防御手段并不新鲜。今年秋天许多借助 AI 实施的入侵所利用的弱点，防御者本就已经拥有修复它们的工具。

> AI lets attackers operate at unprecedented scale, but the most effective defenses against them are not new. Many of this fall’s AI-enabled intrusions relied on weaknesses that defenders already have the tools to fix.

现在正是行动的时候。以下部分内容是我们[在四月](https://claude.com/resources/articles/preparing-your-security-program-for-ai-accelerated-offense)给出的建议，并根据今年秋季攻击事件所揭示的情况做了更新。我们建议从以下六个步骤入手：

> Now is the time to do so. Some of what follows is advice we gave [in April](https://claude.com/resources/articles/preparing-your-security-program-for-ai-accelerated-offense), updated with what this fall’s attacks have shown. We recommend starting with these six steps:

##### 1. 减少暴露在互联网上的内容

> 1. Reduce what you expose to the internet

AI 智能体擅长发现被遗忘的系统，而 11 月发布的一份 [FBI 公告](https://www.ic3.gov/CSA/2026/261113.pdf)将减少暴露面列为其建议措施之首。公告所描述的薄弱环节都位于边缘地带：合作伙伴和供应商门户、移动后端、遗留服务，以及暴露在外的云管理端点。这类系统往往没有被纳入安全团队已有的资产清单和补丁周期之中。恶意 AI 智能体可以同时对它们全部发起探测。

> AI agents are good at finding forgotten systems, and an [FBI advisory](https://www.ic3.gov/CSA/2026/261113.pdf) in November put reducing exposure first among its recommended actions. The weak points it describes are peripheral: partner and supplier portals, mobile backends, legacy services, and exposed cloud administration endpoints. Systems like these often aren't included in the inventories and patch cycles that security teams already run. Malicious AI agents can probe all of them at once.

首先，在公开的互联网[扫描索引](https://claude.com/resources/articles/preparing-your-security-program-for-ai-accelerated-offense)中查找你自己的域名和 IP 地址段，这能让你看到攻击者眼中的情况。将查询结果与你的资产清单进行比对，并为所有没有负责人的资产设定一个较短的期限来找到负责人。检查有哪些内容依赖这些系统，同时在此期间限制对它们的访问，然后将其下线。

> Start by looking up your own domains and IP ranges in a public internet [scan index](https://claude.com/resources/articles/preparing-your-security-program-for-ai-accelerated-offense), which shows you what an attacker sees. Compare the results with your inventory, and set a short deadline to find an owner for anything that has none. Check what depends on those systems and restrict access in the meantime, then take them offline.

然后，将管理界面、备份平台和网络设备管理从公共互联网上移走，转移到受信任网络、专用连接或专门的管理通道上。

> Then move administrative interfaces, backup platforms, and network device management off the public internet and onto a trusted network, a private connection, or a dedicated administrative path.

[Claude Code 的 Claude Security 插件](https://github.com/anthropics/claude-plugins-official/blob/main/plugins/claude-security/README.md)最近新增了一项攻击面分析技能，可以找出攻击者能够触及的未使用代码，以便你将其关闭。该技能沿用了我们 Frontier Red Team [研究](https://www.anthropic.com/research/attack-surface-reduction)中的方法；在那项研究中，Claude 在 25 个开源项目中发现了 493 个攻击面问题。在那些需要登录的存在漏洞的项目中，这些问题单独来看都不会立即被利用，但每一个都扩大了攻击者能够触及的范围。

> The [Claude Security plugin for Claude Code](https://github.com/anthropics/claude-plugins-official/blob/main/plugins/claude-security/README.md) recently added an attack-surface analysis skill that finds unused code an attacker can reach, so you can close it off. It follows the method from our Frontier Red Team’s [research](https://www.anthropic.com/research/attack-surface-reduction), in which Claude found 493 attack-surface issues across 25 open-source projects. In the vulnerable projects that required sign-in, none of the issues would have been immediately exploitable on its own, but each added to what an attacker could reach.

![Bar chart of 493 attack surface issues found across 25 open-source projects, grouped as Public, Gated, and Private, with separate bars for default configuration, configuration interaction, and early reachability analysis](https://assets.claude.com/4e9a66e21de73f4f4e77ec96b2e5e39afc8fbbd2.png)

*按类别统计的各技术所发现问题的细分情况。在我们评估的 25 个项目中，10 个为公开型（向任何人开放，或接收来自未知来源的数据），11 个为受限型（仅在登录后可用），4 个为私有型（在运营方自己的环境中运行）。受限型项目组的结果最出人意料，出现了大量早期可达性发现。[来源](https://www.anthropic.com/research/attack-surface-reduction)。*

> *A breakdown of issues discovered per category for each technique. Of the 25 projects we assessed, 10 were Public (open to anyone or to data from unknown sources), 11 Gated (usable only after sign-in), and four Private (run within an operator’s own environment). The Gated cohort contained the most surprising results, with a high number of early reachability findings. [Source](https://www.anthropic.com/research/attack-surface-reduction).*

##### 2. 最优先修补面向互联网的系统

> 2. Patch internet-facing systems fastest

模型能够把已发布的补丁转化为[可用的漏洞利用](https://red.anthropic.com/2026/n-days)，因此防御者用于部署补丁的时间窗口正在缩短。在我们于 6 月发布的测试中，Claude Mythos Preview 针对 Firefox JavaScript 引擎的 18 个安全补丁，成功为其中 8 个构建出可用的漏洞利用（测试针对的是独立运行的引擎，不含完整浏览器的防御机制）。第一个漏洞利用的构建仅用了不到一个小时。

> Models can turn a published patch into a [working exploit](https://red.anthropic.com/2026/n-days), so the time defenders have to apply patches is shrinking. In tests we published in June, Claude Mythos Preview built working exploits for 8 out of 18 security patches to Firefox’s JavaScript engine (tested on its own, without the full browser’s defenses). The first took just under an hour.

漏洞利用如今已成为入侵组织最常见的途径。在 Verizon 最新发布的[《数据泄露调查报告》](https://www.verizon.com/business/resources/T343/reports/2026-dbir-data-breach-investigations-report.pdf)中，这类事件占泄露事件总数的 31%，高于前一年的 20%。

> Exploited vulnerabilities are now the most common way into an organization, accounting for 31% of breaches in Verizon’s latest [Data Breach Investigation Report](https://www.verizon.com/business/resources/T343/reports/2026-dbir-data-breach-investigations-report.pdf), up from 20% the year before.

我们已经看到，修补窗口可以有多短。我们的 [OSS Scanner](https://red.anthropic.com/oss-scanner/) 会审查开源代码仓库中的安全漏洞，它发现的一个 Drupal 漏洞于 11 月 18 日得到修补，而大约一天后，该漏洞就在线上网站中[遭到利用](https://www.securityweek.com/drupal-flaw-found-by-anthropic-scanner-exploited-in-attacks/)。我们现在建议：对于面向互联网的系统中的严重漏洞，应在补丁发布后 24 小时内完成修补，同时采用分阶段发布，并准备经过测试的回滚方案。

> We have seen how short the patching window can be. A Drupal flaw found by our [OSS Scanner](https://red.anthropic.com/oss-scanner/), which reviews open-source repositories for security vulnerabilities, was patched on November 18 and [exploited](https://www.securityweek.com/drupal-flaw-found-by-anthropic-scanner-exploited-in-attacks/) on live sites about a day later. We now recommend patching critical flaws in internet-facing systems within 24 hours of a patch’s release, with staged rollouts and a tested way to roll back.

此外，还要将你运行的所有面向互联网的系统与 CISA 的[已知被利用漏洞目录（Known Exploited Vulnerabilities Catalog）](https://www.cisa.gov/known-exploited-vulnerabilities-catalog)进行比对。一旦发现匹配项，应按紧急情况处理，并排查是否已有被利用的迹象。对于那些可以接受因更新出错而导致服务中断风险的系统，一律开启自动更新。对于其余系统，现在就确定由谁来批准紧急补丁，以免变更审批流程拖延补丁的部署。

> Also check everything you run that faces the internet against CISA’s [Known Exploited Vulnerabilities Catalog](https://www.cisa.gov/known-exploited-vulnerabilities-catalog). Treat any match as an emergency, and look for signs that it has already been exploited. Turn on automatic updates wherever an outage from a bad update is an acceptable risk. For everything else, decide now who can approve an emergency patch, so that a change-approval cycle doesn't hold it up.

##### 3. 强制使用抗钓鱼身份验证，并严格管控账户恢复流程

> 3. Require phishing-resistant authentication, and lock down account recovery

Mandiant 发现，[语音钓鱼](https://cloud.google.com/blog/topics/threat-intelligence/m-trends-2026)如今已成为绕过安全控制的第二常见手段。在该公司 2025 年调查的入侵事件中，有 11% 由此引发。在多起攻击活动中，来电者冒充员工，要求服务台重置密码或更改身份验证设置。

> Mandiant found that [voice phishing](https://cloud.google.com/blog/topics/threat-intelligence/m-trends-2026) is now the second most common way to bypass security controls. It was behind 11% of the intrusions the firm investigated in 2025. In several campaigns, callers posed as employees and asked a help desk to reset a password or change authentication settings.

通行密钥（passkey）和硬件安全密钥能够抵御网络钓鱼，而短信验证码则做不到这一点。主要依靠增加操作阻力来发挥作用的防护措施，在拥有无限耐心和[AI 赋能的规模化能力](https://www.anthropic.com/threat-intelligence-report-september-2026)的攻击者面前，往往难以奏效。

> Passkeys and hardware security keys resist phishing in ways that text-message codes do not. Controls that work mainly by adding friction hold up poorly against an attacker with unlimited patience and [AI-enabled scale](https://www.anthropic.com/threat-intelligence-report-september-2026).

首先要求每位管理员使用通行密钥或安全密钥，然后再推广到其他所有人。为这些账户关闭短信和电话呼叫等备用验证方式，因为攻击者会利用你仍然允许的最薄弱的方式。在重置任何凭据之前，让你的服务台回拨一个已知的号码，或通过当事人的上级核实请求。

> Require a passkey or security key for every administrator first, then for everyone else. Turn off text-message and phone-call fallbacks for those accounts, since attackers will use the weakest method you still allow. Have your help desk call back a known number, or verify requests through the person’s manager, before resetting any credential.

##### 4. 取消常设访问权限，包括应用程序和密钥的常设访问权限

> 4. Cut standing access, including for applications and keys

授予应用程序的访问权限会一直有效，直到有人将其收回，无论是否还有人在使用它。10 月，Microsoft 报告称，攻击者利用一款受信任的[备份应用程序的](https://www.helpnetsecurity.com/2026/10/19/connectwise-cloud-backup-suspended-security-incident/)凭据，对超过 [2,250](https://www.darkreading.com/cyberattacks-data-breaches/microsoft-storm-0940-connectwise-supply-chain-attack) 个云环境发起了未经授权的登录尝试。由于该应用程序以其自身身份登录，没有可供提示的用户，多因素身份验证也无法阻止他们。大部分攻击尝试都失败了，但 Microsoft 报告称，攻击者在许多组织中[迅速获得了持久的高级别访问权限](https://www.microsoft.com/en-us/security/blog/2026/10/21/storm-0940-uses-artex-agentic-ai-connectwise-supply-chain-compromise/)。

> Access granted to an application lasts until someone takes it away, whether or not anyone still uses it. In October, Microsoft reported that attackers had used a trusted [backup application's](https://www.helpnetsecurity.com/2026/10/19/connectwise-cloud-backup-suspended-security-incident/) credentials for unauthorized sign-in attempts against more than [2,250](https://www.darkreading.com/cyberattacks-data-breaches/microsoft-storm-0940-connectwise-supply-chain-attack) cloud environments. Because the application signed in as itself, there was no user to prompt, and multi-factor authentication couldn't stop them. Most of the targeting failed, but Microsoft reported that the attackers [quickly gained lasting, high-level access](https://www.microsoft.com/en-us/security/blog/2026/10/21/storm-0940-uses-artex-agentic-ai-connectwise-supply-chain-compromise/) at many organizations.

为应对此类攻击，请列出所有有权访问你环境的第三方应用程序：先从那些能够更改目录角色或添加凭据的应用入手，然后是那些能够读取电子邮件和文件的应用。将每个应用的权限削减到其实际所需的范围，撤销那些无人能说明用途的权限，并检查每个应用中是否存在并非由你添加的凭据。

> To counter this type of attack, list every third-party application with access to your environment, starting with those that can change directory roles or add credentials, then those that can read email and files. Cut each to the permissions it needs, revoke the ones no one can explain, and check every application for credentials you didn’t add.

如果怀疑其中某一个已被滥用，请立即将其禁用，但在保存好其配置和日志之前不要删除它。移除并非日常使用的常设管理员权限，轮换最旧的密钥，并开始用短期令牌替换长期有效的密钥。

> If you suspect one has been misused, disable it immediately, but don’t delete it until you’ve preserved its configuration and logs. Remove standing administrator rights that aren’t used daily, rotate your oldest keys, and begin replacing long-lived secrets with short-lived tokens.

##### 5. 在每一台可运行端点检测与响应（EDR）的主机上安装并正确配置 EDR，并预先确定由谁负责采取行动

> 5. Install and properly configure endpoint detection and response (EDR) on every host that can run it, and decide in advance who can act

在一次攻击活动中，攻击者指挥[AI 智能体](https://www.csoonline.com/article/4243816/armed-with-ai-hackers-target-endpoint-security-blind-spots-raising-stakes-for-cisos.html)寻找未部署终端防护的机器。一些入侵从最初锁定目标到获取特权云访问权限，用时不到[三小时](https://www.tomshardware.com/tech-industry/cyber-security/microsoft-says-china-aligned-hackers-used-ai-agents-in-connectwise-supply-chain-attack-agents-attempted-sign-ins-at-more-than-2-250-microsoft-365-tenants-with-some-of-the-groups-attacks-reaching-privileged-access-in-under-three-hours)。配置得当的 EDR 能够迅速采取响应措施，限制入侵造成的影响范围。而那些需要开会才能决定是否隔离系统的团队，往往会行动得太晚。

> In one campaign, attackers directed [AI agents](https://www.csoonline.com/article/4243816/armed-with-ai-hackers-target-endpoint-security-blind-spots-raising-stakes-for-cisos.html) to look for machines without endpoint protection. Some intrusions have gone from first targeting to privileged cloud access in under [three hours](https://www.tomshardware.com/tech-industry/cyber-security/microsoft-says-china-aligned-hackers-used-ai-agents-in-connectwise-supply-chain-attack-agents-attempted-sign-ins-at-more-than-2-250-microsoft-365-tenants-with-some-of-the-groups-attacks-reaching-privileged-access-in-under-three-hours). A properly configured EDR can take responsive actions fast and limit the blast radius of a compromise. Teams that have to meet to decide whether to isolate a system will often act too late.

将你的 EDR 覆盖范围与资产清单进行比对，并优先弥补关键业务服务器上的覆盖缺口。同时也要收集并监控云日志和身份日志，因为以应用程序身份登录的攻击者可能根本不会接触任何终端。

> Compare your EDR coverage with your asset inventory, and close the gaps on mission-critical servers first. Collect and watch your cloud and identity logs too, because an attacker who signs in as an application may never touch an endpoint.

在能够安全实施的情况下，将工具设置为拦截和隔离，而不仅仅是告警。明确指定哪些人员有权将系统下线，或停用某个账户或应用程序，并对这一流程进行不止一次的演练。

> Set your tools to block and isolate, rather than only alert, where you can do so safely. Name the people who may take a system offline, or disable an account or application, and rehearse the process more than once.

##### 6. 记录足以支撑排查的信息，并让智能体能够读取日志

> 6. Record enough to investigate, and let agents read the logs

在 Palo Alto Networks 的 [Unit 42](https://www.paloaltonetworks.com/resources/research/unit-42-incident-response-report) 于 2025 年调查的事件中，有 87% 需要响应人员从至少两个不同来源获取证据才能还原事件经过，而缺乏统一视图拖慢了检测速度。只要智能体能够访问这些来源，就能快速地跨来源开展工作。

> In 87% of the incidents that Palo Alto Networks’ [Unit 42](https://www.paloaltonetworks.com/resources/research/unit-42-incident-response-report) investigated in 2025, responders needed evidence from at least two separate sources to establish what had happened, and the lack of a unified view slowed detection. Agents can work across those sources quickly if they can reach them.

与 Claude 合作的托管安全服务商 eSentire 报告称，其智能体在 12 个月内针对端点、身份、网络和云遥测数据开展了超过 120,000 次调查。每次调查平均耗时六分钟，且每一项关键发现都经过了资深分析师的审核。

> eSentire, a managed security provider that works with Claude, reports that its agents ran more than 120,000 investigations in 12 months across endpoint, identity, network, and cloud telemetry. The investigations took an average of six minutes each, and senior analysts reviewed every critical finding.

首先，确保从所有相关系统收集日志，尤其是身份、云和应用程序系统。将日志发送到入侵者无法篡改的集中存储中，并保留远超 90 天的时间。确保日志没有被采样，因为采样可能导致关键数据丢失。通过 API 或 MCP 服务器为你的智能体提供只读访问权限，让它们使用各自独立的身份，并记录它们发出的每一次查询。将日志内容视为不可信输入，因为攻击者可能写入专门用来误导读取日志的智能体的文本。在 Anthropic，Claude 会在分析师查看之前，先对传入的安全告警进行[初步筛查](https://claude.com/resources/articles/how-anthropic-uses-claude-cybersecurity)。

> Start by ensuring logs are collected from all relevant systems, especially identity, cloud, and applications. Send them to central storage that an intruder can’t alter, and keep them well beyond 90 days. Ensure logs aren't being sampled, as vital data can be lost. Give your agents read-only access through an API or MCP server, under their own identities, and log every query they make. Treat log contents as untrusted input, because an attacker can write text meant to mislead an agent that reads it. At Anthropic, Claude makes a [first pass](https://claude.com/resources/articles/how-anthropic-uses-claude-cybersecurity) over incoming security alerts before an analyst sees them.

然后进行演练：把一次过往事件的日志交给智能体，看看它需要多长时间才能生成一份让你的响应人员认可的时间线。要在演练中确认你的模型愿意执行这项工作，因为用于阻止攻击者的安全防护措施有时会妨碍对真实攻击数据的分析。请在事件发生之前与我们合作，在 Claude 中开通 [Defense Access](https://www.anthropic.com/news/cyber-verification-program)，或获取你所用提供商的同类功能。

> Then rehearse: give an agent the logs from a past incident and see how long it takes to produce a timeline that your responders agree with. Confirm during a rehearsal that your model will do the work, because safeguards meant to stop attackers can sometimes block the analysis of real attack data. Work with us to get [Defense Access](https://www.anthropic.com/news/cyber-verification-program) in Claude, or your provider’s equivalent, before an incident occurs.

*我们希望了解您在组织中做过哪些尝试、哪些有效、哪些无效，以及您在哪些方面仍需要支持。请联系您的客户团队提供反馈，或发送电子邮件至 [cyber-defenders@anthropic.com](mailto:cyber-defenders@anthropic.com)*[。](mailto:cyber-defenders@anthropic.com)

> *We’d like to hear what you’ve tried in your organization, and what has and hasn’t worked, and where you still need support. Reach out to your account team to provide feedback, or send an email to [cyber-defenders@anthropic.com](mailto:cyber-defenders@anthropic.com)*[.](mailto:cyber-defenders@anthropic.com)

## 术语对照

| 英文 | 中文 | 说明 |
|---|---|---|
| Zero-day Vulnerability | 零日漏洞 | 在厂商发布补丁之前就被发现或利用的未公开漏洞。 |
| Exploit | 漏洞利用 | 利用软件漏洞实现非预期行为的代码或技术手段。 |
| Attack Surface | 攻击面 | 系统中可被攻击者触及并尝试利用的所有入口点集合。 |
| Red Teaming | 红队测试 | 模拟真实攻击者对系统进行对抗性测试以发现弱点。 |
| Formal Verification | 形式化验证 | 用数学证明方法确认程序在所有路径上满足特定属性。 |
| Known Exploited Vulnerabilities Catalog | 已知被利用漏洞目录 | CISA 维护的已确认在实际攻击中被利用的漏洞清单。 |
| Vishing | 语音钓鱼 | 通过电话冒充他人骗取凭据或操作的社会工程攻击。 |
| Passkey | 通行密钥 | 基于公钥密码学、可抵御钓鱼的无密码登录凭据。 |
| Phishing-resistant Authentication | 抗钓鱼身份验证 | 凭据无法被钓鱼网站截获或重放的身份验证方式。 |
| Standing Access | 常设访问权限 | 长期持续有效、无论是否使用都不会自动收回的访问授权。 |
| Supply Chain Attack | 供应链攻击 | 通过入侵受信任的第三方产品或服务来攻击其下游客户。 |
| EDR (Endpoint Detection and Response) | 端点检测与响应 | 在终端主机上持续监测威胁并支持自动响应的安全工具。 |
| Telemetry | 遥测数据 | 从端点、网络、云等系统自动采集的运行与安全事件数据。 |
| MCP Server | MCP 服务器 | 基于模型上下文协议向 AI 智能体提供工具和数据访问的服务端。 |
| Managed Security Service Provider | 托管安全服务商 | 为客户外包提供安全监控与事件响应的服务机构。 |
