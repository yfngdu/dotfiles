# dotfiles

My shell config and Claude Code setup (global instructions, settings, and skills).

```
zsh/
  .zshrc          -> ~/.zshrc
  .zprofile       -> ~/.zprofile
claude/
  CLAUDE.md       -> ~/.claude/CLAUDE.md
  settings.json   merged into ~/.claude/settings.json
  skills/<name>/  -> ~/.claude/skills/<name>
install.sh
```

## Install

```bash
git clone https://github.com/yfngdu/dotfiles.git ~/repos/dotfiles
cd ~/repos/dotfiles
./install.sh --dry-run   # preview
./install.sh
```

`install.sh` symlinks each file into place, so editing `~/.zshrc` edits the repo copy. Anything already at a target path is moved to `~/.dotfiles-backup/<timestamp>/` first. Running it again is safe.

`settings.json` is merged with `jq` instead of symlinked, because Claude Code writes to that file itself. Keys from this repo win, and keys that exist only on the local machine (work-specific plugins or permissions) are kept.

## What stays local

Nothing secret or machine-specific goes in this repo. Put that in untracked files instead:

- `~/.zshrc.local` and `~/.zprofile.local`: API keys, work aliases, per-machine paths. The tracked files source them if they exist.
- `~/.claude/RTK.md`: written by rtk and imported by `CLAUDE.md`.
- `~/.claude/settings.json` keys added on that machine only.

## Requirements

[Oh My Zsh](https://ohmyz.sh), plus optionally [mise](https://mise.jdx.dev), [Volta](https://volta.sh), [Homebrew](https://brew.sh), rtk, and `jq`. Each one is skipped if it isn't installed.
