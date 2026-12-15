#!/usr/bin/env bats

PLUGIN="$BATS_TEST_DIRNAME/../config/nvim/after/plugin/review.lua"
RVW="$BATS_TEST_DIRNAME/../bin/rvw"

setup() {
  TEST_ROOT=$(mktemp -d)
  REPO="$TEST_ROOT/repo"
  git init -q -b main "$REPO"
  printf 'one\ntwo\nthree\n' >"$REPO/app.lua"
  cd "$REPO"
}

teardown() {
  cd /
  rm -rf "$TEST_ROOT"
}

@test "a comment typed in Neovim lands in rvw with the selected code" {
  run env RVW_CMD="$RVW" NVIM_LOG_FILE="$TEST_ROOT/nvim.log" nvim --headless -u NONE \
    -c "source $PLUGIN" \
    -c "edit app.lua" \
    -c "2,3ReviewAdd" \
    -c "lua vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'Explain this.' })" \
    -c "lua vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<C-s>', true, false, true), 'x', false)" \
    -c "qa!"
  [ "$status" -eq 0 ]
  run "$RVW" list --format json
  [ "$(jq -r '.comments[0].comment' <<<"$output")" = "Explain this." ]
  [ "$(jq -r '.comments[0].code' <<<"$output")" = "$(printf 'two\nthree')" ]
}

@test "ReviewDelete removes the comment nearest the cursor" {
  "$RVW" add --file app.lua --lines 2 --comment x >/dev/null
  run env RVW_CMD="$RVW" NVIM_LOG_FILE="$TEST_ROOT/nvim.log" nvim --headless -u NONE \
    -c "source $PLUGIN" \
    -c "edit app.lua" \
    -c "2" \
    -c "ReviewDelete" \
    -c "qa!"
  [ "$status" -eq 0 ]
  run "$RVW" list --format json
  [ "$(jq '.comments | length' <<<"$output")" = 0 ]
}

@test "the comment box opens below the selected lines" {
  seq 1 20 >lines.txt
  run env RVW_CMD="$RVW" NVIM_LOG_FILE="$TEST_ROOT/nvim.log" nvim --headless -u NONE \
    --cmd "set lines=40 columns=100" \
    -c "source $PLUGIN" \
    -c "edit lines.txt" \
    -c "3,7ReviewAdd" \
    -c "lua io.stdout:write(vim.fn.win_screenpos(0)[1] .. '\n')" \
    -c "qa!"
  [ "$status" -eq 0 ]
  # the top border sits on screen row 8, right under line 7
  [ "${lines[-1]}" -eq 8 ]
}
