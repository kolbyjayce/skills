#!/usr/bin/env bash
set -euo pipefail

# Deterministic git snapshot, inventory, and finding-origin helper for review-loop.
# Never mutates the working tree, git index, branches, or stash list.
#
# Usage:
#   loop-state.sh init <fixed-point>
#   loop-state.sh files <state-dir|fixed-point>
#   loop-state.sh snapshot <state-dir> <label>
#   loop-state.sh diff <state-dir> <from-label> [to-label] [-- <path>...]
#   loop-state.sh origin <state-dir> <file> [start[:end]]
#   loop-state.sh cleanup <state-dir>

usage() {
  sed -n '3,13p' "$0" | sed 's/^# \?//'
  exit 1
}

die() {
  echo "error: $*" >&2
  exit 1
}

repo_root() {
  git rev-parse --show-toplevel 2>/dev/null || die "not inside a git repository"
}

capture_tree() {
  local root="$1"
  local tmp_idx tree
  tmp_idx="$(mktemp "${TMPDIR:-/tmp}/review-loop-idx.XXXXXX")"
  rm -f "$tmp_idx"
  trap 'rm -f "${tmp_idx:-}"' RETURN
  if git -C "$root" rev-parse --verify HEAD >/dev/null 2>&1; then
    GIT_INDEX_FILE="$tmp_idx" git -C "$root" read-tree HEAD
  fi
  GIT_INDEX_FILE="$tmp_idx" git -C "$root" add -A
  tree="$(GIT_INDEX_FILE="$tmp_idx" git -C "$root" write-tree)"
  rm -f "$tmp_idx"
  trap - RETURN
  printf '%s\n' "$tree"
}

load_state() {
  local state_dir="$1"
  [ -d "$state_dir" ] || die "state dir not found: $state_dir"
  [ -f "$state_dir/meta.env" ] || die "invalid state dir (missing meta.env): $state_dir"
  # shellcheck disable=SC1091
  source "$state_dir/meta.env"
}

lookup_snapshot() {
  local state_dir="$1" label="$2"
  local tree
  tree="$(awk -F '\t' -v lbl="$label" '$1 == lbl { val = $2 } END { print val }' "$state_dir/snapshots.tsv")"
  [ -n "$tree" ] || die "snapshot label not found: $label"
  printf '%s\n' "$tree"
}

list_cumulative_files() {
  local root="$1" merge_base="$2"
  {
    git -C "$root" diff --name-only "$merge_base"
    git -C "$root" ls-files --others --exclude-standard
  } | sed '/^$/d' | LC_ALL=C sort -u
}

cmd_init() {
  [ $# -ge 1 ] || die "usage: loop-state.sh init <fixed-point>"
  local fixed_point="$1"
  local root fixed_sha merge_base state_dir baseline_tree commits_count files_list files_count shortstat

  root="$(repo_root)"
  fixed_sha="$(git -C "$root" rev-parse --verify "${fixed_point}^{commit}" 2>/dev/null)" \
    || die "fixed point does not resolve to a commit: $fixed_point"
  merge_base="$(git -C "$root" merge-base "$fixed_sha" HEAD 2>/dev/null)" \
    || die "could not compute merge-base between $fixed_point and HEAD"

  files_list="$(list_cumulative_files "$root" "$merge_base")"
  if [ -z "$files_list" ]; then
    die "cumulative diff since $fixed_point ($merge_base) is empty"
  fi

  state_dir="$(mktemp -d "${TMPDIR:-/tmp}/review-loop.XXXXXX")"
  baseline_tree="$(capture_tree "$root")"

  cat >"$state_dir/meta.env" <<EOF
REPO_ROOT=$(printf '%q' "$root")
FIXED_POINT=$(printf '%q' "$fixed_point")
FIXED_POINT_SHA=$(printf '%q' "$fixed_sha")
MERGE_BASE=$(printf '%q' "$merge_base")
BASELINE_TREE=$(printf '%q' "$baseline_tree")
EOF
  printf 'baseline\t%s\n' "$baseline_tree" >"$state_dir/snapshots.tsv"

  files_count="$(printf '%s\n' "$files_list" | wc -l | tr -d ' ')"
  commits_count="$(git -C "$root" rev-list --count "${merge_base}..HEAD")"
  shortstat="$(git -C "$root" diff --shortstat "$merge_base" "$baseline_tree")"

  echo "STATE_DIR=$state_dir"
  echo "FIXED_POINT=$fixed_point"
  echo "FIXED_POINT_SHA=$fixed_sha"
  echo "MERGE_BASE=$merge_base"
  echo "BASELINE_TREE=$baseline_tree"
  echo "COMMITS_COUNT=$commits_count"
  echo "FILES_COUNT=$files_count"
  echo "DIFF_STAT=${shortstat# }"
  echo "--- COMMITS ---"
  git -C "$root" log "${merge_base}..HEAD" --oneline || true
  echo "--- FILES ---"
  printf '%s\n' "$files_list"
}

cmd_files() {
  [ $# -ge 1 ] || die "usage: loop-state.sh files <state-dir|fixed-point>"
  local arg="$1" root merge_base
  if [ -d "$arg" ] && [ -f "$arg/meta.env" ]; then
    load_state "$arg"
    root="$REPO_ROOT"
    merge_base="$MERGE_BASE"
  else
    root="$(repo_root)"
    local fixed_sha
    fixed_sha="$(git -C "$root" rev-parse --verify "${arg}^{commit}" 2>/dev/null)" \
      || die "fixed point does not resolve to a commit: $arg"
    merge_base="$(git -C "$root" merge-base "$fixed_sha" HEAD 2>/dev/null)" \
      || die "could not compute merge-base between $arg and HEAD"
  fi
  list_cumulative_files "$root" "$merge_base"
}

cmd_snapshot() {
  [ $# -ge 2 ] || die "usage: loop-state.sh snapshot <state-dir> <label>"
  local state_dir="$1" label="$2"
  load_state "$state_dir"

  local prev_line prev_label prev_tree tree shortstat
  prev_line="$(tail -n 1 "$state_dir/snapshots.tsv")"
  prev_label="$(printf '%s' "$prev_line" | cut -f1)"
  prev_tree="$(printf '%s' "$prev_line" | cut -f2)"

  tree="$(capture_tree "$REPO_ROOT")"
  printf '%s\t%s\n' "$label" "$tree" >>"$state_dir/snapshots.tsv"

  shortstat="$(git -C "$REPO_ROOT" diff --shortstat "$prev_tree" "$tree")"
  shortstat="${shortstat# }"
  echo "SNAPSHOT_LABEL=$label"
  echo "SNAPSHOT_TREE=$tree"
  echo "PREV_LABEL=$prev_label"
  echo "DELTA_STAT=${shortstat:-no changes}"
  echo "--- DELTA_FILES ---"
  git -C "$REPO_ROOT" diff --stat "$prev_tree" "$tree"
}

cmd_diff() {
  [ $# -ge 2 ] || die "usage: loop-state.sh diff <state-dir> <from-label> [to-label] [-- <path>...]"
  local state_dir="$1" from_label="$2"
  shift 2
  load_state "$state_dir"

  local from_tree to_tree
  from_tree="$(lookup_snapshot "$state_dir" "$from_label")"

  if [ $# -gt 0 ] && [ "$1" != "--" ]; then
    to_tree="$(lookup_snapshot "$state_dir" "$1")"
    shift
  else
    to_tree="$(capture_tree "$REPO_ROOT")"
  fi

  if [ $# -gt 0 ] && [ "$1" = "--" ]; then
    shift
  fi

  if [ $# -gt 0 ]; then
    git -C "$REPO_ROOT" diff "$from_tree" "$to_tree" -- "$@"
  else
    git -C "$REPO_ROOT" diff "$from_tree" "$to_tree"
  fi
}

cmd_origin() {
  [ $# -ge 2 ] || die "usage: loop-state.sh origin <state-dir> <file> [start[:end]]"
  local state_dir="$1" file="$2" range="${3:-}"
  load_state "$state_dir"

  # Normalize relative path
  file="${file#./}"
  if [[ "$file" == "$REPO_ROOT/"* ]]; then
    file="${file#"$REPO_ROOT/"}"
  fi

  local in_baseline=false in_worktree=false base_blob="" curr_blob=""
  if git -C "$REPO_ROOT" cat-file -e "${BASELINE_TREE}:${file}" 2>/dev/null; then
    in_baseline=true
    base_blob="$(git -C "$REPO_ROOT" rev-parse "${BASELINE_TREE}:${file}")"
  fi
  if [ -f "$REPO_ROOT/$file" ]; then
    in_worktree=true
    curr_blob="$(git -C "$REPO_ROOT" hash-object "$REPO_ROOT/$file")"
  fi

  echo "FILE=$file"
  if [ "$in_baseline" = false ] && [ "$in_worktree" = true ]; then
    echo "ORIGIN_HINT=new_since_baseline"
    if [ -n "$range" ]; then
      print_range_from_file "$REPO_ROOT/$file" "$range" "CURRENT_LINES"
    fi
    return 0
  fi

  if [ "$in_baseline" = true ] && [ "$in_worktree" = false ]; then
    echo "ORIGIN_HINT=deleted_since_baseline"
    return 0
  fi

  if [ "$in_baseline" = false ] && [ "$in_worktree" = false ]; then
    echo "ORIGIN_HINT=not_found"
    return 0
  fi

  if [ "$base_blob" = "$curr_blob" ]; then
    echo "ORIGIN_HINT=unchanged_since_baseline"
    if [ -n "$range" ]; then
      print_range_from_baseline "$REPO_ROOT" "$BASELINE_TREE" "$file" "$range"
    fi
    return 0
  fi

  echo "ORIGIN_HINT=modified_since_baseline"
  local tmp_base
  tmp_base="$(mktemp "${TMPDIR:-/tmp}/review-loop-base.XXXXXX")"
  trap 'rm -f "${tmp_base:-}"' RETURN
  git -C "$REPO_ROOT" show "${BASELINE_TREE}:${file}" >"$tmp_base"
  echo "--- DIFF_SINCE_BASELINE ---"
  git diff --no-index -- "$tmp_base" "$REPO_ROOT/$file" || true
  if [ -n "$range" ]; then
    print_range_from_baseline "$REPO_ROOT" "$BASELINE_TREE" "$file" "$range"
  fi
  rm -f "$tmp_base"
  trap - RETURN
}

print_range_from_baseline() {
  local root="$1" tree="$2" file="$3" range="$4"
  local start end
  if [[ "$range" == *:* ]]; then
    start="${range%%:*}"
    end="${range##*:}"
  else
    start=$(( range > 5 ? range - 5 : 1 ))
    end=$(( range + 5 ))
  fi
  echo "--- BASELINE_LINES ${start}:${end} ---"
  git -C "$root" show "${tree}:${file}" | nl -ba | sed -n "${start},${end}p"
}

print_range_from_file() {
  local filepath="$1" range="$2" header="$3"
  local start end
  if [[ "$range" == *:* ]]; then
    start="${range%%:*}"
    end="${range##*:}"
  else
    start=$(( range > 5 ? range - 5 : 1 ))
    end=$(( range + 5 ))
  fi
  echo "--- ${header} ${start}:${end} ---"
  nl -ba "$filepath" | sed -n "${start},${end}p"
}

cmd_cleanup() {
  [ $# -ge 1 ] || die "usage: loop-state.sh cleanup <state-dir>"
  local state_dir="$1"
  case "$(basename "$state_dir")" in
    review-loop.*)
      [ -f "$state_dir/meta.env" ] || die "refusing to remove dir without meta.env: $state_dir"
      rm -rf "$state_dir"
      echo "CLEANED=$state_dir"
      ;;
    *)
      die "refusing to remove unexpected path: $state_dir"
      ;;
  esac
}

[ $# -ge 1 ] || usage
cmd="$1"
shift

case "$cmd" in
  init)     cmd_init "$@" ;;
  files)    cmd_files "$@" ;;
  snapshot) cmd_snapshot "$@" ;;
  diff)     cmd_diff "$@" ;;
  origin)   cmd_origin "$@" ;;
  cleanup)  cmd_cleanup "$@" ;;
  -h|--help) usage ;;
  *) die "unknown command: $cmd" ;;
esac
