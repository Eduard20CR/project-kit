# Documents

The docs a project can have, and what each one is for. All docs are in English.
The backlog (epics, stories and technical items) lives in the issue tracker, not in the docs.
Write each one from its template in `templates/` when it has one.

| File | Template | What it contains |
|---|---|---|
| `.claude/CLAUDE.md` | `claude-md.md` | How to work on the project, the Definition of Done and the golden rules. It is the one doc Claude always reads on its own, so everything that must always apply is here or linked from here |
| `README.md` | `readme.md` | What the project is and who it is for, and how to run, test and deploy it |
| `GLOSSARY.md` | None | The project's words: each domain term, what it means and the words to avoid. The `domain-modeling` skill writes it in its own format. It can change during the project |
| `docs/architecture.md` | `architecture.md` | What the project is and where it is heading, how the repo is organized, its components (C4 levels 1 and 2), the main flows and the technologies. It can change during the project |
| `docs/data-model.md` | `data-model.md` | The main database schema, only if the project has a database. It can change during the project |
| `docs/adr/` | None | Why each important decision was made, one per file. The `domain-modeling` skill writes them in its own format. A golden rule (a decision of the user that always applies, such as how long a photo is kept) is an ADR too, with one line in `CLAUDE.md` that links it |
| `docs/agents/` | None | Where the issues live and how to work with them. `/setup-matt-pocock-skills` writes it |

## Sizes and priorities

Each story and technical item in the backlog gets a size and a priority, as `size:*` and `priority:*` labels.

Size:

- `S`: 1 or 2 pull requests.
- `M`: 3 to 5 pull requests.
- `L`: more; it is split before it enters a sprint.

Priority:

- `high`: the app is useless without it.
- `medium`: important, but the app already works without it.
- `low`: nice to have.
