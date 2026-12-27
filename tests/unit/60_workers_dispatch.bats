load ../helpers
# 子代理模式的派工、訊息、結波。herdr 換成「一被呼叫就記錄並失敗」的替身，每條測試結束都要零次。
SID=sess-AAA_111
setup() {
  setup_project
  unset CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_SUBAGENT_MODEL CLAUDE_CODE_EFFORT_LEVEL
  d=$(fixture_task login 使用者登入); fixture_brief "$d"
  t=$(basename "$d")
}
teardown() { teardown_project; }
sub_mode() { # 把任務改成子代理模式，並離開 herdr
  sed -i "s/kinds: claude codex/kinds: claude/" "$d/brief.md"
  sed -i '/^DK_TASK_WORKERS=/d' "$d/.task.env"; echo 'DK_TASK_WORKERS="subagents"' >> "$d/.task.env"
  mkdir -p "$PROJECT/.nobin"; HCALLS="$PROJECT/.herdr-forbidden"; export HCALLS
  printf '#!/bin/sh\necho "$*" >> "$HCALLS"\nexit 1\n' > "$PROJECT/.nobin/herdr"; chmod +x "$PROJECT/.nobin/herdr"
  export PATH="$PROJECT/.nobin:$PATH"
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID
  export CLAUDE_CODE_SESSION_ID="$SID"
  echo "$t" > "$DK_ROOT/.sessions/cc-$SID"
}
no_herdr() { [ ! -e "$HCALLS" ] || { echo "herdr 被呼叫：" >&2; cat "$HCALLS" >&2; return 1; }; }
two_devs() { # 兩波、成員相同：backend、it（dev）＋ qa（review）
  sed -i '/^| 1 | 實作 |/d; /^| 2 | 實作 |/d; /^| frontend-cart |/d' "$d/brief.md"
  sed -i 's/^| qa | tests/| it | ops\/** | — |\n&/' "$d/brief.md"
  local n; for n in 1 2; do
    printf '| %s | 實作 | backend | a | M | ok | 預設 |\n| %s | 實作 | it | b | M | ok | |\n| %s | 實作 | qa | c | S | ok | |\n' $n $n $n >> "$d/brief.md"
  done
}
state() { # NAME STATUS [NOTE]
  printf 'status: %s\nwave: 1\ntouched: []\nreport: state/%s.report.md\nnotes: %s\n' "$2" "$1" "${3:-}" > "$d/state/$1.md"
  printf '## 測試\n### 紅\nbats x\nnot ok 1\n### 綠\nbats x\nok 1\n## 自我審查\n' > "$d/state/$1.report.md"
}
emp() { local a="$1"; shift; dk-msg --as "login-$a" --task "$d" leader "$@"; }
devdone() { grep -c " dev-done wave $1 " "$d/process.md" || true; }
reg() { dk-spawn --agent-id "login-$1" "$2" >/dev/null; }
spawn() { dk-spawn "$@" >/dev/null 2>&1; }
j() { jq -r "$2" "$d/briefs/$1.agent.json"; }

@test "AC6 dk-spawn 不開 pane，產出 agent.json；model／effort 等於該檔位；process 兩行同格式" {
  sub_mode; dk-wave-open 1 >/dev/null
  dk-spawn backend --tier M > out 2> err
  [ "$(cat out)" = "login-backend sub:-" ]
  grep -qF "$d/briefs/backend.agent.json" err; grep -qF 'dk-spawn --agent-id login-backend' err; grep -qF 'effort-unapplied login-backend' err
  [ "$(j backend 'keys_unsorted|join(",")')" = "description,subagent_type,model,effort,run_in_background,prompt" ]
  [ "$(j backend .subagent_type)" = general-purpose ]; [ "$(j backend .run_in_background)" = true ]
  [ "$(j backend .model)/$(j backend .effort)" = "sonnet/high" ]
  grep -qE '^login-backend sub:- [0-9]+ dev 1 0$' "$d/.panes"
  grep -qE '^[^ ]+ spawn login-backend \(claude M\)$' "$d/process.md"
  grep -qE '^[^ ]+ model 1 login-backend dev claude M sonnet/high$' "$d/process.md"
  [ -f "$d/.blocked/login-backend.spawn" ]
  run dk-metrics login; [ "$status" -eq 0 ]; [[ "$output" == *"| 1 | backend | claude | M | sonnet | high |"* ]]
  no_herdr
}
@test "AC6 --model／--effort／--handoff 覆寫照樣解析" {
  sub_mode; dk-wave-open 1 >/dev/null
  spawn backend --tier S --model sonnet --effort low
  [ "$(j backend .model)/$(j backend .effort)" = "sonnet/low" ]
  grep -qE ' spawn login-backend \(claude S\) override-model sonnet override-effort low$' "$d/process.md"
  spawn backend --tier L --effort high --handoff 修不好
  [ "$(j backend .model)/$(j backend .effort)" = "opus/high" ]
  [ "$(grep -c '^login-backend ' "$d/.panes")" -eq 1 ]
  [[ "$(j backend .prompt)" == *"換人原因：修不好"* ]]
  grep -qE ' model 1 login-backend dev claude L opus/high handoff$' "$d/process.md"
  grep -q ' ruling: 換 claude/L high 接手 login-backend 的修復 — 修不好' "$d/process.md"
  no_herdr
}
@test "worktree:false 的角色第五欄是 0；已在 .panes 又沒帶 --resume 就死" {
  sub_mode; spawn pm; grep -qE '^login-pm sub:- [0-9]+ dev 0 0$' "$d/.panes"
  p=$(j pm .prompt); [[ "$p" == *"工作目錄是 $PROJECT。"* ]] || { echo "$p"; false; }   # 交棒後 worktree 已經在，照樣是主樹
  [[ "$p" == *"git -C $PROJECT，"* && "$p" != *"$WORKTREE_PATH"* ]]
  run dk-spawn pm; [ "$status" -eq 1 ]; [[ "$output" == *"--resume"* ]]; [ "$(wc -l < "$d/.panes")" -eq 1 ]
  no_herdr
}
@test "AC4c 非 claude 死掉：訊息有角色、kind、兩條出路，什麼都不留" {
  sub_mode; dk-wave-open 1 >/dev/null
  run dk-spawn backend --kind codex; [ "$status" -eq 1 ]
  [[ "$output" == *backend* && "$output" == *codex* && "$output" == *"--kind claude"* && "$output" == *"--workers panes"* ]]
  sed -i 's/^kind: claude/kind: agy/' "$DK_ROOT/roles/backend.md"
  run dk-spawn backend; [ "$status" -eq 1 ]; [[ "$output" == *agy* && "$output" == *"--kind claude"* ]]
  [ ! -s "$d/.panes" ]; [ ! -e "$d/briefs/backend.agent.json" ]; refute_grep ' spawn ' "$d/process.md"
  spawn backend --kind claude; [ "$(j backend .model)" = sonnet ]
  no_herdr
}
@test "AC4d dk-review／dk-brief-review 名單含非 claude 就整次死掉，提示 --kinds claude" {
  sub_mode; dk-wave-open 1 >/dev/null; mkdir -p "$d/waves"; echo x > "$d/waves/1.diff"
  run dk-review --kinds "claude codex"; [ "$status" -eq 1 ]; [[ "$output" == *codex* && "$output" == *"--kinds claude"* ]]
  echo 'DK_REVIEW_KINDS="claude agy"' >> "$DK_ROOT/settings.env"
  run dk-review; [ "$status" -eq 1 ]; [[ "$output" == *"--kinds claude"* ]]
  [ ! -s "$d/.panes" ]; refute_grep ' spawned ' "$d/process.md"
  run dk-review --kinds claude; [ "$status" -eq 0 ]
  grep -q ' review 1 spawned login-reviewer-a(claude)$' "$d/process.md"; [ -f "$d/briefs/reviewer-a.agent.json" ]
  dk-wave-close --agent login-reviewer-a >/dev/null
  echo 人要登入 > "$d/request.md"
  run dk-brief-review; [ "$status" -eq 1 ]; [[ "$output" == *agy* && "$output" == *"--kinds claude"* ]]; [ ! -s "$d/.panes" ]
  run dk-brief-review --kinds claude; [ "$status" -eq 0 ]; grep -q ' brief-review round 1 p1$' "$d/process.md"
  run dk-brief-review --recheck --kinds codex; [ "$status" -eq 1 ]; [[ "$output" == *"--kinds claude"* ]]
  no_herdr
}
@test "計畫審查 --recheck 續看：登記過就印 SendMessage，沒登記就失敗" {
  sub_mode; echo 人要登入 > "$d/request.md"; run dk-brief-review --kinds claude; [ "$status" -eq 0 ]
  printf '## 結論\n要改 1 處\n' > "$d/state/reviewer-p1.report.md"; dk-process "brief-review verdict p1: 要改 1 處"
  run dk-brief-review --recheck; [ "$status" -eq 1 ]; [[ "$output" == *"還沒登記"*"dk-wave-close --agent"* ]]
  dk-spawn --agent-id login-reviewer-p1 ag1
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; [[ "$output" == *"用 SendMessage 送給 ag1："* && "$output" == *"reviewer-p1.r2.md"* ]]
  grep -q ' brief-review round 2 p1$' "$d/process.md"; no_herdr
}
@test "AC7 環境變數會蓋掉 model／effort 時警告並記 model-override" {
  sub_mode; dk-wave-open 1 >/dev/null
  spawn backend; refute_grep ' model-override ' "$d/process.md"
  CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1 run dk-spawn backend --resume
  [ "$status" -eq 0 ]; [[ "$output" == *CLAUDE_CODE_SUBAGENT_MODEL_FORCE* ]]
  grep -q ' model-override login-backend: .*CLAUDE_CODE_SUBAGENT_MODEL_FORCE' "$d/process.md"
  CLAUDE_CODE_EFFORT_LEVEL=low run dk-spawn qa; [[ "$output" == *CLAUDE_CODE_EFFORT_LEVEL* ]]
  grep -q ' model-override login-qa: .*CLAUDE_CODE_EFFORT_LEVEL' "$d/process.md"
}
@test "C5 首段提示：填好的 dk-msg、worktree、絕對路徑；沒有多窗格的句子" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; p=$(j backend .prompt)
  [[ "$p" == *"$DK_ROOT/bin/dk-msg --as login-backend --task $d leader \"[DONE] "* ]]
  [[ "$p" == *"$WORKTREE_PATH"* && "$p" == *"git -C"* && "$p" == *dk-whoami* && "$p" == *dk-process* && "$p" == *停止條件* && "$p" == *dk-guard* ]]
  [[ "$p" == *"### 紅"* && "$p" == *最後一則回覆* && "$p" == *子代理* && "$p" == *"$d/briefs/backend.md"* ]]
  [[ "$p" != *'$DK_ROOT'* ]]; [[ "$p" != *"dk-msg 交接對象"* ]]; [[ "$p" != *"自行開 pane"* ]]
  spawn qa; p=$(j qa .prompt); [[ "$p" == *"dev 成員是：backend"* && "$p" == *結束這一輪* && "$p" != *"它們送來 [DONE]"* && "$p" != *"### 紅"* ]]
  spawn reviewer a; p=$(j reviewer-a .prompt); [[ "$p" == *只讀* ]]
}
@test "多窗格模式：首段提示與 .panes 不變，--agent-id 拒絕" {
  dk-wave-open 1 >/dev/null; run dk-spawn backend; [ "$status" -eq 0 ]; [ "$output" = "login-backend wC:p2" ]
  [ ! -e "$d/briefs/backend.agent.json" ]; grep -q '然後 dk-msg 交接對象與 leader。' "$HERDR_STUB_LOG"
  run dk-spawn --agent-id login-backend x1; [ "$status" -eq 1 ]; grep -q '^login-backend wC:p2 ' "$d/.panes"
}
@test "AC9 --agent-id 登記：換第二欄、寫 .sessions/sub；壞 id 與不在 .panes 都死；session id 不進任務資料夾" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend
  run dk-spawn --agent-id login-backend a1b2; [ "$status" -eq 0 ]
  grep -qE '^login-backend sub:a1b2 [0-9]+ dev 1 0$' "$d/.panes"
  [ "$(cat "$DK_ROOT/.sessions/sub/$t/login-backend")" = "a1b2 $SID" ]
  run dk-spawn --agent-id login-backend 'a b'; [ "$status" -eq 1 ]
  run dk-spawn --agent-id login-backend; [ "$status" -eq 1 ]
  run dk-spawn --agent-id login-qa x; [ "$status" -eq 1 ]; [[ "$output" == *.panes* ]]
  grep -q '^login-backend sub:a1b2 ' "$d/.panes"
  refute grep -rq "$SID" "$d"
  export DK_TASK_DIR="$d"; unset CLAUDE_CODE_SESSION_ID
  dk-spawn --agent-id login-backend c3; [ "$(cat "$DK_ROOT/.sessions/sub/$t/login-backend")" = "c3 -" ]
}
@test "AC9 --resume 換掉舊列與登記，提示帶續作說明，提醒先停舊的" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; dk-spawn --agent-id login-backend a1
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; [[ "$output" == *a1*TaskStop* ]]
  [ "$(grep -c '^login-backend ' "$d/.panes")" -eq 1 ]; grep -q '^login-backend sub:- ' "$d/.panes"
  [ ! -e "$DK_ROOT/.sessions/sub/$t/login-backend" ]
  [[ "$(j backend .prompt)" == *"從 state 檔續作"* ]]
  grep -qE ' model 1 login-backend dev claude M sonnet/high resume$' "$d/process.md"; no_herdr
}
@test "AC8 員工訊息：只寫 log；目標不是 leader、忘了 --as、--as 不在 .panes 都拒絕且 log 不增加" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; spawn qa
  run emp backend "[QUESTION] 欄位名是什麼"; [ "$status" -eq 0 ]
  grep -qE '^[^ ]+ login-backend -> leader-login \[QUESTION\] 欄位名是什麼$' "$d/messages.log"
  n=$(wc -l < "$d/messages.log")
  run dk-msg --as login-backend --task "$d" qa "[DONE] x"; [ "$status" -eq 2 ]; [[ "$output" == *領導轉* ]]
  run dk-msg leader "[DONE] x"; [ "$status" -eq 2 ]; [[ "$output" == *--as* ]]
  run dk-msg leader-login "[DONE] x"; [ "$status" -eq 2 ]
  run dk-msg --as login-nobody --task "$d" leader "[DONE] x"; [ "$status" -ne 0 ]
  run emp backend "沒有類型"; [ "$status" -eq 2 ]
  run dk-msg --as login-backend --task "$d/none" leader "[DONE] x"; [ "$status" -ne 0 ]
  [ "$(wc -l < "$d/messages.log")" -eq "$n" ]
  # 不靠綁定：session 不同、沒有綁定檔也送得到
  CLAUDE_CODE_SESSION_ID=other run emp backend "[ESCALATE] y"; [ "$status" -eq 0 ]
  no_herdr
}
@test "AC8 dev [DONE] 先檢查 state：沒 done、touched 形狀錯、report 空都 exit 2 不落 log" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend
  state backend working; run emp backend "[DONE] x"; [ "$status" -eq 2 ]; [[ "$output" == *"status: done"* ]]
  state backend "done"; sed -i 's/^touched:.*/touched: {a,b}/' "$d/state/backend.md"
  run emp backend "[DONE] x"; [ "$status" -eq 2 ]; [[ "$output" == *"state 格式錯"* ]]
  state backend "done"; : > "$d/state/backend.report.md"; run emp backend "[DONE] x"; [ "$status" -eq 2 ]
  [ ! -s "$d/messages.log" ]; [ "$(devdone 1)" -eq 0 ]
  state backend "done"; run emp backend "[DONE] x"; [ "$status" -eq 0 ]
  grep -qE '^[^ ]+ dev-done wave 1 \(1: backend\)$' "$d/process.md"; no_herdr
}
@test "AC8 全員交件才記一次 dev-done；波 2 同成員只交一位不記；重派再交再記" {
  two_devs; sub_mode; dk-wave-open 1 >/dev/null; spawn backend
  state backend "done"; emp backend "[DONE] a"; [ "$(devdone 1)" -eq 0 ]        # it 還沒派出＝未交
  spawn it; emp backend "[DONE] a2"; [ "$(devdone 1)" -eq 0 ]
  state it "done"; emp it "[DONE] b"; [ "$(devdone 1)" -eq 1 ]
  grep -qE ' dev-done wave 1 \(2: backend, it\)$' "$d/process.md"
  emp it "[DONE] b2"; [ "$(devdone 1)" -eq 1 ]                                  # 重送不重複記
  spawn qa; state qa "done"; emp qa "[DONE] c"; [ "$(devdone 1)" -eq 1 ]
  reg backend b1; reg it i0; reg qa q1
  dk-process "review 1 skipped: 測試"; dk-wave-close >/dev/null
  dk-wave-open 2 >/dev/null; spawn backend; spawn it                           # state 檔還留著上一波的 done
  state backend "done" 波2; emp backend "[DONE] a"; [ "$(devdone 2)" -eq 0 ]
  state it "done" 波2; emp it "[DONE] b"; [ "$(devdone 2)" -eq 1 ]
  # 領導退回：重設交付狀態，回 [FIXED] 後再記一次
  dk-spawn --agent-id login-it i1; dk-msg it "[BUG] 壞了" >/dev/null 2>&1
  [ ! -e "$d/.blocked/wave-2.devdone" ]; [ ! -e "$d/.blocked/wave-2.it.done" ]
  emp backend "[DONE] a"; [ "$(devdone 2)" -eq 1 ]                              # it 還沒重交
  state it "done" 修好; emp it "[FIXED] 根因 x"; [ "$(devdone 2)" -eq 2 ]
  # 換人重派：交過的那位重派後也要再交才算
  spawn it --resume; emp backend "[DONE] a"; [ "$(devdone 2)" -eq 2 ]
  state it "done" 再一次; emp it "[DONE] b"; [ "$(devdone 2)" -eq 3 ]
  no_herdr
}
@test "AC8 待命的 dev 不等，記在 standby" {
  two_devs; sed -i 's/^| 1 | 實作 | it /| 1 | 待命 | it /' "$d/brief.md"; sub_mode; dk-wave-open 1 >/dev/null
  spawn backend; spawn it; state backend "done"; emp backend "[DONE] a"
  grep -qE ' dev-done wave 1 \(1: backend\) standby: it$' "$d/process.md"
}
@test "AC8 領導送訊：印 SendMessage 與整句、重設 epoch 與快照；沒登記 exit 1 記 UNDELIVERED" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend
  run dk-msg backend "[TASK] 補測試段"; [ "$status" -eq 1 ]; [[ "$output" == *"--agent-id"* && "$output" == *"dk-resume login"* && "$output" != *"--resume"* ]]
  grep -qF -- '-> login-backend [UNDELIVERED] [TASK] 補測試段' "$d/messages.log"
  dk-spawn --agent-id login-backend a1; state backend "done"; emp backend "[DONE] a"
  sed -i 's/^\(login-backend sub:a1\) [0-9]*/\1 100/' "$d/.panes"
  dk-msg backend "[TASK] 補測試段" > out 2> err
  [ "$(sed -n 1p out)" = "用 SendMessage 送給 a1：" ]
  [[ "$(sed -n 2p out)" == "[TASK] from leader-login: 補測試段（你已交付過："* ]]
  grep -qE ' leader-login -> login-backend \[TASK\] 補測試段$' "$d/messages.log"
  refute_grep '^login-backend sub:a1 100 ' "$d/.panes"; [ -f "$d/.blocked/login-backend.redispatch" ]
  [ ! -e "$d/.blocked/wave-1.backend.done" ]; [ ! -e "$d/.blocked/wave-1.devdone" ]
  run dk-msg nobody "[TASK] x"; [ "$status" -eq 1 ]
  # 換了 session：照印，但提醒可能續不到
  CLAUDE_CODE_SESSION_ID=other DK_TASK_DIR="$d" run dk-msg backend "[DECISION] 用 A"; [ "$status" -eq 0 ]; [[ "$output" == *"dk-resume login"* && "$output" != *"--resume"* ]]
  dk-msg --ack; [ "$(tail -1 "$d/messages.log" | cut -d' ' -f2-)" = "leader-login [ACK]" ]
  no_herdr
}
@test "多窗格模式用 --as／--task 就死" {
  printf 'login-backend wC:p2 1 dev 1 1\n' > "$d/.panes"
  run dk-msg --as login-backend leader "[QUESTION] x"; [ "$status" -eq 1 ]
  run dk-msg --task "$d" leader "[QUESTION] x"; [ "$status" -eq 1 ]
  run emp backend "[QUESTION] x"; [ "$status" -eq 1 ]; [ ! -s "$d/messages.log" ]
}
@test "領導的環境帶著 DK_AGENT 也不會被當成員工" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; dk-spawn --agent-id login-backend a1
  DK_AGENT=leader-x DK_ISOLATED=1 run dk-msg backend "[STOP] 停"; [ "$status" -eq 0 ]
  grep -qE ' leader-login -> login-backend \[STOP\] 停$' "$d/messages.log"
}
@test "AC10 四道閘照擋：裁定、報告、測試、所有權各一紅，全過才關；登記一起清" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; spawn qa; reg backend a1; reg qa q1
  mkdir -p "$WORKTREE_PATH/src/api"; echo x > "$WORKTREE_PATH/src/api/a.ts"
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"not done: login-backend"* ]]
  state backend "done"; sed -i 's#^touched: .*#touched:\n  - src/api/a.ts#' "$d/state/backend.md"; state qa "done"
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"no 'review 1 verdict"* ]]
  dk-process "review 1 skipped: 測試"
  echo '## 測試' > "$d/state/backend.report.md"
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *缺證據* ]]
  state backend "done"; sed -i 's#^touched: .*#touched:\n  - src/api/a.ts#' "$d/state/backend.md"
  echo y > "$WORKTREE_PATH/other.txt"
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"unowned change: other.txt"* ]]; rm "$WORKTREE_PATH/other.txt"
  sed -i '/^DK_TEST_CMD=/d' "$DK_ROOT/settings.env"; echo 'DK_TEST_CMD="false"' >> "$DK_ROOT/settings.env"
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"tests failed"* ]]; [ -s "$d/.panes" ]
  sed -i 's/^DK_TEST_CMD=.*/DK_TEST_CMD="true"/' "$DK_ROOT/settings.env"
  run dk-wave-close; [ "$status" -eq 0 ]; [[ "$output" == *"closed 2"* ]]
  [ ! -s "$d/.panes" ]; [ ! -e "$DK_ROOT/.sessions/sub/$t/login-backend" ]; [ -z "$(git -C "$WORKTREE_PATH" status --porcelain)" ]
  no_herdr
}
@test "AC10 dk-wave-close --agent 收掉一位：清列與登記，提醒先 TaskStop" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; spawn qa; dk-spawn --agent-id login-backend a1
  run dk-wave-close --agent login-backend; [ "$status" -eq 0 ]; [[ "$output" == *"closed login-backend"* && "$output" == *TaskStop*a1* ]]
  refute_grep '^login-backend ' "$d/.panes"; grep -q '^login-qa ' "$d/.panes"
  [ ! -e "$DK_ROOT/.sessions/sub/$t/login-backend" ]; no_herdr
}
@test "領導人在 herdr 裡選子代理：派工、訊息、結波同樣零次 herdr" {
  sub_mode; export HERDR_ENV=1 HERDR_PANE_ID=wB:p1
  dk-wave-open 1 >/dev/null; spawn backend; dk-spawn --agent-id login-backend a1; dk-msg backend "[TASK] x" >/dev/null
  dk-wave-close --agent login-backend >/dev/null; no_herdr
}
@test "計畫審查的 reviewer 換了 session：只指路 dk-resume，照它印的那一行才是對的重派" {
  sub_mode; echo 人要登入 > "$d/request.md"; dk-brief-review --kinds claude >/dev/null 2>&1; reg reviewer-p1 ag1
  printf '## 結論\n要改 1 處\n' > "$d/state/reviewer-p1.report.md"; dk-process "brief-review verdict p1: 要改 1 處"
  export CLAUDE_CODE_SESSION_ID=other; dk-resume login > out; grep -q 'dk-wave-close --agent login-reviewer-p1.*dk-brief-review' out
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  [[ "$output" == *"dk-resume login"* && "$output" != *"dk-spawn"* && "$output" != *"--resume"* ]] || { echo "$output"; false; }
  no_herdr
}
@test "整波 dk-wave-close 先印每位的 agentId 提醒 TaskStop；沒登記的本波成員擋下，--force 放行但清單照印" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; spawn qa; spawn reviewer a; reg backend a1; reg reviewer-a r1
  state backend "done"; state qa "done"; state reviewer-a "done"; dk-process "review 1 skipped: 測試"
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"login-qa"*"dk-spawn --agent-id login-qa"* ]] || { echo "$output"; false; }
  [[ "$output" != *"--agent-id login-backend"* ]]; [ "$(wc -l < "$d/.panes")" -eq 3 ]; [ -f "$DK_ROOT/.sessions/sub/$t/login-backend" ]
  cp "$d/.panes" keep.panes
  run dk-wave-close --force; [ "$status" -eq 0 ]
  [[ "$output" == *TaskStop*"login-backend a1"*"login-qa "*沒登記*"login-reviewer-a r1"*"closed 3"* ]] || { echo "$output"; false; }
  # 都登記了就過，清單照印
  dk-wave-open 2 >/dev/null; spawn frontend cart; reg frontend-cart f1; state frontend-cart "done"; dk-process "review 2 skipped: 測試"
  run dk-wave-close; [ "$status" -eq 0 ]; [[ "$output" == *TaskStop*"login-frontend-cart f1"*"closed 1"* ]]; no_herdr
}
@test "整波 dk-wave-close 擋下指派後還沒再交件的人；他回覆後（state 沒變也算）就過" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; spawn qa; reg backend a1; reg qa q1
  state backend "done"; emp backend "[DONE] a"; state qa "done"; dk-process "review 1 skipped: 測試"
  dk-msg backend "[BUG] 壞了" >/dev/null 2>&1
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"not done: login-backend"* && "$output" != *"not done: login-qa"* ]] || { echo "$output"; false; }
  emp backend "[FIXED] 不是 bug"; dk-msg qa "[TASK] 再驗" >/dev/null 2>&1
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"not done: login-qa"* && "$output" != *"not done: login-backend"* ]]
  state qa "done" 驗過; run dk-wave-close; [ "$status" -eq 0 ]; no_herdr
}
@test "多窗格的整波 dk-wave-close 不看 redispatch、不印 TaskStop 清單" {
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null; state backend "done"; dk-process "review 1 skipped: 測試"
  cksum < "$d/state/backend.md" > "$d/.blocked/login-backend.redispatch"
  run dk-wave-close; [ "$status" -eq 0 ]; [[ "$output" != *TaskStop* ]]
}
@test "整波 dk-wave-close 擋下剛用 --handoff 重派、還沒交件的人；他交件後（state 沒變也算）放行" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; spawn qa; reg backend a1; reg qa q1
  state backend "done"; emp backend "[DONE] a"; state qa "done"; dk-process "review 1 skipped: 測試"
  spawn backend --handoff 修不好; reg backend a2
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"not done: login-backend"* && "$output" != *"not done: login-qa"* ]] || { echo "$output"; false; }
  emp backend "[FIXED] 核對後沒有要改"; run dk-wave-close; [ "$status" -eq 0 ]; no_herdr
}
@test "整波 dk-wave-close 擋下跨波同名剛派出、state 還是上一波 done 的人；交件後放行" {
  two_devs; sub_mode
  for n in 1 2; do
    dk-wave-open $n >/dev/null; for m in backend it qa; do spawn $m; reg $m "$m$n"; done
    [ "$n" = 2 ] || { for m in backend it qa; do state $m "done"; done; dk-process "review 1 skipped: 測試"; dk-wave-close >/dev/null; }
  done
  dk-process "review 2 skipped: 測試"; state it "done" 波2; emp it "[DONE] b"
  run dk-wave-close; [ "$status" -eq 1 ]
  [[ "$output" == *"not done: login-backend"* && "$output" == *"not done: login-qa"* && "$output" != *"not done: login-it"* ]] || { echo "$output"; false; }
  dk-msg backend "[TASK] 快交" >/dev/null 2>&1   # .spawn 與 .redispatch 都在時，一則 [DONE] 兩個一起撤
  emp backend "[DONE] 沒有要改"; [ ! -e "$d/.blocked/login-backend.spawn" ]; [ ! -e "$d/.blocked/login-backend.redispatch" ]
  emp qa "[DONE] 驗過"; run dk-wave-close; [ "$status" -eq 0 ]; no_herdr
}
# ── 寄給領導但沒有人代送的通知（dk-pending 的答覆、dk-ship 的 CI 與審查）────────
told() { grep -cE "^[^ ]+ leader-login -> leader-login \[UNDELIVERED\] \[DECISION\] $1" "$d/messages.log" || true; }
undelivered() { grep -cE '^[^ ]+ undelivered leader-login \[DECISION\]$' "$d/process.md" || true; }
unread() { dk-resume login 2>/dev/null | awk '/^## /{s=/未處理訊息/} s'; }
@test "待決的答覆：herdr 內外都把整句寫進 messages.log、記 undelivered，並提醒去跟領導說" {
  sub_mode; dk-pending add 選哪個 A B >/dev/null 2>&1; dk-pending add 再選一個 A B >/dev/null 2>&1
  run dk-pending answer 1A; [ "$status" -eq 0 ]; [[ "$output" == *"子代理任務的領導收不到，請到領導的 session 說一聲"* ]] || { echo "$output"; false; }
  [ "$(told '待決 1A 已回答，見 process.md$')" -eq 1 ]; [ "$(undelivered)" -eq 1 ]
  export HERDR_ENV=1 HERDR_PANE_ID=wB:p1
  run dk-pending answer 2B; [ "$status" -eq 0 ]; [[ "$output" == *"請到領導的 session 說一聲"* ]]
  [ "$(told '待決 2B 已回答，見 process.md$')" -eq 1 ]; [ "$(undelivered)" -eq 2 ]
  [[ "$(unread)" == *"待決 1A 已回答"*"待決 2B 已回答"* ]]; no_herdr
}
@test "多窗格的待決答覆不印子代理那句，照舊由 dk-msg 送" {
  dk-pending add 選哪個 A B >/dev/null; run dk-pending answer 1A; [ "$status" -eq 0 ]; [[ "$output" != *子代理* ]]
  for _ in $(seq 1 50); do if grep -q '\[DECISION\]' "$d/messages.log"; then break; fi; sleep 0.1; done
  grep -qE ' leader-login -> leader-login \[DECISION\] 待決 1A 已回答' "$d/messages.log"; [ "$(undelivered)" -eq 0 ]
}
ship_red() { # 監看一次 PR #7，CI 是紅的；等監看下完結論（GitHub 與 gh 都是 tests/stub/cli 的替身）
  local r="$DK_ROOT/.sessions/ship/refs/refs%2Fheads%2Fdk%2Flogin" p i=0
  rm -f "$FAKE_GITHUB"/*.count "$r/conclusion"
  env -u DK_NO_WATCH "$DK_ROOT/bin/dk-ship" pr-watch login --interval 0.2 >/dev/null
  while [ "$i" -lt 200 ]; do
    p=$(cat "$r/pid" 2>/dev/null || true)
    if [ "$(cat "$r/conclusion" 2>/dev/null)" = red ]; then kill -0 "$p" 2>/dev/null || return 0; fi
    sleep 0.1; i=$((i+1))
  done
  cat "$DK_ROOT/.sessions/ship.log" >&2; return 1
}
@test "dk-ship 的 CI 紅：herdr 內外都把整句寫進 messages.log、記 undelivered，並發桌面通知" {
  export FAKE_GITHUB="$PROJECT/.gh" FAKE_GH_AUTH=1 FAKE_REMOTE="$PROJECT/.remote.git"; mkdir -p "$FAKE_GITHUB"
  git init -q --bare "$FAKE_REMOTE"; git config "url.$FAKE_REMOTE.insteadOf" https://github.com/acme/shop.git
  git config remote.origin.url https://github.com/acme/shop.git; git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
  echo v1 > app.txt; mkdir -p .dkbo/tasks; git add app.txt .dkbo/tasks/INDEX.md .dkbo/decisions.md; git commit -q -m base
  git push -q -u origin main 2>/dev/null; git remote set-head origin main
  h=$(git -C "$WORKTREE_PATH" rev-parse HEAD); git push -q origin dk/login 2>/dev/null; dk-process "ship pr 7 https://github.com/acme/shop/pull/7"
  jq -n '{total_count: 1, workflow_runs: [{id: 1, name: "ci", status: "completed", conclusion: "failure", html_url: "https://github.com/acme/shop/actions/runs/1"}]}' > "$FAKE_GITHUB/runs.1.json"
  jq -n --arg h "$h" '{data: {repository: {pullRequest: {number: 7, url: "https://github.com/acme/shop/pull/7", state: "OPEN", baseRefName: "main", headRefOid: $h,
    reviewDecision: null, mergeCommit: null, reviews: {nodes: []}, reviewThreads: {pageInfo: {hasNextPage: false, endCursor: null}, nodes: []}}}}}' > "$FAKE_GITHUB/pr.1.json"
  sub_mode; export PATH="${PATH#"$PROJECT/.nobin:"}"      # 這裡換回假 herdr，才看得到桌面通知
  ship_red; [ "$(told "PR #7 的 CI 紅了：dk-ship ci ${h:0:7}\$")" -eq 1 ]; [ "$(undelivered)" -eq 1 ]
  export HERDR_ENV=1 HERDR_PANE_ID=wB:p1
  ship_red; [ "$(told 'PR #7 的 CI 紅了')" -eq 2 ]; [ "$(undelivered)" -eq 2 ]
  [ "$(grep -c '^notification show dkbo: PR #7 .*CI 紅了' "$HERDR_STUB_LOG")" -eq 2 ]
  [[ "$(unread)" == *"PR #7 的 CI 紅了"* ]]
  PATH="$PROJECT/.nobin:$PATH" ship_red; [ "$(told 'PR #7 的 CI 紅了')" -eq 3 ]   # herdr 叫不動也照記
}
@test "重派的提示先看 messages.log：上次交件之後每一則 [TASK]／[BUG] 都要做完，不因為 state 是 done 就交件" {
  sub_mode; dk-wave-open 1 >/dev/null; spawn backend; [[ "$(j backend .prompt)" != *messages.log* ]]
  for f in "--resume" "--handoff 修不好"; do
    spawn backend $f; p=$(j backend .prompt)
    [[ "$p" == *"$d/messages.log"*"最後一次 [DONE] 或 [FIXED] 之後"*"-> login-backend"*"每一則 [TASK]、[BUG] 都還沒做完"*"逐則做完"*"[QUESTION] 不算回過"*"不要因為 state 是 done 就直接交件"* ]] || { echo "$p"; false; }
  done
  no_herdr
}
@test "一位審查員都沒派成：子代理模式不叫人 check herdr，多窗格照舊" {
  mkdir -p "$d/waves"; echo x > "$d/waves/1.diff"; echo 人要登入 > "$d/request.md"; dk-wave-open 1 >/dev/null
  mv "$DK_ROOT/roles/reviewer.md" "$PROJECT/"
  run dk-review --kinds claude; [ "$status" -ne 0 ]; [[ "$output" == *"check herdr, then retry dk-review or record"* ]]
  sub_mode
  for c in dk-review dk-brief-review; do
    run $c --kinds claude; [ "$status" -ne 0 ]
    [[ "$output" == *"no reviewer spawned"* && "$output" == *"$c"*"skipped: <理由>"* && "$output" != *"check herdr"* ]] || { echo "$output"; false; }
  done
  no_herdr
}
@test "多 repo 的子代理派工：在自己那個 repo 的 worktree 工作，所有權帶 <名>: 前綴" {
  teardown_project; setup_project; setup_multirepo
  d=$(fixture_task login 使用者登入); fixture_brief "$d"; t=$(basename "$d")
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | api:src/** | main:src/web/** |#; s#^| frontend-cart | src/web/\*\* |#| frontend-cart | main:src/web/** |#; s#^| qa | tests/\*\* |#| qa | main:tests/** |#' "$d/brief.md"
  sub_mode; dk-wave-open 1 >/dev/null; wt="$PROJECT/.worktrees/login"
  spawn backend; p=$(j backend .prompt)
  [[ "$p" == *"工作目錄是 $wt/api。"*"「api」的 worktree"*"「api:」這樣的 <名>: 前綴"*"git -C $wt/api"* ]] || { echo "$p"; false; }
  spawn qa; p=$(j qa .prompt); [[ "$p" == *"工作目錄是 $wt/main。"*"「main:」"* ]] || { echo "$p"; false; }
  no_herdr
}
