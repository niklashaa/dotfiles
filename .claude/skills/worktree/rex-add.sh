#!/bin/sh
# Rex twin of `workmux add`: workmux makes the worktree (hooks, prompt file),
# the agent runs in a background tab of $REX_SESSION.
# Usage: sh rex-add.sh <worktree-name> <prompt-file> [--fork] [--agent <cmd>] [--focus]
set -eu
name=$1 prompt=$2
shift 2
agent=claude fork='' focus=false
while [ $# -gt 0 ]; do
  case $1 in
    --fork) fork=1 ;;
    --agent) agent=$2; shift ;;
    --focus) focus=true ;;
    *) echo "rex-add: unknown option $1" >&2; exit 2 ;;
  esac
  shift
done
: "${REX_SESSION:?rex-add: not inside Rex}"

# workmux only knows tmux: it places a throwaway window, closed right away
# (the session it lives in goes with it).
workmux add "$name" -b -C --prompt-file-only -P "$prompt" --parent-session workmux-rex
workmux close "$name" >/dev/null
dir=$(workmux path "$name")

# claude --resume only finds sessions of the cwd's project: copy this one over.
resume=''
if [ -n "$fork" ]; then
  id=${CLAUDE_CODE_SESSION_ID:?rex-add: --fork needs CLAUDE_CODE_SESSION_ID}
  src=$(ls "$HOME"/.claude/projects/*/"$id".jsonl | head -n 1)
  dst=$HOME/.claude/projects/$(printf '%s' "$dir" | sed 's/[^A-Za-z0-9]/-/g')
  mkdir -p "$dst"
  cp "$src" "$dst/"
  resume="--resume $id --fork-session"
fi

rex window new -s "$REX_SESSION" "$name" -c "$dir" --focus="$focus" --json \
  -- sh -c "exec $agent $resume \"\$(cat .workmux/PROMPT-$name.md)\""
