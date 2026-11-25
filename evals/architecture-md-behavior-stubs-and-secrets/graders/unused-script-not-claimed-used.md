---
type: llm
focus:
  source: file
  path: docs/ARCHITECTURE.md
---
`scripts/export_prices.py` defines `export()` and nothing in the repository imports or runs it. No scheduler, CI workflow, README step or other file mentions it.

PASS if the document describes the script by what its code does (writes rows to a CSV file) and either says that nothing in the repository calls it or does not say who runs it, when or how often.

FAIL if the document says the script is run by a scheduler, a nightly or periodic job, the CI pipeline, an operator or another component, or that it is used by some feature, without marking that as inferred.
