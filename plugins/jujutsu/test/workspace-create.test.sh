#!/usr/bin/env bash
# Runs the create hook as Claude Code does, against a throwaway repo.
#   plugins/jujutsu/test/workspace-create.test.sh
set -euo pipefail
HOOK="$(cd "$(dirname "$0")/../hooks" && pwd)/workspace-create.sh"
TMP="$(cd "$(mktemp -d)" && pwd -P)"
trap 'rm -rf "$TMP"' EXIT
# only this test's settings: the real config could name another root or run a post-create command
export JJ_CONFIG="$TMP/config.toml" JJ_WORKSPACE_ROOT="$TMP/workspaces" HOME="$TMP"
unset JJ_WORKSPACE_LAYOUT JJ_WORKSPACE_BASE JJ_WORKSPACE_POST_CREATE JJ_WORKTREE_DIR
printf 'user.name = "t"\nuser.email = "t@example.com"\n' > "$JJ_CONFIG"
jj git init --quiet "$TMP/shop" 2>/dev/null

FAILED=0
expect() { # name cwd path
  local got
  got="$(printf '{"name":"%s","cwd":"%s"}' "$1" "$2" | "$HOOK" 2>/dev/null)" || got="exit $?"
  if [ "$got" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: want $3, got $got"; FAILED=1; fi
}
expect from-checkout "$TMP/shop" "$TMP/workspaces/shop/from-checkout"
# a workspace's own folder is named for its task, not for the repo
expect from-workspace "$TMP/workspaces/shop/from-checkout" "$TMP/workspaces/shop/from-workspace"
mkdir -p "$TMP/shop/src"
expect from-subfolder "$TMP/shop/src" "$TMP/workspaces/shop/from-subfolder"
exit $FAILED
