#!/usr/bin/env bash
# Symlink these dotfiles into $HOME. Existing files are moved to a
# timestamped backup folder first. Safe to run repeatedly.
#
#   ./install.sh            install
#   ./install.sh --dry-run  show what would change
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

run() {
  if [ "$DRY_RUN" -eq 1 ]; then echo "  would: $*"; else "$@"; fi
}

backup() {
  local target="$1"
  local rel="${target#"$HOME"/}"
  run mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
  run mv "$target" "$BACKUP_DIR/$rel"
  echo "  backed up ~/$rel"
}

link() {
  local src="$DOTFILES/$1" target="$2"
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$src" ]; then
    echo "ok      ${target/#$HOME/~}"
    return
  fi
  if [ -e "$target" ] || [ -L "$target" ]; then
    backup "$target"
  fi
  run mkdir -p "$(dirname "$target")"
  run ln -s "$src" "$target"
  echo "linked  ${target/#$HOME/~} -> $1"
}

# Claude Code rewrites settings.json itself (for example when you enable a
# plugin), so it is merged rather than symlinked: keys from this repo win,
# keys that exist only on this machine are kept.
merge_claude_settings() {
  local src="$DOTFILES/claude/settings.json" target="$HOME/.claude/settings.json"
  if ! command -v jq >/dev/null; then
    echo "skip    ~/.claude/settings.json (install jq to merge it)"
    return
  fi
  if [ ! -f "$target" ]; then
    run mkdir -p "$HOME/.claude"
    run cp "$src" "$target"
    echo "copied  ~/.claude/settings.json"
    return
  fi
  local merged
  merged="$(jq -s '.[0] * .[1]' "$target" "$src")"
  if [ "$merged" = "$(jq . "$target")" ]; then
    echo "ok      ~/.claude/settings.json"
    return
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  would merge claude/settings.json into ~/.claude/settings.json"
  else
    mkdir -p "$BACKUP_DIR/.claude"
    cp "$target" "$BACKUP_DIR/.claude/settings.json"
    printf '%s\n' "$merged" > "$target"
  fi
  echo "merged  ~/.claude/settings.json"
}

echo "Installing from $DOTFILES"

link zsh/.zshrc    "$HOME/.zshrc"
link zsh/.zprofile "$HOME/.zprofile"

link claude/CLAUDE.md "$HOME/.claude/CLAUDE.md"
for skill in "$DOTFILES"/claude/skills/*/; do
  [ -d "$skill" ] || continue
  name="$(basename "$skill")"
  link "claude/skills/$name" "$HOME/.claude/skills/$name"
done
merge_claude_settings

if [ -d "$BACKUP_DIR" ]; then
  echo "Backups saved in ${BACKUP_DIR/#$HOME/~}"
fi
echo "Done. Open a new shell to pick up zsh changes."
