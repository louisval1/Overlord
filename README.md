# Overlord

Overlord Game development

**Playtest in your browser:** https://louisval1.github.io/Overlord/ (rebuilt on every merge to main; the CI run also keeps an `overlord-web` artifact).

## Studio setup

This repository is built on the
[Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios)
template (MIT, see [LICENSE](LICENSE)), copied in at upstream commit
`abc0de7` (framework version 1.3.0). It provides the `CLAUDE.md`, `project.yaml`
and `.claude/` setup (agents, skills, hooks, engine references) that turn
Claude Code into a game development studio for this project.

To get started, open the repository in Claude Code and run `/start` to
configure the engine and project settings.

The template's original README, with the full guide to its agents and
workflows, is kept at
[docs/STUDIO_TEMPLATE_README.md](docs/STUDIO_TEMPLATE_README.md). See
[UPGRADING.md](UPGRADING.md) for pulling in future template updates.
