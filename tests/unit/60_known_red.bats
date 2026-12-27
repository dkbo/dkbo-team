load ../helpers
# 已知的紅測試：dk-known-red 登記、dk-wave-close 與 dk-task-close 放行（lib/known-red.sh）。
# DK_TEST_CMD 是假的 bats：每個 tests/<檔>.case 一條測試，內容「red 名稱」「green 名稱」「if:<路徑> 名稱」
# （那個路徑存在才紅）。worktree 有 tests/tap 就照印它、用 tests/rc 的退出碼。
setup() {
  setup_project; mkdir -p tests src
  cat > tests/t.sh <<'S'
#!/usr/bin/env bash
if [ -f tests/err ]; then cat tests/err >&2; fi
if [ -f tests/tap ]; then cat tests/tap; exit "$(cat tests/rc 2>/dev/null || echo 1)"; fi
fs=(tests/*.case); echo "1..${#fs[@]}"; i=0; rc=0
for f in "${fs[@]}"; do
  i=$((i + 1)); read -r st name < "$f"
  case "$st" in if:*) if [ -e "${st#if:}" ]; then st=red; else st=green; fi;; esac
  if [ "$st" = red ]; then rc=1; printf 'not ok %s %s\n# (in test file %s.bats, line 3)\n#   `false'"'"' failed\n' "$i" "$name" "${f%.case}"
  else echo "ok $i $name"; fi
done
exit $rc
S
  echo 'red 本來就紅' > tests/a.case; echo 'red 也紅' > tests/b.case; echo 'green 綠的' > tests/c.case
  chmod +x tests/t.sh; git add tests; git commit -q -m tests
  echo 'DK_TEST_CMD="bash tests/t.sh"' >> "$DK_ROOT/settings.env"
  task
  private_tmp   # no_leftover 掃 $TMPDIR：不私有的話，同機另一個正在跑的測試會讓它看到別人的暫存目錄
}
teardown() { teardown_project; }

task() {
  d=$(fixture_task login 使用者登入); fixture_brief "$d"
  printf '| 2026-09-10 | 使用者登入 | task | running | — |\n' >> "$DK_ROOT/tasks/INDEX.md"
  printf 'login-backend wC:p2 0 dev 1 1\nlogin-qa wC:p3 0 review 1 2\n' > "$d/.panes"
  printf 'status: done\nwave: 1\ntouched:\n  - src/api/new.ts\n' > "$d/state/backend.md"
  printf 'status: done\nwave: 1\ntouched:\n  - tests/x.case\n' > "$d/state/qa.md"
  printf '# r\n## 測試\n### 紅\n$ x\nFAIL\n### 綠\n$ x\nok\n' > "$d/state/backend.report.md"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  echo "2026-09-10T10:00 wave-open 1 base $(git -C "$WORKTREE_PATH" rev-parse --short=7 HEAD) members backend qa" >> "$d/process.md"
  echo "2026-09-10T10:01 review 1 verdict a: ok" >> "$d/process.md"
}
W() { git -C "$WORKTREE_PATH" "$@"; }
ok() { [ "$status" -eq 0 ] || { echo "exit $status"; echo "$output"; false; }; }
has() { local s; for s in "$@"; do [[ "$output" == *"$s"* ]] || { echo "缺「$s」："; echo "$output"; return 1; }; done; }
add() { run dk-known-red add "$@"; ok; }
no_leftover() { # 沒留下 worktree 與暫存目錄
  [ "$(git worktree list | grep -c .)" -eq "${1:-2}" ] || { git worktree list; return 1; }
  [ -z "$(git worktree list --porcelain | grep dkbo-known-red)" ]; [ -z "$(ls -d "${TMPDIR:-/tmp}"/dkbo-known-red.* 2>/dev/null)" ]
}
blocked() { # 結波被擋：exit 1、記 tests failed、pane 沒關、沒有任何放行紀錄
  run dk-wave-close; [ "$status" -eq 1 ] || { echo "應該擋：$output"; false; }
  has "tests failed (bash tests/t.sh)" "$@"
  tail -n 3 "$d/process.md" | grep -q ' wave-close 1 tests failed (bash tests/t.sh)$'
  refute_grep -E ' (tests|known-red) (known-red|pass) ' "$d/process.md"; refute_grep '^pane close' "$HERDR_STUB_LOG"
  [ ! -e "$d/waves/1.test.log.out" ]
}
main_change() { echo "$2" > "$PROJECT/$1"; git add "$1"; git commit -q -m "main $1"; }
gone() { case "$(ps -o stat= -p "$1" 2>/dev/null)" in ''|Z*) ;; *) return 1;; esac; }   # 容器裡的 init 不一定收屍，Z 也算停了
private_tmp() { mkdir -p "$BATS_TEST_TMPDIR/t"; export TMPDIR="$BATS_TEST_TMPDIR/t"; }

@test "沒登記：照舊擋，畫面、log、紀錄都跟以前一樣" {
  echo 雜訊 > "$WORKTREE_PATH/tests/err"; echo '  - tests/err' >> "$d/state/qa.md"
  run dk-wave-close; [ "$status" -eq 1 ]
  want="dk-wave-close: tests failed (bash tests/t.sh); last 20 lines of $d/waves/1.test.log:"
  [ "$output" = "$(echo "$want"; cat "$d/waves/1.test.log")" ] || { echo "$output"; false; }
  [ "$(head -2 "$d/waves/1.test.log")" = "$(printf '雜訊\n1..3')" ]; [ "$(ls "$d/waves")" = 1.test.log ]
  grep -q ' wave-close 1 tests failed (bash tests/t.sh)$' "$d/process.md"
}
@test "登記：登記檔、process、清單都對；worktree 收掉；list 與重複 add" {
  private_tmp; run dk-known-red list; ok; has 沒有登記
  add; has "登記了 2 條" "tests/a.bats: 本來就紅" "tests/b.bats: 也紅" 不算全過
  base=$(git rev-parse HEAD)
  [ "$(cat "$d/known-red")" = "$(printf '# dkbo known-red v1\ntask login\nbase %s\ncmd bash tests/t.sh\ntests/a.bats\t本來就紅\ntests/b.bats\t也紅' "$base")" ]
  grep -Eq "^[^ ]+ known-red add 2 base ${base:0:7} sum $(cksum < "$d/known-red" | awk '{print $1 "-" $2}') \(bash tests/t.sh\)$" "$d/process.md"
  grep -Eq '^[^ ]+ known-red test tests/a.bats: 本來就紅$' "$d/process.md"
  no_leftover; run dk-known-red list; ok; has "$base" "bash tests/t.sh" "2 條" "tests/b.bats: 也紅"; [[ "$output" != *無效* ]]
  mkdir "$WORKTREE_PATH/x"; add --cmd "bash tests/t.sh x"; [ "$(grep -c ' known-red add ' "$d/process.md")" -eq 2 ]
  grep -qx 'cmd bash tests/t.sh x' "$d/known-red"; [ ! -e "$d/known-red.tmp."* ]
}
@test "登記不了的都拒絕、什麼都不寫、worktree 收掉" {
  private_tmp
  no() { run dk-known-red add "${@:2}"; [ "$status" -ne 0 ] || { echo "應該拒絕"; false; }; has "$1"; [ ! -e "$d/known-red" ]; refute_grep ' known-red ' "$d/process.md"; no_leftover; }
  no 測試指令是空的 --cmd ""; no "--cmd 要帶" --cmd; no 不認得的參數 --bogus
  no 不是單一條 --cmd "bash tests/t.sh; true"; no 不是單一條 --cmd 'bash tests/t.sh && true'; no 不是單一條 --cmd $'bash tests/t.sh\ntrue'
  no 不是單一條 --cmd 'bash tests/t.sh | cat'; no 不是單一條 --cmd 'bash $(echo tests/t.sh)'; no 不是單一條 --cmd 'bash `echo tests/t.sh`'
  no "退出碼是 127" --cmd nosuchcmd; no "起點 $(git rev-parse --short=7 HEAD) 上沒有紅" --cmd true; no 1..N --cmd false
  echo 'DK_SETUP_CMD="echo 裝不起來; exit 3"' >> "$DK_ROOT/settings.env"; no DK_SETUP_CMD; grep -q 裝不起來 "$d"/waves/known-red.*.setup.log
  echo 'DK_SETUP_CMD=""' >> "$DK_ROOT/settings.env"
  sed -i '/^DK_BASE=/d' "$d/.task.env"; no 舊任務
  echo "DK_BASE=\"$(git rev-parse HEAD)\"" >> "$d/.task.env"; mv "$d/.repos" "$d/r"; no 還沒實體化; mv "$d/r" "$d/.repos"
  DK_AGENT=login-backend run dk-known-red list; [ "$status" -eq 1 ]; has 由領導登記
  add   # 對照：條件都對就登記得了
}
@test "起點一條綠的都沒有（跳過的不算）→ 拒絕，提示環境" {
  printf '1..2\nnot ok 1 x\n# (in test file tests/a.bats, line 1)\nok 2 y # skip 沒裝\n' > tests/tap; git add tests; git commit -q -m x
  sed -i "s/^DK_BASE=.*/DK_BASE=\"$(git rev-parse HEAD)\"/" "$d/.task.env"
  run dk-known-red add; [ "$status" -eq 1 ]; has 一條綠的都沒有 環境; [ ! -e "$d/known-red" ]
}
@test "登記的環境：剝掉 DK_*／HERDR_*、stdin 是空的、先跑 DK_SETUP_CMD；多 repo 拒絕" {
  out="$BATS_TEST_TMPDIR/env"
  printf '#!/usr/bin/env bash\nenv | grep -E "^(DK|HERDR)_" > %s\ncat >> %s\ntest -f ready || exit 9\nexec bash tests/t.sh\n' "$out" "$out" > tests/e.sh; git add tests; git commit -q -m e
  sed -i "s/^DK_BASE=.*/DK_BASE=\"$(git rev-parse HEAD)\"/" "$d/.task.env"
  echo 'DK_SETUP_CMD="touch ready"' >> "$DK_ROOT/settings.env"
  run dk-known-red add --cmd "bash tests/e.sh" <<< 不該讀到; ok; [ ! -s "$out" ]
  echo "DK_REPOS=\"main=. api=$PROJECT-api\"" >> "$DK_ROOT/settings.env"; cp "$d/known-red" "$BATS_TEST_TMPDIR/k"
  run dk-known-red add; [ "$status" -eq 1 ]; has 多 repo; cmp "$d/known-red" "$BATS_TEST_TMPDIR/k"
}
@test "登記被 INT／TERM 中斷：當場停、背景行程與 worktree 收掉、不寫登記，別的 worktree 不動" {
  private_tmp; pids="$BATS_TEST_TMPDIR/pids"
  printf '#!/usr/bin/env bash\nsleep 300 & echo $! >> %s\nif command -v setsid >/dev/null; then setsid sleep 301 & echo $! >> %s; fi\necho $$ >> %s\nsleep 302\n' "$pids" "$pids" "$pids" > tests/slow.sh
  git add tests; git commit -q -m s; sed -i "s/^DK_BASE=.*/DK_BASE=\"$(git rev-parse HEAD)\"/" "$d/.task.env"
  local sig i p rc
  for sig in TERM INT; do
    : > "$pids"
    bash -mc 'exec dk-known-red add --cmd "bash tests/slow.sh"' > "$BATS_TEST_TMPDIR/o" 2>&1 3>&- & p=$!
    for ((i = 0; i < 100; i++)); do [ "$(grep -c . "$pids")" -lt 3 ] || break; sleep 0.1; done
    [ "$(git worktree list | grep -c .)" -eq 3 ]
    # 背景工作的 SIGINT 可能被外層設成忽略；那種情況下只驗 TERM
    if [ "$sig" = INT ] && [ -r "/proc/$p/status" ] && (( 0x$(awk '/^SigIgn/{print $2}' "/proc/$p/status") & 2 )); then sig=TERM; fi
    kill "-$sig" "$p"; rc=0; wait "$p" || rc=$?; [ "$rc" -gt 128 ]
    for i in $(cat "$pids"); do gone "$i" || { ps -fp "$i"; false; }; done
    [ ! -e "$d/known-red" ]; refute_grep ' known-red ' "$d/process.md"; no_leftover; [ -d "$WORKTREE_PATH" ]
  done
}
@test "全是登記過的紅 → 放行，紀錄與畫面都不說全過，dk-status 不算 ok" {
  add; echo 雜訊 > "$WORKTREE_PATH/tests/err"; mkdir -p "$WORKTREE_PATH/src/api"; echo n > "$WORKTREE_PATH/src/api/new.ts"
  run dk-wave-close; ok; has "有 2 條起點就紅的測試，不是全過" "  tests/a.bats: 本來就紅" "closed 2"
  b=$(git rev-parse --short=7 main)
  grep -Eq "^[^ ]+ wave-close 1 tests known-red 2 \(bash tests/t.sh; base $b\) 2 agents closed$" "$d/process.md"
  grep -Eq '^[^ ]+ known-red pass wave 1: tests/b.bats: 也紅$' "$d/process.md"
  refute_grep -e 'tests ok' -e 'known-red recheck' "$d/process.md"
  grep -q 雜訊 "$d/waves/1.test.log"; grep -q '^not ok 1' "$d/waves/1.test.log"; [ ! -e "$d/waves/1.test.log.out" ]
  dk-status --json login | jq -e '.task.waves[0] | .tests_ok == false and (.tests | startswith("known-red 2 ("))' >/dev/null
  [ "$(dk-status --json login | jq .task.waves_closed)" = 1 ]; dk-timeline | grep -q '^| 波 1 | 2026-09-10T10:00 | 20'
}
@test "有登記、測試全綠：照常 tests ok" {
  add; echo 'green x' | tee "$WORKTREE_PATH/tests/a.case" > "$WORKTREE_PATH/tests/b.case"
  run dk-wave-close; ok; grep -q ' wave-close 1 tests ok (bash tests/t.sh) 2 agents closed$' "$d/process.md"; refute_grep ' known-red pass' "$d/process.md"
}
@test "多一條沒登記的、同名不同檔、改名 → 擋並列出沒登記的" {
  add
  echo 'red 新的' > "$WORKTREE_PATH/tests/x.case"; blocked 沒有登記 "tests/x.bats: 新的"; [[ "$output" != *"  tests/a.bats"* ]]
  echo 'red 本來就紅' > "$WORKTREE_PATH/tests/x.case"; blocked 沒有登記 "tests/x.bats: 本來就紅"
  rm "$WORKTREE_PATH/tests/x.case"; echo 'red 改了名' > "$WORKTREE_PATH/tests/a.case"; blocked "tests/a.bats: 改了名"
}
@test "員工沒 done 仍然不能結波；--force 照舊記 failed" {
  add; sed -i 's/^status: done/status: working/' "$d/state/qa.md"
  run dk-wave-close; [ "$status" -eq 1 ]; has "not done: login-qa"; refute_grep ' wave-close ' "$d/process.md"
  run dk-wave-close --force; ok; grep -q ' wave-close 1 tests failed (bash tests/t.sh, forced) 2 agents closed$' "$d/process.md"
}
@test "登記檔被手改、process 沒有登記行、起點換了、別的任務的登記 → 都擋，說登記無效" {
  add; cp "$d/known-red" "$BATS_TEST_TMPDIR/k"; cp "$d/process.md" "$BATS_TEST_TMPDIR/p"
  printf 'tests/x.bats\t新的\n' >> "$d/known-red"; blocked 登記無效 對不上; run dk-known-red list; has 登記無效
  cp "$BATS_TEST_TMPDIR/k" "$d/known-red"; sed -i '/ known-red add /d' "$d/process.md"; blocked 登記無效
  cp "$BATS_TEST_TMPDIR/p" "$d/process.md"; git commit -q --allow-empty -m n
  sed -i "s/^DK_BASE=.*/DK_BASE=\"$(git rev-parse HEAD)\"/" "$d/.task.env"; blocked 登記無效 起點
  sed -i "s/^DK_BASE=.*/DK_BASE=\"$(git rev-parse HEAD~1)\"/; s/^DK_SHORT=.*/DK_SHORT=\"other\"/" "$d/.task.env"
  . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/procs.sh"; . "$DK_ROOT/lib/known-red.sh"; DK_SHORT=other; refute dk_kr_valid "$d"; [[ "$KR_WHY" == *不是這個任務* ]]
}

# 判讀：直接餵 stdout 與退出碼
load_lib() { . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/procs.sh"; . "$DK_ROOT/lib/known-red.sh"; }
R1=$'not ok 1 x\n# (in test file tests/a.bats, line 1)\n#   `false\' failed'
parse() { printf '%s\n' "$1" > "$BATS_TEST_TMPDIR/tap"; dk_kr_parse "$BATS_TEST_TMPDIR/tap" "${2:-1}" "$WORKTREE_PATH"; }
bad() { # 原因片段 STDOUT [退出碼]
  if parse "$2" "${3:-1}"; then echo "應該認不出：$2"; return 1; fi
  [[ "$KR_WHY" == *"$1"* ]] || { echo "原因不對：$KR_WHY（要「$1」）"; return 1; }
}
@test "判讀：認得的寫法——from function、跨行、絕對路徑、./、空行與自由的診斷行" {
  load_lib
  parse $'1..5\n'"$R1"$'\n# (in test file 別的.bats, line 9)\n# 1..9\n\nok 2 y # skip 沒裝\nnot ok 3 名稱 (in test file z)\n# (from function `h\' in file tests/h.bash, line 3,\n#  from function `g\' in file tests/h.bash, line 4,\n#  in test file '"$WORKTREE_PATH"$'/tests/b c.bats, line 12)\nnot ok 4 x\n# (from function `setup\' in test file ./tests/d.bats, line 2)\nok 5' || { echo "$KR_WHY"; false; }
  [ "$KR_RED" = "$(printf 'tests/a.bats\tx\ntests/b c.bats\t名稱 (in test file z)\ntests/d.bats\tx')" ] || { echo "$KR_RED"; false; }
  [ "$KR_GREEN" -eq 1 ]
}
@test "判讀：不是剛好退出碼 1、條數或計畫不符、混進別的東西 → 認不出" {
  load_lib; local c
  for c in 0 2 124 126 127 130 137 143; do bad "退出碼是 $c" $'1..1\n'"$R1" "$c"; done
  bad "只有 1 條結果" $'1..2\n'"$R1"; bad "只有 2 條結果" $'1..1\n'"$R1"$'\nok 2 y'
  bad "剛好一行" "$R1"; bad "剛好一行" $'1..1\n'"$R1"$'\n1..1'; bad 一條測試都沒有 1..0
  bad 編號不連續 $'1..2\nok 2 y\n'"$R1"; bad 編號不連續 $'1..2\nok 1 y\n'"$R1"
  bad 沒有紅的測試 $'1..1\nok 1 y'; bad "TAP 以外" $'1..1\n'"$R1"$'\nnpm ERR! 壞了'; bad "TAP 以外" $'> pkg test\n1..1\n'"$R1"
  bad 中途放棄 $'1..1\n'"$R1"$'\nBail out! x'; bad "bats 印了警告" $'1..1\n'"$R1"$'\n# bats warning: Executed 1 instead of expected 2 tests'
}
@test "判讀：抓不到檔名、同鍵重複、整檔的紅、逾時、怪字元、worktree 外的檔 → 認不出" {
  load_lib; local n
  bad 抓不到 $'1..1\nnot ok 1 x'; bad 抓不到 $'1..2\nnot ok 1 x\nok 2 y'; bad 抓不到 $'1..1\nnot ok 1 x\n# 自己印的\n# (in test file tests/a.bats, line 1)'
  bad 抓不到 $'1..1\nnot ok 1 x\n# (from function `h\' in file h.bash, line 3,\n# 斷了'
  bad 同名 $'1..2\n'"$R1"$'\nnot ok 2 x\n# (in test file tests/a.bats, line 9)'
  for n in 'setup_file failed' 'teardown_file failed' 'setup_suite failed' setup_suite teardown_suite bats-gather-tests; do bad 不是單條 $'1..1\nnot ok 1 '"$n"$'\n# (from function `f\' in test file tests/a.bats, line 1)'; done
  bad 逾時 $'1..1\nnot ok 1 x # timeout after 5s\n# (in test file tests/a.bats, line 1)'
  bad 控制字元 $'1..1\nnot ok 1 a\tb\n# (in test file tests/a.bats, line 1)'; bad 沒有名稱 $'1..1\nnot ok 1 \n# (in test file tests/a.bats, line 1)'
  bad "不在 worktree" $'1..1\nnot ok 1 x\n# (in test file /etc/a.bats, line 1)'; bad "不在 worktree" $'1..1\nnot ok 1 x\n# (in test file ../a.bats, line 1)'
}
@test "結波時認不出來 → 擋並說原因；放行的指令也要是單一條" {
  add; cd "$WORKTREE_PATH/tests"
  printf '1..3\n%s\nok 2 y\n' "${R1/ x/ 本來就紅}" > tap; blocked 認不出 "只有 2 條結果"
  printf '1..1\n%s\n' "${R1/ x/ 本來就紅}" > tap; echo 124 > rc; blocked 認不出 "退出碼是 124"; echo 2 > rc; blocked "退出碼是 2"
  rm tap rc; echo 'DK_TEST_CMD="bash tests/t.sh && true"' >> "$DK_ROOT/settings.env"
  run dk-wave-close; [ "$status" -eq 1 ]; has 不是單一條 "tests failed (bash tests/t.sh && true)"
}
@test "真的 bats：起點就紅的放行、多一條就擋、setup_file 壞掉就擋" {
  local bats="$REPO_ROOT/tests/lib/bats-core/bin/bats"
  printf 'h() { false; }\n@test "舊的紅" { h; }\n@test "綠" { true; }\n' > tests/r.bats
  printf '#!/usr/bin/env bash\nfor v in ${!BATS_@}; do unset "$v"; done\nexec "%s" tests\n' "$bats" > tests/run-real; git add tests; git commit -q -m r
  W merge -q main; sed -i "s/^DK_BASE=.*/DK_BASE=\"$(git rev-parse HEAD)\"/" "$d/.task.env"
  sed -i "s/ wave-open 1 base [0-9a-f]*/ wave-open 1 base $(git rev-parse --short=7 HEAD)/" "$d/process.md"
  echo 'DK_TEST_CMD="bash tests/run-real"' >> "$DK_ROOT/settings.env"
  add; has "tests/r.bats: 舊的紅"; grep -qx "$(printf 'tests/r.bats\t舊的紅')" "$d/known-red"
  printf '@test "舊的紅" { [ 1 = 2 ]; }\n' > "$WORKTREE_PATH/tests/x.bats"; run dk-wave-close; [ "$status" -eq 1 ]; has "tests/x.bats: 舊的紅"
  printf 'setup_file() { false; }\n@test "y" { true; }\n' > "$WORKTREE_PATH/tests/x.bats"; run dk-wave-close; [ "$status" -eq 1 ]; has 認不出
  rm "$WORKTREE_PATH/tests/x.bats"; run dk-wave-close; ok; grep -q ' wave-close 1 tests known-red 1 (bash tests/run-real; ' "$d/process.md"
}
@test "子代理模式：沒有 herdr 也能登記與放行；別的任務帶不到" {
  no_herdr; claude_host sess-a; echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-a"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"
  add; run dk-wave-close; ok; grep -q ' tests known-red 2 ' "$d/process.md"; [ -z "$(stub_calls)" ]
  run env DK_AGENT=login-qa dk-known-red add; [ "$status" -eq 1 ]
  local g='{"agent_id":"a1","agent_type":"dkbo-worker","tool_name":"Bash","tool_input":{"command":"dk-known-red add"}}'
  run "$DK_ROOT/hooks/dk-guard" <<< "$g"; [ "$status" -eq 2 ]
}
@test "多 repo：有登記檔也照擋並說不支援" {
  teardown_project; setup_project; setup_multirepo; echo 'DK_TEST_CMD="false"' >> "$DK_ROOT/settings.env"
  task; mkdir -p "$(sed -n '1s/^[^ ]* [^ ]* \([^ ]*\) .*/\1/p' "$d/.repos")/tests"; echo x > "$(sed -n '1s/^[^ ]* [^ ]* \([^ ]*\) .*/\1/p' "$d/.repos")/tests/x"
  echo x > "$d/known-red"; run dk-known-red add; [ "$status" -eq 1 ]; has "多 repo"
  sed -i 's#^| qa | tests/\*\* #| qa | main:tests/** #' "$d/brief.md"
  run dk-wave-close; [ "$status" -eq 1 ]; has "不支援多 repo" "tests failed (main: false)"
}

# ── 接主分支 ──────────────────────────────────────────────────────────────────
close1() { # 結掉波 1（登記放行），備好 report
  mkdir -p "$WORKTREE_PATH/src/api"; echo n > "$WORKTREE_PATH/src/api/new.ts"; run dk-wave-close; ok
  cp "$DK_ROOT/templates/report.md" "$d/report.md"; sed -i 's/{{DISPLAY}}/使用者登入/' "$d/report.md"
}
@test "接主分支：主分支上也還是紅 → 再確認後放行並合併；report 與摘要都寫，不說全過" {
  add; close1; main_change other.txt x; m=$(git rev-parse --short=7 HEAD); private_tmp
  run dk-task-close; ok; has "merged " "不是全過" 再確認
  grep -Eq "^[^ ]+ known-red recheck main-sync [0-9a-f]{7} ok \(bash tests/t.sh\)$" "$d/process.md"
  grep -Eq '^[^ ]+ main-sync tests known-red 2 \(bash tests/t.sh; base [0-9a-f]{7}\)$' "$d/process.md"
  grep -Eq '^[^ ]+ known-red pass main-sync: tests/a.bats: 本來就紅$' "$d/process.md"; refute_grep 'tests ok' "$d/process.md"
  grep -Eq '^摘要：merged .*・已知紅 2 條$' "$d/report.md"
  [ "$(grep -c '^## 已知的紅測試$' "$d/report.md")" -eq 1 ]; grep -qF -- '- 放行過：波 1（2 條）、接主分支（2 條）' "$d/report.md"
  grep -qF '這不是測試全過' "$d/report.md"; grep -qxF '  - tests/a.bats: 本來就紅' "$d/report.md"
  git show "HEAD:${d#"$PROJECT"/}/report.md" | grep -qF '接主分支（2 條）'; no_leftover 1
}
@test "接主分支：主分支已經修好、合起來又紅 → 擋並列出那條；結波也一樣" {
  add; close1; main_change tests/b.case 'if:src/api/new.ts 也紅'
  run dk-task-close; [ "$status" -eq 7 ]; has 已經是綠的 "  tests/b.bats: 也紅"; [[ "$output" != *"  tests/a.bats: 本"* ]]
  grep -Eq '^[^ ]+ main-sync tests failed \(bash tests/t.sh\)$' "$d/process.md"; grep -q ' known-red recheck main-sync [0-9a-f]* blocked ' "$d/process.md"
  refute_grep ' pass main-sync' "$d/process.md"; [ -d "$WORKTREE_PATH" ]
  # 修復波：分支已含新的主分支，一樣要再確認
  printf 'login-backend wC:p2 0 dev 1 1\n' > "$d/.panes"; sed -i 's/^DK_WAVE=.*/DK_WAVE="2"/' "$d/.task.env"
  printf '2026-09-10T11:00 wave-open 2 base %s members backend\n2026-09-10T11:01 review 2 skipped: x\n' "$(W rev-parse --short=7 HEAD)" >> "$d/process.md"
  run dk-wave-close; [ "$status" -eq 1 ]; has 已經是綠的 "  tests/b.bats: 也紅"
}
@test "結波時 worktree 有還沒 commit 的 merge → 擋；主分支全綠時也擋" {
  add; echo 'green 本來就紅' > tests/a.case; echo 'if:src/api/new.ts 也紅' > tests/b.case; git add tests; git commit -q -m fix
  mkdir -p "$WORKTREE_PATH/src/api"; echo n > "$WORKTREE_PATH/src/api/new.ts"
  W merge -q --no-ff --no-commit main; run dk-wave-close; [ "$status" -eq 1 ]; has "還沒 commit 的 merge"
  W commit -q -m m; run dk-wave-close; [ "$status" -eq 1 ]; has 已經是綠的 "tests/b.bats: 也紅"
}
@test "--auto：結波靠登記放行過就退回等人，report 當下就是最新" {
  add; close1; sed -i '/^DK_FINISH=/d' "$d/.task.env"; echo 'DK_FINISH="merge"' >> "$d/.task.env"
  echo '2026-09-19T10:35 review task skipped: 單波' >> "$d/process.md"
  run dk-task-close --auto; [ "$status" -eq 6 ]; [[ "$output" == *"auto-declined: 有起點就紅的測試（已登記），等人看過" ]] || { echo "$output"; false; }
  grep -qF -- '- 放行過：波 1（2 條）' "$d/report.md"; [ -d "$WORKTREE_PATH" ]
  run dk-task-close; ok   # 人看過，不帶 --auto 就合併
}
@test "--auto：只有接主分支那次靠登記放行，一樣退回；之後人自己重跑不再擋" {
  # 起點有一條「主分支多了檔才紅」的測試先是綠的：波 1 全綠，接了主分支才紅
  echo 'green 本來就紅' > "$WORKTREE_PATH/tests/a.case"; echo 'if:other.txt 也紅' > "$WORKTREE_PATH/tests/b.case"; add; close1
  grep -q ' wave-close 1 tests ok ' "$d/process.md"; main_change other.txt x
  sed -i '/^DK_FINISH=/d' "$d/.task.env"; echo 'DK_FINISH="merge"' >> "$d/.task.env"; echo '2026-09-19T10:35 review task skipped: 單波' >> "$d/process.md"
  run dk-task-close --auto; [ "$status" -eq 6 ]; has "auto-declined: 有起點就紅的測試（已登記），等人看過"
  grep -q ' main-sync tests known-red 1 ' "$d/process.md"; grep -qF -- '- 放行過：接主分支（1 條）' "$d/report.md"
  run dk-task-close --auto; [ "$status" -eq 6 ]; run dk-task-close; ok; [ "$(grep -c ' main-sync tests ' "$d/process.md")" -eq 1 ]
}
@test "接主分支後紅了才登記：准重跑測試；沒有新登記照舊擋" {
  sed -i 's/^DK_TEST_CMD="bash.*/DK_TEST_CMD=""/' "$DK_ROOT/settings.env"; close1
  echo 'DK_TEST_CMD="bash tests/t.sh"' >> "$DK_ROOT/settings.env"; main_change other.txt x
  run dk-task-close; [ "$status" -eq 7 ]; [[ "$output" != *已知紅* ]]
  run dk-task-close; [ "$status" -eq 7 ]; has "main-sync blocked"
  add; echo 髒 >> "$d/known-red"; run dk-task-close; [ "$status" -eq 7 ]; has "main-sync blocked"   # 登記無效＝沒有登記
  add; run dk-task-close; ok; grep -q ' main-sync tests known-red 2 ' "$d/process.md"
}
@test "登記比那次紅早：重跑照舊擋" {
  add; close1; main_change tests/b.case 'if:src/api/new.ts 也紅'; run dk-task-close; [ "$status" -eq 7 ]
  run dk-task-close; [ "$status" -eq 7 ]; has "main-sync blocked"
  add; run dk-task-close; [ "$status" -eq 7 ]; has 已經是綠的   # 重跑了，但判讀照樣擋
}
@test "--no-worktree 的任務只看起點" {
  sed -i "s|^DK_WORKTREE=.*|DK_WORKTREE=\"$PROJECT\"|" "$d/.task.env"; sed -i "s|$WORKTREE_PATH|$PROJECT|" "$d/.repos"
  add; run dk-wave-close --force; ok; load_lib; DK_TASK_DIR="$d"; dk_task_env
  dk_kr_exec "$PROJECT" "bash tests/t.sh" "$d/waves/x.log"; dk_kr_allow "$d" "wave 1" "bash tests/t.sh" "$PROJECT"; [ "$KR_K" = 2 ]
}
@test "report：段落放在驗證之後、重跑一樣、沒登記不動" {
  printf '# r\n結果：x\n## 驗證\nv\n## 重要決策\nd\n' > "$d/report.md"; cp "$d/report.md" "$BATS_TEST_TMPDIR/r"
  run dk-known-red report; ok; has 沒有登記; cmp "$d/report.md" "$BATS_TEST_TMPDIR/r"
  add; run dk-known-red report; ok; grep -qF -- '- 放行過：還沒有' "$d/report.md"; cp "$d/report.md" "$BATS_TEST_TMPDIR/r1"
  [ "$(grep '^## ' "$d/report.md" | tr '\n' ' ')" = "## 驗證 ## 已知的紅測試 ## 重要決策 " ]
  dk-known-red report; cmp "$d/report.md" "$BATS_TEST_TMPDIR/r1"
  printf '# r\n## 驗證\nv\n' > "$d/report.md"; dk-known-red report; dk-known-red report; [ "$(grep -c '^## 已知' "$d/report.md")" -eq 1 ]; [ "$(sed -n 3p "$d/report.md")" = v ]
  rm "$d/report.md"; run dk-known-red report; [ "$status" -eq 1 ]
}
# ── 工具失敗、環境假紅、收尾 ──────────────────────────────────────────────────────
fake() { # 工具 內容 — PATH 最前面放一支假的；$REAL＝真的那支
  mkdir -p "$BATS_TEST_TMPDIR/fake"; printf '#!/bin/bash\nREAL=%s\n%s\n' "$(command -v "$1")" "$2" > "$BATS_TEST_TMPDIR/fake/$1"; chmod +x "$BATS_TEST_TMPDIR/fake/$1"
}
at_base() { git add tests; git commit -q -m base; W merge -q main; sed -i "s/^DK_BASE=.*/DK_BASE=\"$(git rev-parse HEAD)\"/" "$d/.task.env"
  sed -i "s/ wave-open 1 base [0-9a-f]*/ wave-open 1 base $(git rev-parse --short=7 HEAD)/" "$d/process.md"; }
@test "比對的工具壞掉 → 照擋：沒登記的紅不放行" {
  add; echo 'red 新的' > "$WORKTREE_PATH/tests/x.case"
  fake grep 'case "$*" in -vxF*) exit 2;; esac; exec "$REAL" "$@"'
  PATH="$BATS_TEST_TMPDIR/fake:$PATH" run dk-wave-close; [ "$status" -eq 1 ]; has "tests/x.bats: 新的"; refute_grep ' known-red pass ' "$d/process.md"
}
@test "比對的工具壞掉 → 主分支再確認也照擋" {
  add; close1; main_change tests/b.case 'if:src/api/new.ts 也紅'
  fake grep 'case "$*" in -vxF*) exit 2;; esac; exec "$REAL" "$@"'
  PATH="$BATS_TEST_TMPDIR/fake:$PATH" run dk-task-close; [ "$status" -eq 7 ]; has "tests/b.bats: 也紅"; refute_grep ' pass main-sync' "$d/process.md"
}
@test "放行判定：任何一支工具失敗或沒輸出，沒登記的紅都不放行" {
  add; echo 'red 新的' > "$WORKTREE_PATH/tests/x.case"; load_lib; DK_TASK_DIR="$d"; dk_task_env
  local t rc old="$PATH"
  for t in grep awk sed sort tr wc cksum git; do
    for rc in 0 2 137; do
      dk_kr_exec "$WORKTREE_PATH" "bash tests/t.sh" "$d/waves/x.log"
      fake "$t" "exit $rc"; PATH="$BATS_TEST_TMPDIR/fake:$old"; hash -r
      if dk_kr_allow "$d" "wave 1" "bash tests/t.sh" "$WORKTREE_PATH"; then PATH="$old"; echo "$t 退出 $rc 卻放行"; false; fi
      PATH="$old"; hash -r; [ -z "$KR_PASS" ]
    done
    fake "$t" 'exec "$REAL" "$@"'
  done
  refute dk_kr_in "" "a"; refute dk_kr_in $'a\nb' $'xa\na\nbx'; [ "$KR_MISS" = b ]; refute dk_kr_in 'a*' ab; dk_kr_in $'a*\nb' $'b\na*'
}
@test "查不出有沒有放行過 → 當成有；查不出登記先後 → 不准重跑" {
  add; load_lib; refute dk_kr_ever "$d"; dk_kr_ever "$d/沒有"
  echo 'green x' | tee "$WORKTREE_PATH/tests/a.case" > "$WORKTREE_PATH/tests/b.case"; close1; refute dk_kr_ever "$d"
  sed -i '/^DK_FINISH=/d' "$d/.task.env"; echo 'DK_FINISH="merge"' >> "$d/.task.env"; echo '2026-09-19T10:35 review task skipped: 單波' >> "$d/process.md"
  fake grep 'case "$*" in *"tests known-red"*) exit 2;; esac; exec "$REAL" "$@"'
  PATH="$BATS_TEST_TMPDIR/fake:$PATH" run dk-task-close --auto; [ "$status" -eq 6 ]; has 有起點就紅的測試
  eval "$(sed -n '/^kr_since_red() {/,/^}/p' "$DK_ROOT/bin/dk-task-close")"; DK_TASK_DIR="$d"; dk_task_env; dir="$d"
  echo '2026-09-19T11:00 main-sync tests failed (x)' >> "$d/process.md"; refute kr_since_red; add; kr_since_red
  local rc; for rc in 0 2; do fake awk "exit $rc"; ( PATH="$BATS_TEST_TMPDIR/fake:$PATH"; hash -r; if kr_since_red; then exit 1; fi ); fake awk 'exec "$REAL" "$@"'; done
}
@test "自己刪 worktree 時不動檔案權限（硬連結在外面的那一份）" {
  private_tmp; load_lib; KR_TMP="$TMPDIR/dkbo-known-red.x"; KR_PIDS=""; mkdir -p "$KR_TMP/wt/d/e"
  echo x > "$BATS_TEST_TMPDIR/store"; chmod 444 "$BATS_TEST_TMPDIR/store"; ln "$BATS_TEST_TMPDIR/store" "$KR_TMP/wt/d/e/f"
  mkdir "$BATS_TEST_TMPDIR/out"; chmod 555 "$BATS_TEST_TMPDIR/out"; ln -s "$BATS_TEST_TMPDIR/out" "$KR_TMP/wt/link"; chmod 500 "$KR_TMP/wt/d/e"; chmod 000 "$KR_TMP/wt/d"
  local t="$KR_TMP"; ( dk_kr_cleanup ); [ ! -e "$t" ]
  [ "$(ls -l "$BATS_TEST_TMPDIR/store" | cut -c1-10)" = -r--r--r-- ]; [ "$(ls -ld "$BATS_TEST_TMPDIR/out" | cut -c1-10)" = dr-xr-xr-x ]
}
@test "行程結束後就忘掉它的群組；還有背景行程的才留著" {
  load_lib; KR_PIDS=""; KR_TMP=""; dk_kr_clean; dk_kr_bg "$PROJECT" true /dev/null /dev/null; [ -z "${KR_PIDS// /}" ]
  dk_kr_bg "$PROJECT" "sleep 300 & echo \$! > '$BATS_TEST_TMPDIR/pid'; exit 3" /dev/null /dev/null; [ "$KR_RC" = 3 ]; local p="${KR_PIDS// /}"; [ -n "$p" ]
  dk_kr_bg "$PROJECT" true /dev/null /dev/null; [ "${KR_PIDS// /}" = "$p" ]
  ( dk_kr_cleanup ); gone "$(cat "$BATS_TEST_TMPDIR/pid")"
}
@test "乾淨 worktree 少了被忽略的檔：警告、記 process 與 report，不擋；沒少、查不出來也講清楚" {
  add; [[ "$output" != *⚠* ]]; refute_grep ' known-red env ' "$d/process.md"
  printf '.env\ndeps/\n*.tmp\n' >> .git/info/exclude; mkdir "$WORKTREE_PATH/deps"; touch "$WORKTREE_PATH/deps/m" "$WORKTREE_PATH/.env"
  add; has ⚠ "missing 2" "    .env" "    deps/" "DK_SETUP_CMD 是空的" 確認原因
  grep -Eq '^[^ ]+ known-red env missing 2: .*DK_SETUP_CMD 是空的' "$d/process.md"
  refute_grep 'deps/' "$d/process.md"   # 檔名不進版控的紀錄
  printf '# r\n' > "$d/report.md"; dk-known-red report; grep -q '^- 登記時的環境：missing 2: ' "$d/report.md"
  touch "$WORKTREE_PATH"/{1,2,3,4,5}.tmp; echo 'DK_SETUP_CMD="touch .env"' >> "$DK_ROOT/settings.env"
  add; has "missing 6" "6 個"; [[ "$output" != *"    .env"* && "$output" != *是空的* ]]; [ "$(grep -c '^    ' <<< "$output")" -eq 5 ]
  fake git 'case "$*" in *"ls-files -o -i"*) exit 128;; esac; exec "$REAL" "$@"'
  PATH="$BATS_TEST_TMPDIR/fake:$PATH" run dk-known-red add; ok; has ⚠ 查不出; grep -q ' known-red env unknown: ' "$d/process.md"
  # 都補齊了就不警告；report 只看最後一次登記
  echo 'DK_SETUP_CMD="mkdir deps; touch .env 1.tmp 2.tmp 3.tmp 4.tmp 5.tmp"' >> "$DK_ROOT/settings.env"
  add; [[ "$output" != *⚠* ]]; dk-known-red report; refute_grep 登記時的環境 "$d/report.md"
}
@test "名稱帶時間（bats -T）→ 登記時就拒絕，說要拿掉 --timing" {
  printf '1..2\nnot ok 1 x in 12ms\n# (in test file tests/a.bats, line 1)\nok 2 y in 3ms\n' > tests/tap; at_base
  run dk-known-red add; [ "$status" -eq 1 ]; has --timing "x in 12ms"; [ ! -e "$d/known-red" ]
  load_lib; parse $'1..1\nnot ok 1 x in 12ms 內\n# (in test file tests/a.bats, line 1)'
}
@test "真的 bats：bats:focus 只跑一部分 → 一定擋，紅的那種說是 tag" {
  printf '@test "舊的紅" { false; }\n@test "綠" { true; }\n' > tests/r.bats
  printf '#!/usr/bin/env bash\nfor v in ${!BATS_@}; do unset "$v"; done\nexec "%s" tests\n' "$REPO_ROOT/tests/lib/bats-core/bin/bats" > tests/run-real; at_base
  echo 'DK_TEST_CMD="bash tests/run-real"' >> "$DK_ROOT/settings.env"; add
  printf '# bats test_tags=bats:focus\n@test "舊的紅" { false; }\n@test "綠" { false; }\n' > "$WORKTREE_PATH/tests/r.bats"
  run dk-wave-close; [ "$status" -eq 1 ]; has 照擋 "bats tag" bats:focus
  printf '@test "舊的紅" { false; }\n# bats test_tags=bats:focus\n@test "綠" { true; }\n' > "$WORKTREE_PATH/tests/r.bats"
  run dk-wave-close; [ "$status" -eq 1 ]; has 照擋; refute_grep ' known-red pass ' "$d/process.md"
}
@test "report：登記檔不見了，仍從 process 寫出放行過的" {
  add; close1; rm "$d/known-red"; run dk-known-red list; ok; has 登記檔不見
  run dk-known-red report; ok; has 已寫進; grep -qF -- '- 放行過：波 1（2 條）' "$d/report.md"; grep -qF 登記檔已經不在 "$d/report.md"
  grep -qxF -- "- 起點：$(git rev-parse HEAD)" "$d/report.md"; grep -qxF -- '- 登記用的指令：bash tests/t.sh' "$d/report.md"
  grep -qxF '  - tests/a.bats: 本來就紅' "$d/report.md"; run dk-task-close; ok
  grep -Eq '^摘要：merged .*・已知紅 2 條$' "$d/report.md"; [ "$(grep -c '^## 已知的紅測試$' "$d/report.md")" -eq 1 ]
}
@test "文件：員工照常交件、領導登記、限制寫明；changes 小檔格式合規" {
  grep -F '起點就紅' "$DK_ROOT/PROTOCOL.md" | grep -F '不要回報 blocked' | grep -F 'status: done' | grep -qF '## 測試'
  grep -F 'dk-known-red add' "$DK_ROOT/skills/run/SKILL.md" | grep -qF 'wave-close 測試失敗'; grep -qF 'dk-known-red report' "$DK_ROOT/skills/run/SKILL.md"
  grep -F 'dk-known-red add' "$DK_ROOT/skills/run/SKILL.md" | grep -F '不算員工返工' | grep -qF '乾淨 worktree 少了'
  grep -F 'dk-known-red add' "$DK_ROOT/SUBAGENTS.md" | grep -qF 'status: done'
  awk '/^## /{s = ($0 == "## 已知的紅測試")} s' "$DK_ROOT/README.md" > s.txt; local w f
  for w in 'dk-known-red add' 'dk-known-red list' 'dk-known-red report' 'bats' '多 repo' 'npm test' '--auto' '換了紅的原因' 'dk-chore-close' 'DK_SETUP_CMD' 'bats:focus' '--timing' 'cherry-pick'; do grep -qF -- "$w" s.txt || { echo "缺 $w"; false; }; done
  for f in README.md README.en.md; do grep -q '^| `dk-known-red add`' "$REPO_ROOT/$f"; done
  changes_text 2026-12-27-knownred 'dk-known-red' > c.txt; grep -q 'feat(known-red)' c.txt; [ ! -f "$REPO_ROOT/changes/2026-12-27-knownred.md" ] || refute_grep -vnE '^(- |  |$)' c.txt
}
