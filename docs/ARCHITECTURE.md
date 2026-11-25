---
title: architecture-skills architecture
generator: architecture-md 0.1.0
generated: 2026-11-25
level: comprehensive
repository: https://github.com/cdvel/architecture-skills.git
commit: fb1be75f5ba572f718a90e1a82dc34f0f543b7fb
commit_short: fb1be75
release_version: 0.1.0
---

# architecture-skills architecture

As of commit fb1be75 (2026-11-25), level comprehensive.

- [Summary](#summary)
- [Diagrams](#diagrams)
- [Components](#components)
- [Infrastructure and deployment](#infrastructure-and-deployment)
- [External integrations](#external-integrations)
- [CI/CD](#cicd)
- [Data flows](#data-flows)
- [Security](#security)
- [Configuration](#configuration)
- [Data stores](#data-stores)
- [Technology stack](#technology-stack)
- [Open work](#open-work)
- [Quick reference](#quick-reference)

Scope note: this repository contains no executable application code. Its "source" is markdown instructions that an agent (Claude Code) reads and follows, JSON manifests, an eval suite, and one small Python example project. Everything below describes what those files say and do. How an agent behaves when it follows them is described only where a file states it or an eval measures it; otherwise it is marked *Inferred:*.

## Summary

**Problem and audience.** Before changing a codebase, an engineer needs to know how its parts fit, why they were built that way, and what the team's words mean. `architecture-skills` is a Claude Code plugin of four skills that write that down in `docs/` next to the code, for engineers and agents working on a repository ([README.md:13](../README.md), [.claude-plugin/plugin.json:4](../.claude-plugin/plugin.json)).

**Capabilities.**

| Skill | Output | Writes |
|---|---|---|
| `architecture-md` | A detailed `ARCHITECTURE.md` read from the code, with `path:line` citations; updates only changed sections on a rerun | `docs/ARCHITECTURE.md` (skills/architecture-md/SKILL.md:8, :12) |
| `adr-md` | One numbered decision record per file, plus a status-consistent index | `docs/adr/*.md`, `docs/adr/README.md` (skills/adr-md/SKILL.md:6, :58) |
| `glossary-md` | One sorted table of terms with a definition and a source each | `docs/GLOSSARY.md` or an existing `GLOSSARY.md`/`TERMINOLOGY.md` (skills/glossary-md/SKILL.md:6-13) |
| `brief` | An architect's brief in chat, with an opinion section | Nothing (skills/brief/SKILL.md:12-14) |

**Key decisions.** The repo has no ADR register, so reasons come from the skill files themselves.

| Decision | Reason | Impact |
|---|---|---|
| The code is the source of truth; every fact cites `path:line`, every inference starts with *Inferred:*, gaps are written down | Stated: docs follow the code and cite both sides of a conflict (skills/architecture-md/SKILL.md:14-15; README.md:16) | Generated docs stay checkable; missing evidence becomes a visible gap (skills/architecture-md/references/quality.md:3-19) |
| Each skill owns one file and reads the others' only if they exist | Stated in the README: "works alone or with the rest" (README.md:68) | No hard dependency between skills; the one cross-write is `adr-md` handing terms to `glossary-md` (skills/adr-md/references/status.md:16-20) |
| Only `glossary-md` writes the glossary; `architecture-md`, `adr-md` and `brief` never do | Stated: "the only writer of the file" (skills/glossary-md/SKILL.md:8); `adr-md` writes only records and the index (skills/adr-md/SKILL.md:58) | One owner per file; terms wait in an ADR's `terms` field until accepted |
| Accepted ADRs are locked; changes go through a new record that supersedes the old one | Stated: the record "is the history of what was decided and why" (skills/adr-md/SKILL.md:49) | History is never rewritten; cosmetic fixes only through `amend` (skills/adr-md/references/status.md:35-41) |
| `architecture-md` is read-only apart from its output file | Stated (skills/architecture-md/SKILL.md:12) | A run never executes the code it documents |
| `brief` never explores source code, even when the doc is missing | Stated (skills/brief/SKILL.md:13) | A brief is only as fresh as `ARCHITECTURE.md`; staleness is reported (skills/brief/SKILL.md:27-41) |
| Skills are plain markdown, with no scripts | Not stated | *Inferred:* nothing needs installing beyond the plugin; behavior depends on the model following the text (rests on: `git ls-files skills` lists only `.md` files) |

**Stack at a glance.** Markdown skill files in the Agent Skills layout, two JSON manifests, YAML and markdown eval cases, Bash fixture scripts, and a Python 3.12 Flask example (see [Technology stack](#technology-stack)).

**Environments.**

| Name | How it is reached | Source |
|---|---|---|
| Installed plugin | `/plugin marketplace add cdvel/architecture-skills`, then `/plugin install architecture-skills@architecture-skills` | README.md:56-59 |
| Eval run | `claude plugin eval . --runs 1 --model <model> --ablation none --scaffold --trust-plugin --allow-tools Write Edit Bash` | evals/RESULTS.md:6 |

No hosted service, staging or production environment is defined in the repo.

## Diagrams

### Level 1: system context

```
+----------+  asks in plain words /     +-------------------------+
| Engineer |  /architecture-skills:<n>  |   architecture-skills   |
| or agent |--------------------------->|   plugin (4 skills)     |
+----------+                            +-----------+-------------+
     ^                                       reads  |  writes
     | answers in chat                       code,  |  docs/ARCHITECTURE.md
     |                                       docs,  |  docs/adr/*.md
     |                                       git    |  docs/GLOSSARY.md
     |                                              v
+------------------+   installs from    +---------------------+
| Claude Code host |<-------------------| GitHub repository   |
| (runs the model  |  plugin marketplace| cdvel/architecture- |
|  and the tools)  |                    | skills              |
+------------------+                    +---------------------+
```

The plugin has no process of its own: Claude Code loads the skill text and the model follows it using the host's file, search and shell tools (skills/architecture-md/SKILL.md:12, :46-56).

### Level 2: containers

```
 .claude-plugin/{plugin,marketplace}.json     (install metadata)
        |
        v
+--------------------------------------------------------------+
| skills/                                                      |
|  +----------------+ +---------+ +-------------+ +---------+  |
|  | architecture-md| | adr-md  | | glossary-md | | brief   |  |
|  | SKILL + 4 refs | | SKILL + | | SKILL + 1   | | SKILL   |  |
|  |                | | 3 refs  | | ref         | |         |  |
|  +-------+--------+ +----+----+ +------+------+ +----+----+  |
+----------|---------------|-------------|-------------|-------+
           | writes        | writes      | writes      | reads
           v               v             v             v
      ARCHITECTURE.md   docs/adr/     GLOSSARY.md   all three +
      (in target repo)  README.md     (in target)   git (read-only)

 adr-md --terms on accept (invocation)--> glossary-md
 architecture-md --reads glossary/ADR index--> (never writes them)

+------------------------+   scaffold + prompt   +----------------+
| evals/ (47 cases)      |---------------------->| claude plugin  |
| prompt, graders, setup |<----- scores ---------| eval           |
+------------------------+                       +----------------+

+------------------------------+
| examples/image-resizer/      |  output of one run of all four skills
+------------------------------+
```

### Level 3: components

`architecture-md` is the only skill whose instructions split into phases and reference files:

```
SKILL.md (ground rules, options, run steps 1-7, report)
   |
   +-- step 2 --> references/regenerate.md  (only if the doc exists)
   +-- step 3,4 -> references/explore.md    (estimate, map, explorers, trace)
   +-- step 5 --> references/sections.md    (outline, frontmatter, threat table)
   +-- step 6,7 -> references/quality.md    (gaps, checks, --verify)
```

`adr-md` loads a reference per intent (`new` -> new.md + template.md; status intents -> status.md; `index` -> status.md + template.md) (skills/adr-md/SKILL.md:25-35). `glossary-md` loads `references/draft.md` only for `draft` (skills/glossary-md/SKILL.md:93). `brief` has no references.

### Level 4: deployment

> **Gap:** The repo defines no runtime, network or cloud resources. Distribution is the plugin marketplace pointing at the repo root (`"source": "./"`, .claude-plugin/marketplace.json:10).
> **Question:** Is the GitHub repository the only distribution channel, and is a release or tag process planned? `git tag` returns no tags at fb1be75.

## Components

### Plugin manifests (`.claude-plugin/`)

- Path: `.claude-plugin/`. Technology: JSON. Purpose: name the plugin and the marketplace that lists it.
- `plugin.json` sets `name: architecture-skills`, `version: 0.1.0`, `license: MIT`, repository `https://github.com/cdvel/architecture-skills` and keywords (.claude-plugin/plugin.json:2-8).
- `marketplace.json` lists one plugin whose `source` is the repo root (.claude-plugin/marketplace.json:7-12).

| File | Role |
|---|---|
| `.claude-plugin/plugin.json` | Plugin identity, version and license |
| `.claude-plugin/marketplace.json` | Marketplace entry that points at the repo root |

*Inferred:* skills are found by convention in `skills/`, because neither manifest lists them (rests on: no `skills` key in .claude-plugin/plugin.json:1-9, and eval prompts load the plugin from the repo root with `plugins: ["../.."]`, evals/architecture-md-trigger-onboarding/prompt.md:5).

### architecture-md

- Path: `skills/architecture-md/`. Technology: markdown. Purpose: write one detailed `ARCHITECTURE.md` from the code, or update only the changed sections (skills/architecture-md/SKILL.md:8).
- **Structure.** Ground rules (SKILL.md:10-16), options (:18-31), two levels (:33-38), confirmations (:40-44), a seven-step run (:46-56) and a report (:58-60).
- **Public surface.** `architecture-md [path] [--level comprehensive|exhaustive] [--sections a,b,c] [--output file] [--verify] [--stride]`, also taken from plain words (SKILL.md:20-31). Output defaults to an existing `ARCHITECTURE.md`, else `docs/ARCHITECTURE.md` (SKILL.md:29).
- **Runs without a yes only if the request says so.** Three confirmations: existing doc, time estimate, update guardrail (SKILL.md:42-44).

| File | Role |
|---|---|
| `SKILL.md` | Trigger description, ground rules, options, run steps, report |
| `references/explore.md` | Counting, time estimate table, map, explorers, discovery signals, findings format, merge, tracing |
| `references/sections.md` | Document layout, frontmatter keys, section contents, priority tiers, threat table, diagram rules, writing rules |
| `references/quality.md` | Gap format, pre-save checks, optional independent check |
| `references/regenerate.md` | Update flow: choice, path-to-section mapping, guardrail, stable and changed sections, preserved notes |

Reasons found in the instructions, as quoted rules:

> "Never fill a gap from general knowledge of how such systems are usually built." (skills/architecture-md/references/quality.md:19)

> "Every section counts as changed, and the guardrail below does not apply, when ... No frontmatter, or a `generator` that doesn't start with `architecture-md`." (skills/architecture-md/references/regenerate.md:7-9)

> "Copy them byte for byte. Never reword one 'for clarity'." (skills/architecture-md/references/regenerate.md:48)

- **Depends on:** read-only git (HEAD, remote, tags, log, diff, file list) (SKILL.md:12); the glossary and ADR index when present (SKILL.md:16, references/sections.md:51); subagents when the host has them, otherwise explorers run one after another (references/explore.md:38-39).
- **Tested by:** four behavior cases and six trigger and skip cases (see [Evals](#evals)).

### adr-md

- Path: `skills/adr-md/`. Technology: markdown. Purpose: record why the system has its shape, one decision per numbered file (skills/adr-md/SKILL.md:8).
- **Intents.** `new`, `propose`, `accept`, `deprecate`, `supersede`, `amend`, `index` (SKILL.md:27-35).
- **Lifecycle.** Draft, Proposed, Accepted, Deprecated, Superseded. Draft and Proposed are editable; the other three are locked (SKILL.md:39-50).
- **Worth-an-ADR test.** A decision qualifies if it changes a trust boundary or who can call whom, the auth model, how data moves, is stored or is protected, a contract others depend on, or a principle later decisions must follow; reversibility weighs heavily (SKILL.md:54).
- **Checks before save.** Six: one decision per record, at least two options, one positive and one negative consequence, worth an ADR, every template section, valid frontmatter (SKILL.md:63-74).
- **Register discovery.** First existing of `docs/adr`, `docs/decisions`, `adr`, `doc/adr`; otherwise asks, default `docs/adr` (SKILL.md:19). Records in other formats are counted but never reformatted (SKILL.md:76-78).

| File | Role |
|---|---|
| `SKILL.md` | Scope, start of run, intents, lifecycle, rules, checks, other formats, report |
| `references/new.md` | `new`: topic, discussion, recon, draft, combined review, save |
| `references/status.md` | `propose`, `accept`, `deprecate`, `supersede`, `amend`, `index` |
| `references/template.md` | Filename pattern, record skeleton, frontmatter fields, header line, index layout |

> "A request to change a locked record's context, options, decision or consequences is refused, even when the request says not to ask: the record is the history of what was decided and why." (skills/adr-md/SKILL.md:49)

> "Run `accept` in the same session only when the user explicitly asks for the record to be accepted ... A decision described as already made, or a general 'go ahead', is not such a request." (skills/adr-md/references/new.md:45; the rule was added in commit 0148dea)

- **Depends on:** `ARCHITECTURE.md` for recon (SKILL.md:21; references/new.md:24); `glossary-md` for term handoff on `accept` (references/status.md:16-20); `git config user.name` for `authors` (references/new.md:36).
- **Tested by:** five behavior cases and eight trigger and skip cases (see [Evals](#evals)).

### glossary-md

- Path: `skills/glossary-md/`. Technology: markdown. Purpose: keep the project's vocabulary in one file that describes the current state (skills/glossary-md/SKILL.md:8).
- **Intents.** `add`, `draft`, `backfill`, `reconcile`, plus a handoff from `adr-md` (SKILL.md:68-110).
- **Format.** Table with Term, Definition, Source. Sources are an ADR link, `Predates ADRs`, `Standard: <name>`, or `Convention` (SKILL.md:30-36). Rows sort by lowest cited ADR number, then by source group, then alphabetically (SKILL.md:39).
- **Replaced terms.** A renamed term keeps a row reading `Don't use; say <new term>.` while the old name still appears outside the glossary (SKILL.md:37).
- **Removal needs a yes** unless the request pre-approves (SKILL.md:55-56).

| File | Role |
|---|---|
| `SKILL.md` | File discovery, format, rules for changes from ADRs, duplicates, workflow per intent, report |
| `references/draft.md` | `draft` steps: read repo, find candidates, detect synonyms and homonyms, cap at about 25 terms, write once after approval |

> "A row citing an ADR changes only that way, or when that ADR is fully superseded or deprecated ... Decline other changes to an ADR-sourced definition; changing it takes a new ADR (adr-md)." (skills/glossary-md/SKILL.md:49)

- **Depends on:** the ADR register, read-only (SKILL.md:13); the README, `ARCHITECTURE.md` and code for `draft` (references/draft.md:5).
- **Tested by:** six behavior cases and eight trigger and skip cases (see [Evals](#evals)).

### brief

- Path: `skills/brief/`. Technology: markdown. Purpose: an architect's brief in chat, built from `ARCHITECTURE.md` (skills/brief/SKILL.md:8).
- **Flow.** Find the doc (`docs/ARCHITECTURE.md`, then root), check that `generator` starts with `architecture-md`, measure staleness with `git merge-base --is-ancestor` and `git rev-list --count <commit>..HEAD -- . ':(exclude)<doc>'`, then read only the sections each part needs (SKILL.md:16-47).
- **Output layout.** Verdict first line, Source, Picture, Parts, A request end to end, Where to start reading, Assessment (opinion); under about 120 lines (SKILL.md:53-69).
- **Facts versus opinions.** Facts cite the doc section or ADR id in square brackets; opinions appear only in the verdict's last sentence and the Assessment (SKILL.md:79-87).

> "Before calling a choice a weakness, look for its reason ... If none is recorded, say so: a missing reason is an open question, not proof of a mistake." (skills/brief/SKILL.md:51)

| File | Role |
|---|---|
| `SKILL.md` | The whole skill: scope, doc discovery, origin and staleness checks, layout, representation rules |

- **Depends on:** `ARCHITECTURE.md`, the ADR index, the glossary, read-only git.
- **Tested by:** four behavior cases and six trigger and skip cases (see [Evals](#evals)).

### Evals

- Path: `evals/`. Technology: markdown with YAML frontmatter, YAML, Bash. Purpose: check that each skill loads for its own requests and behaves correctly on small fixture repos (README.md:254).
- **Counts at fb1be75.** 47 case folders: 19 behavior cases (have `setup.sh` and `case.yaml`) and 28 trigger or skip cases (only `prompt.md` and `graders/`). The `type:` lines in grader files count 49 `regex`, 55 `tool_used`, 18 `llm` and 16 `file_exists`.
- **Case anatomy.** `prompt.md` holds frontmatter (`name`, `description`, `tags`, `plugins: ["../.."]`, `max_turns`, `allowed_tools`, sometimes `timeout_seconds`) and the user request as the body (evals/architecture-md-behavior-regenerate-keep/prompt.md:1-10). `case.yaml` names `setup.sh` as the scaffold script (evals/architecture-md-behavior-regenerate-keep/case.yaml:1-4). Graders are one file each (evals/architecture-md-behavior-regenerate-keep/graders/).
- **Grader types.** `tool_used` (a skill fired, or a tool was not used, evals/adr-md-skip-rfc/graders/skill-not-fired.md:1-8); `regex` on a written file (evals/architecture-md-behavior-regenerate-keep/graders/keep-block-verbatim.md:1-7); `file_exists` with `exists: false` (evals/brief-behavior-no-doc/graders/no-doc-created.md:1-4); `llm` against the last message (evals/brief-behavior-no-doc/graders/suggests-architecture-md.md:1-10).
- **Budgets.** `max_turns` is 4 for all 28 trigger cases, 15 to 40 for behavior cases; `timeout_seconds` is 600, 900 or 1200 (counted over `evals/*/prompt.md`).
- **Results file.** `evals/RESULTS.md` records the last full run (2026-11-14, Claude Code 2.1.325), per-case pass or fail for Opus 5.5, Sonnet 5.5 and Haiku 5.5, and footnotes for failures (evals/RESULTS.md:3, :11-36). `evals/results/` is git-ignored (.gitignore:1).

| Path | Role |
|---|---|
| `evals/RESULTS.md` | Run command, per-case results, triggering summary, citation and context-cost measurements |
| `evals/<skill>-behavior-*/` (19) | Fixture builder, prompt and graders for one behavior |
| `evals/<skill>-trigger-*/`, `evals/<skill>-skip-*/` (28) | Prompt and one `skill-fired` or `skill-not-fired` grader |

Behavior cases by skill: `architecture-md` four (fresh-run, glossary-terms, missing-deploy, regenerate-keep); `adr-md` five (new-complete, single-option, locked-edit, supersede, accept-supersedes); `glossary-md` six (add-empty-repo, existing-terminology, adr-handoff, draft-from-repo, replaced-term, reconcile-preapproved); `brief` four (full-brief, no-doc, not-generated, stale-doc).

> "the eval sandbox blocks the `git` binary, and the model left `authors` empty and said why, as the skill specifies. The check was changed to accept that" (evals/RESULTS.md:33)

- **Tested by:** the suite is itself the test; no test of the suite.

### Example project (`examples/image-resizer/`)

- Path: `examples/image-resizer/`. Technology: Python 3.12, Flask, Redis, PostgreSQL, Pillow. Purpose: a 10-file test service plus the output of one run of all four skills, linked from the README (README.md:68).
- Generated artifacts: `docs/ARCHITECTURE.md` (1,005 lines, generated 2026-11-14 at commit `c996f9c`, examples/image-resizer/docs/ARCHITECTURE.md:2-6), `docs/adr/0001-resize-images-in-a-separate-worker.md` and index, `docs/GLOSSARY.md` (three terms), `BRIEF.md` (102 lines). These are skill output and are not re-documented here.

| File | Role |
|---|---|
| `api/app.py` | Flask API: `POST /v1/images`, `GET /v1/images/<job_id>`, `GET /healthz` (api/app.py:30, :52, :64) |
| `worker/worker.py` | Pops jobs from Redis list `resize:jobs`, writes 128x128 and 512x512 PNGs, updates the row (worker/worker.py:14, :33, :48-52) |
| `migrations/001_create_jobs.sql` | `jobs` table and status index (migrations/001_create_jobs.sql:1-9) |
| `Dockerfile` | One image for both processes; `CMD` runs gunicorn with 2 workers (Dockerfile:8-10) |
| `.github/workflows/ci.yml` | `compileall` check, then image build and push on `main` (.github/workflows/ci.yml:9-27) |
| `.env.example`, `requirements.txt`, `README.md`, `api/__init__.py`, `worker/__init__.py` | Config sample, pins, run note, package markers |

Reasons quoted from comments: `MAX_UPLOAD_BYTES = 10 * 1024 * 1024  # must match the proxy's body size limit` (api/app.py:19); `# Back off because the shared volume is sometimes slow to show new files.` (worker/worker.py:46); `# One image runs both processes; the worker overrides the command.` (Dockerfile:8).

The same files are copied into the `evals/*/setup.sh` fixtures as heredocs (evals/architecture-md-behavior-regenerate-keep/setup.sh:8-33 shows the pattern), so the eval fixtures and the example are separate copies. *Inferred:* they can drift apart (rests on: no step in the repo compares them).

### Top-level documents

| File | Role |
|---|---|
| `README.md` | Project homepage: diagram of how the skills connect, uses, install, per-skill options and examples, tests, background (README.md:1-265) |
| `LICENSE` | MIT license text (LICENSE:1-21) |
| `.gitignore` | Ignores `evals/results/` (.gitignore:1) |

## Infrastructure and deployment

> **Gap:** No container, orchestration or infrastructure-as-code files exist for the plugin itself. The plugin is a set of files installed by Claude Code from a marketplace entry that points at the repo root (.claude-plugin/marketplace.json:7-12).
> **Question:** Is there any hosting or publishing step beyond pushing to GitHub?

The only container and pipeline files are inside the example project (examples/image-resizer/Dockerfile:1-10, examples/image-resizer/.github/workflows/ci.yml:1-27). They belong to the example service and are not run for this repo.

## External integrations

| Service | Purpose | How used | Source |
|---|---|---|---|
| Claude Code plugin host | Loads the skills, supplies the model and tools | Install via marketplace commands; skills are invoked as `/architecture-skills:<name>` or by plain request | README.md:56-68 |
| GitHub (`cdvel/architecture-skills`) | Source of the plugin | `marketplace add cdvel/architecture-skills` | README.md:57; .claude-plugin/plugin.json:6 |
| `claude plugin eval` | Runs the eval cases | Command line in the results file | evals/RESULTS.md:6 |
| Host question tool and subagents | Optional host features | Skills ask "in plain text, or with the harness's question tool if it has one" and use subagents "if available" | skills/architecture-md/SKILL.md:42; skills/architecture-md/references/explore.md:38-39 |
| Other skills (`glossary-md` from `adr-md`) | Term handoff | "If the `glossary-md` skill is available, invoke it with intent `add`" | skills/adr-md/references/status.md:18 |

Authentication, endpoints, timeouts and retries are the host's concern. Nothing in the repo calls a network service directly.

## CI/CD

> **Gap:** The repo has no `.github/workflows/` at the root and no other CI definition. Evals are run by hand with the command in evals/RESULTS.md:6.
> **Question:** Are the evals meant to run in CI, and with what budget? The last full run is recorded as costing $4.15 plus $5.61 for partial reruns (evals/RESULTS.md:3).

The example project has a pipeline (see [Components](#example-project-examplesimage-resizer)); it is skill-generated fixture material, not this repo's pipeline.

## Data flows

These are agent runs driven by the skill text. The hops below are what the files instruct; they are not measured traces.

### Writing ARCHITECTURE.md (`architecture-md`)

```
User            Agent following SKILL.md            Repo / git
 | "document the     |                                  |
 |  architecture"    |                                  |
 |------------------>| 1 Inputs: HEAD, remote, version  |
 |                   |--------------------------------->| read-only git
 |                   | 2 Existing doc? (regenerate.md)  |
 |                   | 3 Estimate, ask to continue      |
 |<------------------|                                  |
 |   yes             |                                  |
 |------------------>| 4 Map, explorers, merge, trace   |
 |                   |--------------------------------->| read files
 |                   | 5 Plan outline  6 Write sections |
 |                   | 7 Checks, write file once        |
 |                   |--------------------------------->| docs/ARCHITECTURE.md
 |<------------------| Report (sections, gaps, conflicts)
```

1. **Inputs** record the full and short SHA of HEAD, the remote URL with credentials removed, and the release version; uncommitted source changes are announced because the doc reads the working tree but records HEAD (skills/architecture-md/SKILL.md:50).
2. **Existing doc.** If the output exists, show its `release_version`, `generated` date, `commit`, age, commits since and files changed, then offer Update (default), Rewrite or Cancel (references/regenerate.md:5-16).
3. **Estimate.** Minutes = base (20 comprehensive, 30 exhaustive) times the larger of the file factor and the line factor; the table runs from factor 0.5 (up to 50 files, 5k lines) to 4 (above 1,500 files, 300k lines), and at factor 4 it suggests `--sections` (references/explore.md:10-22). The run asks to continue (SKILL.md:52).
4. **Explore.** One quick pass lists every unit in a table (unit, root path, language, files, lines, entry points); one explorer per unit plus cross-cutting explorers; units above about 150 files or 20k lines split again; at most about 8 explorers at once; at factor 0.5 no subagents (references/explore.md:24-39). Explorers return a fixed findings format with `facts`, `inferences`, `open_questions`, `links`, `terms`, `uncovered` (references/explore.md:54-74). A merge removes duplicates and re-reads cited lines to settle contradictions (references/explore.md:76-82). Tracing follows one real entry point per kind hop by hop (references/explore.md:84-86).
5. **Plan and write.** Sections follow a fixed order; Components is written first and Summary last (references/sections.md:63-65).
6. **Check and save.** Pre-save checks cover completeness, evidence (about ten sampled citations), existing docs, coverage by reader, headings and links, and size; `--verify` adds a fresh subagent that checks about 20 claims (references/quality.md:21-34). The file is written once.

Failure behavior: a file that cannot be read becomes a gap naming it; missing evidence never stops the run (skills/architecture-md/SKILL.md:13; references/quality.md:3-19).

### Updating an existing doc

1. Diff from the recorded commit to HEAD, ignoring the doc's own file; map changed paths to sections (references/regenerate.md:20-34).
2. If more than a quarter of sections come out changed, stop and offer Continue (default), Rewrite or Narrow (references/regenerate.md:38-44).
3. Copy stable sections byte for byte after checking cited paths, lines, commands and env vars (references/regenerate.md:46-48).
4. Rewrite changed sections from current code, set `previous_commit`, `previous_date` and `previous_version`, and write "Changes since previous version" (references/regenerate.md:50-58).
5. Blocks between `<!-- keep -->` and `<!-- /keep -->`, and a "Team notes" section, are copied in place in every mode (references/regenerate.md:62-65). The eval `keep-block-verbatim` checks this (evals/architecture-md-behavior-regenerate-keep/graders/keep-block-verbatim.md:3).

### Recording and accepting a decision (`adr-md` to `glossary-md`)

```
User ---- "record why we chose X" ----> adr-md new
                                         | discuss, recon, draft, 6 checks
                                         | combined review, save (Draft/Proposed)
User ---- "accept 7" ------------------> adr-md accept
                                         | set Accepted; old records -> Superseded
                                         | regenerate header lines + index rows
                                         +--invoke add (id, path, terms)--> glossary-md
                                                                            | dedupe, write rows
                                                                            v
                                                                    docs/GLOSSARY.md
```

- `new` asks for everything missing in one message, reads `ARCHITECTURE.md` and up to three to seven source files, and cites only paths that exist (skills/adr-md/references/new.md:9-26).
- `accept` marks each record in `supersedes` as `Superseded` with a back-link, keeps a partly replaced record's status, and hands terms to `glossary-md`; with no `glossary-md` skill it lists the terms in the report (references/status.md:11-20).
- In the handoff, a non-Accepted record adds nothing; an empty `terms` adds nothing; a missing `terms` field proposes terms from the text (skills/glossary-md/SKILL.md:85-87).
- The eval `adr-md-behavior-accept-supersedes` checks the old record's body is intact, the back-link is present, the index is updated and terms are handed over (evals/adr-md-behavior-accept-supersedes/graders/).

### A brief (`brief`)

1. Locate the doc; stop with a suggestion if none exists (skills/brief/SKILL.md:16-24).
2. Verify the origin from `generator`, else ask whether to continue (SKILL.md:20-25).
3. Run the two `git` commands; report 0, N behind, unmeasurable, or unchecked (SKILL.md:27-41).
4. Read frontmatter and Summary, then only the sections each part needs; read an ADR only to check the reason before criticizing (SKILL.md:43-47).
5. Reply with the verdict paragraph as the very first line (SKILL.md:55; fix in commit d44e859).

### Triggering

Each skill's `description` field lists the requests it fires on and the near misses it stays out of (skills/architecture-md/SKILL.md:3; skills/adr-md/SKILL.md:3; skills/glossary-md/SKILL.md:3; skills/brief/SKILL.md:3). The 28 trigger and skip cases check this per skill (evals/RESULTS.md:40-47). *Inferred:* routing happens in the host from these descriptions, since no router exists in the repo.

## Security

**Authentication and authorization.** None in the repo. Access to the repo and to the user's files is whatever the host and the user grant the session. Evals pass an explicit tool allowlist, for example `allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]` (evals/architecture-md-behavior-regenerate-keep/prompt.md:8) and `--allow-tools Write Edit Bash` on the command line (evals/RESULTS.md:6).

**Secrets.** The repo holds none. The doc-generating skill records the remote URL "with any embedded credentials removed" (skills/architecture-md/SKILL.md:50; references/sections.md:17).

**Transport and storage encryption.** Not applicable; the repo has no network code.

**Trust boundaries.**

1. Skill text to model: the files in `skills/` are instructions the agent follows.
2. Target repository to agent: the code, docs and comments of the repo being documented are read by the agent. Instructions stored in a target repo would be read in the same context as the skill text. *Inferred:* no skill tells the agent to treat file contents as data and not as instructions (rests on: `grep -i untrusted|inject` over `skills/` finds no match).
3. Agent to filesystem: writes are confined by text to one file per skill (skills/architecture-md/SKILL.md:12; skills/adr-md/SKILL.md:58; skills/glossary-md/SKILL.md:8; skills/brief/SKILL.md:14). Enforcement is by the model following the text, plus the host's permission mode; the repo adds no technical block.

### Threat table

| Threat | Where it applies | Mitigation | Status | Gap |
|---|---|---|---|---|
| Credential theft | `architecture-md` records the remote URL | Credentials stripped from the recorded URL (skills/architecture-md/SKILL.md:50) | partial | Only the recorded URL is covered; no rule keeps secrets read from `.env` or config out of a written doc. Config discovery reads "example env files" (references/explore.md:50) |
| Traffic interception | n/a | n/a | n/a | The repo has no network code |
| Token or request replay | n/a | n/a | n/a | No tokens or requests |
| Confused deputy and privilege escalation | Agent acting for the user with the user's tools | Read-only rule and one-file write rule per skill (skills/architecture-md/SKILL.md:12; skills/adr-md/SKILL.md:58) | partial | Text-only rules; the host permission mode is the enforcement. `adr-md` can edit a status line in an old-format record after a yes (skills/adr-md/SKILL.md:78) |
| Injection | Content of the repo being documented, read into the agent's context | None found | not mitigated | No instruction to treat file text as data (see trust boundary 2) |
| Sensitive data in logs | The written docs and chat replies | Remote credentials stripped (SKILL.md:50) | partial | Same gap as credential theft; no rule on quoting secrets in code excerpts (references/sections.md:91 requires quoting code with its path) |
| Resource exhaustion | Large repos | Estimate, ask to continue, at most about 8 explorers, a split suggestion above about 3,500 doc lines (references/explore.md:10-39; references/quality.md:30) | mitigated | Eval budgets bound test runs: `max_turns`, `timeout_seconds` (evals/architecture-md-behavior-regenerate-keep/prompt.md:6-7) |
| Abuse without rate limits | n/a | n/a | n/a | No service |
| Dependency supply chain | Install from the GitHub marketplace entry; evals need the `claude` CLI | `version` in plugin.json (.claude-plugin/plugin.json:3) | partial | `source` is `./` with no pinned ref or tag (.claude-plugin/marketplace.json:10); `git tag` is empty at fb1be75. The skills have no code dependencies |

## Configuration

There are no environment variables, config files or feature flags for the plugin itself. Behavior is set per run by options and plain words.

| Setting | Skill | Default | Where defined |
|---|---|---|---|
| `path` | architecture-md | Repo root, else current folder | skills/architecture-md/SKILL.md:26 |
| `--level` | architecture-md | `comprehensive`; the existing doc's `level` on update | SKILL.md:27; references/regenerate.md:12 |
| `--sections` | architecture-md | All | SKILL.md:28 |
| `--output` | architecture-md | Existing doc, else `docs/ARCHITECTURE.md` | SKILL.md:29 |
| `--verify` | architecture-md | Off | SKILL.md:30 |
| `--stride` | architecture-md | Off | SKILL.md:31 |
| Register location | adr-md | First of `docs/adr`, `docs/decisions`, `adr`, `doc/adr`; ask if none, default `docs/adr` | skills/adr-md/SKILL.md:19 |
| Number padding | adr-md | Four digits, or the register's own | skills/adr-md/references/new.md:34 |
| Glossary location | glossary-md | Existing `GLOSSARY.md` or `TERMINOLOGY.md`; else `docs/GLOSSARY.md` | skills/glossary-md/SKILL.md:12 |
| Brief doc path | brief | `docs/ARCHITECTURE.md`, then root | skills/brief/SKILL.md:18 |
| Pre-approval | all four | Stated in the request ("go ahead without asking") | skills/architecture-md/SKILL.md:44; skills/adr-md/SKILL.md:61; skills/glossary-md/SKILL.md:56 |

The architecture doc's own frontmatter keys, in order: `title`, `generator`, `generated`, `level`, `repository`, `commit`, `commit_short`, `release_version`, and for updates `previous_commit`, `previous_date`, `previous_version` (skills/architecture-md/references/sections.md:12-24). The doc's `generator` value `architecture-md 0.1.0` is written in skills/architecture-md/references/sections.md:14 and equals `plugin.json` `version` (.claude-plugin/plugin.json:3). *Inferred:* the two are kept equal by hand (rests on: no script or CI in the repo).

Per-environment differences: none.

## Data stores

There is no database. The "stores" are markdown files in the target repo.

| Store | Written by | Shape | Source |
|---|---|---|---|
| `docs/ARCHITECTURE.md` | architecture-md | YAML frontmatter, then sections in a fixed order | skills/architecture-md/references/sections.md:3-51 |
| `docs/adr/NNNN-slug.md` | adr-md | Frontmatter fields `id`, `title`, `status`, `status_note`, `date`, `revised`, `authors`, `deciders`, `supersedes`, `supersedes_in_part`, `superseded_by`, `superseded_in_part_by`, `related`, `terms`, then Context, Options considered, Decision, Consequences, References | skills/adr-md/references/template.md:7-72 |
| `docs/adr/README.md` | adr-md | Table of ADR, Title, Status, Date, one row per record in number order | skills/adr-md/references/template.md:83-102 |
| `docs/GLOSSARY.md` | glossary-md | Preamble plus table of Term, Definition, Source | skills/glossary-md/SKILL.md:17-28 |

- **Schema changes.** The ADR filename never changes and status lives only in frontmatter (skills/adr-md/references/template.md:3-5). Status changes regenerate the record's header line and index row (skills/adr-md/references/status.md:3).
- **Concurrency.** `glossary-md` is "the only writer of the file" (skills/glossary-md/SKILL.md:8); `adr-md` writes records and its index only (skills/adr-md/SKILL.md:58). Two simultaneous runs on one file are not addressed. See [Open work](#open-work).
- **Backups, retention.** Git history of the target repo; the repo defines nothing else.

## Technology stack

| Area | Technology | Version | Pinned in |
|---|---|---|---|
| Skill format | Agent Skills (`SKILL.md` with `name` and `description` frontmatter) | not versioned | skills/*/SKILL.md:1-4 |
| Plugin metadata | Claude Code plugin and marketplace JSON | plugin 0.1.0 | .claude-plugin/plugin.json:3 |
| Eval runner | `claude plugin eval`, Claude Code | 2.1.325 | evals/RESULTS.md:3 |
| Eval models | Opus 5.5, Sonnet 5.5, Haiku 5.5 | as named | evals/RESULTS.md:11 |
| Fixture scripts | Bash with `set -e`, `git` | not pinned | evals/architecture-md-behavior-regenerate-keep/setup.sh:1-4 |
| Example runtime | Python | 3.12 | examples/image-resizer/Dockerfile:1 |
| Example libraries | Flask 3.0.3, gunicorn 22.0.0, psycopg[binary] 3.2.1, redis 5.0.8, pillow 10.4.0 | pinned | examples/image-resizer/requirements.txt:1-5 |
| Example data | PostgreSQL (`jobs` table), Redis list `resize:jobs` | not stated | examples/image-resizer/migrations/001_create_jobs.sql:1-9; api/app.py:48 |
| Example CI | GitHub Actions: `actions/checkout@v4`, `actions/setup-python@v5` | as named | examples/image-resizer/.github/workflows/ci.yml:12-13 |
| Docs | Markdown with Mermaid (README diagram) | not pinned | README.md:20-44 |
| License | MIT | n/a | LICENSE; .claude-plugin/plugin.json:7 |

## Open work

No TODO, FIXME or HACK marks pending work on this repo. The marker words appear only as rules in the skill files (skills/architecture-md/references/regenerate.md:34; skills/architecture-md/references/sections.md:48, :72) and as a quoted example in README.md:108. The fixtures under `evals/` carry deliberate markers for the cases (evals/architecture-md-behavior-missing-deploy/setup.sh:62; evals/brief-behavior-no-doc/setup.sh:126, :139, :192).

Visible gaps in the repo:

| Area | Observation | Evidence |
|---|---|---|
| Evals not in CI | Run by hand; no root workflow | no `.github/workflows/` at the root; evals/RESULTS.md:6 |
| Haiku 5.5 | Four `adr-md` behavior cases fail; four cases were not run; README lists Haiku 5.5 as not supported | evals/RESULTS.md:16-21, :25-26; README.md:7 |
| Result freshness | `adr-md` and `brief` "have not changed since `d44e859`", which the git log supports for `skills/adr-md` and `skills/brief` (last change 2026-10-11) | evals/RESULTS.md:3 |
| Fixture duplication | Example project files are copied into fixture scripts | evals/architecture-md-behavior-regenerate-keep/setup.sh:8-33; examples/image-resizer/ |
| Version coupling | `architecture-md 0.1.0` string and `plugin.json` version updated by hand | skills/architecture-md/references/sections.md:14; .claude-plugin/plugin.json:3 |
| Concurrency | No rule for two runs writing one doc or glossary | skills/glossary-md/SKILL.md:8 |
| Untrusted input | No instruction about instructions inside the repo being read | see [Security](#security) |
| Release process | No tags; marketplace `source` is `./` | `git tag` empty; .claude-plugin/marketplace.json:10 |

Conflicts between docs and code: none found. The README's counts match the tree (47 cases, 28 trigger and 19 behavior, README.md:254), and its description of the example as a "10-file test service" matches the ten non-doc files under `examples/image-resizer/`.

## Quick reference

**Key paths**

| Path | What |
|---|---|
| `skills/<name>/SKILL.md` | Entry point and trigger description of each skill |
| `skills/architecture-md/references/` | Phases of the doc run |
| `skills/adr-md/references/template.md` | ADR and index layout |
| `skills/glossary-md/references/draft.md` | Glossary `draft` steps |
| `.claude-plugin/` | Plugin and marketplace manifests |
| `evals/RESULTS.md` | Latest eval results |
| `examples/image-resizer/docs/` | Example outputs of all four skills |

**Commands**

```
/plugin marketplace add cdvel/architecture-skills
/plugin install architecture-skills@architecture-skills
/architecture-skills:architecture-md   /architecture-skills:adr-md
/architecture-skills:glossary-md       /architecture-skills:brief
claude plugin eval . --runs 1 --model <model> --ablation none --scaffold --trust-plugin --allow-tools Write Edit Bash
```

Install commands: README.md:56-59. Invocation form: README.md:68. Eval command: evals/RESULTS.md:6.

**Troubleshooting notes found in the docs**

- A brief in a repo without docs should say no `ARCHITECTURE.md` was found and suggest `architecture-md` (README.md:64).
- If a brief says its doc is N commits behind, rerun `architecture-md` (skills/brief/SKILL.md:39).
- In the eval sandbox `git` is blocked, so `adr-md` leaves `authors` empty (evals/RESULTS.md:33).
