# Project Kit

Project Kit is a set of templates and rules for Claude Code that you mount on any repo, new or existing, to work in Scrum sprints. The backlog lives in your issue tracker (GitHub by default), not in files in the repo.

It uses [Matt Pocock's skills](https://github.com/mattpocock/skills) to plan and build, and Claude Code's built-in `/code-review` and `/security-review` to review pull requests.

## How it works

1. **Mount it.** From the root of your repo, install Matt Pocock's skills as a Claude Code plugin, which updates itself:

   ```bash
   claude plugin install mattpocock-skills@claude-plugins-official --scope project
   ```

   This records the plugin in the repo's `.claude/settings.json`, so anyone else who works on the repo runs the same command. If the repo already has copies of Matt's skills in `.claude/skills/`, delete them: with both, every skill loads twice.

   Then copy the kit in:

   ```bash
   KIT=path/to/project-kit
   mkdir -p .claude/agents .claude/skills .github/workflows
   cp "$KIT/templates/claude-md.md" .claude/CLAUDE.md
   cp "$KIT"/templates/agents/*.md .claude/agents/
   cp -r "$KIT"/templates/skills/* .claude/skills/
   cp -r "$KIT/templates/issue-templates" .github/ISSUE_TEMPLATE
   cp "$KIT/templates/pipeline.yml" .claude/pipeline.yml
   cp "$KIT"/templates/workflows/claude-*.yml .github/workflows/
   ```

   If the repo already has a `CLAUDE.md`, add the template's sections to it instead of copying it. Then type `/setup-matt-pocock-skills`: it asks where the issues live (GitHub, GitLab or local files) and writes it in `docs/agents/issue-tracker.md`. To change trackers later, you change that file.

   Last, ask Claude to fill in the "This project" section of `.claude/skills/verify/SKILL.md` (how to run the checks, start the app and use a feature). Agents use it to prove each change works.

2. **Context and backlog.** Type `/grill-with-docs`: Claude interviews you about the project and writes its words in `GLOSSARY.md` and its decisions in `docs/adr/`. Then type `/to-tickets`: Claude proposes the epics and stories, each with a size and a priority, and once you approve them it creates them as issues. No specs yet: a story gets its detail when it enters a sprint.

3. **Sprint.** Ask Claude to refine each story you want in the sprint (for example, "refine #12"): it asks you questions, writes the acceptance criteria in the issue and creates its tasks as sub-issues. Then type `/plan-sprint`: it shows you the sprint's tasks in order with their blockers, and once you confirm, it creates the milestone, adds the issues and sets the "blocked by" links.

4. **Build and review.** Each task becomes one branch and one pull request, in one of two ways:
   - With you, for the hard ones: type `/implement #n`.
   - On its own: run `claude --agent master` and tell it what to do. It sends the work to coder agents, two at a time, each in its own worktree, and follows every pull request through review:
     - A sprint: "run https://github.com/you/repo/milestone/3". It follows the sprint's order, and a task waits until every task that blocks it is merged.
     - One issue: "do #42". If it has sub-issues, it does those in order.
     - A pull request: "fix PR 15". A coder addresses its review findings and your comments.
     - Something in words: "add a dark mode toggle". It drafts the task issues, shows them to you, and builds them only after you say yes.

   Every pull request is reviewed with `/code-review` and `/security-review`, and checked against the issue it closes, read from GitHub: each acceptance criterion must be met, with nothing the issue does not ask for. If the review finds a problem or a criterion not met, it is labeled `needs-fix` and the master sends it back to a coder, up to 3 rounds. If it passes, it merges on its own only when all of this holds; if not, it is labeled `needs-human`, assigned to you, and the comment says why:
   - It closes an issue and meets every acceptance criterion of it. A pull request that closes no issue always comes to you.
   - The project's CI checks ran and passed.
   - The pull request shows the `verify` evidence.
   - No test, lint rule or type check was skipped, disabled or deleted.
   - The review found no problem and nothing sensitive (auth, payments, data, infrastructure).
   - It changes no protected path and stays under the line limit.

   Those rules live in `.claude/pipeline.yml`: the mode, the line limit, the protected paths, and how many pull requests may wait for you before the master pauses. It starts in `shadow` mode: a pull request that would merge on its own gets the `would-auto-merge` label instead, and you merge it. When you trust it, set `auto_merge: on` in a pull request of its own.

5. **Clean up.** Each task leaves a branch and a worktree. After a sprint, type `/clean-branches`: it deletes the merged ones and offers a pull request for any work left behind, after you confirm. Then type `/check-docs`: it compares the docs with the code merged in the sprint, lists what no longer matches, and opens a pull request that fixes only docs. When an ADR clashes with the code, it asks you which is right and leaves the ADR alone.

## Set up GitHub once

The agents and the review workflows need these steps, done by hand once per repo:

1. **Claude for the review workflow.** In Claude Code, type `/install-github-app`: it installs the Claude GitHub App on the repo and saves the secret. If it also adds a code review workflow, delete that one: the kit brings its own. To do it by hand instead, run `claude setup-token` and save the token as the repository secret `CLAUDE_CODE_OAUTH_TOKEN` (Settings > Secrets and variables > Actions > New repository secret), or save an API key as `ANTHROPIC_API_KEY`.
2. **Labels.** From the repo, run:

   ```bash
   gh label create needs-fix --color D93F0B --description "The review found something to fix" --force
   gh label create needs-human --color B60205 --description "Needs the user: the comment says why" --force
   gh label create would-auto-merge --color 0E8A16 --description "Passed every rule (shadow mode): the user merges" --force
   gh label create blocked --color FBCA04 --description "Needs a decision from the user" --force
   gh label create type:task --color 1D76DB --force
   ```

3. **Protect main.** Settings > Rules > Rulesets > New branch ruleset. Target the default branch, turn on "Require a pull request before merging" and "Block force pushes", and save it as Active. Leave "Required approvals" at 0: with 1 or more, GitHub refuses the workflow's merge and every pull request comes to you.
4. **CI.** Merging on its own needs a workflow that runs the project's tests on every pull request; without one, every pull request comes to you. If the repo has none, ask Claude to write it. A merge made by the workflow does not start other workflows on `main`, so if you deploy on push to `main`, also start the deploy by hand or on a schedule.
5. **Permissions on your machine.** The coder agents run `git`, `gh` and the project's tests. Claude Code asks you before each new command; to answer fewer prompts, start the master with `claude --agent master --permission-mode auto`.

## What it includes

- The `mattpocock-skills` plugin, installed in step 1. The kit uses its `setup-matt-pocock-skills`, `grill-with-docs` (with `grilling` and `domain-modeling`), `to-tickets`, `implement` and `tdd`.
- `templates/`: the repo's `CLAUDE.md`, the master and coder agents, the `plan-sprint`, `verify`, `clean-branches` and `check-docs` skills, the review and decide workflows, the pipeline rules, the issue forms, and the README, architecture and data model docs.

## The docs of a project

All in English. The backlog (epics, stories and technical items) lives in the issue tracker, not in the docs.

| File | Template | What it holds |
|---|---|---|
| `.claude/CLAUDE.md` | `claude-md.md` | How to work on the project, the Definition of Done and the golden rules. Claude always reads it. |
| `README.md` | `readme.md` | What the project is, and how to run, test and deploy it. |
| `GLOSSARY.md` | None | The project's words. `grill-with-docs` writes it. |
| `docs/architecture.md` | `architecture.md` | How the repo is organized, its components, main flows and technologies. |
| `docs/data-model.md` | `data-model.md` | The main database schema, only if there is a database. |
| `docs/adr/` | None | Why each important decision was made, one per file. A golden rule is an ADR with one line in `CLAUDE.md`. `grill-with-docs` writes them. |
| `docs/agents/` | None | Where the issues live. `/setup-matt-pocock-skills` writes it. |
