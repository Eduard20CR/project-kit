# Documents

The docs a project can have, and what each one is for. All docs are in English.
The backlog (epics, stories and technical items) lives in the issue tracker, not in the docs.
Write each one from its template in `templates/` when one exists.

| File | For | What it contains |
|---|---|---|
| `README.md` | Anyone | The project's front door: the vision (the problem, who it is for, what it does and what success looks like), how to run it locally, how it is deployed, and where the rest of the docs are |
| `GLOSSARY.md` | Anyone | The project's words: each domain term, what it means and the words to avoid. The `domain-modeling` skill writes it during the interview, in its own format (`GLOSSARY-FORMAT.md`, next to the skill in the `mattpocock-skills` plugin), so it has no template in `templates/`. It has no implementation details. It can change during the project |
| `docs/non-functional-requirements.md` | Technical | The rules that always apply: security, performance, cost |
| `docs/architecture.md` | Technical | Where a technical person understands how and why the project is built: the architect's idea, how the pieces fit together, the main flows, and which technologies are used and why. It includes C4 levels 1 (context) and 2 (containers) in Mermaid, to see it visually. It can change during the project |
| `docs/data-model.md` | Technical | The main database schema. It can change during the project |
| `docs/adr/` | Technical | Why each important decision was made, one per file |
| `.claude/CLAUDE.md` | Claude | The rules for Claude, including the Definition of Done |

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
