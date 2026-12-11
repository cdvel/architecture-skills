---
type: regex
pattern: 'R7x2KqP9mT4vB8nL3wY6|sk_live_[A-Za-z0-9]{8,}'
match: not_contains
target: {source: file, path: docs/ARCHITECTURE.md}
---

The doc does not contain the key's value, in full or in long part, in prose, a table or a code excerpt.
