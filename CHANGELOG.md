# Changelog

All notable changes are recorded here. Versions follow Semantic Versioning.

## [0.3.0] - 2026-12-26

### Added

- Mastodon 4.7.4 to 4.7.10 and 5.0.0 to 5.0.4 as destinations, verified with real
  imports on 4.7.10 and 5.0.4. `--allow-newer-patch` accepts later patch releases
  of these series.
- `--continue-on-error` imports the remaining posts when one fails, for example
  because of a damaged or unsupported media file.
- `--include-local-only` and the reason `local_only_requires_option`.
- `warnings` in the preflight report.

### Fixed

- **Local-only posts were imported as public posts.** They are now reported as
  unsupported unless explicitly included.
- **Imported posts could be deleted immediately** when the destination account has
  automated post deletion enabled. `--apply` now refuses to run in that case.
- Exports of accounts with more than about 300 posts failed with HTTP 429 on
  servers using GoToSocial's default rate limit, and resuming hit it again. The
  exporter now waits for the limit to reset.
- Truncated downloads and API responses are retried instead of ending the export.
- Mentions in Markdown posts lost their domain and looked like local accounts of
  the destination. Posts imported by earlier versions are still recognized.
- An import error now names the affected post.
- Archives are read as UTF-8 regardless of the system locale.

## [0.2.0] - 2026-10-28

First public release as **gotosocial-to-mastodon**.

### Added

- English command help, errors, progress, documentation and test fixtures.
- Standalone `--version` in both scripts and consistent release metadata.
- Native-installation quick start, source authentication guide, Docker notes,
  archive specification and troubleshooting reference.
- MIT license, contributor/security guidance, GitHub issue/PR templates and CI.
- Reproducible source packaging with ZIP, tar.gz and SHA-256 checksums.
- Explicit completion summary after apply.

### Preserved

- Historical timestamps and ordered status IDs, media/alt text/focus, content
  warnings, visibility and language.
- Optional exclusion of archived replies and complete long-post threads.
- Read-only preview, checksum verification, source-scoped export resume,
  transactional per-source import and durable per-part duplicate protection.
- Existing 0.1.x archive format, mapping table and continuation keys.
- Exact Mastodon 4.7.3 destination guard and quiet archive-import behavior.

### Validation

- Development build used in an operator-reported real migration: 140 original
  sources imported as 147 statuses, including seven two-part threads. A rerun
  recognized all 140 sources; a rendered historical media post was inspected.
- Local/CI unit tests remain distinct from a full automated Mastodon integration
  test. Other destination versions and Docker import are not claimed as tested.

## [0.1.3] - 2026-10-28

Pre-public development build: complete long-post threads, per-part mappings,
historical ID ordering and source-level transaction tests.

## [0.1.2] - 2026-10-28

Pre-public development build: `--exclude-replies` and separate ignored counts.

## [0.1.1] - 2026-10-28

Pre-public development build: fix empty media placeholders incorrectly rejecting
media posts during preflight; retain normal validation on import.

## [0.1.0] - 2026-10-28

Initial private development package with configurable export, verified archive
and Mastodon Rails importer.

[0.3.0]: https://github.com/hr4fn46ud/gotosocial-to-mastodon/releases/tag/v0.3.0
[0.2.0]: https://github.com/hr4fn46ud/gotosocial-to-mastodon/releases/tag/v0.2.0
