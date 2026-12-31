# Trending Digest

A public archive of Chinese translations, bilingual reading editions and source material. Browse the [theme index](taxonomy/rollup.md) or choose a source.

| Source | Where to read |
|---|---|
| Claude Blog | [Articles](sources/claude-blog/posts/) |
| Lilian Weng | [Articles](sources/lilian-weng/posts/) |
| Manus Blog | [Articles](sources/manus-blog/posts/) |
| Technical talks and interviews | [Transcripts and translations](sources/talks/posts/) |

## Read or reuse an article

Open the article directory and look for `*.metadata.json`. Its `content_file` points to the reading edition. Resolve file references relative to that directory. Where available, the package also includes source snapshots, translation data and alternative editions. Earlier articles may consist of one Markdown file.

For [talks](sources/talks/manifest.json), the metadata records where the transcript came from. The English transcript, the original captions and the Chinese translation serve different purposes. Keep all three when copying a talk.

To reproduce a collection, choose one Git revision and copy [sources](sources/) and [taxonomy](taxonomy/) from that revision. Retain the directory structure and original metadata. The report feed and the website are separate outputs. This repository does not deploy a GitHub Pages site.

## Check the archive

Run `bash scripts/verify-build.sh` from the repository root with Ruby and Python 3. The check reads the source catalog and verifies that each article package contains its reading edition and every file named by its metadata. It does not assess translation quality or check remote links.

For the legacy Markdown export, run `bash scripts/prepare-collections.sh` in a clean checkout. It replaces the generated collections for Claude Blog, Manus Blog and talks, and writes `taxonomy/index.md`. Use the article directories above for the complete archive, including Lilian Weng.

See the [producer contract](docs/producer-contract.md) for the write procedure and the [archive specification](specs/overview.md) for consistency checks.
