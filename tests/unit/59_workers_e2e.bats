load ../helpers
# 子代理模式從開題走到結案：herdr 不在 PATH、HERDR_* 全 unset。員工的動作由測試代打，但身分與路徑一律照
# dk-spawn 寫出的派工檔（briefs/<state 名>.dispatch.md）與印出的 Agent 工具參數來，不自己組。
setup() {
  setup_project; no_herdr; claude_host sess-a
  echo 'DK_TEST_CMD="test -f src/api/login.ts"' >> "$DK_ROOT/settings.env"
}
teardown() { teardown_project; }

ok() { [ "$status" -eq 0 ] || { echo "exit $status：$output"; return 1; }; }
# 員工跑一條指令：先貼上派工檔裡的那段環境變數（同一次 Bash），像真的子代理一樣
emp() { # STATE_NAME CMD
  local e; e=$(grep '^export DK_ROOT=' "$d/briefs/$1.dispatch.md") || { echo "派工檔沒有環境變數那段"; return 1; }
  ( cd "$PROJECT"; env -u DK_ROOT -u DK_TASK_DIR PATH="$DK_ROOT/bin:$PATH" bash -c "$e
$2" )
}
call_ok() { # AGENT STATE_NAME — stderr 有一段可照抄的參數，指到存在的派工檔
  grep -qx 'subagent_type: dkbo-worker' "$PROJECT/err"; grep -qx "prompt: 讀 $d/briefs/$2.dispatch.md 並照做" "$PROJECT/err"
  [ -s "$d/briefs/$2.dispatch.md" ]; grep -q "^$1 subagent [0-9]* [a-z]* 0 0\$" "$d/.panes"
}
brief_one_wave() {
  cat > "$d/brief.md" <<'B'
# 使用者登入
來源：test
結案方式：自動合併
級別：中

## 目標（≤3 行）
登入 API。

## 全域約束
無

## 驗收標準
- [ ] AC1 POST /login 空密碼回 400（檢查：bats）

## 檔案所有權
| 成員 | 可改 | 只讀 |
|---|---|---|
| backend | src/api/** | — |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | AC1 | M | 測試過 | 預設 |
B
}

@test "沒有 herdr：dk-task-new → 計畫審查 → gate1 → --run → 派工 → 波審查 → 結波 → --auto 合併" {
  # 計畫
  d=$(dk-task-new login "使用者登入" --workers subagents); brief_one_wave; echo "人要登入，空密碼要擋。" > "$d/request.md"
  run dk-brief-check; ok; [ "$output" = OK ]
  dk-brief-review > "$PROJECT/out" 2> "$PROJECT/err" || { cat "$PROJECT/err"; false; }; call_ok login-reviewer-p1 reviewer-p1
  dk-process "agent-id login-reviewer-p1 aaa111"
  printf '## 結論\n可以開工\n' > "$d/state/reviewer-p1.report.md"; printf 'status: done\n' > "$d/state/reviewer-p1.md"
  run emp reviewer-p1 'dk-whoami && dk-msg leader "[DONE] brief-review: 可以開工，見 report"'; ok
  [[ "${lines[0]}" == "employee reviewer login-reviewer-p1 $d" ]]
  grep -q 'login-reviewer-p1 -> leader-login \[DONE\]' "$d/messages.log"
  dk-process "brief-review verdict p1: 可以開工"
  run dk-wave-close --agent login-reviewer-p1; ok; [ ! -s "$d/.panes" ]
  run dk-task-new login --gate1; ok
  # 執行：換一個 session 也接得起來
  export CLAUDE_CODE_SESSION_ID=sess-b
  run dk-leader login --run; ok; [ -d "$WORKTREE_PATH" ]
  run dk-wave-open 1; ok
  dk-spawn backend > "$PROJECT/out" 2> "$PROJECT/err"; [ "$(cat "$PROJECT/out")" = "login-backend subagent" ]; call_ok login-backend backend
  dk-process "agent-id login-backend bbb222"
  run dk-resume; ok; [[ "$output" == *"login-backend state="*"agent-id=bbb222"* ]]
  grep -q "$WORKTREE_PATH" "$d/briefs/backend.dispatch.md"
  mkdir -p "$WORKTREE_PATH/src/api"; echo 'export {}' > "$WORKTREE_PATH/src/api/login.ts"
  printf 'status: done\nwave: 1\ntouched:\n  - src/api/login.ts\ntodo:\nreport: state/backend.report.md\n' > "$d/state/backend.md"
  printf '# r\n## 測試\n### 紅\nbats x\nnot ok\n### 綠\nbats x\nok\n' > "$d/state/backend.report.md"
  run emp backend 'dk-msg leader "[DONE] AC1 完成"'; ok
  grep -Eq '^[^ ]+ dev-done wave 1 ' "$d/process.md"
  # 審查
  run dk-review-pack 1; ok
  dk-review --kinds claude > "$PROJECT/out" 2> "$PROJECT/err"
  for a in $(grep -oE 'reviewer-[a-f]' "$d/.panes"); do
    printf '## 規格合規\nok\n## Important\n無\n## Minor\n無\n' > "$d/state/$a.report.md"; printf 'status: done\n' > "$d/state/$a.md"
    run emp "$a" 'dk-msg leader "[DONE] review 波 1: Important 0 條，見 report"'; ok
    v="${v:+$v / }${a#reviewer-}: ok"
  done
  [ -n "$v" ]; dk-process "review 1 verdict $v"
  run dk-wave-close; ok; [ ! -s "$d/.panes" ]; grep -Eq '^[^ ]+ wave-close 1 tests ok' "$d/process.md"
  dk-process "review task skipped: 單波，波 1 審查即整枝評議"
  # 結案
  printf '# 使用者登入 結案\n結果：merged | abandoned   分支：dk/login   波數：1\n## 完成\nAC1\n## 未完成 / 遺留\n' > "$d/report.md"
  run dk-task-close --auto; ok; [[ "$output" == *"merged "* ]]
  [ -f "$PROJECT/src/api/login.ts" ]; [ ! -d "$WORKTREE_PATH" ]
  grep -q '| 使用者登入 | task | done | merged ' "$DK_ROOT/tasks/INDEX.md"
  [ -z "$(find "$DK_ROOT/.sessions" -name 'cc-*')" ]
  [ "$(dk-status --json login | jq -r '[.task.status, .task.workers] | join(" ")')" = "done subagents" ]
  refute_grep 'herdr' "$d/process.md"; refute_grep 'sess-' "$d/process.md"
  [ -z "$(stub_calls)" ]
}
