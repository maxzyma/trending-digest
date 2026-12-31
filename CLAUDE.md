# Trending Digest

本仓维护公开译读归档。按[生产者契约](docs/producer-contract.md)写入，按[内容模型](specs/overview.md)核对归档关系。

- 在 `sources/<source>/posts/` 保留文章、原文快照、译文和元数据。手动演讲来源保留字幕、英文转写和出处。不要用生成的阅读页覆盖原件。
- 归档前先生成只读计划。写入时同步核对文章、来源索引和公开清单。用 `bash scripts/verify-build.sh` 检查文件引用。提交和推送分别取得授权。
- 从同一份规范化文章包分别生成归档与其他发布格式。不要把仓内阅读版当作其他格式的生成输入。
- 抓取、翻译、调度和投递在归档之外完成。凭据、通知路由、重试和增量游标不进入公开文件。`sources/claude-blog/state/processed.json` 仅供兼容旧生产者。
- `taxonomy/` 保存跨源主题数据。`_data/sources.yml` 保存来源卡片。两者都不能替代文章目录。
- [旧门户资料](specs/README.md)供复核历史链接与设计使用。维护归档时不执行旧站部署步骤。
