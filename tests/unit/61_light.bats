load ../helpers
# 輕量雜務（dk-chore --light）：1 位做、1 位審、測試綠才合併。
A=chore-frontend-1
setup() {
  setup_project; P="$PROJECT"; WT="$P/.worktrees/chore-fix"; REC="$DK_ROOT/.sessions/chores/$A"
  LD="$DK_ROOT/.sessions/light/$A"; LOG="$DK_ROOT/tasks/_chores/messages.log"
  { echo 'DK_TEST_CMD="true"'; echo 'DK_RISK_PATHS="danger/** .dkbo/bin/dk-ship"'; } >> "$DK_ROOT/settings.env"
  # 夾具會帶進本倉進版控的紀錄：雜務的先清掉，下面才能假設只有自己開的那幾件
  rm -r "$DK_ROOT/tasks/_chores"; mkdir "$DK_ROOT/tasks/_chores"; sed -i '/ | chore | /d' "$DK_ROOT/tasks/INDEX.md"
}
task_dirs() { find "$DK_ROOT/tasks" -mindepth 1 -maxdepth 1 -type d ! -name _chores | sort; }
teardown() { teardown_project; }
ok() { [ "$status" -eq 0 ] || { echo "exit $status：$output"; return 1; }; }
no() { [ "$status" -ne 0 ] || { echo "不該成功：$output"; return 1; }; }   # 被擋
says() { local w; for w in "$@"; do [[ "$output" == *"$w"* ]] || { echo "輸出缺「$w」：$output"; return 1; }; done; }
said() { mkdir -p "$(dirname "$LOG")"; echo "2026-09-12T10:00 $1 -> wB:p1 [DONE] ${2:-好了}" >> "$LOG"; }
light() { dk-chore frontend "fix" --light --files "src/** x.txt" "$@"; }
commit() { # 路徑 [內容]
  mkdir -p "$(dirname "$WT/$1")"; echo "${2:-x}" > "$WT/$1"; git -C "$WT" add -- "$1"; git -C "$WT" commit -q -m "add $1"
}
main_commit() { mkdir -p "$(dirname "$P/$1")"; echo "$2" > "$P/$1"; git -C "$P" add -- "$1"; git -C "$P" commit -q -m "main $1"; }
report() { # 輪 必改數
  local i=0
  { echo "## 必改"; [ "$2" != 0 ] || echo 無
    while [ "$i" -lt "$2" ]; do i=$((i+1)); echo "- src/a:$i 壞了"; echo "  - 細節"; done
    printf '\n## 建議\n- 改名\n\n## 結論\n必改 %s 條\n' "$2"; } > "$LD/r$1.report.md"
}
made() { light "$@" >/dev/null; commit x.txt; said "$A"; }           # 做完一次
reviewed() { dk-chore --review "$A" >/dev/null; report "$1" "$2"; said "$A-rv"; }   # 審完一輪
passed() { made; reviewed 1 0; }
untouched() { # 沒合併，人、worktree、分支、記錄檔都還在
  [ ! -f "$P/x.txt" ]; refute_grep '^pane close' "$HERDR_STUB_LOG"; [ -d "$WT" ]; [ -f "$REC" ]
  git -C "$P" rev-parse --verify -q chore/fix >/dev/null; grep -q '| fix | chore | working |' "$DK_ROOT/tasks/INDEX.md"
}
blocked() { run dk-chore-close "$A" "$@"; no; untouched; }
nothing_left() {
  [ -z "$(chore_files)" ]; [ ! -d "$P/.worktrees" ] || [ -z "$(ls "$P/.worktrees")" ]
  [ -z "$(ls "$DK_ROOT/.sessions/chores" 2>/dev/null)" ]; [ -z "$(ls "$DK_ROOT/.sessions/light" 2>/dev/null)" ]
  [ -z "$(git -C "$P" branch --list 'chore/*')" ]; refute_grep '^\(pane split\|tab create\|agent start\)' "$HERDR_STUB_LOG"
}
subs() { claude_host; no_herdr; }   # 子代理模式：沒有 herdr
stopped() { mkdir -p "$DK_ROOT/.sessions/subagents"; echo "stopped $1 1" > "$DK_ROOT/.sessions/subagents/$1"; }   # 同 hooks/dk-subagent-mark 寫的
emp() { # dev|review 指令 — 像真的子代理：先貼派工檔那段環境變數
  local e; e=$(grep '^export DK_ROOT=' "$LD/$1.dispatch.md")
  ( cd "$P"; env -u DK_ROOT bash -c "$e
\"\$DK_ROOT/bin/$2\" leader \"$3\"" )
}

# ── AC1、AC1b ────────────────────────────────────────────────────────────────
@test "AC1: 派一位 sonnet/medium，開 worktree，不建任務；檔案清單寫進派工檔" {
  before=$(task_dirs); run light; ok; [ -d "$WT" ]
  grep -q "^agent start $A --kind claude --pane wC:p2 -- --model sonnet --effort medium" "$HERDR_STUB_LOG"
  grep -qF 'src/** x.txt' "$LD/dev.dispatch.md"; grep -qF 'fix' "$LD/dev.dispatch.md"
  grep -q "^agent prompt $A 讀 $LD/dev.dispatch.md 並照做" "$HERDR_STUB_LOG"
  [ "$(task_dirs)" = "$before" ]   # 本倉自己的任務紀錄也在裡面，只比有沒有多
  grep -q '| fix | chore | working |' "$DK_ROOT/tasks/INDEX.md"
}
@test "AC1: --model／--effort 改做的人，--review-model／--review-effort 改審的人；codex 用它的 S 檔" {
  made --model opus --effort low --review-model haiku --review-effort high
  grep -q "^agent start $A .*--model opus --effort low" "$HERDR_STUB_LOG"
  run dk-chore --review "$A"; ok; grep -q "^agent start $A-rv --kind claude .*--model haiku --effort high" "$HERDR_STUB_LOG"
  want=$(. "$DK_ROOT/kinds/codex.sh"; tr ' ' '\n' <<< "$KIND_DEFAULT_TIERS" | sed -n 's/^S=//p')
  dk-chore frontend "other" --light --files x --kind codex >/dev/null
  grep -qx "spec=$want" "$DK_ROOT/.sessions/chores/chore-frontend-2"
}
@test "DK_PROFILE: 輕量路線跟著走，經濟版審的人也是 sonnet/medium" {
  echo 'DK_PROFILE="economy"' >> "$DK_ROOT/settings.env"; made; run dk-chore --review "$A"; ok
  grep -q "^agent start $A .*--model sonnet --effort medium" "$HERDR_STUB_LOG"; grep -q "^agent start $A-rv .*--model sonnet --effort medium" "$HERDR_STUB_LOG"
}
@test "AC1: 沒 --files、測試指令空的、角色是 reviewer、模型不合法 → exit 1 而且什麼都不留" {
  run dk-chore frontend "fix" --light; no; says --files; nothing_left
  run dk-chore frontend "fix" --light --files " "; no; nothing_left
  run dk-chore reviewer "fix" --light --files x; no; says reviewer; nothing_left
  run light --model nope; no; nothing_left
  run light --review-effort nope; no; nothing_left
  echo 'DK_TEST_CMD=" "' >> "$DK_ROOT/settings.env"; run light; no; says DK_TEST_CMD; nothing_left
}
@test "AC1b: 不能跟 --tier、--cwd 併用；--code 併用沒差；輕量旗標沒有 --light 就拒絕；測試指令只認專案那份" {
  for a in "--tier S" "--cwd /tmp"; do run light $a; no; nothing_left; done
  run dk-chore frontend "fix" --code --files x; no; says --light; nothing_left
  echo 'DK_TEST_CMD=""' >> "$DK_ROOT/settings.env"; echo 'DK_TEST_CMD="true"' > "$DK_ROOT/settings.local.env"
  run light; no; nothing_left
  echo 'DK_TEST_CMD="true"' >> "$DK_ROOT/settings.env"; run light --code; ok
}
@test "AC1: 多 repo 用那個 repo 的測試指令" {
  setup_multirepo; run light; no; says --repo; run light --repo shared; no; says DK_TEST_CMD_shared; nothing_left
  run light --repo api; ok; [ "$(git -C "$REPO_API" branch --list chore/fix | wc -l)" -eq 1 ]
}

# ── AC2 走完整條 ─────────────────────────────────────────────────────────────
@test "AC2: 多窗格 — 派工、審查、退修、複看、收尾合併，留紀錄" {
  made; run dk-chore --review "$A"; ok
  split=$(grep '^pane split' "$HERDR_STUB_LOG" | tail -1); [[ "$split" == *"--env DK_ISOLATED=1"* && "$split" == *"--env DK_AGENT=$A-rv"* ]]
  report 1 2; said "$A-rv" "必改 2 條"; blocked; says "必改 2 條" --fix
  run dk-chore --fix "$A" "修那兩條"; ok; grep "^agent prompt $A " "$HERDR_STUB_LOG" | tail -1 | grep -F '修那兩條' | grep -qF "$LD/r1.report.md"
  commit src/b; said "$A" "根因是 b"; run dk-chore --review "$A"; ok
  [ "$(grep -c "^agent start $A-rv " "$HERDR_STUB_LOG")" -eq 1 ]   # 同一位複看
  grep "^agent prompt $A-rv " "$HERDR_STUB_LOG" | tail -1 | grep -qF "r2.report.md"
  report 2 0; said "$A-rv"; run dk-chore-close "$A"; ok; says merged 輕量
  [ -f "$P/x.txt" ]; [ ! -d "$WT" ]; [ ! -e "$REC" ]; [ ! -e "$LD" ]; [ "$(grep -c '^pane close' "$HERDR_STUB_LOG")" -eq 2 ]
  f=$(chore_files); for w in "$A（claude sonnet/medium）" "$A-rv（claude opus/medium）" '第 1 輪 2 條' '第 2 輪 0 條' '換人：沒有' '測試：綠' '結果：merged'; do
    grep -qF "$w" "$f" || { echo "紀錄缺 $w"; cat "$f"; false; }; done
  grep '| fix | chore | done |' "$DK_ROOT/tasks/INDEX.md" | grep -F 輕量 | grep -qF '必改 2→0'
}
@test "AC2: 子代理 — 沒有 herdr 也走得完整條" {
  subs; run light --workers subagents; ok
  says 'subagent_type: dkbo-worker' 'model: sonnet' 'effort: medium' "prompt: 讀 $LD/dev.dispatch.md 並照做" "dk-chore --agent-id $A <agentId>"
  run dk-chore --agent-id "$A" id-dev; ok; commit x.txt; run emp dev dk-msg "[DONE] 好了"; ok
  run dk-chore --review "$A"; ok; says 'subagent_type: dkbo-worker' "prompt: 讀 $LD/review.dispatch.md 並照做" "--agent-id $A-rv <agentId>"
  dk-chore --agent-id "$A-rv" id-rv; run emp review dk-msg "[DONE] 沒寫報告"; no
  report 1 1; run emp review dk-msg "[DONE] 必改 1 條"; ok
  stopped id-dev; stopped id-rv   # 真的子代理交件後會停下，hook 留標記
  run dk-chore --fix "$A" "修掉"; ok; says 'to: id-dev' 修掉 "$LD/r1.report.md"
  commit src/b; emp dev dk-msg "[DONE] 修了"; run dk-chore --review "$A"; ok; says 'to: id-rv' r2.report.md; [[ "$output" != *subagent_type* ]]
  report 2 0; emp review dk-msg "[DONE] 必改 0 條"; stopped id-dev; stopped id-rv
  run dk-chore-close "$A"; ok; [ -f "$P/x.txt" ]; [ ! -d "$WT" ]; [ -z "$(stub_calls)" ]
}
@test "AC2: 子代理只收 claude；DK_WORKERS 當預設；前置不齊就擋" {
  subs; echo 'DK_WORKERS="subagents"' >> "$DK_ROOT/settings.env"
  run light --kind codex; no; says claude; nothing_left; run light --review-kind codex; no; nothing_left
  CLAUDECODE= run light; no; nothing_left; run light --workers nope; no; nothing_left
  run light; ok; says 'subagent_type: dkbo-worker'; grep -qx 'workers=subagents' "$REC"
}

@test "auto: 輕量雜務在 herdr 裡用多窗格，不在就用子代理；寫死 panes 又不在 herdr 就說出路" {
  claude_host; echo 'DK_WORKERS="auto"' >> "$DK_ROOT/settings.env"
  run light; ok; grep -qx 'workers=panes' "$REC"
  no_herdr; run light --workers panes; no; says 'DK_WORKERS="auto"'
  run dk-chore frontend "other" --light --files y; ok; says 'subagent_type: dkbo-worker'
  grep -qx 'workers=subagents' "$DK_ROOT/.sessions/chores/chore-frontend-2"
}

# ── AC3、AC4 ─────────────────────────────────────────────────────────────────
@test "AC3: 沒回 [DONE]、worktree 不乾淨、沒有 commit、不是輕量雜務 → 不派審查" {
  noreview() { run dk-chore --review "$A"; no; refute_grep "^agent start $A-rv" "$HERDR_STUB_LOG"; }
  light >/dev/null; noreview; says '[DONE]'; said "$A"; noreview; says commit
  commit x.txt; echo y > "$WT/y"; noreview; says "$WT"; rm "$WT/y"; run dk-chore --review "$A"; ok
  dk-chore frontend "plain" --code >/dev/null; run dk-chore --review chore-frontend-2; no; says 輕量
}
@test "AC3: 差異包綁當下的 commit；上一輪沒交不能再派；換人要 --handoff" {
  made; dk-chore --review "$A" >/dev/null; sha=$(git -C "$WT" rev-parse HEAD); grep -qx "rsha=$sha" "$REC"; grep -qF '+x' "$LD/r1.diff"
  run dk-chore --review "$A"; no; says "$A-rv"
  run dk-chore --review "$A" --handoff "他卡住了"; ok; [ "$(grep -c "^agent start $A-rv " "$HERDR_STUB_LOG")" -eq 2 ]
  report 2 0; said "$A-rv"; run dk-chore-close "$A"; ok; grep -F '換人：' "$(chore_files)" | grep -qF 他卡住了
}
@test "AC4: --fix 之後沒有新的 [DONE] 不能審；做的人換人要 --handoff；提示沒送到就當沒派過" {
  made; reviewed 1 1; dk-chore --fix "$A" "修" >/dev/null; run dk-chore --review "$A"; no; says '[DONE]'
  run dk-chore --fix "$A" "再修"; no
  run dk-chore --fix "$A" "接手修" --handoff "上下文滿了"; ok; [ "$(grep -c "^agent start $A " "$HERDR_STUB_LOG")" -eq 2 ]
  grep -qF 上下文滿了 "$LD/dev.dispatch.md"; grep -qF 接手修 "$LD/dev.dispatch.md"; [ -d "$WT" ]
  commit src/b; said "$A"; run dk-chore --review "$A"; ok; report 2 1; said "$A-rv"; cp "$REC" "$P/rec"
  HERDR_STUB_FAIL="agent prompt" run dk-chore --fix "$A" "x"; no; diff <(sort "$REC") <(sort "$P/rec")
}

# ── AC5 逐條擋 ───────────────────────────────────────────────────────────────
@test "AC5: 沒審過、審查員沒回 [DONE]、報告沒寫、結論與清單不符 → 都不合併" {
  made; blocked; says --review
  dk-chore --review "$A" >/dev/null; report 1 0; blocked; says "$A-rv"
  said "$A-rv"; rm "$LD/r1.report.md"; blocked
  bad() { printf "$1" > "$LD/r1.report.md"; blocked || { echo "這份報告不該過：$1"; false; }; }
  bad '## 必改\n無\n## 結論\n'
  bad '## 必改\n- a\n## 結論\n必改 0 條\n'
  bad '## 必改\n1. a\n## 結論\n必改 0 條\n'
  bad '## 必改\n無\n## 結論\n必改 0 條\n## 結論\n必改 1 條\n'
  bad '## 必改\n無\n## 結論\n大致必改 0 條\n'
  bad '## 結論\n必改 0 條\n'
  bad '## 必改\n- a\n- b\n## 結論\n必改 1 條\n'
  report 1 0; run dk-chore-close "$A"; ok
}
@test "AC5: 審後又 commit、沿用上一輪的報告 → 不合併" {
  passed; commit src/late; blocked; says 審過
  dk-chore --fix "$A" "x" >/dev/null; said "$A"; dk-chore --review "$A" >/dev/null; said "$A-rv"; blocked; says r2.report.md
}
@test "AC5: 同名的上一件雜務留下的報告與 [DONE] 不算數" {
  mkdir -p "$LD"; report 1 0; said "$A"; said "$A-rv"
  light >/dev/null; [ ! -e "$LD/r1.report.md" ]; commit x.txt; blocked; run dk-chore --review "$A"; no
  said "$A"; dk-chore --review "$A" >/dev/null; blocked; report 1 0; blocked; said "$A-rv"; run dk-chore-close "$A"; ok
}
@test "AC5: 測試紅 → exit 7，叫人 --fix 或走完整流程；測試指令變空、--skip-tests 都不合併" {
  passed; echo 'DK_TEST_CMD="echo boom; false"' >> "$DK_ROOT/settings.env"
  run dk-chore-close "$A"; [ "$status" -eq 7 ]; untouched; says boom --fix /dkbo-plan
  blocked --skip-tests "急"; says --skip-tests
  echo 'DK_TEST_CMD=""' >> "$DK_ROOT/settings.env"; blocked; says DK_TEST_CMD
}
@test "AC5: 分支沒有 commit → 不合併" {
  light >/dev/null; said "$A"; blocked
  sha=$(git -C "$WT" rev-parse HEAD); { echo round=1; echo "rsha=$sha"; echo rline=0; echo rat=1; } >> "$REC"; report 1 0; said "$A-rv"; blocked; says commit
}
@test "AC5: 記錄檔不見 → 只准 --abandon" {
  passed; f=$(chore_files); sed -i 's/^status: working/status: done/' "$f"; cp "$REC" "$P/rec"; rm "$REC"
  run dk-chore-close "$A"; no; says --abandon; [ -d "$WT" ]; [ ! -f "$P/x.txt" ]; git -C "$P" rev-parse --verify -q chore/fix
  sed -i '/^輕量/d' "$f"; run dk-chore-close "$A"; no; [ ! -f "$P/x.txt" ]; [ -d "$WT" ]   # 員工改掉那一行也一樣
  run dk-chore-close "$A" --abandon; ok; [ ! -d "$WT" ]; [ ! -f "$P/x.txt" ]
}
@test "AC5: 腳本乾淨接進主分支照樣合併；測試紅之後重跑也認得；員工自己接的要重審" {
  passed; main_commit m.txt 1; echo 'DK_TEST_CMD="test -f m.txt && false"' >> "$DK_ROOT/settings.env"
  run dk-chore-close "$A"; [ "$status" -eq 7 ]; [ -f "$WT/m.txt" ]
  echo 'DK_TEST_CMD="test -f m.txt"' >> "$DK_ROOT/settings.env"
  main_commit n.txt 1; cp "$REC" "$P/rec"; git -C "$WT" merge -q --no-edit main; blocked; says 審過
  git -C "$WT" reset -q --hard HEAD~1; run dk-chore-close "$A"; ok; [ -f "$P/x.txt" ]
}
@test "AC5: 接主分支衝突 → exit 3，解完要重審" {
  passed; main_commit x.txt other; run dk-chore-close "$A"; [ "$status" -eq 3 ]; says --fix; [ -d "$WT" ]
  dk-chore --fix "$A" "解衝突" >/dev/null; git -C "$WT" merge -q main || true; echo both > "$WT/x.txt"; git -C "$WT" add x.txt; git -C "$WT" commit -q -m m
  said "$A"; run dk-chore-close "$A"; no; says 審過; reviewed 2 0; run dk-chore-close "$A"; ok; grep -qx both "$P/x.txt"
}
@test "AC5: 測試期間又 commit → 不合併" {
  passed; echo "DK_TEST_CMD=\"echo z > z; git add z; git commit -q -m z\"" >> "$DK_ROOT/settings.env"; blocked
}

# ── AC6 危險路徑 ─────────────────────────────────────────────────────────────
@test "AC6: 開頭 --files 命中或可能重疊 → exit 1、不開 worktree、說走 /dkbo-plan" {
  main_commit danger/a.sh 1
  for f in danger/a.sh ./danger/a.sh danger danger/ 'dang*' 'src/x danger/new' '**' '*' '.dkbo/bin/*' '.dkbo/**' .dkbo/bin '.dkbo/bin/dk-sh?p' '.dkbo/bin/[d]k-ship' '**/dk-ship' 'src/{a,b}' '../x' "$P/danger/a.sh"; do
    run dk-chore frontend "fix" --light --files "$f"; no || { echo "沒擋：$f"; false; }; nothing_left
  done
  run dk-chore frontend "fix" --light --files 'danger/a.sh'; says /dkbo-plan danger/a.sh
  run dk-chore frontend "fix" --light --files 'src/** .dkbo/bin/dk-shop tests/*.bats dangerous.txt'; ok
  echo 'DK_RISK_PATHS="**/secret.yml"' >> "$DK_ROOT/settings.env"   # 具體檔名不受 **/ 樣式牽連，寬 glob 判不出來就擋
  run dk-chore frontend "a" --light --files 'src/a.sh'; ok; run dk-chore frontend "b" --light --files 'src/**'; no
}
@test "AC6: 開頭沒報、做到一半才碰 → --review 擋" {
  light >/dev/null; commit danger/b; said "$A"; run dk-chore --review "$A"; no; says /dkbo-plan danger/b; refute_grep "^agent start $A-rv" "$HERDR_STUB_LOG"
}
@test "AC6: 收尾再判一次，--allow-risk 也不放行；其他危險類別照舊規矩" {
  passed; echo 'DK_RISK_PATHS="x.*"' >> "$DK_ROOT/settings.env"; blocked; says /dkbo-plan DK_RISK_PATHS x.txt; blocked --allow-risk "合了吧"; says /dkbo-plan DK_RISK_PATHS
  echo 'DK_RISK_PATHS=""' >> "$DK_ROOT/settings.env"
  dk-chore --fix "$A" lock >/dev/null; commit src/run.sh 'flock 9'; said "$A"; reviewed 2 0
  blocked; says 併發與鎖; run dk-chore-close "$A" --allow-risk "合了吧"; ok
}
@test "AC6: 改到 --files 以外的檔只提醒並記進紀錄" {
  light >/dev/null; commit x.txt; commit other/o; said "$A"; run dk-chore --review "$A"; ok; says other/o
  report 1 0; said "$A-rv"; run dk-chore-close "$A"; ok; grep -F 範圍外 "$(chore_files)" | grep -qF other/o
}

# ── AC7、AC7b ────────────────────────────────────────────────────────────────
@test "AC7: 員工不能跑輕量指令，也不能收尾輕量雜務" {
  DK_AGENT=x run light; no; says 員工; DK_CHORE_FILE=x run light; no; nothing_left; passed
  for v in DK_AGENT DK_CHORE_FILE; do
    for c in "--review $A" "--fix $A x" "--agent-id $A id"; do run env $v=x dk-chore $c; no; says 員工; done
    for c in "$A" "$A --abandon" "$A --stopped"; do run env $v=x dk-chore-close $c; no; says 員工; untouched; done
  done
}
@test "AC7b: 沒有停下標記 → 印要停的 id、什麼都不動；有標記或 --stopped 才放行" {
  subs; light --workers subagents >/dev/null; dk-chore --agent-id "$A" id-dev; commit x.txt; said "$A"
  dk-chore --review "$A" >/dev/null; dk-chore --agent-id "$A-rv" id-rv; report 1 0; said "$A-rv"
  blocked; says TaskStop id-dev id-rv; stopped id-dev; blocked; says id-rv; [[ "$output" != *id-dev* ]]
  blocked --abandon; says id-rv; stopped id-rv; run dk-chore-close "$A"; ok
}
@test "AC7b: 有舊標記但 --fix 之後沒回 [DONE] → --abandon 與 --handoff 都擋，帶 --stopped 放行" {
  subs; light --workers subagents >/dev/null; dk-chore --agent-id "$A" id-dev; stopped id-dev; commit x.txt; said "$A"
  dk-chore --review "$A" >/dev/null; report 1 1; said "$A-rv"; dk-chore --fix "$A" "修" >/dev/null
  blocked --abandon; says id-dev; run dk-chore --fix "$A" "修" --handoff "卡住"; no; says TaskStop id-dev; untouched
  run dk-chore --review "$A" --handoff "卡住"; no
  run dk-chore --fix "$A" "修" --handoff "卡住" --stopped; ok; says 'subagent_type: dkbo-worker'; refute_grep '^wid=id-dev' "$REC"
  blocked --abandon; says "$A"; run dk-chore-close "$A" --abandon --stopped; ok; [ ! -d "$WT" ]
}
@test "AC7b: 審查員還在跑時不能換掉他" {
  subs; light --workers subagents >/dev/null; dk-chore --agent-id "$A" id-dev; commit x.txt; said "$A"
  dk-chore --review "$A" >/dev/null; dk-chore --agent-id "$A-rv" id-rv; stopped id-rv
  run dk-chore --review "$A" --handoff "太久"; no; says TaskStop id-rv; run dk-chore --review "$A" --handoff "太久" --stopped; ok; says subagent_type
}

# ── AC8、AC10、守望 ──────────────────────────────────────────────────────────
@test "AC8: --abandon 也留紀錄，INDEX 備註有輕量與必改數" {
  made; reviewed 1 3; run dk-chore-close "$A" --abandon; ok; [ ! -d "$WT" ]; [ ! -e "$LD" ]
  f=$(chore_files); for w in "$A（claude" '第 1 輪 3 條' '測試：沒跑' '結果：abandoned'; do grep -qF "$w" "$f"; done
  grep '| fix | chore | abandoned |' "$DK_ROOT/tasks/INDEX.md" | grep -F 輕量 | grep -qF '必改 3'
}
@test "AC10: 子代理超時在 dk-chore／dk-chore-close 提醒領導，走 stderr；已交件、員工、上限 0 不印" {
  subs; light --workers subagents >/dev/null; sed -i 's/^wat=.*/wat=1/' "$REC"
  over() { dk-chore --agent-id "$A" i 2>&1 >/dev/null | grep -c "$A " || true; }
  [ "$(over)" -eq 1 ]; dk-chore-close "$A" 2>&1 >/dev/null | grep -q "$A "
  echo 'DK_WAVE_TIMEOUT_MIN="0"' >> "$DK_ROOT/settings.env"; [ "$(over)" -eq 0 ]
  echo 'DK_WAVE_TIMEOUT_MIN="60"' >> "$DK_ROOT/settings.env"; commit x.txt; said "$A"; [ "$(over)" -eq 0 ]
  dk-chore --review "$A" >/dev/null; sed -i 's/^rat=.*/rat=1/' "$REC"; dk-chore --agent-id "$A" i 2>&1 >/dev/null | grep -q "$A-rv "
}
@test "守望也看審查員卡審批" {
  made; dk-chore --review "$A" >/dev/null
  printf '{"result":{"agents":[{"name":"%s","agent_status":"idle"},{"name":"%s-rv","agent_status":"blocked"}]}}' "$A" "$A" > "$HERDR_STUB_RESPONSES/agent_list.json"
  sed -i 's/^KIND_BLOCK_GRACE_SEC=.*/KIND_BLOCK_GRACE_SEC=0/' "$DK_ROOT/kinds/claude.sh"
  DK_BLOCK_SEC=0 dk-watch --chores --once; DK_BLOCK_SEC=0 dk-watch --chores --once; grep -qF "[BLOCKED] $A-rv" "$LOG"
}

# ── 波 1 審查退回 ────────────────────────────────────────────────────────────
@test "I1: 記錄檔不見，INDEX 的路徑被收尾換成 <專案根>、~，員工又改寫、搬走雜務檔 → 仍只准 --abandon" {
  idx="$DK_ROOT/tasks/INDEX.md"
  light >/dev/null; commit x.txt; f=$(chore_files); cp "$REC" "$P/rec"; rm "$REC"; cp "$idx" "$P/idx"
  sed -i '/^輕量/d; s/^status: working/status: done/' "$f"
  stay() { run dk-chore-close "$A"; no; says --abandon; [ ! -f "$P/x.txt" ]; [ -d "$WT" ]; git -C "$P" rev-parse -q --verify chore/fix; }
  for to in '<專案根>' '~' '~/dev/shop'; do sed "s#$P#$to#" "$P/idx" > "$idx"; stay || { echo "沒擋：$to"; false; }; done
  g="$(dirname "$f")/renamed.md"; mv "$f" "$g"; stay; h="$DK_ROOT/tasks/_chores/root.md"; mv "$g" "$h"; stay
  echo '關閉：假的' >> "$h"; stay; sed -i '$d' "$h"
  run dk-chore-close "$A" --abandon; ok; [ ! -d "$WT" ]; [ ! -f "$P/x.txt" ]; refute_grep '| fix | chore | working |' "$idx"
}
@test "I1: 有別的輕量雜務在跑（記錄還在）時，真的舊雜務照常關" {
  light >/dev/null; mkdir -p "$DK_ROOT/tasks/_chores"
  printf '交代：old\n成員：chore-qa-9 (claude / S)\nbranch: -\nworkspace: -\npane: wC:p9\nstatus: done\n結果：ok\n' > "$DK_ROOT/tasks/_chores/old.md"
  echo '| 2026-09-01 | old | chore | working | x |' >> "$DK_ROOT/tasks/INDEX.md"; run dk-chore-close chore-qa-9; ok
}
@test "I2: 真的同時派 6 件同角色的子代理輕量雜務 → 名字、記錄、派工檔都不共用" {
  subs; for i in 1 2 3 4 5 6; do dk-chore frontend "job$i" --light --files "src/$i" --workers subagents > "$P/o$i" 2>&1 & done; wait
  for i in 1 2 3 4 5 6; do
    n=$(tail -1 "$P/o$i" | cut -d' ' -f1); grep -qx "instr=job$i" "$DK_ROOT/.sessions/chores/$n" || { cat "$P/o$i"; false; }
    grep -qx "job$i" "$DK_ROOT/.sessions/light/$n/dev.dispatch.md"
  done
  [ "$(ls "$DK_ROOT/.sessions/chores" | wc -l)" -eq 6 ]; [ -z "$(ls "$DK_ROOT/.sessions/light" | grep -v '^chore-frontend-[1-6]$')" ]
}
@test "I3: 真的同時改記錄 → 一個鍵都不掉；讀不到記錄回 1，不寫出空的" {
  subs; light --workers subagents >/dev/null; commit x.txt; said "$A"; dk-chore --review "$A" >/dev/null; n=$(wc -l < "$REC")
  for i in 1 2 3 4 5 6 7 8; do dk-chore --agent-id "$A" "d$i" & dk-chore --agent-id "$A-rv" "r$i" & done; wait
  grep -qx light=1 "$REC"; grep -q '^file=.' "$REC"; grep -q '^wid=d' "$REC"; grep -q '^rid=r' "$REC"; [ "$(wc -l < "$REC")" -eq $((n + 2)) ]
  [ "$(ls "$DK_ROOT/.sessions/chores")" = "$A" ]
  set_key() { bash -c 'set -euo pipefail; . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/light.sh"; dk_light_set "$@"' _ "$@"; }
  run set_key chore-frontend-9 wid x; no; [ ! -e "$DK_ROOT/.sessions/chores/chore-frontend-9" ]
  mkdir -p "$P/bad"; printf '#!/bin/sh\nexit 2\n' > "$P/bad/grep"; chmod +x "$P/bad/grep"; cp "$REC" "$P/rec"
  PATH="$P/bad:$PATH" run set_key "$A" wid zz; no; diff "$REC" "$P/rec"
}
@test "I2、I3: 死掉的行程留下的鎖會自己清掉；還活著的等不到就明講失敗、什麼都不寫" {
  subs; light --workers subagents >/dev/null; cp "$REC" "$P/rec"; bash -c 'echo $$' > "$P/dead"
  L="$DK_ROOT/.sessions/light"; cp "$P/dead" "$L/$A.lock"; cp "$P/dead" "$L/new.lock"
  run dk-chore --agent-id "$A" id1; ok; [ ! -e "$L/$A.lock" ]; run dk-chore frontend "two" --light --files x --workers subagents; ok; [ ! -e "$L/new.lock" ]
  cp "$REC" "$P/rec"; echo $$ > "$L/$A.lock"; echo $$ > "$L/new.lock"; export DK_LIGHT_LOCK_WAIT=1
  run dk-chore --agent-id "$A" id2; no; says "$L/$A.lock"; diff "$REC" "$P/rec"
  run dk-chore frontend "three" --light --files x --workers subagents; no; says "$L/new.lock"; [ ! -d "$P/.worktrees/chore-three" ]
}
@test "M2: [[:alpha:]] 這類寫法也看得出會碰到危險路徑" {
  for f in '.dkbo/bin/dk-shi[[:alpha:]]' '.dkbo/bin/dk-shi[!]x]'; do run dk-chore frontend "fix" --light --files "$f"; no; says /dkbo-plan; nothing_left; done
  echo 'DK_RISK_PATHS="src/[[:alpha:]].sh"' >> "$DK_ROOT/settings.env"; run dk-chore frontend "fix" --light --files src/a.sh; no
}
@test "M3: 記錄檔不見、多窗格 --abandon → 審查員的 pane 也關；找不到就提醒" {
  made; dk-chore --review "$A" >/dev/null; cp "$REC" "$P/rec"; rm "$REC"
  printf '{"result":{"agent":{"name":"%s-rv","pane_id":"wB:p77"}}}' "$A" > "$HERDR_STUB_RESPONSES/agent_get.$A-rv.json"
  run dk-chore-close "$A" --abandon; ok; grep -qx 'pane close wB:p77' "$HERDR_STUB_LOG"
  light >/dev/null; rm "$REC"; rm "$HERDR_STUB_RESPONSES/agent_get.$A-rv.json"; run dk-chore-close "$A" --abandon; ok; says "$A-rv"
}
@test "M4: 測試紅修好之後，複看又有必改 → --fix 不再附舊的測試 log" {
  passed; echo 'DK_TEST_CMD="false"' >> "$DK_ROOT/settings.env"; run dk-chore-close "$A"; [ "$status" -eq 7 ]
  dk-chore --fix "$A" one >/dev/null; grep "^agent prompt $A " "$HERDR_STUB_LOG" | tail -1 | grep -qF test.log
  commit src/b; said "$A"; reviewed 2 1; dk-chore --fix "$A" two >/dev/null; [ "$(grep "^agent prompt $A " "$HERDR_STUB_LOG" | tail -1 | grep -cF test.log)" -eq 0 ]
}

@test "Minor 1: 指派當下還沒停的人，之後的 [DONE] 分不出是哪一件的 → 一律當還在跑，直到換人或 --stopped" {
  subs; light --workers subagents >/dev/null; dk-chore --agent-id "$A" id-dev; commit x.txt
  run dk-chore --fix "$A" "早了"; no; says '[DONE]'   # 還沒交上一件，本來就不送
  said "$A"; dk-chore --review "$A" >/dev/null; dk-chore --agent-id "$A-rv" id-rv; report 1 1; said "$A-rv"
  dk-chore --fix "$A" "修" >/dev/null; said "$A" "補一句上一件的"; stopped id-dev   # 交過但還沒停；補的 [DONE] 是上一件的
  dk-chore --review "$A" >/dev/null; report 2 0; said "$A-rv"; stopped id-rv        # 審的人同樣還沒停就被叫去複看
  blocked; says TaskStop id-dev id-rv; blocked --abandon; says id-dev id-rv
  run dk-chore --review "$A" --handoff "換"; no; says id-rv; run dk-chore --fix "$A" "y" --handoff "換"; no; says id-dev
  dk-chore --fix "$A" "再修" >/dev/null; said "$A"; run dk-chore --fix "$A" "z" --handoff "換"; no; says id-dev   # 停著時再指派，記號也還在
  dk-chore --fix "$A" "z" --handoff "換" --stopped >/dev/null; dk-chore --agent-id "$A" id-dev2; said "$A"; stopped id-dev2
  blocked --abandon; says id-rv; [[ "$output" != *id-dev2* ]]
  run dk-chore-close "$A" --abandon --stopped; ok
}

@test "usage 列得出 --stopped；brain 篇不把 DK_TEST_CMD 說成完整測試" {
  run dk-chore-close; no; says '[--stopped]'; refute_grep -F '完整測試' "$DK_ROOT/skills/brain/SKILL.md"
}

herdr_locks() { # herdr 的第二個字 exit碼 — 對審查員跑到這一步時，記錄的鎖剛好被別人占住
  mkdir -p "$P/hl"; printf '#!/bin/bash\n[ "$1 $2 $3" != "agent %s %s-rv" ] || { echo %s > "%s/.sessions/light/%s.lock"; %s; }\nexec "%s" "$@"\n' \
    "$1" "$A" "$$" "$DK_ROOT" "$A" "$2" "$(command -v herdr)" > "$P/hl/herdr"; chmod +x "$P/hl/herdr"; export DK_LIGHT_LOCK_WAIT=1
}
@test "審查員起來了但記錄寫不進去 → 關掉剛開的 pane、講清楚沒派成，重跑就好" {
  made; herdr_locks start :; PATH="$P/hl:$PATH" run dk-chore --review "$A"; no; says '沒有派成' 'pane'
  [ "$(grep -c '^pane close' "$HERDR_STUB_LOG")" -eq 1 ]; grep -qx round=0 "$REC"; refute_grep '^r\(pane\|sha\|line\)=' "$REC"; refute_grep "^agent prompt $A-rv" "$HERDR_STUB_LOG"
  rm "$DK_ROOT/.sessions/light/$A.lock"; run dk-chore --review "$A"; ok
}
@test "送不到又換不回記錄 → 照樣印送不到，並說記錄寫成已指派、要用 --handoff" {
  made; reviewed 1 0; herdr_locks prompt 'exit 1'; PATH="$P/hl:$PATH" run dk-chore --review "$A"; no; says "送不到 $A-rv" '已指派' --handoff
}

# ── AC17a 文件 ───────────────────────────────────────────────────────────────
@test "AC17a: LEADER 與 brain 篇寫明小改預設走 --light" {
  L="$DK_ROOT/LEADER.md"; B="$DK_ROOT/skills/brain/SKILL.md"
  sec=$(awk '/^## /{s = /流程級別/} s' "$L"); for w in '`--light`' '不問人' '一兩行' '人指定不用審' '`DK_RISK_PATHS`' '/dkbo-plan'; do [[ "$sec" == *"$w"* ]] || { echo "LEADER 缺 $w"; false; }; done
  l=$(grep -F '判成小、沒撞' "$B"); for w in '--light --files' '直接派雜務' '不問人' '--repo <名>'; do [[ "$l" == *"$w"* ]] || { echo "brain 缺 $w"; false; }; done
  for w in '雜務固定用多窗格，輕量雜務（`--light`）除外' '一兩行' '人指定不用審' '`DK_RISK_PATHS`' 'dk-chore --review' 'dk-chore --fix' 'dk-chore --agent-id' '續用原本那位' '必改 0 條' '--stopped'; do grep -qF -- "$w" "$B" || { echo "brain 缺 $w"; false; }; done
  refute_grep -F '直接派雜務（`dk-chore <角色> --code`' "$B"
}
