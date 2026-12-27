load ../helpers
# 員工方式的全流程：開任務 → 計畫審查 → 關卡① → 交棒 → 兩波（派工、登記、問答、續傳、退回、審查、結波）→ 整枝評議 → 結案。
# 單項行為在 59、60；這裡只驗整條串得起來、子代理任務一次都不叫 herdr、session id 不進版控。
# 子代理用「寫 state 與報告檔，再照派工單提示裡印的那一行 dk-msg 回話」模擬，不起真的 agent。
SID_OLD=sess-61-old; SID_NEW=sess-61-new   # 途中 /clear 一次，前後兩個 session
setup() {
  setup_project
  unset CLAUDE_CODE_SESSION_ID CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_SUBAGENT_MODEL CLAUDE_CODE_EFFORT_LEVEL
  HCALLS="$BATS_TEST_TMPDIR/herdr-calls"; export HCALLS
  FINISH=等人; FLIP=""; MODE=panes
  set_key DK_TEST_CMD "test -f src/api/login.ts"
}
teardown() { export DK_ROOT="$PROJECT/.dkbo"; teardown_project; }
set_key() { sed -i "/^$1=/d" "$DK_ROOT/settings.env"; printf '%s="%s"\n' "$1" "$2" >> "$DK_ROOT/settings.env"; }

# ── 環境 ─────────────────────────────────────────────────────────────────────
trap_herdr() { # PATH 最前面放一個「被叫就記錄並失敗」的 herdr
  mkdir -p "$BATS_TEST_TMPDIR/trap"
  printf '#!/bin/sh\necho "$*" >> "$HCALLS"\nexit 1\n' > "$BATS_TEST_TMPDIR/trap/herdr"
  chmod +x "$BATS_TEST_TMPDIR/trap/herdr"; export PATH="$BATS_TEST_TMPDIR/trap:$PATH"
}
herdr_untouched() { [ ! -e "$HCALLS" ] || { echo "herdr 被呼叫：" >&2; cat "$HCALLS" >&2; return 1; }; }
path_without_herdr() { # PATH 照舊，只把裝著 herdr 的目錄換成一份少了 herdr 的連結夾
  local x new="" n=0
  while IFS= read -r x; do
    [ -n "$x" ] || continue
    if [ -e "$x/herdr" ]; then
      n=$((n+1)); mkdir -p "$BATS_TEST_TMPDIR/farm$n"; ln -s "$x"/* "$BATS_TEST_TMPDIR/farm$n/"
      rm "$BATS_TEST_TMPDIR/farm$n/herdr"; x="$BATS_TEST_TMPDIR/farm$n"
    fi
    new="$new${new:+:}$x"
  done <<< "$(tr ':' '\n' <<< "$PATH")"
  export PATH="$new"; hash -r
}
leader_in_claude() { # 領導是 Claude Code 的 session：沒有任何 DK_* 環境變數；帶 keep 時人在 herdr 裡
  export CLAUDE_CODE_SESSION_ID="$SID_OLD"; MODE=subagents
  export -n DK_ROOT; unset DK_NO_WATCH
  [ "${1:-}" = keep ] || unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID
}

# ── 演員 ─────────────────────────────────────────────────────────────────────
reg() { # NAME AGENT_ID — 領導照派工單開了子代理之後登記；多窗格沒有這一步
  [ "$MODE" = subagents ] || return 0
  jq -e '.prompt != "" and .run_in_background' "$d/briefs/$1.agent.json" >/dev/null
  dk-spawn --agent-id "login-$1" "$2" >/dev/null
}
hire() { dk-spawn "$1" >/dev/null 2>&1; reg "$1" "$2"; }   # ROLE AGENT_ID
emp() { # NAME TEXT — 員工回話。子代理照提示裡那一行跑：不在專案目錄、沒有 DK_* 環境變數
  if [ "$MODE" = panes ]; then DK_AGENT="login-$1" DK_TASK_DIR="$d" dk-msg leader "$2" >/dev/null; return; fi
  local cmd; cmd=$(jq -r .prompt "$d/briefs/$1.agent.json" | sed -n 's/^  \(.*dk-msg --as .* leader \)"\[DONE\].*/\1/p')
  [ -n "$cmd" ]
  (cd / && bash -c "$cmd\"\$1\"" _ "$2")
}
lead() { # NAME AGENT_ID TEXT — 領導送訊；子代理模式要印出 SendMessage 的對象與整句
  if [ "$MODE" = panes ]; then DK_MSG_BG=1 dk-msg "$1" "$3" >/dev/null 2>&1; return; fi
  local out; out=$(dk-msg "$1" "$3" 2>/dev/null)
  [ "$(sed -n 1p <<< "$out")" = "用 SendMessage 送給 $2：" ]
  [[ "$(sed -n 2p <<< "$out")" == "${3%%]*}] from leader-login: ${3#*] }"* ]]
}
state() { # NAME STATUS NOTE [TOUCHED…]
  local n="$1" s="$2" note="$3" f; shift 3
  { printf 'status: %s\nwave: 1\ntouched:\n' "$s"; for f; do echo "  - $f"; done
    printf 'report: state/%s.report.md\nnotes: %s\n' "$n" "$note"; } > "$d/state/$n.md"
}
write() { mkdir -p "$(dirname "$wt/$1")"; echo "$2" > "$wt/$1"; }   # FILE TEXT
dev_report() { printf '## 測試\n### 紅\ntests/run\nnot ok 1\n### 綠\ntests/run\nok 1\n## 自我審查\n無\n' > "$d/state/$1.report.md"; }
review_done() { # NAME — 審查員交件
  printf '## 規格合規\n✅\n## Important\n無\n## Minor\n無\n' > "$d/state/$1.report.md"
  state "$1" "done" ""; emp "$1" "[DONE] review: Important 0 條，見 report"
}
devdone() { grep -c " dev-done wave $1 " "$d/process.md" || true; }
brief() {
  cat > "$d/brief.md" <<B
# 使用者登入
來源：test   需求原文：request.md
分支：dk/login   worktree：（交棒時建立）
結案方式：$FINISH
級別：中（人指定）

## 目標（≤3 行）
登入與登出 API。

## 全域約束
無

## 驗收標準
- [ ] AC1 空密碼登入回 400（檢查：login.bats 驗狀態碼）

## 檔案所有權
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | src/api/** | tests/** | — |
| qa | tests/** | src/** | — |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | 登入 | M | 測試過 | kinds: claude |
| 1 | 驗收 | qa | 驗登入 | S | 全過 | |
| 2 | 實作 | backend | 登出 | M | 測試過 | kinds: claude |
| 2 | 驗收 | qa | 驗登出 | S | 全過 | |
B
}

# ── 流程 ─────────────────────────────────────────────────────────────────────
plan() { # [dk-task-new 的旗標…] — 開任務、兩輪計畫審查、關卡①；設 d、t
  d=$(dk-task-new login 使用者登入 "$@"); t=$(basename "$d")
  [ "$(sed -n 's/^DK_TASK_WORKERS="\(.*\)"/\1/p' "$d/.task.env")" = "$MODE" ]
  brief; echo "我要登入跟登出" > "$d/request.md"
  dk-brief-review --kinds claude >/dev/null 2>&1; reg reviewer-p1 ap1
  printf '## 結論\n要改 1 處\n' > "$d/state/reviewer-p1.report.md"; state reviewer-p1 "done" ""
  emp reviewer-p1 "[DONE] brief-review: 要改 1 處，見 report"; dk-process "brief-review verdict p1: 要改 1 處"
  run dk-task-new login --gate1; [ "$status" -ne 0 ]          # 沒收斂過不了關
  dk-brief-review --recheck > "$BATS_TEST_TMPDIR/recheck" 2>&1
  [ "$MODE" = panes ] || grep -q '用 SendMessage 送給 ap1：' "$BATS_TEST_TMPDIR/recheck"
  printf '## 結論\n可以開工\n' > "$d/state/reviewer-p1.r2.report.md"; state reviewer-p1 "done" 第2輪
  emp reviewer-p1 "[DONE] brief-review: 可以開工，見 report"; dk-process "brief-review verdict p1: 可以開工"
  dk-wave-close --agent login-reviewer-p1 >/dev/null
  dk-task-new login --gate1 >/dev/null
  [ -z "$FLIP" ] || set_key DK_WORKERS "$FLIP"                 # 途中改專案設定
}
hand_off() { # 切 worktree、換到執行階段；設 wt
  dk-leader login --run >/dev/null
  wt=$(sed -n 's/^DK_WORKTREE="\(.*\)"/\1/p' "$d/.task.env"); [ -d "$wt" ]
  if [ "$MODE" = panes ]; then HERDR_PANE_ID=$(sed -n 's/^DK_LEADER_PANE="\(.*\)"/\1/p' "$d/.task.env"); fi
}
clear_and_resume() { # 領導 /clear：新的 session 續不到舊的子代理，照 dk-resume 印的那一行重派
  [ "$MODE" = subagents ] || return 0
  local line
  dk-resume login > "$BATS_TEST_TMPDIR/resume"
  grep -q 'login-backend：同一個 session → SendMessage 給 ab1' "$BATS_TEST_TMPDIR/resume"
  export CLAUDE_CODE_SESSION_ID="$SID_NEW"
  dk-resume login > "$BATS_TEST_TMPDIR/resume"
  line=$(sed -n 's/^login-backend：session 不同 → .*\(dk-spawn backend --resume[^（）]*\).*/\1/p' "$BATS_TEST_TMPDIR/resume")
  [ -n "$line" ] || { cat "$BATS_TEST_TMPDIR/resume"; return 1; }
  eval "$line" >/dev/null 2>&1; reg backend ab2
  jq -r .prompt "$d/briefs/backend.agent.json" | grep -q '從 state 檔續作'
}
wave1() {
  dk-wave-open 1 >/dev/null; hire backend ab1
  state backend working ""; emp backend "[QUESTION] 錯誤碼要不要帶訊息"
  lead backend ab1 "[ANSWER] 要"
  clear_and_resume
  local ab=ab2
  write src/api/login.ts v1; dev_report backend; state backend "done" "" src/api/login.ts
  emp backend "[DONE] 登入做好了"
  hire qa aq1; write tests/login.bats t1; state qa blocked "空密碼回 500" tests/login.bats
  emp qa "[BUG] 請轉給 backend：空密碼回 500，重現見 state"
  lead backend "$ab" "[BUG] 空密碼回 500，見 state/qa.md"; dk-process "rework 1 backend qa"
  write src/api/login.ts v2; state backend "done" "修好 500" src/api/login.ts
  emp backend "[FIXED] 根因：沒檢查空字串"
  lead qa aq1 "[TASK] 已修好，請重驗"; state qa "done" "重驗過" tests/login.bats; emp qa "[DONE] 全過"
  review_and_close 1 ar1
}
wave2() { # 同名成員再來一次：上一波留下的 done 不能算這一波的
  dk-wave-open 2 >/dev/null; hire backend ab3
  write src/api/logout.ts v1; dev_report backend; state backend "done" "登出" src/api/logout.ts
  emp backend "[DONE] 登出做好了"
  hire qa aq2; write tests/logout.bats t1; state qa "done" "登出" tests/logout.bats; emp qa "[DONE] 全過"
  review_and_close 2 ar2
}
review() { # N|task AGENT_ID前綴 — 派審查、逐位登記、全員交件、記裁定；設 R（這一輪的審查員別名）
  local a v=""
  dk-review --kinds claude $([ "$1" = task ] && echo --task || echo "$1") >/dev/null 2>&1
  R=$(grep -E "^[^ ]+ review $1 spawned " "$d/process.md" | grep -oE 'reviewer-[a-f]\(claude\)' | sed 's/reviewer-//; s/(.*//')
  [ -n "$R" ]
  for a in $R; do reg "reviewer-$a" "$2$a"; done
  for a in $R; do review_done "reviewer-$a"; v="$v${v:+ / }$a: ok"; done
  dk-process "review $1 verdict $v"
}
review_and_close() { # N AGENT_ID前綴
  dk-review-pack "$1" >/dev/null; review "$1" "$2"
  dk-wave-close > "$BATS_TEST_TMPDIR/close$1"
  [ ! -s "$d/.panes" ]; [ -z "$(git -C "$wt" status --porcelain)" ]
  grep -qE "^[^ ]+ wave-close $1 tests ok \(test -f src/api/login.ts\) $((2 + $(wc -w <<< "$R"))) agents closed$" "$d/process.md"
}
whole_review() {
  local a
  dk-review-pack --task >/dev/null; review task at
  for a in $R; do dk-wave-close --agent "login-reviewer-$a" >/dev/null; done
  [ ! -s "$d/.panes" ]
}
desk() { # 領導隨時會跑的那幾支
  dk-resume login >/dev/null
  dk-pending add "登出要不要清 cookie" 要 不要 >/dev/null 2>&1
  dk-status --json login | jq -e . >/dev/null; dk-status --json | jq -e . >/dev/null
  dk-metrics login > "$BATS_TEST_TMPDIR/metrics"; grep -q '| 2 | backend | claude | M |' "$BATS_TEST_TMPDIR/metrics"
  dk-timeline login >/dev/null
}
run_all() { # [dk-task-new 的旗標…] — 結案前的全部
  plan "$@"; hand_off; wave1; wave2; whole_review; desk
  printf '# 使用者登入 結案\n結果：\n## 完成\n登入、登出\n' > "$d/report.md"
}
sub_records() { # 子代理任務走到結案前該有的紀錄
  local n
  for n in 1 2; do grep -qE "^[^ ]+ review $n verdict [a-f]: ok( / [a-f]: ok)*$" "$d/process.md"; done
  [ "$(devdone 1)" -eq 2 ]; [ "$(devdone 2)" -eq 1 ]           # 波 1 退回過一次，重交再記一次
  grep -qE '^[^ ]+ handoff run-leader pane same-session$' "$d/process.md"
  refute_grep 'login-.* wB:' "$d/process.md"
  grep -qx 'DK_WATCH_PID=""' "$d/.task.env"; grep -qx 'DK_EVENTS_PID=""' "$d/.task.env"; grep -qx 'DK_TASK_TAB=""' "$d/.task.env"
  [ -f "$DK_ROOT/.sessions/${HERDR_PANE_ID:-cc-$SID_NEW}" ]
}
no_session_leak() { # [要在紀錄裡看得到的字] — session id 不在任何 commit（含合併的差異與訊息）、也不在任務資料夾
  git -C "$PROJECT" log --all -p -m > "$BATS_TEST_TMPDIR/log"
  grep -q "${1:-handoff run-leader pane same-session}" "$BATS_TEST_TMPDIR/log"   # 真的有東西可查：預設看任務記憶進了版控沒
  refute_grep "$SID_OLD\|$SID_NEW" "$BATS_TEST_TMPDIR/log"
  refute grep -rq "$SID_OLD\|$SID_NEW" "$d"
}
bindings_gone() {
  refute grep -rqxF "$t" "$DK_ROOT/.sessions"
  [ ! -e "$DK_ROOT/.sessions/sub/$t" ]
}
index_state() { grep -F '| 使用者登入 |' "$DK_ROOT/tasks/INDEX.md" | tail -1; }

# ── 子代理：三條結案路徑 ─────────────────────────────────────────────────────
@test "AC5 子代理任務從開任務到合併：零次 herdr，session id 不進 git，綁定清光" {
  trap_herdr; leader_in_claude
  run_all --workers subagents; sub_records
  [ -f "$DK_ROOT/.sessions/cc-$SID_OLD" ]                       # /clear 之前那個 session 的綁定還在，結案要一起清
  dk-task-close > "$BATS_TEST_TMPDIR/out"; grep -q '^merged ' "$BATS_TEST_TMPDIR/out"
  [ "$(cat "$PROJECT/src/api/login.ts")" = v2 ]; [ -f "$PROJECT/src/api/logout.ts" ]; [ -f "$PROJECT/tests/login.bats" ]
  [ ! -d "$wt" ]; refute git -C "$PROJECT" rev-parse -q --verify dk/login
  [[ "$(index_state)" == *"| done |"* ]]
  bindings_gone; no_session_leak; herdr_untouched
}

@test "AC5 子代理任務走完兩波後 --abandon：零次 herdr，session id 不進 git，綁定清光" {
  trap_herdr; leader_in_claude
  run_all --workers subagents; no_session_leak logout.ts        # 放棄會刪分支，刪之前先看一次
  dk-task-close --abandon 不做了 >/dev/null
  [ ! -d "$wt" ]; [ ! -e "$PROJECT/src/api/login.ts" ]; [[ "$(index_state)" == *"| abandoned |"* ]]
  bindings_gone; no_session_leak; herdr_untouched
}

@test "AC5 子代理任務 --auto 退回等人：零次 herdr，session id 不進 git，東西都留著可以再接" {
  trap_herdr; leader_in_claude
  run_all --workers subagents
  run dk-task-close --auto
  [ "$status" -eq 6 ]; [[ "$output" == *"auto-declined: 結案方式是等人"* ]]
  [ -d "$wt" ]; [ "$(cat "$DK_ROOT/.sessions/cc-$SID_NEW")" = "$t" ]
  no_session_leak; herdr_untouched
  dk-task-close > "$BATS_TEST_TMPDIR/out"; grep -q '^merged ' "$BATS_TEST_TMPDIR/out"   # 人看過再合
  bindings_gone; no_session_leak; herdr_untouched
}

@test "AC5 領導人在 herdr 裡選子代理：真實跑出來的紀錄過得了 --auto，合併並關 tab 也是零次 herdr" {
  trap_herdr; leader_in_claude keep; export DK_TAB_CLOSE_DELAY=0; FINISH="自動合併並關 tab"
  run_all --workers subagents; sub_records
  run dk-task-close --auto
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(cat "$PROJECT/src/api/login.ts")" = v2 ]
  sleep 1                                                       # 多窗格是背景行程延遲關 tab，等它有機會跑
  bindings_gone; no_session_leak; herdr_untouched
}

@test "AC5 PATH 上根本沒有 herdr 也走得完" {
  path_without_herdr; leader_in_claude; refute command -v herdr
  run_all --workers subagents
  dk-task-close > "$BATS_TEST_TMPDIR/out" 2> "$BATS_TEST_TMPDIR/err"; grep -q '^merged ' "$BATS_TEST_TMPDIR/out"
  refute_grep -i 'herdr\|command not found' "$BATS_TEST_TMPDIR/err"
  [ -f "$PROJECT/src/api/login.ts" ]; bindings_gone
}

# ── 預設沒變、模式凍結 ───────────────────────────────────────────────────────
@test "不帶 --workers 的同一條流程還是多窗格：開 tab、起員工、送訊、關 pane 都叫 herdr" {
  run_all
  [ ! -e "$DK_ROOT/.sessions/sub/$t" ]; refute compgen -G "$d/briefs/*.agent.json"
  dk-task-close > "$BATS_TEST_TMPDIR/out"; grep -q '^merged ' "$BATS_TEST_TMPDIR/out"
  for c in 'tab create' 'agent start' 'agent prompt' 'pane close'; do
    grep -q "^$c" "$HERDR_STUB_LOG" || { echo "沒有叫 herdr $c"; false; }
  done
}

@test "替身抓得到呼叫：多窗格任務在同一個替身下會留下紀錄" {
  trap_herdr; run dk-task-new cart 購物車
  [ -s "$HCALLS" ]; run herdr_untouched; [ "$status" -ne 0 ]
}

@test "任務途中把 DK_WORKERS 改成 panes，已開的子代理任務照走子代理" {
  trap_herdr; leader_in_claude; set_key DK_WORKERS subagents; FLIP=panes
  run_all; sub_records
  dk-task-close > "$BATS_TEST_TMPDIR/out"; grep -q '^merged ' "$BATS_TEST_TMPDIR/out"; herdr_untouched
}

@test "任務途中把 DK_WORKERS 改成 subagents，已開的多窗格任務照走多窗格" {
  FLIP=subagents; run_all
  refute compgen -G "$d/briefs/*.agent.json"; grep -q '^tab create' "$HERDR_STUB_LOG"
  dk-task-close > "$BATS_TEST_TMPDIR/out"; grep -q '^merged ' "$BATS_TEST_TMPDIR/out"
}
