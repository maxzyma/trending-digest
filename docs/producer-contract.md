# Producer Contract

## Role

Producers deliver reproducible public article packages to this archive.
Run extraction, translation, scheduling, rendering of the website and remote delivery separately.

## Input boundary

Use a versioned canonical article package with these fields.

- stable document and block identifiers
- source URL and source revision hash
- structured content and optional translation overlays
- generator and policy versions
- content-addressed asset references

Render the Markdown reading edition and other publishing formats independently from the same package.

## Archive transaction

1. Validate the canonical package and translation coverage.
2. Produce a read-only archive plan.
3. Render quoted, valid YAML front matter and Markdown.
4. Stage the post, source index, and public manifest together.
5. Check the staged content against the source index and manifest. Run `bash scripts/verify-build.sh` in the staged checkout to verify file references.
6. Apply the write only after explicit approval or automation policy permits it.
7. Commit and push as separate, explicit orchestration operations.

## Public manifest

Example of an optional `sources/<source>/manifest.json` record.

```json
{
  "schema_version": "archive-manifest.v1",
  "documents": [
    {
      "document_id": "source:stable-id",
      "source_url": "https://example.com/article",
      "source_revision": "sha256:...",
      "archive_path": "sources/source/posts/YYYY/MM/article.md",
      "published_at": "YYYY-MM-DD",
      "generator_version": "article-pivot@..."
    }
  ]
}
```

It must not contain credentials, internal URLs, destination IDs, retries,
dead-letter state, scheduler cursors, or notification routing.

## Legacy compatibility

`sources/claude-blog/state/processed.json` remains temporarily because the
current production script uses it for URL deduplication. New producers must not
adopt this file. Keep it until its replacement has been populated and the old producer has stopped writing it.
