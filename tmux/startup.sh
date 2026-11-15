#!/bin/bash
REPO="$(cd "$(dirname "$0")/.." && pwd)"
if [ -z "${NOTES_DIR:-}" ]; then
  if [ "$(uname -s)" = "Darwin" ]; then
    NOTES_DIR="$HOME/pd/obsidian-notes"
  else
    NOTES_DIR="$HOME/obsidian-notes"
  fi
fi
NOTES="$NOTES_DIR"

if tmux has-session -t main 2>/dev/null; then
  exec tmux attach -t main
else
  tmux new-session -d -s main -n work
  tmux new-window -t main -n repos -c "$REPO"
  tmux split-window -t main:repos -h -c "$NOTES"
  tmux new-window -t main -n home
  exec tmux attach -t main
fi
