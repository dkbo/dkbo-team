load ../helpers
setup() {
  setup_project
  export DK_VERIFY_DIR="$BATS_TEST_TMPDIR/verify" DK_VERIFY_POLL=1
  P="$DK_VERIFY_DIR/project"
}
teardown() {
  [ ! -d "$DK_VERIFY_DIR" ] || "$PROJECT/.dkbo/bin/dk-verify" clean >/dev/null 2>&1 || true
  teardown_project
}

# 假裝整條流程走完：process、messages、成果、佇列狀態
fake_run() { # SHORT
  local d="$P/.dkbo/tasks/2026-01-01-$1" l
  mkdir -p "$d"
  for l in 'brief-review round 1 p1' 'brief-review verdict p1: 可以開工' 'gate1 approved' 'handoff run-leader pane wB:p10' \
           'wave-open 1 base abc members backend(M)' "spawn $1-backend (claude M)" 'review 1 verdict a: ok' \
           'wave-close 1 tests ok' 'task-close merged abc1234'; do
    echo "2026-01-01T00:00 $l" >> "$d/process.md"
  done
  echo "2026-01-01T00:00 $1-backend -> leader-$1 [DONE] 好了" > "$d/messages.log"
  printf 'echo "hello, ${1:-world}"\n' > "$P/greet.sh"
  echo merged > "$P/.dkbo/.sessions/queue/$1/state"
}

@test "verify setup：全新安裝到臨時專案，不帶來源的任務、記憶與設定，不吃繼承的 DK_*" {
  echo 'SOURCE-ONLY' >> .dkbo/decisions.md
  echo 'DK_TEST_CMD="false"' > .dkbo/settings.local.env
  mkdir -p .dkbo/tasks/2026-01-01-old
  DK_TASK_DIR="$PROJECT/.dkbo/tasks/2026-01-01-old" run .dkbo/bin/dk-verify setup
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ -f "$P/.claude/skills/dkbo-verify/SKILL.md" ]; [ -f "$P/.agents/skills/dkbo-verify/SKILL.md" ]
  [ ! -e "$P/.dkbo/tasks/2026-01-01-old" ]; [ ! -e "$P/.dkbo/settings.local.env" ]
  refute_grep -q 'SOURCE-ONLY' "$P/.dkbo/decisions.md"
  grep -qx 'DK_GATE1_AUTO="1"' "$P/.dkbo/settings.env"; grep -qx 'DK_RC="0"' "$P/.dkbo/settings.env"
  [ -z "$(git -C "$P" status --porcelain)" ]
  [ "$(git -C "$P" rev-parse --abbrev-ref HEAD)" = main ]
  (cd "$P" && bash check.sh)
}

@test "verify setup：不是自己建的資料夾不刪，也不能放在本專案裡" {
  mkdir -p "$P"; echo keep > "$P/mine"
  run .dkbo/bin/dk-verify setup
  [ "$status" -eq 1 ]; [ -f "$P/mine" ]
  DK_VERIFY_DIR="$PROJECT/inside" run .dkbo/bin/dk-verify setup
  [ "$status" -eq 1 ]; [ ! -e "$PROJECT/inside" ]
  DK_AGENT=x-backend run .dkbo/bin/dk-verify setup
  [ "$status" -eq 1 ]
}

@test "verify：清掉之後同一路徑上別人的資料夾不刪；多斜線的路徑照樣清得乾淨" {
  export DK_VERIFY_DIR="$BATS_TEST_TMPDIR//verify/"
  .dkbo/bin/dk-verify setup >/dev/null
  .dkbo/bin/dk-verify start "幫我驗收 dkbo" >/dev/null
  .dkbo/bin/dk-verify clean >/dev/null
  local procs; procs=$(ps -ww -eo args=)
  refute_grep -E '^[^ ]*bash [^ ]*/verify/project/\.dkbo/bin/dk-queue --runner$' <<< "$procs"
  mkdir -p "$P/.dkbo"; echo keep > "$P/mine"
  run .dkbo/bin/dk-verify clean
  [ "$status" -eq 0 ]; [ -f "$P/mine" ]
  run .dkbo/bin/dk-verify setup
  [ "$status" -eq 1 ]; [ -f "$P/mine" ]
}

@test "verify check：結波測試紅、員工起不來都算壞" {
  .dkbo/bin/dk-verify setup >/dev/null
  .dkbo/bin/dk-verify start "幫我驗收 dkbo" >/dev/null
  "$P/.dkbo/bin/dk-queue" stop >/dev/null 2>&1 || true
  s=$(cat "$DK_VERIFY_DIR/short"); fake_run "$s"
  f="$P/.dkbo/tasks/2026-01-01-$s/process.md"
  sed -i "s/wave-close 1 tests ok/wave-close 1 tests failed (bash check.sh)/; s/spawn $s-backend (claude M)/spawn $s-backend failed: pane wB:p10 kept for diagnosis/" "$f"
  run .dkbo/bin/dk-verify check
  [ "$status" -eq 1 ]
  grep -q '^壞'$'\t''派員工' "$DK_VERIFY_DIR/check.txt"
  grep -q '^壞'$'\t''結波' "$DK_VERIFY_DIR/check.txt"
}

@test "verify start：claude 起不來就 exit 3、把畫面交給人、不排佇列" {
  .dkbo/bin/dk-verify setup >/dev/null
  HERDR_STUB_FAIL="agent start" run .dkbo/bin/dk-verify start "幫我驗收 dkbo"
  [ "$status" -eq 3 ] || { echo "$output"; false; }
  [[ "$output" == *"不代按"* ]]
  [ ! -d "$P/.dkbo/.sessions/queue" ]
  refute_grep -qE '^pane send-' "$HERDR_STUB_LOG"
}

@test "verify start／clean：帶原話進佇列開跑；clean 停背景行程、關 workspace、刪臨時專案、留紀錄" {
  .dkbo/bin/dk-verify setup >/dev/null
  run .dkbo/bin/dk-verify start "幫我驗收 dkbo"
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  s=$(cat "$DK_VERIFY_DIR/short")
  [ "$(cat "$P/.dkbo/.sessions/queue/$s/words")" = "幫我驗收 dkbo" ]
  grep -qF '幫我驗收 dkbo' "$P/.dkbo/.sessions/queue/$s/request.md"
  [ ! -d .dkbo/.sessions/queue ]   # 呼叫者自己的佇列不動
  run .dkbo/bin/dk-verify wait 0
  [ "$status" -eq 4 ] || { echo "$output"; false; }
  run .dkbo/bin/dk-verify setup
  [ "$status" -eq 1 ]; [[ "$output" == *"clean"* ]]
  run .dkbo/bin/dk-verify clean
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ ! -e "$P" ]; [ -f "$DK_VERIFY_DIR/evidence/queue.log" ]
  grep -q '^workspace close wC$' "$HERDR_STUB_LOG"
  local procs; procs=$(ps -eo args=)
  refute_grep -E "^[^ ]*bash $P/\.dkbo/bin/dk-" <<< "$procs"
}

@test "verify check：沒開跑就指出壞在開跑；流程走完全部過" {
  .dkbo/bin/dk-verify setup >/dev/null
  run .dkbo/bin/dk-verify check
  [ "$status" -eq 1 ]
  grep -q '^過'$'\t''全新安裝' "$DK_VERIFY_DIR/check.txt"
  grep -q '^壞'$'\t''開跑' "$DK_VERIFY_DIR/check.txt"
  .dkbo/bin/dk-verify start "幫我驗收 dkbo" >/dev/null
  .dkbo/bin/dk-verify wait 0 >/dev/null || true
  "$P/.dkbo/bin/dk-queue" stop >/dev/null 2>&1 || true
  fake_run "$(cat "$DK_VERIFY_DIR/short")"
  run .dkbo/bin/dk-verify check
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  refute_grep -q '^壞' "$DK_VERIFY_DIR/check.txt"
}

@test "verify check：成果不對、過程出狀況都看得出來" {
  .dkbo/bin/dk-verify setup >/dev/null
  .dkbo/bin/dk-verify start "幫我驗收 dkbo" >/dev/null
  "$P/.dkbo/bin/dk-queue" stop >/dev/null 2>&1 || true
  s=$(cat "$DK_VERIFY_DIR/short"); fake_run "$s"
  echo 'echo nope' > "$P/greet.sh"
  echo "2026-01-01T00:01 blocked $s-backend" >> "$P/.dkbo/tasks/2026-01-01-$s/process.md"
  run .dkbo/bin/dk-verify check
  [ "$status" -eq 1 ]
  grep -q '^壞'$'\t''主分支上的成果正確' "$DK_VERIFY_DIR/check.txt"
  grep -q '^注意'$'\t''process' "$DK_VERIFY_DIR/check.txt"
}

@test "verify check：只有審查員的派工與回報，不算派了員工、員工回報過" {
  .dkbo/bin/dk-verify setup >/dev/null
  .dkbo/bin/dk-verify start "幫我驗收 dkbo" >/dev/null
  "$P/.dkbo/bin/dk-queue" stop >/dev/null 2>&1 || true
  s=$(cat "$DK_VERIFY_DIR/short"); fake_run "$s"
  d="$P/.dkbo/tasks/2026-01-01-$s"
  sed -i "s/$s-backend/$s-reviewer-p1/" "$d/process.md" "$d/messages.log"
  run .dkbo/bin/dk-verify check
  [ "$status" -eq 1 ]
  grep -q '^壞'$'\t''派員工' "$DK_VERIFY_DIR/check.txt"
  grep -q '^壞'$'\t''員工回報完成' "$DK_VERIFY_DIR/check.txt"
}

@test "verify 技能：名稱、只在人叫時跑、指令與入口接線" {
  f="$DK_ROOT/skills/verify/SKILL.md"
  grep -qx 'name: dkbo-verify' "$f"
  grep -q '^description: 只在使用者明確要求' "$f"
  for w in 'dk-verify setup' 'dk-verify start' 'dk-verify wait' 'dk-verify check' 'dk-verify clean' '不得自己按'; do
    grep -qF -- "$w" "$f" || { echo "缺 $w"; false; }
  done
  [ "$(wc -l < "$f")" -le 45 ]
  grep -qF '/dkbo-verify' "$DK_ROOT/ENTRY.md"; grep -qF '.dkbo/skills/verify/SKILL.md' "$DK_ROOT/ENTRY.md"
  for r in "$DK_ROOT/README.md" "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    grep -qF '/dkbo-verify' "$r" || { echo "$r 缺 /dkbo-verify"; false; }
  done
}
