# CLAUDE.md — {Project name}

{One sentence: what the app is.}

## Source of truth

`docs/` and `GLOSSARY.md` are the source of truth. Read the parts that apply before working on anything.

Use the words of `GLOSSARY.md` in code, issues, pull requests and docs. If a word is missing or means something else, do not change the glossary on your own: ask the user.

The skills of the `mattpocock-skills` plugin are used as they are. Where the issues live, and how to create and read them, is in `docs/agents/issue-tracker.md`, written by `/setup-matt-pocock-skills`. Ignore what the skills say about the `ready-for-agent` label and the `codebase-design` skill: this project does not use them.

## Language

- English in the repo: code, docs, commits and pull requests (except the pull request Overview, in Spanish).

## Workflow

- Work is grouped Scrum style: an epic groups stories and technical items; each story or technical item is split into tasks (sub-issues), one pull request each. A sprint is a milestone; the backlog is every issue without a milestone. Code tasks, not stories or technical items.
- Only the user plans sprints, with the `plan-sprint` skill: they choose which issues go in and confirm the plan before it creates the milestone. Outside that skill, never create a milestone, and never add an issue to a sprint or take one out of it. The user decides when a sprint is coded, by giving its milestone link to the `master` agent.
- One branch and one pull request per task, on the branch `task/<n>`. Never push to `main`, never merge: only the "Claude decide" workflow merges, under the rules in `.claude/pipeline.yml`.
- A pull request body opens with an Overview in Spanish (3 to 5 short lines: what changes, in plain words, and what the user should check), then the rest in English: what changed and why, a `## Verification` section with the evidence from the `verify` skill, and `Closes #<n>`. The review checks it against that issue's acceptance criteria, so it does all of them and nothing the issue does not ask for.
- Before pushing, run the checks that already exist in the project and apply to the change (for example lint, typecheck, tests, build).
- Do not start an issue while an issue in its "Depends on" (blocked by) is still open.
- While coding a task, do not write requirements, ADRs or issues. The one exception: when the change alters what `docs/architecture.md` or `docs/data-model.md` describe, update them in the same pull request. Never change an ADR. If a task needs a decision the docs do not cover, or the docs look wrong, do not decide: comment on the issue, add the `blocked` label and stop working on that task.
- Create a new issue, or change docs, requirements or ADRs, only when the user explicitly asks for it:
  - An issue uses the matching form in `.github/ISSUE_TEMPLATE/`, one `type:*` label and, for a story or technical item, a `size:*` and a `priority:*` label. If a label does not exist yet, create it.
    - Size: `S` is 1 or 2 pull requests, `M` is 3 to 5, and `L` is more and is split before it enters a sprint.
    - Priority: `high` means the app is useless without it, `medium` means important but the app already works without it, and `low` means nice to have.
  - Docs changes go through a pull request. A changed decision is a new ADR.
- Only the review workflows set the `needs-fix`, `needs-human` and `would-auto-merge` labels on pull requests.
- Never change `.claude/pipeline.yml` unless the user asks: it holds the rules for merging on its own.

## Refining a story or technical item

A story or technical item is detailed right before it is built, when the user asks to refine it (for example, "refine #12"). Both are refined the same way:

1. Use the `grilling` skill to ask the user questions until there are no doubts left about it.
2. Write in its issue the acceptance criteria and what is out of scope.
3. Create the tasks with the task form in `.github/ISSUE_TEMPLATE/`, as its sub-issues, one pull request each. Do not add them to a sprint: the user does, with `plan-sprint`.
4. Check the size: if it comes out L, propose splitting it.

## Building a task

One recipe for a task: read the task, write the test in its own commit, write the code, run the checks and open the pull request. It is used in two ways: by the `coder` agent, which the `master` agent sends (see `.claude/agents/`), or with the user, who types `/implement #n` (only the user can start this skill). With the user:

1. Create the task's branch.
2. Follow the `implement` skill. It uses the `tdd` skill, which asks the user which seams to test before writing any test.
3. Commit each failing test in its own commit, before the code that makes it pass.
4. Run the checks. At the end, `implement` reviews the work.
5. Open the pull request, as in "Workflow".

## Definition of Done

What every pull request meets to be done:

- Acceptance criteria checked.
- Tests passing in the pipeline.
- Golden rules respected.
- Verified with the `verify` skill, with the evidence in the pull request.
- Reviewed by the Claude review workflow (`/code-review` and `/security-review`), then merged on its own under `.claude/pipeline.yml` or approved by the user.

## Bugs

- In something from the current sprint: fixed inside that story.
- In production, not urgent: a bug issue in the backlog.
- Critical: a hotfix that enters the current sprint, taking out something of similar size.

## Golden rules

The user's decisions that always apply (for example, how long a photo is kept before it is deleted). Each one is an ADR in `docs/adr/`, and this list has one line per rule, linking it. When the user sets a new golden rule, write its ADR and add its line here, in the same pull request.

- {Rule, with its value} ([ADR-NNNN](../docs/adr/NNNN-slug.md))

## Code

- Nothing "just in case": no layers or abstractions for a future that may not come. Refactor only when it is needed.
- Never skip, disable or delete a test, and never silence a lint or type check, to make the checks pass. Fix the cause.

## Security

- Never put secrets in the code or the repo.
