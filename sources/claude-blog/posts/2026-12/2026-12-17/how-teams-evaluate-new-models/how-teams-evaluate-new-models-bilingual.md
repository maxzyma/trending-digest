# 如何评估新模型：来自六个团队的四项最佳实践

> How to evaluate new models: four best practices from six teams

> 来源：Claude Blog / Anthropic，2026-12-17
> 原文链接：https://claude.com/resources/articles/how-teams-evaluate-new-models
> 分类：人工智能 / 模型评估

## 核心要点

- 先进模型正在让许多公开基准测试趋于饱和，微小的分差有时源于基础设施噪声而非真实性能差异。
- Rogo 构建了包含 928 个开放式金融研究任务和 15,656 条专家评分标准的 BigFinance Bench，对研究过程而非仅对最终答案评分。
- Walleye Capital 让智能体在真实代码检出副本中使用真实市场数据完成任务，以判断哪些环节可依赖模型、哪些仍需人工密切参与。
- Optiver、德勤和 Factory 均发现，新模型在较低 effort 设置下即可追平或超越旧模型在较高 effort 设置下的表现。
- 在 Optiver 的交易实习生考试中，Opus 5.5 以中等推理强度取得 75.7%，高于 Opus 5 超高强度的 75.0%，且输出 token 减少 53%。
- Factory 发现 medium 档位的 Opus 5.5 与 high 档位的 Opus 5 表现相当且输出 token 减少 20% 至 25%，因而首次将默认档位设为 medium。
- Box 在评估中同时记录 token 用量、成本、耗时和工具调用，并通过重复运行衡量结果一致性。
- 德勤在代码审查评测中同时统计漏报与误报，并将人工审查和修正时间计入工作总成本。
- Opus 5.5 在 Optiver 的市场数据评测中发现了纳秒级时间戳被浮点转换舍入的陷阱，使该评测接近饱和并促使 Optiver 计划构建更难的评测。
- Rogo 将评测当作产品持续维护，随新能力增加验证任务并淘汰所有模型都能通过的题目。

## 正文

公开基准测试是了解模型能力的有用起点。但正如我们在介绍 [Claude Opus 5.5（在新标签页中打开）](https://www.anthropic.com/claude-opus-5-5)时所指出的，在当今的能力水平下，仅凭基准测试的分差已无法说明全部情况。先进模型正开始让许多基准测试趋于饱和。例如，在 SWE-bench Pro 的一个子集上，[Claude Opus 5.5 解决了 89.9% 的任务，而 Claude Fable 5.2 解决了 93%。（在新标签页中打开）](https://assets.claude.com/27d60918d218125e7504bc7354c4b4626ec56b11.pdf)而且，这些微小差距有时源于[基础设施噪声（在新标签页中打开）](https://www.anthropic.com/engineering/infrastructure-noise)，而非性能差异。

> Public benchmarks are a useful starting place for understanding model capabilities. But as we noted when introducing [Claude Opus 5.5 (opens in new tab)](https://www.anthropic.com/claude-opus-5-5), at today’s capability levels, benchmark margins alone can’t tell the whole story. Advanced models are starting to saturate many benchmarks. On a subset of SWE-bench Pro, for example, [Claude Opus 5.5 solved 89.9% of tasks and Claude Fable 5.2 solved 93%. (opens in new tab)](https://assets.claude.com/27d60918d218125e7504bc7354c4b4626ec56b11.pdf) And sometimes these small gaps are due to [infrastructure noise (opens in new tab)](https://www.anthropic.com/engineering/infrastructure-noise), not performance.

我们的[AI 智能体评测指南（在新标签页中打开）](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents)介绍了评分器、试验和通过率的运作机制。但为了了解评测在实践中是什么样子，我们考察了六个团队（一家交易公司、一家对冲基金、一家咨询公司和三家软件公司）如何针对他们实际从事的工作来测试新模型。

> Our guide to [evals for AI agents (opens in new tab)](https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents) covers the mechanics of graders, trials, and pass rates. But to learn what evals look like in practice, we looked at how six teams (a trading firm, a hedge fund, a consultancy, and three software companies) test new models against the work they actually do.

这些团队基于真实工作构建评测，跑遍每一档投入程度（effort）设置，在准确率之外同时为速度、成本和一致性打分，并持续检验评测本身。下面介绍他们的具体做法，以及你可以借鉴的地方。

> These teams build evals from real work, run every effort setting, score speed, cost, and consistency next to accuracy, and keep checking the eval itself. Here's how they do it, and what you can borrow.

#### 1. 基于真实工作构建你的评测

> 1. Build your eval from real work

要了解模型在你的工作中会有怎样的表现，就应该用真实世界的任务来构建评估，并按照你自己团队成员需要达到的标准来评分。Rogo 和 Walleye Capital 正是这样设计评估的：他们与真正从事这项工作的领域专家一起创建任务、参考答案和评分标准。

> To understand how a model will perform on your work, build your eval with real-world tasks and grade against the standard your own people are expected to meet. Rogo and Walleye Capital design their evals this way by creating tasks, reference answers, and rubrics with domain experts who actually do the work.

##### Rogo：让模型达到与分析师同样的标准

> Rogo: hold the model to the same bar as analysts

Rogo 运营着一个面向投资银行、私募股权公司及其他金融机构的 AI 平台。

> Rogo operates an AI platform for investment banks, private equity firms, and other financial firms.

公开的金融基准测试通常是在把源文本直接交给模型的情况下，考察某项子技能或某个最终数字。“金融行业对从业者的要求更高，”Rogo 应用 AI 团队的 Alex Wang 表示，“金融领域的判断力甚至在核心分析开始之前就已发挥作用：从确定合适的信息来源（无论是监管文件、电话会议记录还是市场数据），到厘清每家公司或每笔交易特有的细微差别。”

> Public finance benchmarks usually test a sub-skill or a final number with the source text handed to the model. “Finance holds its people to a higher bar,” said Alex Wang, Applied AI at Rogo. “Judgment in finance is exercised even before the core analysis begins, from determining the appropriate sources, whether filings, transcripts or market data, to reconciling the nuances specific to each company or transaction.”

为了复现金融工作，Rogo 构建了 BigFinance Bench，其中包含 928 个由金融专业人士编写的开放式研究任务。这些任务涵盖估值、可比公司分析、并购（M&A）、盈利质量和筛选。在 Rogo 的评测中，模型以开卷方式借助工具完成工作，就像金融从业者实际工作时一样。

> To replicate financial work, Rogo built BigFinance Bench, with 928 open-ended research tasks written by finance professionals. The tasks cover valuation, comparables, M&A, earnings quality, and screening. In Rogo’s evals, models work open-book with tools, just like someone in finance would.

在整个基准测试中，Rogo 共制定了 15,656 条独立评分标准，由 52 位金融专业人士编写，并经 12 位资深审核人员独立审核。每项任务平均设有 17 条加权标准，用于评估底层研究的质量、金融概念的运用以及分析的严谨性，而不只是最终答案的准确性。通过对每个步骤进行评分，Rogo 能够更清晰地了解模型的实际表现。

> Across the benchmark, Rogo developed 15,656 individual grading criteria, authored by 52 finance professionals and independently audited by 12 senior reviewers. Each task has an average of 17 weighted criteria that assess the quality of the underlying research, the application of financial concepts, and the rigor of the analysis, rather than simply the accuracy of the final answer. By scoring each step, Rogo gets a clearer picture of a model’s actual performance.

“推导过程清晰的错误答案，一分钟就能改好；而没有推导过程的正确答案无法被信任，因此也就无法使用。”Wang 说。

> "A wrong answer with a clean derivation gets fixed in a minute, while a right answer with no derivation cannot be trusted and so cannot be used," Wang said.

##### Walleye Capital：在实际工作发生的地方进行测试

> Walleye Capital: test where the work happens

对冲基金 Walleye Capital 基于其研究人员日常处理的同类任务、在他们所使用的同一环境中构建评测。Walleye Capital 中央股票量化研究工程负责人 Frank Corrao 表示：“公开基准在这方面能告诉我们的信息很有限，因为它们并不是基于我们的数据、我们的代码或我们的惯例来运行的。”

> Hedge fund Walleye Capital builds its evals on the same kind of tasks its researchers work on, in the same environment they use. "Public benchmarks can't tell us much here, because they don't run against our data, our code, or our conventions," said Frank Corrao, Head of Central Equity Quant Research Engineering at Walleye Capital.

任务范围涵盖从常规数据分析到 alpha 建模和投资组合优化。智能体在 Walleye 代码的真实检出副本中工作，并可访问真实市场数据。

> Tasks range from routine data analysis to alpha modeling and portfolio optimization. The agent works in a real checkout of Walleye's code, with access to real market data.

这些评估帮助 Walleye 团队了解在工作流的哪些环节可以依赖模型，以及在哪些环节仍需要人更密切地参与。它们还帮助 Walleye 确定模型周围的指令、工具和运行框架（harness）应当如何改进。

> The evals help Walleye’s team understand where in the workflow they can rely on a model, and where a person still needs to be more closely involved. They also help Walleye determine how the instructions, tools, and harness around the model should improve.

#### 2. 新模型发布时，重新测试每个 effort 级别

> 2. Re-test every effort level when a new model lands

每当有新模型发布时，你都应该重新审视自己的 effort 设置——它决定了模型在作答前进行推理、检查和探索的程度。更高的 effort 通常意味着消耗更多 token，因此为你的工作找到合适的默认设置，正是在质量与成本之间取得平衡的方法。

> When a new model lands, you’ll want to revisit your effort settings, which determine how much a model reasons, checks, and explores before it answers. More effort often equals more tokens, so finding the right default setting for your work is how you balance quality and cost.

Optiver、Deloitte 和 Factory 都发现，新模型在较低的 effort 设置下，表现已能追平甚至超越旧模型在较高 effort 设置下的表现。（关于如何[选择模型和 effort 设置（在新标签页中打开）](https://claude.com/resources/articles/claude-model-and-effort-level-in-claude-code)，我们已有详尽的文章介绍。）

> Optiver, Deloitte, and Factory each found that a new model at a lower effort setting matched or beat an earlier model at a higher effort. (We’ve written extensively on how to [choose model and effort settings (opens in new tab)](https://claude.com/resources/articles/claude-model-and-effort-level-in-claude-code)).

##### Optiver：准确率不变，推理预算减半

> Optiver: same accuracy, half the reasoning budget

在其他各项评估之外，全球交易公司 Optiver 还会用其给交易实习生的考试来测试新模型：该考试共 88 道题，涵盖市场机制、衍生品定价以及风险与对冲。Optiver 让每个模型在从低到超高的每个推理强度级别下，在不使用工具的情况下完整作答该考试五次。

> Among other evals, global trading firm Optiver tests new models on the exam it gives trading interns: 88 questions covering market mechanics, derivatives pricing, and risk and hedging. Optiver gave each model the full exam five times at each effort level, from low to extra-high, without tools.

| 投入程度 | Claude Opus 5.5 | Claude Opus 5 |
| --- | --- | --- |
| 低 | 74.3% | 68.4% |
| 中等 | 75.7% | 72.0% |
| 高 | 75.9% | 73.4% |
| 极高 | 76.8% | 75.0% |

> 英文原表 / English original

| Effort | Claude Opus 5.5 | Claude Opus 5 |
| --- | --- | --- |
| Low | 74.3% | 68.4% |
| Medium | 75.7% | 72.0% |
| High | 75.9% | 73.4% |
| Extra-high | 76.8% | 75.0% |

Optiver 对 Opus 模型的内部测试结果，2026 年 9 月

> Results from Optiver’s internal testing on Opus models, September 2026

在比较 Opus 系列模型时，Optiver 发现，Opus 5.5 在中等推理强度下得分为 75.7%，而 Opus 5 在超高推理强度下得分为 75.0%，且 Opus 5.5 的输出 token 数量减少了 53%。新模型以更低的推理强度设置达到了旧模型超高强度下的得分，所用推理预算约为后者的一半。

> When comparing Opus models, Optiver found that Opus 5.5 at medium effort scored 75.7%, against 75.0% for Opus 5 at extra-high effort, and Opus 5.5 used 53% fewer output tokens. The new model matched the old model’s extra-high score at a lower effort setting, for about half the reasoning budget.

在 Optiver 的智能体编程测试套件上（该套件各次运行之间的结果波动更大），Opus 5.5 在相同设置下同样做到了事半功倍。两个模型均以高投入度运行，Opus 5.5 以少 31% 的智能体轮次和少 21% 的输出 token，达到了与 Opus 5 相当的评判质量。

> On Optiver’s agentic coding suite, where results vary more from run to run, Opus 5.5 also did more with less at the same setting. Both models ran at high effort, and Opus 5.5 matched Opus 5’s judged quality with 31% fewer agent turns and 21% fewer output tokens.

##### 德勤：找到仍能稳定胜任的最低设置

> Deloitte: find the lowest setting that holds up

德勤在其顾问日常从事的两类工作上测试了 Opus 5.5。一类是审查代码中的缺陷，另一类是分析业务问题并给出行动建议。对于每项任务，德勤都会设定一个质量标准，并找出能够稳定达到该标准的最低 effort 设置。“我们会看平均水平，但也会看模型出错的地方。漏掉一个缺陷或算错一次都可能造成影响，”德勤咨询有限责任公司（Deloitte Consulting LLP）首席信息官 Carl Bennett 表示。

> Deloitte tests Opus 5.5 on two kinds of work its consultants do regularly. One is reviewing code for bugs. The other is analyzing a business problem and recommending what to do. For each task, Deloitte sets a quality standard and finds the lowest effort setting that consistently meets it. “We look at the average, but we also look at what the model got wrong. One missed bug or one bad calculation can matter,” said Carl Bennett, CIO of Deloitte Consulting LLP.

在代码审查中，Opus 5.5 在最低投入（effort）设置下就发现了 72% 的已知缺陷，而 Opus 5 在高投入设置下仅为 56%。在业务分析方面，Deloitte 提出了三个问题：

> In code review, Opus 5.5 caught 72% of known bugs at its lowest effort setting, compared with 56% for Opus 5 at high effort. For business analysis, Deloitte asks three questions:

- 计算结果正确吗？
- 是否清楚哪些是证据所表明的，哪些是模型所假设的？
- 分析是否支持该建议？

> • Are the calculations right?
> • Is it clear what the evidence shows and what the model assumed?
> • Does the analysis support the recommendation?

在 Deloitte 测试的许多任务中，Opus 5.5 在低 effort 级别下就达到了这一标准。每当出现新类型的工作，Deloitte 都会重新进行一次评估。

> Opus 5.5 met that standard at low effort on many of the tasks Deloitte tested. Deloitte runs the evaluation again for each new type of work.

德勤还会计算人们审查和修正工作成果所花费的时间。“如果我们为一个答案支付的费用更低，但却不得不重新运行一次，或者要花更多时间去修正它，那么这项工作的总成本仍可能更高，”Bennett说。

> Deloitte also counts the time people spend reviewing and correcting the work. “If we pay less for an answer but have to run it again or spend more time fixing it, the job can still cost us more,” Bennett said.

##### Factory：回报是一种新的默认模式

> Factory: the payoff is a new default

Factory 为企业构建 AI 编程智能体。对 Factory 而言，effort 设置会影响客户的花费和等待时间。Factory 技术团队成员 Zimu Li 表示：“我们默认采用在成本与效果之间取得最佳平衡的推理级别。”

> For Factory, which builds AI coding agents for the enterprise, the effort setting affects what customers pay and how long they wait. "We default to the reasoning level that best balances cost and results," said Zimu Li, Member of Technical Staff at Factory.

尽管这在过去一直是高投入（high effort）的设置，但 Factory 发现，在内部评估中，medium 档位的 Opus 5.5 与 high 档位的 Opus 5 表现相当，同时输出 token 减少了 20% 至 25%，这使其成为 Factory 首个默认采用 medium 投入档位的 Anthropic 模型。

> While that’s historically been a high effort setting, Factory found that Opus 5.5 on medium matched Opus 5 at high on internal evals, while using 20 to 25% fewer output tokens, making it the first Anthropic model Factory would default to at medium effort.

#### 3. 不只看通过与否，更要打分

> 3. Score more than pass or fail

选择合适的推理力度，意味着要在质量与成本之间找到恰当的平衡，因此评分不能只看简单的通过率或失败率。Box 和 Deloitte 会衡量多项因素，例如模型耗时多久、完成工作的成本是多少、结果的可重复性如何，以及过程中出现了哪些问题。

> Choosing the right effort level means finding the right balance between quality and cost, so scoring has to go beyond simple pass or fail rates. Box and Deloitte measure factors like how long models take, what their work cost, the repeatability of their results, and what went wrong along the way.

##### 框注：重复运行揭示一致性

> Box: repeated runs reveal consistency

智能内容管理平台 Box 在其模型评估中，使用由专家构建的测试用例（而非真实的客户内容）对 AI 智能体产出的交付物进行评分。

> In its model evaluations, Box, an Intelligent Content Management platform, grades the deliverables produced by AI agents using expert-built test cases, not actual customer content.

专家会为每项任务编写一份包含加权评分标准的评分细则，其中设有陷阱，用于惩罚模型自信地陈述文档并不支持的内容。在同一次运行中，Box 会记录 token 用量、成本、完成耗时以及调用的工具。Box 还会衡量多次重复运行之间的一致性，因为客户往往会对每一份合同或发票执行同一项任务。

> An expert writes a rubric of weighted criteria for each task, including traps that penalize a model for confidently stating something the documents don’t support. On the same run, Box tracks tokens, cost, time to finish, and tools called. Box also measures consistency across repeated runs, because customers tend to run the same task across every contract or invoice.

“运行一次能告诉你模型能做什么，反复运行才能告诉你它会做什么，”Box 的 AI 产品副总裁 Yashodha Bhavnani 表示，“不一致的代价不只是一份糟糕的交付成果；它还会让你失去信任那些优秀成果的能力。”

> "One run tells you what a model can do, repeated runs tell you what it will do," said Yashodha Bhavnani, VP of AI Products at Box. "Inconsistency doesn't just cost you the bad deliverable; it costs you the ability to trust the good ones."

在 Box 的评估中，Opus 5.5 达到同等质量水平所用的 token 仅为 Opus 5 的三分之一。

> In Box's evaluations, Opus 5.5 used a third of the tokens Opus 5 did to achieve the same level of quality.

##### 德勤：把漏报和误报放在一起统计

> Deloitte: count misses and false alarms together

在评估代码审查能力时，Deloitte 会构建包含已知缺陷的案例，以便观察模型能发现哪些 bug、会漏掉哪些 bug，以及它多频繁地标记出实际上并不存在的问题。

> When evaluating code review, Deloitte builds cases with known defects so it can see which bugs a model catches, which it misses, and how often it flags an issue that doesn’t really exist.

“如果只衡量发现的缺陷数量，就可能会奖励那些把每一种可能的问题都提出来的模型。如果只衡量误报，那么一个几乎什么都不说的模型可能看起来表现不错，却漏掉了重要的缺陷，”Bennett 说。

> "If you measure only bugs caught, you can reward a model for raising every possible concern. If you measure only false alarms, a model that says very little can look good while missing important defects," Bennett said.

德勤发现，Opus 5.5 能发现更多已知缺陷，同时减少了审查人员需要处理的干扰信息。

> Deloitte found that Opus 5.5 caught more of the known bugs while giving reviewers less noise to work through.

#### 4. 检查评测本身，而不只是模型

> 4. Check the eval, not just the model

评测和其他任何工具一样需要维护。观察模型如何处理你最难的任务，可以看出评测是否仍在衡量你构建它时想要衡量的东西，以及何时该提高标准。

> An eval needs upkeep like any other tool. Reading how models handle your hardest tasks shows whether the eval still measures what you built it to measure, and when it’s time to raise the bar.

##### Optiver：一个此前所有模型都未能发现的陷阱

> Optiver: a pitfall no earlier model caught

Optiver 的市场数据评测向模型提供来自多个数据源的交易消息，并要求模型判断哪些值得合并。这些消息带有纳秒级时间戳，分析时必须保证精度不受损失。无论是人还是模型，常常会把这些时间戳转换为标准浮点数据类型，而这会对时间戳进行舍入，并以一种并不真实存在的时间模式扭曲下游分析。

> Optiver’s market-data evaluation gives models trade messages from several data feeds and asks which are worth combining. The messages carry nanosecond timestamps that must be analyzed without losing precision. Humans and models alike often convert those timestamps to standard floating-point data types, which rounds them and distorts the downstream analysis with a timing pattern that isn’t real.

Opus 5.5 注意到，它的首次计算得出了一个异常规整的模式。它检查了原始时间戳，发现了其中的舍入问题，随后以全精度重新进行了比较。它获得了 96.3% 的可得分数，而 Opus 5 为 93.2%，同时输出 token 减少了 39%，在 Optiver 测试的八个模型中排名第一。

> Opus 5.5 noticed that its first calculation produced an unusually regular pattern. It checked the original timestamps, found the rounding, and reran the comparison at full precision. It earned 96.3% of available marks against 93.2% for Opus 5, using 39% fewer output tokens, and ranked first of the eight models Optiver tested.

“我们知道这是一个特定的条目，此前没有任何模型在任何评估中注意到它，所以看到一个模型发现并正确处理它，既有趣又令人兴奋，”Optiver 高级 AI 工程师 Rohan Mirchandani 说道。

> “We knew that it was a specific item that no prior model had picked up on during any eval, so it was interesting and exciting to see a model find it and handle it correctly,” said Rohan Mirchandani, Senior AI Engineer at Optiver.

这一陷阱是模型在其分析评测中最后几个持续失败的问题之一，因此该基准测试现已接近饱和。Optiver 计划在同一领域构建一个更难的评测。

> That pitfall was one of the last things models consistently failed in its analysis eval, so that benchmark is now near saturation. Optiver plans to build a harder eval in the same domain.

##### Rogo：淘汰所有模型都能通过的题目

> Rogo: retire what every model passes

Rogo 也采用同样的做法：每当产品获得一项新能力，就加入能验证该能力的任务，同时淘汰那些所有模型都已能通过的任务。"要把评测当作一款产品来对待，而不是一份一次性的报告，"Wang 说。

> Rogo works the same way, adding tasks that prove each new capability its product gains and retiring the ones every model now passes. "Treat the eval as a product, not a one-time report," Wang said.

#### 下一次模型评估的检查清单

> A checklist for your next model eval

纵观这些团队，同样的最佳实践反复出现：

> Looking across these teams, the same best practices keep showing up:

1. **从真实工作的输入和标准出发。**
2. **遍历测试每个 effort 级别，设定一个默认值，并在每次推出新模型时重新评估。**
3. **评分不应只看任务通过率，还应涵盖延迟、成本和方差。**
4. **当评测接近饱和时，淘汰旧任务并构建更难的新任务。**

> 1\. **Start from the inputs and standards of the real work.**
> 2\. **Sweep every effort level, set a default, and revisit with each new model.**
> 3\. **Score more than the task pass rate, including latency, cost, and variance.**
> 4\. **Retire tasks and build harder ones as your eval nears saturation.**

“对于任何构建 AI 的公司来说，评估（Evals）都应当成为一种执念，”Rogo 的 Alex Wang 说道。

> "Evals should be an obsession for any company that builds AI," said Rogo’s Alex Wang.

要构建你的第一套评估套件，请观看我们的点播课程[《面向 AI 智能体的评估》（在新标签页中打开）](https://claude.com/resources/webinars/evals-for-ai-agents-how-product-builders-get-the-most-out-of-every-new-model)。

> To build your first eval suite, watch our on-demand session, [Evals for AI agents (opens in new tab)](https://claude.com/resources/webinars/evals-for-ai-agents-how-product-builders-get-the-most-out-of-every-new-model).

## 术语对照

| 英文 | 中文 | 说明 |
|---|---|---|
| Benchmark | 基准测试 | 用于比较模型能力的标准化公开测试集。 |
| Saturation | 饱和 | 模型得分接近上限、基准测试失去区分度的状态。 |
| Infrastructure noise | 基础设施噪声 | 由运行环境差异而非模型能力引起的评测结果波动。 |
| Eval | 评测 | 用于系统衡量模型在特定任务上表现的测试流程。 |
| Grader | 评分器 | 依据标准对模型输出进行打分的机制或模型。 |
| Rubric | 评分细则 | 列出加权评分标准、用于评判输出质量的清单。 |
| Pass rate | 通过率 | 模型成功完成任务的试验所占比例。 |
| Effort | 投入程度 | 控制模型作答前推理、检查和探索深度的设置。 |
| Token | 词元 | 模型处理和计费的基本文本单位。 |
| Harness | 运行框架 | 包裹模型的指令、工具与执行环境。 |
| Agent | 智能体 | 能借助工具自主执行多步任务的 AI 系统。 |
| Agent turn | 智能体轮次 | 智能体完成任务过程中的一次交互步骤。 |
| False positive | 误报 | 将不存在的问题错误标记为问题。 |
| Variance | 方差 | 多次运行结果之间的离散程度，反映一致性。 |
| Floating-point | 浮点数 | 以有限精度表示实数的数据类型，可能导致舍入误差。 |
