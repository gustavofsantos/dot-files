#!/usr/bin/env bats

RVW="$BATS_TEST_DIRNAME/../bin/rvw"

setup() {
  TEST_ROOT=$(mktemp -d)
  REPO="$TEST_ROOT/repo"
  git init -q -b main "$REPO"
  git -C "$REPO" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
  mkdir -p "$REPO/src"
  printf 'one\ntwo\nthree\nfour\n' >"$REPO/src/app.py"
  cd "$REPO"
}

teardown() {
  cd /
  rm -rf "$TEST_ROOT"
}

@test "add stores the comment and a snapshot of the selected lines in .git/rvw.db" {
  run "$RVW" add --file src/app.py --lines 2-3 --comment "why two?" --filetype python
  [ "$status" -eq 0 ]
  [ "$output" = 1 ]
  [ -f "$REPO/.git/rvw.db" ]
  run "$RVW" list --format json
  [ "$(jq -r '.comments[0].code' <<<"$output")" = "$(printf 'two\nthree')" ]
  [ "$(jq -r '.comments[0].file' <<<"$output")" = src/app.py ]
  [ "$(jq -r '.comments[0].path' <<<"$output")" = "$REPO/src/app.py" ]
  [ "$(jq -r '.comments[0].status' <<<"$output")" = open ]
}

@test "add reads the code snapshot from stdin with --code-file -" {
  printf 'a\nunsaved\nc\n' | "$RVW" add --file src/app.py --lines 2 --comment x --code-file -
  run "$RVW" list --format json
  [ "$(jq -r '.comments[0].code' <<<"$output")" = unsaved ]
}

@test "an absolute path from a subdirectory is stored relative to the root" {
  cd src
  "$RVW" add --file "$REPO/src/app.py" --lines 1 --comment x
  run "$RVW" list --file app.py
  [ "$status" -eq 0 ]
  [[ "$output" == *"src/app.py:1"* ]]
}

@test "pull hands open comments over once and marks them pulled" {
  "$RVW" add --file src/app.py --lines 1 --comment "rename" >/dev/null
  run "$RVW" pull
  [ "$status" -eq 0 ]
  [[ "$output" == *"## 1. src/app.py:1 (pulled, main)"* ]]
  [[ "$output" == *"rename"* ]]
  [[ "$output" == *"rvw resolve ID"* ]]
  run "$RVW" pull
  [ "$output" = "No open comments on branch main." ]
}

@test "resolve closes a comment with a note and hides it from the default list" {
  "$RVW" add --file src/app.py --lines 1 --comment x >/dev/null
  run "$RVW" resolve 1 --note "done it"
  [ "$output" = "resolved 1" ]
  run "$RVW" list
  [ "$output" = "No active comments on branch main." ]
  run "$RVW" list --status done --format json
  [ "$(jq -r '.comments[0].note' <<<"$output")" = "done it" ]
}

@test "edit, rm and clear act on comments" {
  "$RVW" add --file src/app.py --lines 1 --comment old >/dev/null
  "$RVW" add --file src/app.py --lines 2 --comment other >/dev/null
  "$RVW" edit 1 --comment new
  run "$RVW" show 1
  [[ "$output" == *new* ]]
  "$RVW" rm 1
  run "$RVW" show 1
  [ "$status" -ne 0 ]
  run "$RVW" clear
  [ "$output" = "deleted 1 open comment(s)" ]
}

@test "worktrees share the store and see only their own branch" {
  "$RVW" add --file src/app.py --lines 1 --comment "on main" >/dev/null
  git worktree add -q -b feature "$TEST_ROOT/wt"
  cd "$TEST_ROOT/wt"
  printf 'x\n' >f.txt
  "$RVW" add --file f.txt --lines 1 --comment "on feature" >/dev/null
  run "$RVW" list
  [[ "$output" == *"on feature"* ]]
  [[ "$output" != *"on main"* ]]
  run "$RVW" list --all
  [[ "$output" == *"on main"* ]]
  [ ! -e "$TEST_ROOT/wt/rvw.db" ]
}

@test "a path outside the repository is refused" {
  run "$RVW" add --file /etc/hosts --lines 1 --comment x
  [ "$status" -ne 0 ]
  [[ "$output" == *"outside the repository"* ]]
}
