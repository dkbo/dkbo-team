load ../helpers
load 09_watch
# 09_watch.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。

@test "AC1: working 的 reviewer 逾時只提醒一次，不熔斷任何一層" {
  neutral_screen; reviewer_row "$old"; list_agent login-reviewer-b working
  dk-watch --once; dk-watch --once
  [ "$(grep -c "^agent prompt leader-login $working_msg\$" "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c ' timeout login-reviewer-b working (no kind down)$' "$d/process.md")" -eq 1 ]
  grep -q '^DK_KIND_DOWN=""$' "$d/.task.env"
  [ ! -f "$DK_ROOT/.sessions/kinds-down" ]
  refute_grep 'timeout login-reviewer-b.*kind.*down$' "$d/process.md"
  refute_grep 'notification show dkbo: login-reviewer-b timeout' "$HERDR_STUB_LOG"
}
@test "AC1: 之後轉 idle 且仍未交，照常走逾時熔斷" {
  neutral_screen; reviewer_row "$old"; list_agent login-reviewer-b working
  dk-watch --once
  list_agent login-reviewer-b idle
  dk-watch --once
  grep -q '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時$' "$HERDR_STUB_LOG"
  grep -q ' timeout login-reviewer-b → kind codex down$' "$d/process.md"
  grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"
}
@test "AC1: agent_status 拿不到（不在名單）照既有逾時熔斷" {
  neutral_screen; reviewer_row "$old"
  dk-watch --once
  refute_grep "$working_msg" "$HERDR_STUB_LOG"
  grep -q ' timeout login-reviewer-b → kind codex down$' "$d/process.md"
  grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"
}

@test "AC2: dev 閒置超過門檻未交 → 推一次、記 process、不熔斷" {
  idle_wave
  dk-watch --once; dk-watch --once
  [ "$(grep -c "$(idle_msg login-backend 25)" "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c ' idle login-backend 25min$' "$d/process.md")" -eq 1 ]
  grep -q "^$old\$" "$d/.blocked/login-backend.idle"
  grep -q '^DK_KIND_DOWN=""$' "$d/.task.env"; [ ! -f "$DK_ROOT/.sessions/kinds-down" ]
}
@test "型態「待命」的 dev 閒著等 qa 不推閒置提醒（對照上一條：同樣條件的實作 dev 會推）" {
  fixture_brief "$d"; sed -i 's/^| 1 | 實作 | backend | POST \/login |/| 1 | 待命 | backend | POST \/login |/' "$d/brief.md"
  grep -q '^| 1 | 待命 | backend |' "$d/brief.md"
  idle_wave
  dk-watch --once
  refute_grep 'login-backend 閒置' "$HERDR_STUB_LOG"; refute_grep -q ' idle login-backend' "$d/process.md"
}
@test "AC2: dev 還沒全員完成時 qa 閒置超過門檻不推" {
  idle_wave
  dk-watch --once
  refute_grep 'login-qa 閒置' "$HERDR_STUB_LOG"
  [ ! -f "$d/.blocked/login-qa.idle" ]
}
@test "AC2: 聚合建立時記 at=，qa 的計時從聚合起算" {
  idle_wave; printf 'status: done\n' > "$d/state/backend.md"
  dk-watch --once
  grep -q '全員完成' "$HERDR_STUB_LOG"
  grep -q "^at=[0-9][0-9]*\$" "$d/.blocked/wave-1.devdone"
  refute_grep 'login-qa 閒置' "$HERDR_STUB_LOG"            # 剛聚合，qa 還沒閒置夠久
  sed -i "s/^at=.*/at=$(( old + 60 ))/" "$d/.blocked/wave-1.devdone"   # 聚合是 24 分鐘前
  dk-watch --once
  grep -q "$(idle_msg login-qa 24)" "$HERDR_STUB_LOG"
  grep -q ' idle login-qa 24min$' "$d/process.md"
}
@test "AC2: 同一 epoch 只推一次；重新指派（epoch 變了）自動重新武裝" {
  idle_wave
  dk-watch --once; dk-watch --once
  [ "$(grep -c 'login-backend 閒置' "$HERDR_STUB_LOG")" -eq 1 ]
  old2=$(( old + 120 ))
  sed -i "s/^login-backend wC:p2 [0-9]*/login-backend wC:p2 $old2/" "$d/.panes"
  dk-watch --once
  [ "$(grep -c 'login-backend 閒置' "$HERDR_STUB_LOG")" -eq 2 ]
  grep -q "$(idle_msg login-backend 23)" "$HERDR_STUB_LOG"
  grep -q "^$old2\$" "$d/.blocked/login-backend.idle"
}
@test "AC2: working、blocked、已交的 dev 與 reviewer 都不走閒置逾時" {
  idle_wave; list_agent login-backend working; list_agent login-qa blocked
  dk-watch --once
  refute_grep '閒置' "$HERDR_STUB_LOG"
  list_agent login-backend idle; printf 'status: done\n' > "$d/state/backend.md"
  dk-watch --once
  refute_grep 'login-backend 閒置' "$HERDR_STUB_LOG"
  : > "$d/.panes"; reviewer_row "$old"; list_agent login-reviewer-b idle
  dk-watch --once
  refute_grep '閒置' "$HERDR_STUB_LOG"
}
@test "AC2: 失敗送不到時下一 tick 重試，process 只記一次" {
  idle_wave
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  refute_grep 'login-backend 閒置' "$HERDR_STUB_LOG"
  refute_grep '^delivered$' "$d/.blocked/login-backend.idle"
  dk-watch --once
  grep -q "$(idle_msg login-backend 25)" "$HERDR_STUB_LOG"
  [ "$(grep -c ' idle login-backend 25min$' "$d/process.md")" -eq 1 ]
}

@test "AC5: --ensure 印出的 pid 在 2 秒內成為 dk-watch 本身，再 ensure 印 running 同一個 pid" {
  unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]
  pid=$(ensured_pid "$output"); [[ "$pid" =~ ^[0-9]+$ ]]; [ "$pid" = "$(wpid)" ]
  args_end_within "$pid" 'dk-watch'
  run dk-watch --ensure; [ "$status" -eq 0 ]; [[ "$output" == *"watch: running (pid $pid)"* ]]
  kill_watchers
}
@test "AC5: 背景守望啟動時在 .sessions/<任務>.watch.log 寫 start 行" {
  unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]; pid=$(ensured_pid "$output")
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $pid\$"
  kill_watchers
}
@test "AC5: TERM 寫 signal 與 exit 兩行後結束" {
  dk-watch --interval 1 </dev/null >/dev/null 2>&1 3>&- & p=$!
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $p\$"
  kill -TERM "$p"
  wait_line "$(wlog)" "^[0-9T:-]+ exit poll pid $p rc=[0-9]+\$" 40
  grep -Eq "^[0-9T:-]+ signal TERM poll pid $p\$" "$(wlog)"
  for _ in $(seq 1 20); do kill -0 "$p" 2>/dev/null || break; sleep 0.1; done
  refute kill -0 "$p" 2>/dev/null
}
@test "AC5: HUP 只寫 signal 行，行程照跑（nohup 語意）" {
  dk-watch --interval 1 </dev/null >/dev/null 2>&1 3>&- & p=$!
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $p\$"
  kill -HUP "$p"
  wait_line "$(wlog)" "^[0-9T:-]+ signal HUP poll pid $p\$" 40
  sleep 1.5
  kill -0 "$p"
  refute_grep -E "exit poll pid $p " "$(wlog)"
  kill -TERM "$p" 2>/dev/null || true
}
@test "AC5: --ensure 遇到死 pid 先記 watch died 帶該 pid 最後一行，不吃到前綴相同的 pid" {
  unset DK_NO_WATCH
  sh -c 'exit 0' & dead=$!; wait "$dead" 2>/dev/null || true
  sed -i "s/^DK_WATCH_PID=.*/DK_WATCH_PID=\"$dead\"/" "$d/.task.env"
  mkdir -p "$DK_ROOT/.sessions"
  { echo "2026-09-24T09:00 start poll pid $dead"
    echo "2026-09-24T09:05 exit poll pid $dead rc=1"
    echo "2026-09-24T09:06 start poll pid ${dead}7"
    echo "2026-09-24T09:07 signal TERM poll pid ${dead}7"; } > "$(wlog)"
  run dk-watch --ensure; [ "$status" -eq 0 ]
  grep -q "watch died: poll pid $dead last: 2026-09-24T09:05 exit poll pid $dead rc=1\$" "$d/process.md"
  [ "$(grep -n 'watch died' "$d/process.md" | cut -d: -f1)" -lt "$(grep -n 'watch restarted' "$d/process.md" | cut -d: -f1)" ]
  kill_watchers
}
@test "AC5: watch died 在 log 裡找不到該 pid 就寫 no log；pid 空白不記" {
  unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]
  refute_grep 'watch died' "$d/process.md"
  kill_watchers
  sh -c 'exit 0' & dead=$!; wait "$dead" 2>/dev/null || true
  sed -i "s/^DK_WATCH_PID=.*/DK_WATCH_PID=\"$dead\"/" "$d/.task.env"
  run dk-watch --ensure; [ "$status" -eq 0 ]
  grep -q "watch died: poll pid $dead last: no log\$" "$d/process.md"
  kill_watchers
}
@test "AC5: 守望已死時並行兩個 --ensure，只起一隻、process 只一行 watch restarted" {
  unset DK_NO_WATCH
  sh -c 'exit 0' & dead=$!; wait "$dead" 2>/dev/null || true
  sed -i "s/^DK_WATCH_PID=.*/DK_WATCH_PID=\"$dead\"/" "$d/.task.env"
  dk-watch --ensure >/dev/null 2>&1 3>&- & a=$!
  dk-watch --ensure >/dev/null 2>&1 3>&- & b=$!
  wait "$a"; wait "$b"
  sleep 0.5
  n=$(ps -eo args= | grep -c -- "$PROJECT/.dkbo/bin/dk-watch\$" || true)
  [ "$n" -eq 1 ] || { ps -eo pid=,args= | grep -- "$PROJECT/.dkbo/bin/dk-watch" >&2; false; }
  [ "$(grep -c 'watch restarted' "$d/process.md")" -eq 1 ]
  kill_watchers
}
@test "AC5: --chores --ensure 起的守望寫 start chores 行進 chores.watch.log" {
  unset DK_NO_WATCH; chore_rec chore-frontend-1 leader-login
  run dk-watch --chores --ensure; [ "$status" -eq 0 ]
  pid=$(cat "$DK_ROOT/.sessions/chores.watch.pid")
  wait_line "$DK_ROOT/.sessions/chores.watch.log" "^[0-9T:-]+ start chores pid $pid\$"
  kill_watchers
}
@test "AC5: --ensure 起的守望收到 INT 寫 signal 與 exit 行後結束（需要 env --default-signal）" {
  env --default-signal=INT true 2>/dev/null || skip "env 不支援 --default-signal（非 GNU coreutils ≥8.31）"
  unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]; pid=$(ensured_pid "$output")
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $pid\$"
  kill -INT "$pid"
  wait_line "$(wlog)" "^[0-9T:-]+ exit poll pid $pid rc=[0-9]+\$" 40
  grep -Eq "^[0-9T:-]+ signal INT poll pid $pid\$" "$(wlog)"
  kill_watchers
}
@test "AC5: 呼叫者是 nohup 起的（dk-msg 背景那一份），叫回的守望收到 HUP 仍記 signal 行、照跑" {
  command -v setsid >/dev/null 2>&1 || skip "沒有 setsid"
  env --default-signal=INT true 2>/dev/null || skip "env 不支援 --default-signal"
  unset DK_NO_WATCH
  nohup dk-watch --ensure </dev/null >"$PROJECT/ensure.out" 2>&1 3>&-; pid=$(ensured_pid "$(cat "$PROJECT/ensure.out")")
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $pid\$"
  kill -HUP "$pid"
  wait_line "$(wlog)" "^[0-9T:-]+ signal HUP poll pid $pid\$" 40
  kill -0 "$pid"
  kill_watchers
}

@test "AC6: claude 員工寬限內不通知（herdr blocked 那條路，已過 DK_BLOCK_SEC 仍不通知）" {
  as_claude login-qa; screen 'thinking...'
  mkdir -p "$d/.blocked"; aged 100 > "$d/.blocked/login-qa"
  dk-watch --once; dk-watch --once
  [ -f "$d/.blocked/login-qa" ]
  refute_grep '^notification show' "$HERDR_STUB_LOG"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
  refute_grep 'blocked login-qa' "$d/process.md"
}
@test "AC6: claude 員工寬限內不通知（畫面審批那條路）；第一次看到只記標記" {
  as_claude login-qa; screen 'Do you want to proceed?\n❯ 1. Yes'
  dk-watch --once
  [ -f "$d/.blocked/login-qa" ]
  refute_grep '^notification show' "$HERDR_STUB_LOG"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
  refute_grep 'blocked login-qa' "$d/process.md"
  aged 100 > "$d/.blocked/login-qa"; dk-watch --once
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
}
@test "AC6: 寬限內畫面恢復：刪標記、process 記 block self-cleared、不通知" {
  as_claude login-qa; screen 'thinking...'
  mkdir -p "$d/.blocked"; aged 20 > "$d/.blocked/login-qa"
  set_status login-qa idle
  dk-watch --once
  [ ! -f "$d/.blocked/login-qa" ]
  grep -Eq ' block self-cleared login-qa (19|2[0-9])s$' "$d/process.md"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
}
@test "AC6: 超過寬限通知恰好一次，訊息開頭不變並補已等秒數（herdr blocked 那條路）" {
  as_claude login-qa; screen 'thinking...'
  mkdir -p "$d/.blocked"; aged 200 > "$d/.blocked/login-qa"
  dk-watch --once; dk-watch --once
  [ "$(grep -c '^notification show dkbo: login-qa blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa 卡在審批' "$HERDR_STUB_LOG")" -eq 1 ]
  grep -Eq '卡在審批（已等 [0-9]+ 秒未自解）' "$HERDR_STUB_LOG"
  [ "$(grep -c ' blocked login-qa$' "$d/process.md")" -eq 1 ]
  refute_grep 'block self-cleared' "$d/process.md"
}
@test "AC6: 超過寬限通知恰好一次（畫面審批那條路）" {
  as_claude login-qa; screen 'Do you want to proceed?\n❯ 1. Yes'
  mkdir -p "$d/.blocked"; aged 200 > "$d/.blocked/login-qa"
  dk-watch --once; dk-watch --once
  [ "$(grep -c '^notification show dkbo: login-qa blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa' "$HERDR_STUB_LOG")" -eq 1 ]
}
@test "AC6: 通知之後才恢復不算自解（領導已經收到 [BLOCKED]）" {
  as_claude login-qa; screen 'thinking...'
  mkdir -p "$d/.blocked"; aged 200 > "$d/.blocked/login-qa"
  dk-watch --once
  set_status login-qa idle; dk-watch --once
  [ ! -f "$d/.blocked/login-qa" ]
  refute_grep 'block self-cleared' "$d/process.md"
}
@test "AC6: codex 員工照舊當場通知，沒有寬限" {
  echo "2026-09-10T10:00 spawn login-qa (codex M)" >> "$d/process.md"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"   # 只有 claude 有；codex 沒設
  screen 'Allow command?'
  dk-watch --once
  grep -q '^notification show dkbo: login-qa blocked' "$HERDR_STUB_LOG"
  grep -q '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa 卡在審批$' "$HERDR_STUB_LOG"
  refute_grep 'block self-cleared' "$d/process.md"
}
@test "AC6: 沒有 spawn 紀錄（kind 不明）視為寬限 0，行為與既有一致" {
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  screen 'thinking...'
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  dk-watch --once
  grep -q '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa 卡在審批$' "$HERDR_STUB_LOG"
}
# 雜務：kind 取自 .sessions/chores/<agent> 的 kind= 行，自解那行寫進 tasks/_chores/messages.log
@test "AC6 --chores: claude 雜務員工寬限內不通知、不寫 messages.log" {
  blocked_chore; chore_rec chore-frontend-1 leader-login; echo kind=claude >> "$DK_ROOT/.sessions/chores/chore-frontend-1"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  mkdir -p "$(cm)"; aged 100 > "$(cm)/chore-frontend-1"
  dk-watch --chores --once; dk-watch --chores --once
  [ -f "$(cm)/chore-frontend-1" ]
  refute_grep '^notification show' "$HERDR_STUB_LOG"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
  refute_grep 'chore-frontend-1' "$DK_ROOT/tasks/_chores/messages.log" 2>/dev/null
}
@test "AC6 --chores: claude 雜務員工超過寬限通知恰好一次" {
  blocked_chore; chore_rec chore-frontend-1 leader-login; echo kind=claude >> "$DK_ROOT/.sessions/chores/chore-frontend-1"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  mkdir -p "$(cm)"; aged 200 > "$(cm)/chore-frontend-1"
  dk-watch --chores --once; dk-watch --chores --once
  [ "$(grep -c '^notification show dkbo: chore-frontend-1 blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c '^agent prompt leader-login \[BLOCKED\] from dk-watch: chore-frontend-1 卡在審批' "$HERDR_STUB_LOG")" -eq 1 ]
}
@test "AC6 --chores: 寬限內恢復寫 messages.log 一行 block self-cleared" {
  blocked_chore; chore_rec chore-frontend-1 leader-login; echo kind=claude >> "$DK_ROOT/.sessions/chores/chore-frontend-1"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  mkdir -p "$(cm)"; aged 20 > "$(cm)/chore-frontend-1"
  sed -i 's/"name":"chore-frontend-1","agent_status":"blocked"/"name":"chore-frontend-1","agent_status":"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
  dk-watch --chores --once
  [ ! -f "$(cm)/chore-frontend-1" ]
  grep -Eq '^[0-9T:-]+ dk-watch block self-cleared chore-frontend-1 (19|2[0-9])s$' "$DK_ROOT/tasks/_chores/messages.log"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
}
@test "AC6 --chores: 記錄檔沒有 kind= 行的舊雜務視為寬限 0，照舊在門檻後通知" {
  blocked_chore; chore_rec chore-frontend-1 leader-login
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  mkdir -p "$(cm)"; aged 100 > "$(cm)/chore-frontend-1"
  dk-watch --chores --once
  grep -q '^agent prompt leader-login \[BLOCKED\] from dk-watch: chore-frontend-1 卡在審批$' "$HERDR_STUB_LOG"
}

@test "donelatch AC1: 推過之後 dev 改回 working（守望跑過一輪）再 done → 再推恰好一則" {
  dev_wave; both_done
  dk-watch --once; [ "$(pushes)" -eq 1 ]
  dev_state backend working; dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]
  [ -f "$d/.blocked/wave-1.frontend.done" ]   # 夥伴的完成認定不動
  dev_state backend "done" 首交               # 一字不差地改回來也算
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 2 ]
}
@test "donelatch AC1: 聚合還沒送達時改回 working，那一則作廢不補送；再交才推一則" {
  dev_wave; both_done
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  [ "$(pushes)" -eq 0 ]; [ -f "$d/.blocked/wave-1.devdone" ]
  dev_state frontend working; dk-watch --once
  [ "$(pushes)" -eq 0 ]; [ ! -f "$d/.blocked/wave-1.devdone" ]
  dev_state frontend "done" 重交; dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]
}
@test "donelatch AC1 端到端（shipci 波 1）：領導的訊息排隊中 dev 自己返工，送達後再交 → 再推一則" {
  dev_wave; both_done; dk-watch --once; [ "$(pushes)" -eq 1 ]
  hold login-backend
  dk-msg login-backend "[DECISION] 錯誤碼照 brief" >/dev/null
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  dev_state backend working; dk-watch --once
  release; landed login-backend DECISION
  dev_state backend "done" 首交; from login-backend leader "[DONE] 補好了"
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 2 ]
}

@test "donelatch AC2: 兩輪守望之間改掉又改回 done 並重送 [DONE] → 再推恰好一則" {
  dev_wave; both_done; dk-watch --once; [ "$(pushes)" -eq 1 ]
  dev_state backend working; dev_state backend "done" 第二次
  from login-backend leader "[DONE] 補好了"
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 2 ]
}
@test "donelatch AC2 反向: 內容與推送當時相同的 [DONE] 晚到不重推；只改 state 沒送 [DONE] 也不重推" {
  dev_wave; both_done; dk-watch --once; [ "$(pushes)" -eq 1 ]
  from login-backend leader "[DONE] 第一則晚到"
  dk-watch --once; [ "$(pushes)" -eq 1 ]
  dev_state backend "done" 只補了一句筆記
  dk-watch --once; dk-watch --once; [ "$(pushes)" -eq 1 ]
}
@test "donelatch AC2 反向: 送了 [DONE] 之後、聚合之前又改 state，不會每輪重推" {
  dev_wave; both_done; from login-backend leader "[DONE] 好了"
  dev_state backend "done" 送出後又補一句
  dk-watch --once; dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]
}
@test "donelatch AC2 反向: 舊版留下的 devdone（沒有 state= 行）照舊不重推、不報錯" {
  dev_wave; both_done; mkdir -p "$d/.blocked"
  printf 'notified\nat=1\ndelivered\n' > "$d/.blocked/wave-1.devdone"
  from login-backend leader "[DONE] 好了"
  run dk-watch --once; [ "$status" -eq 0 ]; [ -z "$output" ]
  [ "$(pushes)" -eq 0 ]
}
@test "donelatch AC3 端到端（clearchore 波 1）：排隊的 [BUG] 晚到，送達後回 [DONE]、state 一字未改 → 推恰好一則、不報閒置" {
  late_to_dev BUG
  from login-backend leader "[DONE] 已對齊"
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]; refute_grep '閒置' "$HERDR_STUB_LOG"
}
@test "donelatch AC3: 回的是 [FIXED] 也算，而且領導還在忙、還沒收到就算" {
  late_to_dev TASK
  rm -f "$BATS_TEST_TMPDIR/open" "$BATS_TEST_TMPDIR/waiting"; hold leader-login
  from login-backend leader "[FIXED] 已對齊，根因是舊錯誤碼表" 3>&- &
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  HERDR_STUB_FAIL="agent wait" PATH="${PATH#*:}" dk-watch --once   # 領導忙：這一輪送不到
  [ -f "$d/.blocked/wave-1.devdone" ]; refute_grep ' idle login-backend' "$d/process.md"
  release; wait
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]; refute_grep '閒置' "$HERDR_STUB_LOG"
}
@test "donelatch AC3 反向: 送達後還沒回覆 → 不推，逾時照既有閒置提醒、不熔斷" {
  late_to_dev TASK
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 0 ]
  [ "$(grep -c "$(idle_msg login-backend 25)" "$HERDR_STUB_LOG")" -eq 1 ]
  no_kind_down
}
@test "donelatch AC3 反向: 送達之前回的 [DONE] 不算這一輪的回覆" {
  dev_wave; both_done; hold login-backend
  dk-msg login-backend "[TASK] 再補一塊" >/dev/null
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  from login-backend leader "[DONE] 上一件好了"
  release; landed login-backend TASK
  dk-watch --once
  [ "$(pushes)" -eq 0 ]
}
@test "donelatch AC3 反向: state 不是 done 時送 [FIXED] 不算交件" {
  dev_wave; both_done; dev_state backend working
  DK_MSG_BG=1 dk-msg login-backend "[BUG] 錯誤碼沒對齊" >/dev/null
  from login-backend leader "[FIXED] 好了"
  dk-watch --once; [ "$(pushes)" -eq 0 ]
}
@test "donelatch AC4 端到端（wsrepo 波 1）：排隊的 [TASK] 晚到，reviewer 回了 [DONE] → 不報逾時、兩層都不熔斷" {
  late_to_reviewer
  from login-reviewer-b leader "[DONE] review 波 1: Important 0 條"
  dk-watch --once; quota_screen; dk-watch --once   # 畫面殘留的額度字樣也不再判他
  refute_grep 'TIMEOUT\|LIMIT' "$HERDR_STUB_LOG"
  refute_grep ' timeout \| limit ' "$d/process.md"; no_kind_down
}
@test "donelatch AC4: 領導一直忙、[DONE] 還在等送達時就算已回覆，不報逾時、不熔斷" {
  late_to_reviewer
  rm -f "$BATS_TEST_TMPDIR/open" "$BATS_TEST_TMPDIR/waiting"; hold leader-login
  from login-reviewer-b leader "[DONE] review 波 1: Important 0 條" 3>&- &
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  refute_grep '^agent prompt leader-login' "$HERDR_STUB_LOG"   # 真的還沒送達
  HERDR_STUB_FAIL="agent wait" PATH="${PATH#*:}" dk-watch --once
  refute_grep ' timeout ' "$d/process.md"; [ ! -f "$d/.blocked/login-reviewer-b.timeout" ]; no_kind_down
  release; wait
  dk-watch --once; refute_grep 'TIMEOUT' "$HERDR_STUB_LOG"; no_kind_down
}
@test "donelatch AC5: done 寫在排隊之後、送達之前而一直沒回覆 → 推一則「未熔斷」的 [TIMEOUT]，送不到下一輪重試" {
  late_to_reviewer
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  refute_grep 'TIMEOUT' "$HERDR_STUB_LOG"
  dk-watch --once; dk-watch --once
  [ "$(grep -c "$late_msg" "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c ' timeout login-reviewer-b' "$d/process.md")" -eq 1 ]
  refute_grep 'kind codex down' "$d/process.md"; no_kind_down
}
@test "donelatch AC5: 那一則還沒送到、他先回覆了 → 不再補送" {
  late_to_reviewer
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  from login-reviewer-b leader "[DONE] review 波 1: Important 0 條"
  dk-watch --once
  refute_grep 'TIMEOUT' "$HERDR_STUB_LOG"
}
@test "donelatch AC5 反向: 同樣情況但畫面真的有額度字樣，[LIMIT] 照樣熔斷" {
  late_to_reviewer; quota_screen
  dk-watch --once
  grep -q '^agent prompt leader-login \[LIMIT\] from dk-watch: login-reviewer-b' "$HERDR_STUB_LOG"
  grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"; [ -f "$DK_ROOT/.sessions/kinds-down" ]
}
@test "donelatch AC5 反向: 排隊當下就已經是同一份 done，送達後沒動靜 → 照舊逾時並熔斷" {
  neutral_screen; reviewer_row "$old"; printf 'status: done\n' > "$d/state/reviewer-b.md"
  list_agent login-reviewer-b idle
  dk-msg login-reviewer-b "[TASK] 複看第二輪" >/dev/null; landed login-reviewer-b TASK
  age_row login-reviewer-b
  dk-watch --once
  grep -q '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時$' "$HERDR_STUB_LOG"
  grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"
}

@test "subworker AC7: 子代理任務的 dk-watch 一律印一句就走：不起行程、不叫 herdr、不寫紀錄" {
  no_herdr; claude_host sess-a; d="$DK_ROOT/tasks/$(date +%F)-login"; echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-a"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; echo 'login-qa subagent 1 review 0 0' > "$d/.panes"
  unset DK_NO_WATCH; before=$(cat "$d/process.md" "$d/.task.env"); local f
  for f in "" --once --ensure --events "--events --ensure"; do
    # shellcheck disable=SC2086
    run timeout 20 dk-watch $f; [ "$status" -eq 0 ]; [[ "$output" == *"子代理模式不用守望"* ]]
  done
  [ "$(cat "$d/process.md" "$d/.task.env")" = "$before" ]; [ -z "$(stub_calls)" ]
}
