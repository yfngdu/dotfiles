# Claude skills

Each folder here is one [Claude Code skill](https://docs.claude.com/en/docs/claude-code/skills): a directory with a `SKILL.md` at its root. `install.sh` symlinks every skill folder into `~/.claude/skills/`, one link per skill, so skills that live only on one machine sit alongside these without conflict.

To add a skill:

```
claude/skills/<skill-name>/SKILL.md
```

Then run `./install.sh` again.

## Skills I use from elsewhere

These aren't copied here. Install them from their source:

- [ai-evals-course/evals-skills](https://github.com/ai-evals-course/evals-skills): skills for building LLM evals (error analysis, LLM judges, synthetic data).
- [obra/superpowers](https://github.com/obra/superpowers): process skills (brainstorming, TDD, debugging). `settings.json` enables its marketplace.
