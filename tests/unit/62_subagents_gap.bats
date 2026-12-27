load ../helpers
# 子代理模式的缺口：停下標記（hooks/dk-subagent-mark）、「已結束」的判準、超時提醒。
# hook 輸入的欄位照官方文件 https://code.claude.com/docs/en/hooks 的 SubagentStop input 與 PreToolUse input。
setup() {
  setup_project; d=$(fixture_task login 使用者登入); fixture_brief "$d"
  no_herdr; claude_host sess-a; echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-a"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/; s/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  M="$DK_ROOT/.sessions/subagents"
}
teardown() { teardown_project; }

hook() { env -u DK_ROOT CLAUDE_PROJECT_DIR="$PROJECT" "$DK_ROOT/hooks/dk-subagent-mark"; }
stop_in() { # ID [BACKGROUND_TASKS] [SESSION_CRONS]
  printf '{"session_id":"abc","transcript_path":"/t.jsonl","cwd":"/x","permission_mode":"default","hook_event_name":"SubagentStop","stop_hook_active":false,"agent_id":"%s","agent_type":"dkbo-worker","agent_transcript_path":"/s.jsonl","last_assistant_message":"好了","background_tasks":%s,"session_crons":%s}' "$1" "${2:-[]}" "${3:-[]}"
}
tool_in() { # ID TOOL
  printf '{"session_id":"abc","transcript_path":"/t.jsonl","cwd":"/x","permission_mode":"default","hook_event_name":"PreToolUse","tool_name":"%s","tool_input":{"file_path":"/a"},"tool_use_id":"t1","agent_id":"%s","agent_type":"dkbo-worker"}' "$2" "$1"
}
stopped() { ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/workers.sh"; dk_sub_stopped "$1" ); }
said_stop() { [ "$status" -eq 0 ] || { echo "$output"; return 1; }; [[ "$output" == *"先用 TaskStop 停掉舊的 a1"* ]] || { echo "沒叫人先停：$output"; return 1; }; }
delivered() { # qa 派出、記 id、交件、停下
  dk-spawn qa >/dev/null 2>&1; dk-process "agent-id login-qa a1"
  printf 'status: done\ntouched: []\n' > "$d/state/qa.md"; DK_AGENT=login-qa dk-msg leader "[DONE] 好了"
  stop_in a1 | hook
}

@test "AC11 hook：停下留標記、再用任何工具就清掉；不輸出、exit 0" {
  refute stopped a1
  run hook < <(stop_in a1); [ "$status" -eq 0 ]; [ -z "$output" ]; [ -f "$M/a1" ]; stopped a1; refute stopped a2
  for t in Bash Read Edit mcp__x__y; do
    stop_in a1 | hook; stopped a1
    run hook < <(tool_in a1 "$t"); [ "$status" -eq 0 ]; [ -z "$output" ]; [ ! -e "$M/a1" ]; refute stopped a1
  done
}
@test "AC11 hook：別的子代理用工具不影響；兄弟子代理還在跑照樣算停" {
  stop_in a1 '[{"id":"a2","type":"subagent","status":"running","description":"x","agent_type":"dkbo-worker"}]' | hook; stopped a1
  tool_in a2 Bash | hook; stopped a1
}
@test "AC11 hook：還有背景工作或排程、或查不到清單 → 不留標記，舊的也拿掉" {
  for a in '[{"id":"t","type":"shell","status":"running","description":"x","command":"sleep 9"}]' '[{"id":"t","type":"monitor","status":"running"}]' '[{}]' null '"x"'; do
    stop_in a1 | hook; stopped a1; stop_in a1 "$a" | hook; refute stopped a1
  done
  stop_in a1 | hook; stop_in a1 '[]' '[{"id":"c","schedule":"* * * * *","recurring":true,"prompt":"x"}]' | hook; refute stopped a1
  stop_in a1 | hook; stop_in a1 | jq -c 'del(.background_tasks)' | hook; refute stopped a1
}
@test "AC11 hook：壞輸入、怪 id、沒有 jq、寫不進去都放行且不留東西" {
  for i in '' 'not json' '[]' '{"hook_event_name":"SubagentStop"}' "$(stop_in ../../x)" "$(stop_in .)" '{"hook_event_name":"Stop","background_tasks":[],"session_crons":[]}'; do
    run hook <<< "$i"; [ "$status" -eq 0 ]; [ -z "$output" ]
  done
  [ -z "$(ls -A "$M" 2>/dev/null)" ]; [ ! -e "$DK_ROOT/x" ]
  mkdir -p nojq; for c in bash cat mkdir mv rm date dirname; do ln -s "$(command -v "$c")" "nojq/$c"; done
  PATH="$PWD/nojq" run "$DK_ROOT/hooks/dk-subagent-mark" < <(stop_in a1); [ "$status" -eq 0 ]; [ -z "$output" ]; refute stopped a1
  rm -rf "$M"; echo x > "$M"; run hook < <(stop_in a1); [ "$status" -eq 0 ]; [ -z "$output" ]; refute stopped a1
}
@test "AC11 dk_sub_stopped：標記壞掉（空的、別人的、多一行、資料夾）與怪 id 都不算" {
  mkdir -p "$M"; : > "$M/a1"; refute stopped a1
  echo 'stopped a2 123' > "$M/a1"; refute stopped a1
  printf 'stopped a1 123\nx\n' > "$M/a1"; refute stopped a1
  echo 'stopped a1 x' > "$M/a1"; refute stopped a1
  rm "$M/a1"; mkdir "$M/a1"; refute stopped a1; refute stopped ''; refute stopped '../a1'
}
@test "AC11 定義檔：Stop 與不限工具的 PreToolUse 都掛這支，guard 還在；檔案可執行、shellcheck 乾淨" {
  f="$DK_ROOT/agents/dkbo-worker.md"
  [ "$(grep -c '\.dkbo/hooks/dk-subagent-mark' "$f")" -eq 2 ]; grep -q '\.dkbo/hooks/dk-guard' "$f"; grep -q '^  Stop:$' "$f"; grep -q 'matcher: "\*"' "$f"
  [ -x "$REPO_ROOT/.dkbo/hooks/dk-subagent-mark" ]
  command -v shellcheck >/dev/null 2>&1 || skip "shellcheck 未安裝"
  shellcheck "$REPO_ROOT/.dkbo/hooks/dk-subagent-mark"
}
@test "AC11 已停下又已交件 → --agent、--force、--resume 都不叫人先停" {
  delivered; run dk-spawn qa --resume; [ "$status" -eq 0 ]; [[ "$output" != *TaskStop* ]]; [[ "$output" == *"subagent_type:"* ]]
  dk-process "agent-id login-qa a1"; echo 'notes: 第二輪' >> "$d/state/qa.md"; DK_AGENT=login-qa dk-msg leader "[DONE] 又好了"
  cp "$d/.panes" p; run dk-wave-close --agent login-qa; [ "$status" -eq 0 ]; [[ "$output" != *TaskStop* ]]; [[ "$output" == *"closed login-qa"* ]]
  cp p "$d/.panes"; run dk-wave-close --force; [ "$status" -eq 0 ] || { echo "$output"; false; }; [[ "$output" != *TaskStop* ]]
}
@test "AC11 沒標記（hook 沒跑）或標記壞掉 → 照舊先停" {
  delivered; rm "$M/a1"; run dk-spawn qa --resume; said_stop
  dk-process "agent-id login-qa a1"; mkdir -p "$M"; echo 壞 > "$M/a1"; run dk-wave-close --agent login-qa; said_stop
}
@test "AC11 還沒交件就停下 → 照舊先停" {
  dk-spawn qa >/dev/null 2>&1; dk-process "agent-id login-qa a1"; echo 'status: working' > "$d/state/qa.md"; stop_in a1 | hook
  run dk-wave-close --agent login-qa; said_stop
}
@test "AC11 交件後領導又指派（TASK 或 DECISION）、他還沒動 → 照舊先停" {
  delivered; dk-msg qa "[TASK] 再看一次" >/dev/null; run dk-spawn qa --resume; said_stop
}
@test "AC11 交件後領導送 DECISION 也算又指派" {
  delivered; dk-msg qa "[DECISION] 用 A" >/dev/null; run dk-wave-close --agent login-qa; said_stop
}
@test "AC11 還沒交件時領導又傳話，之後那個 DONE 分不出是哪一件 → 照舊先停；重派後重新算" {
  dk-spawn qa >/dev/null 2>&1; dk-process "agent-id login-qa a1"; dk-msg qa "[TASK] 第二件" >/dev/null
  printf 'status: done\ntouched: []\n' > "$d/state/qa.md"; DK_AGENT=login-qa dk-msg leader "[DONE] 第一件"; stop_in a1 | hook
  cp "$d/.panes" p; run dk-wave-close --agent login-qa; said_stop; cp p "$d/.panes"
  dk-spawn qa --resume >/dev/null 2>&1; dk-process "agent-id login-qa a2"
  echo 'notes: 重派' >> "$d/state/qa.md"; DK_AGENT=login-qa dk-msg leader "[DONE] 好了"; stop_in a2 | hook
  run dk-wave-close --agent login-qa; [ "$status" -eq 0 ]; [[ "$output" != *TaskStop* ]] || { echo "$output"; false; }
}
@test "AC11 重派的那位還沒交件時領導又傳話，前一位交過的件不算數 → 照舊先停" {
  delivered; dk-spawn qa --resume >/dev/null 2>&1; dk-process "agent-id login-qa a1"; dk-msg qa "[TASK] 第二件" >/dev/null
  echo 'notes: 第一件' >> "$d/state/qa.md"; DK_AGENT=login-qa dk-msg leader "[DONE] 第一件"; stop_in a1 | hook
  run dk-wave-close --agent login-qa; said_stop
}
@test "AC11 沒 agent-id、或 id 是重派前那位的 → 照舊提醒" {
  delivered; sed -i '/ agent-id /d' "$d/process.md"; run dk-spawn qa --resume; [[ "$output" == *"沒有記 agent-id"* ]]
  dk-process "agent-id login-qa a1"; dk-spawn qa --resume >/dev/null 2>&1; run dk-wave-close --agent login-qa; said_stop
}
@test "AC11 停下時還有背景工作 → 照舊先停" {
  delivered; stop_in a1 '[{"id":"t","type":"shell","status":"running"}]' | hook; run dk-wave-close --agent login-qa; said_stop
}

# ── 超時提醒 ─────────────────────────────────────────────────────────────────
ago() { echo $(( $(date +%s) - $1 * 60 - 5 )); }
load_task() { ( . "$DK_ROOT/lib/common.sh"; dk_task_env ); }
late() { # 三位都超時：dev 61 分、qa 61 分、reviewer 21 分
  printf 'login-backend subagent %s dev 0 0\nlogin-qa subagent %s review 0 0\nlogin-reviewer-a subagent %s review 0 0\n' "$(ago 61)" "$(ago 61)" "$(ago 21)" > "$d/.panes"
}
@test "AC10 領導跑 dk-*：超過門檻沒交件的人與分鐘數印到 stderr，stdout 與 exit code 不變" {
  late; dk-msg --ack > out 2> err; [ ! -s out ]
  [ "$(grep -c 超時提醒 err)" -eq 3 ]; grep 'login-backend' err | grep -q '61 分鐘'; grep 'login-reviewer-a' err | grep -q '21 分鐘'
  printf 'login-backend subagent %s dev 0 0\nlogin-qa subagent %s review 0 0\nlogin-reviewer-a subagent %s review 0 0\n' "$(ago 59)" "$(ago 59)" "$(ago 19)" > "$d/.panes"
  dk-msg --ack 2> err; [ ! -s err ]
  late; run dk-wave-close --agent nobody; [ "$status" -eq 1 ]
}
@test "AC10 門檻照設定、0 關閉；各管各的" {
  late; echo 'DK_REVIEW_TIMEOUT_MIN="0"' >> "$DK_ROOT/settings.env"; dk-msg --ack 2> err; refute_grep reviewer-a err; grep -q login-backend err
  echo 'DK_WAVE_TIMEOUT_MIN="0"' >> "$DK_ROOT/settings.env"; dk-msg --ack 2> err; [ ! -s err ]
}
@test "AC10 一次指令只印一次：裡面再叫別的 dk-* 不重印" {
  late; mkdir -p "$d/waves"; echo diff > "$d/waves/1.diff"; dk-review --kinds "claude claude" > out 2> err
  [ "$(grep -c '超時提醒.*login-backend' err)" -eq 1 ]
}
@test "AC10 已交件、員工自己跑、多窗格、顧問都不印；重新指派後重新起算" {
  late; for s in backend qa reviewer-a; do echo 'status: done' > "$d/state/$s.md"; done; dk-msg --ack 2> err; [ ! -s err ]
  rm "$d"/state/*.md; DK_AGENT=login-qa dk-msg --ack 2> err; [ ! -s err ]; DK_CHORE_FILE=/x dk-wave-close --agent nobody 2> err || true; refute_grep 超時提醒 err
  dk-msg backend "[TASK] 再來" >/dev/null 2>&1; dk-msg --ack 2> err; refute_grep login-backend err; grep -q login-qa err
  printf 'login-pm subagent %s dev 0 0\n' "$(ago 99)" > "$d/.panes"; dk-msg --ack 2> err; [ ! -s err ]
  late; sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="panes"/' "$d/.task.env"; load_task 2> err; [ ! -s err ]   # 多窗格的 dk-* 要 herdr，這裡只載任務
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; load_task 2> err; grep -q 超時提醒 err
}
@test "AC10 重新指派後留著上一輪的 done 不算交件" {
  late; echo 'status: done' > "$d/state/reviewer-a.md"; dk-msg reviewer-a "[TASK] 複看" >/dev/null 2>&1; late
  dk-msg --ack 2> err; grep -q login-reviewer-a err
}
@test "AC10 dk_overdue_line：剛好到上限不印、過了才印；0、空、不是數字都安靜回 0" {
  . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/workers.sh"; set -e
  dk_overdue_line a "$(ago 11)" 10 2> err; [ "$(wc -l < err)" -eq 1 ]
  { dk_overdue_line a "$(ago 9)" 10; dk_overdue_line a "$(ago 99)" 0; dk_overdue_line a "" 10; dk_overdue_line a x 10; dk_overdue_line a 1 ""; } 2> err; [ ! -s err ]
}

# ── 多 repo 的測試指令：輕量雜務只認專案那份設定，其他雜務照舊（reviewer-a Important 1）──────────────
local_only() { # 乾淨的多 repo 專案；shared 的測試指令只寫在這台的 settings.local.env
  teardown_project; setup_project; setup_multirepo
  echo 'DK_TEST_CMD="true"' >> "$DK_ROOT/settings.env"; echo "DK_TEST_CMD_shared=\"touch $PROJECT/local-ran\"" > "$DK_ROOT/settings.local.env"
}
@test "AC1b 多 repo：只有本機有的測試指令，--light 不派（先前已載入、已 export 都一樣）" {
  local_only
  run dk-chore frontend "fix" --light --files x.txt --repo shared; [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *DK_TEST_CMD_shared* ]]; [ -z "$(git -C "$REPO_SHARED" branch --list 'chore/*')" ]
  export DK_TEST_CMD_shared="true"; run dk-chore frontend "fix" --light --files x.txt --repo shared; [ "$status" -eq 1 ]
}
@test "多 repo：不帶 --light 的 --code --repo 收尾照舊跑只有本機有的測試指令，紅了 exit 7" {
  local_only; echo "DK_TEST_CMD_shared=\"touch $PROJECT/local-ran; false\"" > "$DK_ROOT/settings.local.env"; dk-chore frontend "fix" --code --repo shared >/dev/null
  w=$(git -C "$REPO_SHARED" worktree list --porcelain | sed -n 's/^worktree //p' | tail -1); [ "$w" != "$REPO_SHARED" ]
  echo x > "$w/x.txt"; git -C "$w" add x.txt; git -C "$w" -c user.name=t -c user.email=t@t commit -qm x
  mkdir -p "$DK_ROOT/tasks/_chores"; echo "2026-09-12T10:00 chore-frontend-1 -> wB:p1 [DONE] 好了" >> "$DK_ROOT/tasks/_chores/messages.log"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 7 ] || { echo "$output"; false; }
  [ -e "$PROJECT/local-ran" ]; [ ! -f "$REPO_SHARED/x.txt" ]
  echo 'DK_TEST_CMD_shared="true"' > "$DK_ROOT/settings.local.env"; run dk-chore-close chore-frontend-1; [ "$status" -eq 0 ]; [ -f "$REPO_SHARED/x.txt" ]
}
@test "多 repo：輕量雜務收尾時測試指令只剩本機那條 → 不跑、不合併" {
  local_only; echo 'DK_TEST_CMD_shared="true"' >> "$DK_ROOT/settings.env"; a=chore-frontend-1
  dk-chore frontend "fix" --light --files x.txt --repo shared >/dev/null; w="$PROJECT/.worktrees/chore-fix"
  echo x > "$w/x.txt"; git -C "$w" add x.txt; git -C "$w" commit -qm x; log="$DK_ROOT/tasks/_chores/messages.log"
  echo "2026-09-12T10:00 $a -> wB:p1 [DONE] 好了" >> "$log"; dk-chore --review "$a" >/dev/null
  printf '## 必改\n無\n## 結論\n必改 0 條\n' > "$DK_ROOT/.sessions/light/$a/r1.report.md"; echo "2026-09-12T10:00 $a-rv -> wB:p1 [DONE] 好了" >> "$log"
  sed -i '/^DK_TEST_CMD_shared/d' "$DK_ROOT/settings.env"; run dk-chore-close "$a"; [ "$status" -eq 1 ] || { echo "$output"; false; }
  [ ! -e "$PROJECT/local-ran" ]; [[ "$output" == *DK_TEST_CMD_shared* ]]; [ ! -f "$REPO_SHARED/x.txt" ]; [ -d "$w" ]
}
@test "dk_light_settings：清掉舊的 DK_TEST_CMD_*，專案那份與 DK_SETUP_CMD_* 照舊；不帶旗標不清；set -u 下沒有這類鍵也能跑" {
  local_only; echo 'DK_TEST_CMD_api="proj"' >> "$DK_ROOT/settings.env"; echo 'DK_SETUP_CMD_shared="deps"' >> "$DK_ROOT/settings.local.env"
  cat > s.sh <<'S'
set -euo pipefail
. "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/light.sh"
export DK_TEST_CMD_gone=old
dk_settings; echo "1 ${DK_TEST_CMD_gone-無} ${DK_TEST_CMD_api-無} ${DK_SETUP_CMD_shared-無}"; [ -n "$DK_TEST_CMD_shared" ]
dk_light_settings; echo "2 ${DK_TEST_CMD_gone-無} ${DK_TEST_CMD_api-無} ${DK_SETUP_CMD_shared-無} ${DK_TEST_CMD_shared-無}"
sed -i '/^DK_TEST_CMD_/d' "$DK_ROOT/settings.env"; dk_light_settings; dk_light_settings; echo "3 ${DK_TEST_CMD_api-無}"
S
  run bash s.sh; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$output" = $'1 old proj deps\n2 無 proj deps 無\n3 無' ] || { echo "$output"; false; }
}
