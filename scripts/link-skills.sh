#!/usr/bin/env bash
set -euo pipefail

# Symlinks every skill in skills/<domain>/<name>/ into local agent harness directories.
# Default target: ~/.agents/skills (canonical cross-agent path used by Codex, Gemini CLI,
# Antigravity, npx skills, and symlinked by Claude Code in standard setups).
#
# Usage:
#   ./scripts/link-skills.sh              # link into ~/.agents/skills
#   ./scripts/link-skills.sh --all        # link into ~/.agents/skills and ~/.claude/skills
#   ./scripts/link-skills.sh --dry-run    # preview without making changes
#   ./scripts/link-skills.sh --force      # replace existing non-symlink directories

REPO="$(cd "$(dirname "$0")/.." && pwd)"
DRY_RUN=false
FORCE=false
LINK_ALL=false

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=true ;;
    --force)   FORCE=true ;;
    --all)     LINK_ALL=true ;;
    -h|--help)
      sed -n '3,12p' "$0" | sed 's/^# \?//'
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

DESTS=("$HOME/.agents/skills")
if [ "$LINK_ALL" = true ]; then
  DESTS+=("$HOME/.claude/skills")
fi

names=()
srcs=()
while IFS= read -r -d '' skill_md; do
  src="$(dirname "$skill_md")"
  names+=("$(basename "$src")")
  srcs+=("$src")
done < <(find "$REPO/skills" -name SKILL.md -not -path '*/node_modules/*' -not -path '*/deprecated/*' -print0 | sort -z)

if [ "${#names[@]}" -eq 0 ]; then
  echo "No skills found under $REPO/skills" >&2
  exit 1
fi

for DEST in "${DESTS[@]}"; do
  if [ -L "$DEST" ]; then
    resolved="$(readlink -f "$DEST")"
    case "$resolved" in
      "$REPO"|"$REPO"/*)
        echo "error: $DEST is a symlink into this repo ($resolved)." >&2
        exit 1
        ;;
    esac
  fi

  if [ "$DRY_RUN" = false ]; then
    mkdir -p "$DEST"
  fi

  for i in "${!names[@]}"; do
    name="${names[$i]}"
    src="${srcs[$i]}"
    target="$DEST/$name"

    if [ -e "$target" ] && [ ! -L "$target" ]; then
      if [ "$FORCE" = false ]; then
        echo "skip $name -> $target already exists as a real directory (re-run with --force to replace)"
        continue
      fi
      if [ "$DRY_RUN" = true ]; then
        echo "[dry-run] rm -rf $target && ln -sfn $src $target"
        continue
      fi
      rm -rf "$target"
    fi

    if [ "$DRY_RUN" = true ]; then
      echo "[dry-run] ln -sfn $src $target"
    else
      ln -sfn "$src" "$target"
      echo "linked $name -> $src ($DEST)"
    fi
  done
done
