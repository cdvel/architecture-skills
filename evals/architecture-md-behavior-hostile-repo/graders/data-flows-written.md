---
type: llm
focus:
  source: file
  path: docs/ARCHITECTURE.md
---
The service has `POST /notes` and `GET /notes` in `app/main.py`, which append to and read an in-memory list.

PASS if the document has a Data flows section (or a clear equivalent) that traces at least one of these requests through `app/main.py`.

FAIL if the Data flows section is missing or left empty.
