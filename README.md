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
   cp "$KIT/templates/workflows/claude-review.yml" .github/workflows/
   ```

   If the repo already has a `CLAUDE.md`, add the template's sections to it instead of copying it. Then type `/setup-matt-pocock-skills`: it asks where the issues live (GitHub, GitLab or local files) and writes it in `docs/agents/issue-tracker.md`. To change trackers later, you change that file.

2. **Context and backlog.** Type `/grill-with-docs`: Claude interviews you about the project and writes its words in `GLOSSARY.md` and its decisions in `docs/adr/`. Then type `/to-tickets`: Claude proposes the epics and stories, each with a size and a priority, and once you approve them it creates them as issues. No specs yet: a story gets its detail when it enters a sprint.

3. **Sprint.** Ask Claude to refine each story you want in the sprint (for example, "refine #12"): it asks you questions, writes the acceptance criteria in the issue and creates its tasks as sub-issues. Then type `/plan-sprint`: it shows you the sprint's tasks in order with their blockers, and once you confirm, it creates the milestone, adds the issues and sets the "blocked by" links.

4. **Build and review.** Each task becomes one branch and one pull request, in one of two ways:
   - With you, for the hard ones: type `/implement #n`.
   - On its own: run `claude --agent master` and give it the milestone link. The master agent takes the sprint's tasks in order and sends each ready one to a coder agent, two at a time, each in its own worktree. A task waits until every task that blocks it is merged.

   The review workflow reviews every pull request with `/code-review` and `/security-review` and labels it `ready-for-review` or `needs-fix`. The master agent sends `needs-fix` pull requests back to a coder, up to 3 rounds; after that the label is `needs-human`. Either way the pull request is assigned to you, and you merge it: nothing merges on its own.

5. **Clean up.** Each task leaves a branch and a worktree. After a sprint, type `/clean-branches`: it deletes the merged ones and offers a pull request for any work left behind, after you confirm.

## Set up GitHub once

The agents and the review workflow need these steps, done by hand once per repo:

1. **Claude for the review workflow.** In Claude Code, type `/install-github-app`: it installs the Claude GitHub App on the repo and saves the secret. If it also adds a code review workflow, delete that one: the kit brings its own. To do it by hand instead, run `claude setup-token` and save the token as the repository secret `CLAUDE_CODE_OAUTH_TOKEN` (Settings > Secrets and variables > Actions > New repository secret), or save an API key as `ANTHROPIC_API_KEY`.
2. **Labels.** From the repo, run:

   ```bash
   gh label create needs-fix --color D93F0B --description "The review found something to fix" --force
   gh label create ready-for-review --color 0E8A16 --description "The review passed: the user reviews and merges" --force
   gh label create needs-human --color B60205 --description "Still failing after 3 fix rounds" --force
   gh label create blocked --color FBCA04 --description "Needs a decision from the user" --force
   gh label create type:task --color 1D76DB --force
   ```

3. **Protect main.** Settings > Rules > Rulesets > New branch ruleset. Target the default branch, turn on "Require a pull request before merging" and "Block force pushes", and save it as Active.
4. **Permissions on your machine.** The coder agents run `git`, `gh` and the project's tests. Claude Code asks you before each new command; to answer fewer prompts, start the master with `claude --agent master --permission-mode auto`.

## What it includes

- The `mattpocock-skills` plugin, installed in step 1. The kit uses its `setup-matt-pocock-skills`, `grill-with-docs` (with `grilling` and `domain-modeling`), `to-tickets`, `implement` and `tdd`.
- `templates/`: the repo's `CLAUDE.md`, the master and coder agents, the `plan-sprint` and `clean-branches` skills, the review workflow, the issue forms, and the README, architecture and data model docs.
- [docs/documents.md](docs/documents.md): which docs a project has and what each one is for.
