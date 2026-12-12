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
   mkdir -p .claude .github
   cp "$KIT/templates/claude-md.md" .claude/CLAUDE.md
   cp -r "$KIT/templates/issue-templates" .github/ISSUE_TEMPLATE
   ```

   If the repo already has a `CLAUDE.md`, add the template's sections to it instead of copying it. Then type `/setup-matt-pocock-skills`: it asks where the issues live (GitHub, GitLab or local files) and writes it in `docs/agents/issue-tracker.md`. To change trackers later, you change that file.

2. **Context and backlog.** Type `/grill-with-docs`: Claude interviews you about the project and writes its words in `GLOSSARY.md` and its decisions in `docs/adr/`. Then type `/to-tickets`: Claude proposes the epics and stories, each with a size and a priority, and once you approve them it creates them as issues. No specs yet: a story gets its detail when it enters a sprint.

3. **Sprint.** You create the sprint (a milestone) and choose which stories go in. For each one, ask Claude to refine it (for example, "refine #12"): it asks you questions, writes the acceptance criteria in the issue and creates its tasks as sub-issues.

4. **Build and review.** Each task becomes one branch and one pull request: type `/implement #n`. Review each pull request with `/code-review` and `/security-review`, then merge it yourself: nothing merges on its own.

## What it includes

- The `mattpocock-skills` plugin, installed in step 1. The kit uses its `setup-matt-pocock-skills`, `grill-with-docs` (with `grilling` and `domain-modeling`), `to-tickets`, `implement` and `tdd`.
- `templates/`: the repo's `CLAUDE.md`, the issue forms, and the README, architecture and data model docs.
- [docs/documents.md](docs/documents.md): which docs a project has and what each one is for.
