load ../helpers

# 子代理模式：環境裡沒有任何 HERDR_*，PATH 最前面是一支「一被呼叫就記錄並失敗」的假 herdr。
setup() {
  setup_project
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID
  mkdir -p "$PROJECT/poison"; POISON="$PROJECT/poison.log"
  printf '#!/bin/sh\necho "herdr $*" >> "%s"\nexit 1\n' "$POISON" > "$PROJECT/poison/herdr"; chmod +x "$PROJECT/poison/herdr"
  export PATH="$PROJECT/poison:$PATH" CLAUDE_CODE_SESSION_ID=sess-1 CLAUDE_CONFIG_DIR="$PROJECT/cc"
  printf 'DK_REVIEW_KINDS="claude"\nDK_REVIEW_MIN="1"\nDK_TEST_CMD="true"\n' >> "$DK_ROOT/settings.env"
  sed -i 's/^kind:.*/kind: claude/' "$DK_ROOT"/roles/*.md
}
teardown() { teardown_project; }
herdr_env() { export HERDR_ENV=1 HERDR_PANE_ID=wB:p1 HERDR_WORKSPACE_ID=wB HERDR_TAB_ID=wB:t1; export PATH="${PATH#"$PROJECT/poison:"}"; }
no_herdr() { [ ! -e "$POISON" ] || { cat "$POISON" >&2; return 1; }; }
new_sub() { "$DK_ROOT/bin/dk-task-new" login 登入 --workers subagents "$@" 2>/dev/null; }
envkey() { sed -n "s/^$2=\"\(.*\)\"\$/\1/p" "$1/.task.env" | tail -1; }
brief() { # DIR — 第 1 波兩位 dev 加 qa，全部子代理可派
  cat > "$1/brief.md" <<'B'
# 登入
結案方式：等人

## 目標（≤3 行）
登入。

## 全域約束
無

## 驗收標準
- [ ] AC1 有 api.txt（檢查：檔案在）

## 檔案所有權
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | api.txt | — | — |
| frontend | web.txt | — | — |
| qa | — | — | — |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | 寫 api.txt | S | 檔案在 | 預設 |
| 1 | 實作 | frontend | 寫 web.txt | S | 檔案在 | |
| 1 | 驗收 | qa | 看檔案 | S | 檔案在 | |
B
}
running() { # → 綁好、過了關卡①、開著第 1 波的子代理任務
  D=$(new_sub); brief "$D"; echo 需求 > "$D/request.md"
  dk-process "brief-review skipped: 測試" >/dev/null
  dk-task-new login --gate1 >/dev/null 2>&1; dk-leader login --run >/dev/null 2>&1; dk-wave-open 1 >/dev/null 2>&1
}
as() { local a="$1"; shift; DK_AGENT="login-$a" DK_ROLE="${a%%-*}" DK_TASK_DIR="$D" "$@"; }   # 員工照首段提示帶前綴
deliver() { # 成員 [檔] — 真的寫檔、state、報告，再送 [DONE]
  [ -z "${2:-}" ] || echo hi > "$(envkey "$D" DK_WORKTREE)/$2"
  printf 'status: done\ntouched:%s\nreport: state/%s.report.md\n' "${2:+$'\n'  - $2}" "$1" > "$D/state/$1.md"
  printf '# r\n## 測試\n### 紅\n不適用: 測試\n### 綠\n不適用: 測試\n' > "$D/state/$1.report.md"
  as "$1" dk-msg leader "[DONE] 好了"
}

@test "無 herdr、無 HERDR_*：從 dk-task-new 走到 dk-task-close 合併，全程沒碰 herdr" {
  D=$(new_sub); [ -d "$D" ]
  [ "$(cat "$DK_ROOT/.sessions/cc-sess-1")" = "$(basename "$D")" ]
  brief "$D"; echo 需求 > "$D/request.md"
  run dk-brief-check; [ "$status" -eq 0 ]
  # 計畫審查
  run dk-brief-review; [ "$status" -eq 0 ]
  [[ "$output" == *"subagent_type: dkbo-reviewer"* ]]; [[ "$output" == *"name: login-reviewer-p1"* ]]
  printf 'status: done\n' > "$D/state/reviewer-p1.md"
  printf '## 結論\n要改 0 處\n' > "$D/state/reviewer-p1.report.md"
  dk-process "brief-review verdict p1: 要改 0 處"
  dk-wave-close --agent login-reviewer-p1
  run dk-task-new login --gate1; [ "$status" -eq 0 ]
  # 交棒：切 worktree、同一個 session 接著跑
  run dk-leader login --run; [ "$status" -eq 0 ]
  wt=$(envkey "$D" DK_WORKTREE); [ -d "$wt" ]
  grep -q 'handoff run-leader pane -' "$D/process.md"
  # 波
  run dk-wave-open 1; [ "$status" -eq 0 ]
  run dk-spawn backend --tier S; [ "$status" -eq 0 ]; [[ "${lines[0]}" = "login-backend subagent" ]]
  run dk-spawn frontend --tier S; [ "$status" -eq 0 ]
  deliver backend api.txt
  run deliver frontend web.txt; [[ "$output" == *"wave 1 dev 全員完成（2 位：backend, frontend）"* ]]
  run dk-spawn qa --tier S; [ "$status" -eq 0 ]; refute_grep '等 dev 全員完成' <<< "$output"
  deliver qa
  # 波審查
  dk-review-pack 1 >/dev/null
  run dk-review 1; [ "$status" -eq 0 ]; [[ "$output" == *"name: login-reviewer-a"* ]]
  printf 'status: done\n' > "$D/state/reviewer-a.md"; echo ok > "$D/state/reviewer-a.report.md"
  dk-process "review 1 verdict a: 過"
  run dk-wave-close; echo "$output"; [ "$status" -eq 0 ]; [[ "$output" == *"closed 4"* ]]
  # 整枝評議、結案
  dk-review-pack --task >/dev/null
  run dk-review --task; [ "$status" -eq 0 ]; [[ "$output" == *"dkbo-reviewer"* ]]
  dk-process "review task verdict a: 過"; dk-wave-close --agent login-reviewer-a
  printf '# 登入 結案\n結果：\n' > "$D/report.md"; sed -i 's/- \[ \] AC1/- [x] AC1/' "$D/brief.md"
  run dk-task-close; echo "$output"; [ "$status" -eq 0 ]
  git -C "$PROJECT" cat-file -e HEAD:api.txt; git -C "$PROJECT" cat-file -e HEAD:web.txt
  grep -q 'task-close merged' "$D/process.md"
  [ ! -e "$DK_ROOT/.sessions/cc-sess-1" ]; [ ! -e "$D/.panes" ]; [ ! -d "$wt" ]
  no_herdr
}

@test "模式凍結：之後改 settings.env 不影響進行中的任務；舊任務沒有鍵＝panes" {
  D=$(new_sub); [ "$(envkey "$D" DK_TASK_WORKERS)" = subagents ]
  grep -q '^[^ ]* workers subagents$' "$D/process.md"
  echo 'DK_WORKERS="panes"' >> "$DK_ROOT/settings.env"
  run dk-spawn pm; [ "$status" -eq 0 ]; [[ "$output" == *"login-pm subagent"* ]]
  sed -i '/^DK_TASK_WORKERS/d' "$D/.task.env"
  run dk-spawn it; [ "$status" -ne 0 ]; [[ "$output" == *herdr* ]]
}

@test "專案預設 subagents：不帶旗標就是子代理；--workers panes 臨時改回，要 herdr" {
  echo 'DK_WORKERS="subagents"' >> "$DK_ROOT/settings.env"
  D=$("$DK_ROOT/bin/dk-task-new" login 登入 2>/dev/null); [ "$(envkey "$D" DK_TASK_WORKERS)" = subagents ]
  run dk-task-new cart 購物車 --workers panes; [ "$status" -ne 0 ]; [ ! -e "$DK_ROOT/tasks/$(date +%Y-%m-%d)-cart" ]
  no_herdr
}

@test "不合法的值、進行中的任務改模式、沒有 session 編號：都擋下而且什麼都沒建" {
  run dk-task-new login 登入 --workers tabs; [ "$status" -ne 0 ]; [[ "$output" == *"panes（herdr 多窗格）或 subagents"* ]]
  echo 'DK_WORKERS="foo"' >> "$DK_ROOT/settings.env"
  run dk-task-new login 登入; [ "$status" -ne 0 ]; [[ "$output" == *DK_WORKERS*不合法*foo* ]]
  run env -u CLAUDE_CODE_SESSION_ID "$DK_ROOT/bin/dk-task-new" login 登入 --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *CLAUDE_CODE_SESSION_ID* ]]
  [ -z "$(compgen -G "$DK_ROOT/tasks/*-login")" ]
  D=$(new_sub); run dk-task-new login --gate1 --workers panes; [ "$status" -ne 0 ]; [[ "$output" == *"進行中的任務不能改"* ]]
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="x"/' "$D/.task.env"
  run dk-spawn pm; [ "$status" -ne 0 ]; [[ "$output" == *DK_TASK_WORKERS*不合法* ]]
}

@test "多窗格任務：.task.env 記 panes、process 不多一行，行為照舊" {
  herdr_env
  D=$("$DK_ROOT/bin/dk-task-new" login 登入); [ "$(envkey "$D" DK_TASK_WORKERS)" = panes ]
  refute_grep ' workers ' "$D/process.md"
  [ "$(cat "$DK_ROOT/.sessions/wB:p1")" = "$(basename "$D")" ]
}

@test "佇列任務一律 panes：預設 subagents 時講明並記 process；明寫 --workers subagents 就拒絕" {
  herdr_env; echo 'DK_WORKERS="subagents"' >> "$DK_ROOT/settings.env"
  q=$(DK_ROOT="$DK_ROOT" bash -c '. "$DK_ROOT/lib/common.sh"; dk_queue_dir login'); mkdir -p "$q"
  run dk-task-new login 登入 --workers subagents; [ "$status" -ne 0 ]; [[ "$output" == *"佇列任務"*"只能用多窗格"* ]]
  run dk-task-new login 登入; [ "$status" -eq 0 ]; [[ "$output" == *"佇列任務一律用多窗格"* ]]
  D=$(compgen -G "$DK_ROOT/tasks/*-login"); [ "$(envkey "$D" DK_TASK_WORKERS)" = panes ]
  grep -q 'workers panes：專案預設是 subagents' "$D/process.md"
}

@test "只支援 claude：審查 kind 含 codex 在開任務時就擋；--review-kinds 只換這個任務" {
  echo 'DK_REVIEW_KINDS="claude codex"' >> "$DK_ROOT/settings.env"
  run dk-task-new login 登入 --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *"只支援 claude"*"--review-kinds claude"* ]]; [ -z "$(compgen -G "$DK_ROOT/tasks/*-login")" ]
  D=$(new_sub --review-kinds claude); brief "$D"; echo 需求 > "$D/request.md"
  run dk-brief-review; [ "$status" -eq 0 ]; [[ "$output" == *"login-reviewer-p1(claude)"* ]]; refute_grep codex <<< "$output"
  run dk-brief-review --kinds codex; [ "$status" -ne 0 ]; [[ "$output" == *"只支援 claude"* ]]
}

@test "只支援 claude：角色檔是 codex 就擋，名單與 process 都不留痕；明寫 --kind claude 就派" {
  sed -i 's/^kind:.*/kind: codex/' "$DK_ROOT/roles/backend.md"
  running; before=$(cat "$D/process.md")
  run dk-brief-check; [[ "$output" == *"WARN 所有權 backend"*codex* ]]
  run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *"只支援 claude"*"--kind claude"*"--workers panes"* ]]
  run dk-spawn backend --kind agy; [ "$status" -ne 0 ]
  [ ! -s "$D/.panes" ]; [ "$before" = "$(cat "$D/process.md")" ]; [ ! -e "$D/.blocked/login-backend.call" ]
  run dk-spawn backend --kind claude; [ "$status" -eq 0 ]; [[ "$output" == *"name: login-backend"* ]]
}

@test "brief 審查欄寫非 claude 的 kinds：dk-brief-check FAIL、dk-review --kinds 也擋" {
  running; run dk-review 1 --kinds codex; [ "$status" -ne 0 ]; refute_grep 'spawned' "$D/process.md"
  sed -i 's/檔案在 | 預設 |/檔案在 | kinds: claude codex |/' "$D/brief.md"
  run dk-brief-check; [ "$status" -ne 0 ]; [[ "$output" == *"FAIL 波次表 1"*"子代理模式"*codex* ]]
}

@test "dk-spawn：印出完整的 Agent 參數，首段提示講明身分、前綴、worktree 絕對路徑；紀錄行格式不變" {
  running; wt=$(envkey "$D" DK_WORKTREE)
  run dk-spawn backend --tier S --model haiku --effort low; [ "$status" -eq 0 ]
  for l in "name: login-backend" "subagent_type: dkbo-worker" "model: haiku" "effort: low" "run_in_background: true"; do grep -qxF "$l" <<< "$output"; done
  p="$D/.blocked/login-backend.prompt.md"; grep -qF "讀 $p 並照做" <<< "$output"
  grep -qF '不是領導' "$p"; grep -qF "DK_TASK_DIR=$D " "$p"; grep -qF 'DK_AGENT=login-backend ' "$p"; grep -qF "cd $wt && " "$p"
  grep -qF "$DK_ROOT/roles/backend.md" "$p"; grep -qF "$DK_ROOT/PROTOCOL.md" "$p"
  grep -qE '^login-backend subagent [0-9]+ dev 1 1$' "$D/.panes"
  grep -qE '^[^ ]+ spawn login-backend \(claude S\) override-model haiku override-effort low$' "$D/process.md"
  grep -qE '^[^ ]+ model 1 login-backend dev claude S haiku/low$' "$D/process.md"
  # 重複派要明講 --resume；重派的名字不同，舊名字不會佔住
  run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *"--resume"* ]]
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; [[ "$output" == *"name: login-backend-r2"* ]]; [ "$(grep -c '^login-backend ' "$D/.panes")" -eq 1 ]
  no_herdr
}

@test "首段提示裡的 dk-msg 前綴，在沒有任何 DK_* 的 shell 裡照抄就能用" {
  running; dk-spawn backend >/dev/null
  cmd=$(grep -- '--here$' "$D/.blocked/login-backend.prompt.md")
  run env -i PATH="$PATH" bash -c "$cmd"; [ "$status" -eq 0 ]; [ "$output" = "login-backend 報到" ]; [ -f "$D/.blocked/login-backend.up" ]
  run dk-msg --here; [ "$status" -ne 0 ]
}

@test "dk-resume：登記了沒報到、前一個對話開的、全員完成，各自看得出來" {
  running; dk-spawn backend >/dev/null; dk-spawn frontend >/dev/null
  run dk-resume; [ "$status" -eq 0 ]; [[ "$output" == *"login-backend（dev，還沒有 state"*"還沒報到"*"login-backend.call"* ]]
  as backend dk-msg --here; printf 'status: working\n' > "$D/state/backend.md"
  run dk-resume; grep -q '^login-backend（dev，working，' <<< "$output"; refute grep -q '^login-backend.*還沒報到' <<< "$output"
  deliver backend api.txt; deliver frontend web.txt >/dev/null
  run dk-resume; [[ "$output" == *"wave 1 dev 全員完成（2 位：backend, frontend）"* ]]
  [ "$(grep -c 'dev-done wave 1 (2: backend, frontend)' "$D/process.md")" -eq 1 ]
  export CLAUDE_CODE_SESSION_ID=sess-2
  run dk-resume login --take; [[ "$output" == *"前一個對話開的，SendMessage 接不回"*"dk-spawn backend --resume"* ]]
  no_herdr
}

@test "清上下文後：編號變了就指路；不帶 --take 只看不搶；--take 接手而且只剩一個綁定" {
  running; export CLAUDE_CODE_SESSION_ID=sess-2
  run dk-wave-open 2; [ "$status" -ne 0 ]; [[ "$output" == *"dk-resume login --take"* ]]
  run dk-resume login; [ "$status" -eq 0 ]; [[ "$output" == *"只看不接手"* ]]
  [ -f "$DK_ROOT/.sessions/cc-sess-1" ]; [ ! -e "$DK_ROOT/.sessions/cc-sess-2" ]
  run dk-resume login --take; [ "$status" -eq 0 ]; refute_grep '只看不接手' <<< "$output"
  [ ! -e "$DK_ROOT/.sessions/cc-sess-1" ]; [ "$(cat "$DK_ROOT/.sessions/cc-sess-2")" = "$(basename "$D")" ]
}

@test "兩個 session 各跑各的任務，不會綁錯" {
  A=$(new_sub); B=$(CLAUDE_CODE_SESSION_ID=sess-2 "$DK_ROOT/bin/dk-task-new" cart 購物車 --workers subagents 2>/dev/null)
  dk-process "note 甲" ; CLAUDE_CODE_SESSION_ID=sess-2 dk-process "note 乙"
  grep -q 'note 甲' "$A/process.md"; grep -q 'note 乙' "$B/process.md"; refute_grep 'note 乙' "$A/process.md"
}

@test "dk-leader --run：重跑冪等；失敗還原；不收 --model" {
  D=$(new_sub); brief "$D"; echo 需求 > "$D/request.md"; dk-process "brief-review skipped: 測試"; dk-task-new login --gate1 >/dev/null 2>&1
  run dk-leader login --run --model opus; [ "$status" -ne 0 ]; [ ! -e "$D/.repos" ]
  git -C "$PROJECT" branch dk/login
  run dk-leader login --run; [ "$status" -ne 0 ]; [ ! -e "$D/.repos" ]; refute_grep handoff "$D/process.md"
  git -C "$PROJECT" branch -D dk/login >/dev/null
  run dk-leader login --run; [ "$status" -eq 0 ]; [ -z "$(envkey "$D" DK_TASK_TAB)" ]
  run dk-leader login --run; [ "$status" -eq 0 ]; [[ "$output" == *"已交棒"* ]]
  [ "$(grep -c 'handoff run-leader' "$D/process.md")" -eq 1 ]
  no_herdr
}

@test "dk-msg 領導→員工：落 log、印 SendMessage 參數、舊的交付作廢，改完 FIXED 才再算完成" {
  running; dk-spawn backend >/dev/null; dk-spawn frontend >/dev/null; deliver backend api.txt; deliver frontend web.txt >/dev/null
  run dk-msg backend "[BUG] 少一行"; [ "$status" -eq 0 ]
  grep -qx 'to: login-backend' <<< "$output"; grep -q '^message: \[BUG\] from leader-login: 少一行' <<< "$output"
  grep -q 'leader-login -> login-backend \[BUG\] 少一行' "$D/messages.log"; [ ! -e "$D/.blocked/wave-1.devdone" ]
  run dk-resume; refute_grep 'dev 全員完成（' <<< "$(sed -n '/在線員工/,$p' <<< "$output")"; [[ "$output" == *"state 還沒動"* ]]
  echo 'note: 修了' >> "$D/state/backend.md"
  run as backend dk-msg leader "[FIXED] 補了"; [[ "$output" == *"dev 全員完成"* ]]
  [ "$(grep -c 'dev-done wave 1' "$D/process.md")" -eq 2 ]
}

@test "dk-msg：前一個對話開的員工送不到，不留紀錄；沒派過的記 undelivered" {
  running; dk-spawn backend >/dev/null; export CLAUDE_CODE_SESSION_ID=sess-2; dk-resume login --take >/dev/null
  run dk-msg backend "[TASK] 做"; [ "$status" -ne 0 ]; [[ "$output" == *"--resume"* ]]; refute_grep 'TASK' "$D/messages.log"
  run dk-msg nobody "[TASK] 做"; [ "$status" -ne 0 ]; grep -q 'undelivered nobody \[TASK\]' "$D/process.md"
}

@test "dk-msg 員工↔員工：由領導 --relay 轉送，寄件人不變、qa 退 dev 自動記 rework" {
  running; dk-spawn backend >/dev/null; dk-spawn frontend >/dev/null; deliver backend api.txt; deliver frontend web.txt >/dev/null; dk-spawn qa >/dev/null
  run as qa dk-msg backend "[BUG] 空白"; [ "$status" -eq 0 ]; [[ "$output" == *"dk-msg --relay"* ]]
  grep -q 'login-qa -> leader-login \[RELAY\] login-backend \[BUG\] 空白' "$D/messages.log"; refute_grep rework "$D/process.md"
  run dk-resume; [[ "$output" == *"1 則員工之間的訊息等你轉送"* ]]
  run dk-msg --relay; [ "$status" -eq 0 ]; grep -q '^message: \[BUG\] from login-qa: 空白' <<< "$output"; grep -qx 'to: login-backend' <<< "$output"
  grep -q 'rework 1 backend qa' "$D/process.md"; [ ! -s "$D/.blocked/relay" ]
  run dk-msg --relay; [ "$output" = "沒有等轉送的訊息" ]
  # 對象已收工：留在佇列，不會掉
  as qa dk-msg backend "[BUG] 二" >/dev/null; dk-wave-close --agent login-backend >/dev/null
  run dk-msg --relay; [ "$status" -ne 0 ]; grep -q 二 "$D/.blocked/relay"
  dk-spawn backend >/dev/null; run dk-msg --relay; [ "$status" -eq 0 ]; [[ "$output" == *二* ]]
}

@test "qa 有上游沒交完：照登記，但提醒等 dev 全員完成再開" {
  running; dk-spawn backend >/dev/null; run dk-spawn qa; [ "$status" -eq 0 ]; [[ "$output" == *"等 dev 全員完成再呼叫"* ]]
}

@test "dk-brief-review --recheck：同一對話印 SendMessage；換了對話就除名並派替補" {
  D=$(new_sub); brief "$D"; echo 需求 > "$D/request.md"; dk-brief-review >/dev/null
  printf 'status: done\n' > "$D/state/reviewer-p1.md"; printf '## 結論\n要改 1 處\n' > "$D/state/reviewer-p1.report.md"
  dk-process "brief-review verdict p1: 要改 1 處"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; grep -qx 'to: login-reviewer-p1' <<< "$output"
  printf 'status: done\nr: 2\n' > "$D/state/reviewer-p1.md"; printf '## 結論\n要改 1 處\n' > "$D/state/reviewer-p1.r2.report.md"
  dk-process "brief-review verdict p1: 要改 1 處"
  export CLAUDE_CODE_SESSION_ID=sess-2; dk-resume login --take >/dev/null
  run dk-brief-review --recheck; echo "$output"; [ "$status" -eq 0 ]; [[ "$output" == *"name: login-reviewer-p2"* ]]; refute_grep '^login-reviewer-p1 ' "$D/.panes"
  no_herdr
}

@test "--abandon：計畫階段與跑到一半都收得乾淨" {
  D=$(new_sub); run dk-task-close --abandon 不做了; [ "$status" -eq 0 ]; [ ! -e "$DK_ROOT/.sessions/cc-sess-1" ]
  rm -rf "${D:?}"; running; wt=$(envkey "$D" DK_WORKTREE); dk-wave-close --force >/dev/null 2>&1 || true
  run dk-task-close --abandon 不做了; [ "$status" -eq 0 ]; [ ! -d "$wt" ]; no_herdr
}

@test "dk-watch、dk-title、dk-pending 在子代理任務裡不碰 herdr；待決答覆寫進 messages.log" {
  running; run dk-watch --ensure; [ "$status" -eq 0 ]; [[ "$output" == *"沒有守望"* ]]
  run dk-title; [ "$status" -eq 0 ]
  dk-pending add 選哪個 甲 乙 >/dev/null; run dk-pending answer 1A; [ "$status" -eq 0 ]
  grep -q 'dk-pending -> leader-login \[DECISION\] 待決 1A' "$D/messages.log"; refute_grep undelivered "$D/process.md"
  no_herdr
}

@test "dk-chore：沒有 herdr 而預設是子代理時講明雜務不支援" {
  echo 'DK_WORKERS="subagents"' >> "$DK_ROOT/settings.env"
  run dk-chore it "做事"; [ "$status" -ne 0 ]; [[ "$output" == *"雜務只能用 herdr 多窗格"* ]]
}

@test "install.sh：沒有 herdr 照裝並提示；定義檔連到 .claude/agents/，自己的同名檔不動" {
  b="$PROJECT/nobin"; mkdir "$b"
  for c in bash env dirname cat sed grep awk tr mkdir ln cp chmod touch tail head readlink git rm date basename id uname sort jq; do p=$(command -v "$c") && ln -s "$p" "$b/$c"; done
  rm -rf "${PROJECT:?}/.claude"; mkdir -p "$PROJECT/.claude/agents"; echo mine > "$PROJECT/.claude/agents/dkbo-reviewer.md"
  run env PATH="$b" "$DK_ROOT/install.sh"; echo "$output"; [ "$status" -eq 0 ]; [[ "$output" == *"沒有 herdr"* ]]
  [ "$(readlink "$PROJECT/.claude/agents/dkbo-worker.md")" = ../../.dkbo/agents/dkbo-worker.md ]; grep -q '^name: dkbo-worker$' "$PROJECT/.claude/agents/dkbo-worker.md"
  [ "$(cat "$PROJECT/.claude/agents/dkbo-reviewer.md")" = mine ]
}

@test "定義檔：員工不能再開子代理、不能繞過領導傳訊；guard 有掛" {
  for f in dkbo-worker dkbo-reviewer; do
    grep -qE '^disallowedTools:.*Agent' "$DK_ROOT/agents/$f.md"; grep -qE '^disallowedTools:.*SendMessage' "$DK_ROOT/agents/$f.md"
    grep -q 'dk-guard.*--subagent' "$DK_ROOT/agents/$f.md"; refute_grep permissionMode "$DK_ROOT/agents/$f.md"
  done
  grep -qE '^disallowedTools:.*Edit' "$DK_ROOT/agents/dkbo-reviewer.md"
}

guard() { # 角色 JSON — 子代理的 hook：環境裡沒有任何 DK_*
  run env -u DK_ROOT -u DK_TASK_DIR -u DK_AGENT "$DK_ROOT/hooks/dk-guard" --subagent "$1" <<< "$2"
}
@test "guard 子代理模式：內建清單照擋並記進綁定任務的 guard.log" {
  D=$(new_sub)
  guard worker '{"session_id":"sess-1","agent_type":"dkbo-worker","tool_input":{"command":"git stash"}}'
  [ "$status" -eq 2 ]; grep -q ' dkbo-worker ' "$D/guard.log"
  guard worker '{"session_id":"sess-1","agent_type":"dkbo-worker","tool_input":{"command":"ls"}}'; [ "$status" -eq 0 ]
}
@test "guard 子代理模式：沒帶前綴的 dk-msg 擋下，帶了或只是提到就放行" {
  D=$(new_sub)
  for c in "$DK_ROOT/bin/dk-msg leader x" "cd /x && dk-msg leader x" "FOO=1 dk-msg leader x"; do guard worker "$(jq -nc --arg c "$c" '{tool_input:{command:$c}}')"; [ "$status" -eq 2 ]; done
  for c in "DK_AGENT=login-be $DK_ROOT/bin/dk-msg leader x" "grep dk-msg README.md" "cat $DK_ROOT/bin/dk-msg"; do guard worker "$(jq -nc --arg c "$c" '{tool_input:{command:$c}}')"; [ "$status" -eq 0 ]; done
}
@test "guard 子代理模式：reviewer 只能寫任務 state/，員工不受限" {
  D=$(new_sub)
  w() { jq -nc --arg f "$1" '{tool_name:"Write",tool_input:{file_path:$f,content:"x"}}'; }
  guard reviewer "$(w "$D/state/reviewer-a.report.md")"; [ "$status" -eq 0 ]
  guard reviewer "$(w "$PROJECT/src/a.js")"; [ "$status" -eq 2 ]
  guard reviewer "$(w "$D/state/../brief.md")"; [ "$status" -eq 2 ]
  guard worker "$(w "$PROJECT/src/a.js")"; [ "$status" -eq 0 ]
}
