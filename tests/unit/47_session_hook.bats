load ../helpers
# hooks/dk-session：dk-leader 起的 claude 領導的 SessionStart／Stop hook（恢復進度、清完接著做、太長時提醒）。
setup() {
  setup_project; d=$(fixture_task login 使用者登入); T=$(basename "$d")
  HOOK="$DK_ROOT/hooks/dk-session"
  export DK_SESSION_BOARD_SEC=20   # 1 核並跑時看板可能超過 1.5 秒；測退路的那條自己收緊
  export DK_SESSION_POKE_DELAY=0
}
teardown() {
  # 背景那一則先收乾淨再刪專案
  local i=0; while [ "$i" -lt 50 ] && pgrep -f "$PROJECT/.dkbo/hooks/dk-session" >/dev/null 2>&1; do sleep 0.1; i=$((i+1)); done
  teardown_project
}
start() { # SOURCE [SID] [EVENT 額外 JSON]
  jq -nc --arg s "$1" --arg id "${2:-sid-1}" '{hook_event_name:"SessionStart",source:$s,session_id:$id,transcript_path:"/nonexistent"}' | "$HOOK"
}
prompts() { grep -c '^agent prompt ' "$HERDR_STUB_LOG" || true; }
wait_for() { # 次數 — 等背景那一則送到（最多 5 秒）
  local i=0; while [ "$i" -lt 50 ]; do [ "$(prompts)" -ge "$1" ] && return 0; sleep 0.1; i=$((i+1)); done; return 1
}
settle() { local i=0; while [ "$i" -lt 50 ] && pgrep -f "$HOOK --poke" >/dev/null 2>&1; do sleep 0.1; i=$((i+1)); done; }
setkey() { # KEY VALUE — 蓋掉 settings.env 的一個鍵
  sed -i "/^$1=/d" "$DK_ROOT/settings.env"; printf '%s="%s"\n' "$1" "$2" >> "$DK_ROOT/settings.env"
}
transcript() { # TOKENS… — 每個數字一則 assistant，三個用量欄位相加等於它
  local n; TR="$PROJECT/tr.jsonl"; : > "$TR"
  for n in "$@"; do
    echo '{"type":"user","message":{"role":"user","content":"祕密內容 SECRET"}}' >> "$TR"
    jq -nc --argjson n "$n" '{type:"assistant",message:{role:"assistant",content:[{type:"text",text:"祕密內容 SECRET"}],usage:{input_tokens:3,cache_read_input_tokens:($n-1003),cache_creation_input_tokens:1000,output_tokens:777}}}' >> "$TR"
  done
}
stop() { # [SID]
  jq -nc --arg t "$TR" --arg id "${1:-sid-1}" '{hook_event_name:"Stop",session_id:$id,transcript_path:$t,stop_hook_active:false}' | "$HOOK"
}

@test "AC2: claude-leader.settings.json 把 dk-session 掛在 SessionStart 與 Stop，只有這兩個" {
  f="$DK_ROOT/hooks/claude-leader.settings.json"
  [ "$(jq -r '.hooks | keys | join(" ")' "$f")" = "SessionStart Stop" ]
  [ "$(jq -r '.hooks.SessionStart[0].hooks[0].command' "$f")" = '"$DK_ROOT"/hooks/dk-session' ]
  [ "$(jq -r '.hooks.Stop[0].hooks[0].command' "$f")" = '"$DK_ROOT"/hooks/dk-session' ]
  [ -x "$HOOK" ]
}

@test "AC2: clear、resume、compact 都補身分、兩份規範與 dk-resume 的看板" {
  for s in clear resume compact; do
    run start "$s" "sid-$s"; [ "$status" -eq 0 ]
    [[ "${lines[0]}" == *"$T"* && "${lines[0]}" == *"規劃領導"* ]] || { echo "$s: ${lines[0]}"; false; }
    [[ "$output" == *"$DK_ROOT/LEADER.md"* ]]; [[ "$output" == *"$DK_ROOT/skills/plan/SKILL.md"* ]]
    [[ "$output" == *"## 你是 leader-login"* ]]; [[ "$output" == *"## 本波"* ]]
  done
}
@test "AC2: 已交棒的任務是執行領導、讀 run 篇" {
  echo "2026-09-10T11:00 handoff run-leader pane wB:p1" >> "$d/process.md"
  run start resume; [ "$status" -eq 0 ]
  [[ "${lines[0]}" == *"執行領導"* ]]; [[ "$output" == *"$DK_ROOT/skills/run/SKILL.md"* ]]; [[ "$output" != *"skills/plan/SKILL.md"* ]]
}
@test "AC2: process 的自由文字提到交棒不算已交棒" {
  echo "2026-09-10T11:00 ruling: 之後才 handoff run-leader pane wB:p1 — x — y" >> "$d/process.md"
  run start resume; [[ "${lines[0]}" == *"規劃領導"* ]]
}
@test "AC2: 繼承來的 DK_TASK_DIR 不會讓它印成別的任務" {
  mkdir -p "$DK_ROOT/tasks/2026-01-01-other"
  DK_TASK_DIR="$DK_ROOT/tasks/2026-01-01-other" run start resume
  [[ "$output" == *"## 你是 leader-login"* ]]
}

quiet() { # 指令… — exit 0、stdout 與 stderr 都空
  "$@" > "$PROJECT/o" 2> "$PROJECT/e" || { echo "rc 非 0"; return 1; }
  [ ! -s "$PROJECT/o" ] && [ ! -s "$PROJECT/e" ] || { cat "$PROJECT/o" "$PROJECT/e"; return 1; }
}
raw() { printf '%s' "$1" | "$HOOK"; }
@test "AC2: startup、沒綁任務、已結案、不在 herdr、壞 JSON 都不印東西、exit 0" {
  quiet start startup
  quiet raw 'not json'; quiet raw ''; quiet raw '[]'; quiet raw '{"hook_event_name":"SessionStart","source":{"a":1}}'
  HERDR_ENV=0 quiet start clear
  HERDR_PANE_ID="" quiet start clear
  HERDR_PANE_ID=wB:p99 quiet start clear
  echo "../tasks/$T" > "$DK_ROOT/.sessions/wB:p1"; quiet start clear
  echo "$T" > "$DK_ROOT/.sessions/wB:p1"; rm -f "$d/.panes"; quiet start clear
  settle; [ "$(prompts)" -eq 0 ]
}

big_task() { # brief 12000 字元、裁定、未處理訊息、state 各有內容
  { echo "# 使用者登入"; for i in $(seq 1 300); do printf '第 %03d 行：%s\n' "$i" "登入登入登入登入登入登入登入登入登入登入登入登入登入登入登入登入登"; done; echo "BRIEF-TAIL"; } > "$d/brief.md"
  [ "$(LC_ALL=C.UTF-8 wc -m < "$d/brief.md")" -ge 12000 ]
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  echo "2026-09-10T11:01 wave-open 1 base abc1234 members frontend(M)" >> "$d/process.md"
  for i in 1 2 3; do echo "2026-09-10T11:0$i ruling: 裁定$i — 理由 — 低" >> "$d/process.md"; done
  echo "2026-09-10T10:03 login-qa -> leader-login [ESCALATE] 修一次未好" > "$d/messages.log"
  for a in a b c; do printf 'status: working-%s\nwave: 1\ncurrent: x\n' "$a" > "$d/state/dev-$a.md"; done
}
len() { printf '%s' "$1" | LC_ALL=C.UTF-8 wc -m; }
@test "AC2: brief 12000 字元 → 輸出 ≤9000，先縮 brief，本波、最後裁定、未處理訊息、各 state 的 status 都在" {
  big_task
  run start resume; [ "$status" -eq 0 ]; [ "$(len "$output")" -le 9000 ]
  [[ "$output" != *BRIEF-TAIL* ]]; [[ "$output" != *"第 001 行"* ]]
  [[ "$output" == *"$d/brief.md"*"先讀這份"* ]]
  [[ "$output" == *"wave: 1  base: abc1234"* ]]; [[ "$output" == *"ruling: 裁定3"* ]]; [[ "$output" == *"[ESCALATE] 修一次未好"* ]]
  for a in a b c; do [[ "$output" == *"dev-$a: status: working-$a"* ]]; done
}
@test "AC2: 縮掉 brief 仍超過 → 截其餘並寫明用 dk-resume 看全文，要保留的還在" {
  big_task
  x=$(printf '很長的字%.0s' $(seq 1 60))
  for i in $(seq 1 40); do echo "2026-09-10T12:00 ruling: 後$i $x — a — b" >> "$d/process.md"; done
  for i in $(seq 1 40); do echo "2026-09-10T12:01 login-qa -> leader-login [ESCALATE] 訊$i $x" >> "$d/messages.log"; done
  for i in $(seq 1 20); do printf 'status: working-%s\ncurrent: %s\nwave: 1\n' "$i" "$x" > "$d/state/more-$i.md"; done
  run start resume; [ "$status" -eq 0 ]; [ "$(len "$output")" -le 9000 ]
  [[ "$output" == *"dk-resume"*"看全文"* ]]
  [[ "$output" == *"wave: 1  base: abc1234"* ]]; [[ "$output" == *"ruling: 後40 "* ]]; [[ "$output" == *"[ESCALATE] 訊40 "* ]]
  for i in $(seq 1 20); do [[ "$output" == *"more-$i: status: working-$i"* ]] || { echo "少了 more-$i"; false; }; done
}
@test "AC2: 9000 的上限含結尾換行：剛好 9000 照印，多 1 個字元就截，硬截的那條路也不超過" {
  printf '#!/usr/bin/env bash\ncat "%s/board"\n' "$PROJECT" > "$DK_ROOT/bin/dk-resume"
  size() { start resume > "$PROJECT/o"; LC_ALL=C.UTF-8 wc -m < "$PROJECT/o"; }   # 不用 run：它會吃掉結尾換行
  fill() { printf '## 本波\n'; printf '%*s' "$1" '' | sed 's/ /字/g'; echo; }
  fill 1 > "$PROJECT/board"; base=$(size)
  fill $((9001 - base)) > "$PROJECT/board"; [ "$(size)" -eq 9000 ]; refute_grep '已截掉' "$PROJECT/o"
  fill $((9002 - base)) > "$PROJECT/board"; [ "$(size)" -le 9000 ]; grep -q '已截掉' "$PROJECT/o"
  { echo '## state 摘要'; for i in $(seq 1 300); do echo "dev-$i: status: 很長的狀態很長的狀態很長的狀態很長的狀態"; done; } > "$PROJECT/board"
  n=$(size); [ "$n" -le 9000 ]; [ "$n" -gt 8900 ]; grep -q '看全文' <<< "$(tail -1 "$PROJECT/o")"
}
@test "AC2: 看板來不及 → 只印身分、規範與「自己先跑 dk-resume」，2 秒內返回、不留子行程" {
  printf '#!/usr/bin/env bash\necho HALF\nsleep 31.7\n' > "$DK_ROOT/bin/dk-resume"
  unset DK_SESSION_BOARD_SEC
  a=$(date +%s); run start resume; b=$(date +%s)
  [ "$status" -eq 0 ]; [ $((b - a)) -le 3 ]   # 秒的邊界加上 1 核並跑的餘裕；上限本身是 1.5 秒
  [[ "$output" == *"規劃領導"* ]]; [[ "$output" == *"自己先跑"*"dk-resume"* ]]; [[ "$output" != *HALF* ]]
  refute pgrep -f 'sleep 31.7'
}
@test "AC2: dk-resume 失敗也走同一條退路，stderr 乾淨" {
  printf '#!/usr/bin/env bash\necho boom >&2\nexit 1\n' > "$DK_ROOT/bin/dk-resume"
  start resume > "$PROJECT/o" 2> "$PROJECT/e"
  [ ! -s "$PROJECT/e" ]; grep -q '自己先跑' "$PROJECT/o"; refute_grep boom "$PROJECT/o"
}

@test "AC3: clear 之後用 pane id 送一則接著做，先等它閒下來；同一次清除只送一則" {
  start clear sid-9 >/dev/null; start clear sid-9 >/dev/null
  wait_for 1; settle
  [ "$(prompts)" -eq 1 ]
  grep -qx 'agent prompt wB:p1 對話已清空，照剛才補上的進度接著做；沒有事可做就說明在等什麼，然後結束。' "$HERDR_STUB_LOG"
  w=$(grep -n '^agent wait wB:p1 .*--until idle' "$HERDR_STUB_LOG" | tail -1 | cut -d: -f1); p=$(grep -n '^agent prompt' "$HERDR_STUB_LOG" | cut -d: -f1)
  [ "$w" -lt "$p" ]
  start clear sid-10 >/dev/null; wait_for 2   # 下一次清除照送
}
@test "AC3: resume、compact 不送" {
  start resume >/dev/null; start compact >/dev/null; settle
  [ "$(prompts)" -eq 0 ]
}
@test "AC3: 送不到就放棄，記進 watch.log" {
  HERDR_STUB_FAIL="agent wait" start clear >/dev/null; settle
  [ "$(prompts)" -eq 0 ]; grep -q 'wB:p1' "$DK_ROOT/.sessions/$T.watch.log"
}
@test "AC3: 不繼承 hook 的 stdout：讀到 EOF 不必等背景那一則" {
  printf '#!/usr/bin/env bash\n[ "$1 $2" != "agent wait" ] || sleep 2\nexec "%s/tests/stub/herdr" "$@"\n' "$REPO_ROOT" > "$PROJECT/.dkbo/bin/herdr"; chmod +x "$PROJECT/.dkbo/bin/herdr"
  PATH="$PROJECT/.dkbo/bin:$PATH"
  out=$(start clear); [ -n "$out" ]
  [ "$(prompts)" -eq 0 ]          # 背景還在等，這裡已經拿到 EOF
  wait_for 1
}

@test "AC4: 達到門檻 → 只有 systemMessage，提醒先存檔再 /clear，發一則桌面通知，不洩內容" {
  setkey DK_CTX_WARN 150000; transcript 20000 163456
  run stop; [ "$status" -eq 0 ]
  [ "$(jq -r 'keys | join(" ")' <<< "$output")" = systemMessage ]
  [ "$(jq -r .systemMessage <<< "$output")" = "對話已約 163k token。先叫我把還沒寫下的裁定與進度存檔，再打 /clear，之後會自動接著做" ]
  i=0; until grep -q '^notification show' "$HERDR_STUB_LOG" || [ "$i" -ge 50 ]; do sleep 0.1; i=$((i+1)); done
  [ "$(grep -c '^notification show' "$HERDR_STUB_LOG")" -eq 1 ]
  refute_grep SECRET "$HERDR_STUB_LOG"; refute_grep -r SECRET "$DK_ROOT/.sessions"
}
@test "AC4: 沒綁任務或已結案 → 只報長度，不承諾接著做" {
  setkey DK_CTX_WARN 150000; transcript 163456
  rm -f "$DK_ROOT/.sessions/wB:p1"
  run stop s-a; [ "$(jq -r .systemMessage <<< "$output")" = "對話已約 163k token" ]
  echo "$T" > "$DK_ROOT/.sessions/wB:p1"; rm -f "$d/.panes"
  run stop s-b; [ "$(jq -r .systemMessage <<< "$output")" = "對話已約 163k token" ]
}
@test "AC4: 同一段對話只提醒一次，每多 100000 再一次；另一段對話重新算" {
  setkey DK_CTX_WARN 150000
  transcript 149999; quiet stop
  transcript 150000; run stop; [[ "$output" == *"150k"* ]]
  quiet stop; transcript 249999; quiet stop
  transcript 250000; run stop; [[ "$output" == *"250k"* ]]
  quiet stop
  run stop sid-2; [[ "$output" == *"250k"* ]]
}
@test "AC4: 0、空、非數字、沒有鍵、沒有 settings.env 都不提醒；繼承的同名環境變數不算" {
  transcript 900000; export DK_CTX_WARN=1000
  for v in 0 "" abc 15e4 -5; do setkey DK_CTX_WARN "$v"; quiet stop "s-$RANDOM"; done
  sed -i '/^DK_CTX_WARN=/d' "$DK_ROOT/settings.env"; quiet stop s-x
  rm -f "$DK_ROOT/settings.env"; quiet stop s-y
}
@test "AC4: 只看最後一則 assistant 的用量；子代理與沒有用量的不算；對話檔不在或是壞的就安靜" {
  setkey DK_CTX_WARN 150000
  transcript 400000 20000; quiet stop
  transcript 160000
  echo '{"type":"assistant","isSidechain":true,"message":{"usage":{"input_tokens":5}}}' >> "$TR"
  echo '{"type":"assistant","message":{"model":"<synthetic>","usage":{"input_tokens":0,"cache_read_input_tokens":0,"cache_creation_input_tokens":0}}}' >> "$TR"
  echo '{"type":"assist' >> "$TR"
  run stop; [[ "$output" == *"160k"* ]]
  TR=/nonexistent; quiet stop s-n
  TR="$PROJECT/bad"; printf 'garbage\n' > "$TR"; quiet stop s-m
}
@test "AC4: 大檔只讀尾端" {
  setkey DK_CTX_WARN 150000; transcript 160000; last=$(tail -1 "$TR")
  # 開頭是一段讀不得的洞：整檔讀進 jq 會慢到看得出來，讀尾端則不受影響
  truncate -s 3G "$PROJECT/huge" || skip "檔案系統不支援稀疏檔"
  printf '\n%s\n' "$last" >> "$PROJECT/huge"; TR="$PROJECT/huge"
  a=$(date +%s); run stop; b=$(date +%s)
  [[ "$output" == *"160k"* ]]; [ $((b - a)) -le 3 ]
}
@test "AC4: 奇怪的 session id 不會寫到 .sessions 之外" {
  setkey DK_CTX_WARN 150000; transcript 160000
  quiet stop '../../evil'; [ ! -e "$DK_ROOT/evil" ]
}

# --- BOSS（DK_BOSS=1 且從 <DK_WS>/.boss/ 起的 session）-------------------------------
boss_on() {
  unset CLAUDE_PROJECT_DIR
  export DK_BOSS=1 DK_WS="$PROJECT/ws"; B="$DK_WS/.boss"; mkdir -p "$B/state"
  printf '# 筆記\n記著：shop 先做\n' > "$B/notes.md"
  printf '#!/usr/bin/env bash\n[ "$*" = status ] || exit 9\necho "## shop"; echo "BOARD-END"\n' > "$DK_ROOT/bin/dk-boss"; chmod +x "$DK_ROOT/bin/dk-boss"
  cd "$B"
}
@test "boss AC2: clear、resume、compact 補身分、boss 篇、notes 與 status；不自動送接著做" {
  boss_on
  for s in clear resume compact; do
    run start "$s" "sid-$s"; [ "$status" -eq 0 ]
    [[ "${lines[0]}" == *"你是 BOSS"* ]]; [[ "$output" == *"$DK_ROOT/skills/boss/SKILL.md"* ]]
    [[ "$output" == *"記著：shop 先做"* ]]; [[ "$output" == *"BOARD-END"* ]]
    [[ "$output" != *領導（leader-* ]]
  done
  settle; [ "$(prompts)" -eq 0 ]; quiet start startup
}
@test "boss AC2: cwd 不在 .boss/ 或沒有 DK_BOSS 就照原本的任務領導；中途 cd 走了仍認得" {
  boss_on; cd "$PROJECT"
  run start resume; [[ "${lines[0]}" == *"規劃領導"* ]]
  CLAUDE_PROJECT_DIR="$B" run start resume; [[ "${lines[0]}" == *"你是 BOSS"* ]]
  cd "$B"; DK_BOSS="" run start resume; [[ "${lines[0]}" == *"規劃領導"* ]]
}
@test "boss AC2: notes 與看板都很長 → 合計 ≤9000，notes 留尾端、看板留頭尾並寫明怎麼看全文" {
  boss_on
  { echo NOTES-HEAD; for i in $(seq 1 600); do echo "第 $i 條很長的筆記很長的筆記"; done; echo NOTES-TAIL; } > "$B/notes.md"
  { echo 'echo BOARD-HEAD'; echo 'for i in $(seq 1 900); do echo "第 $i 行很長的看板很長的看板"; done; echo BOARD-END'; } > "$DK_ROOT/bin/dk-boss"
  sed -i '1i #!/usr/bin/env bash' "$DK_ROOT/bin/dk-boss"
  start resume > "$PROJECT/o"; n=$(LC_ALL=C.UTF-8 wc -m < "$PROJECT/o"); [ "$n" -le 9000 ]; [ "$n" -gt 8000 ]
  for w in NOTES-TAIL BOARD-HEAD BOARD-END 看全文; do grep -q "$w" "$PROJECT/o" || { echo "少了 $w"; false; }; done
  refute_grep NOTES-HEAD "$PROJECT/o"
}
@test "boss AC2: 看板來不及或失敗 → 叫它自己跑；沒有 notes 也不出錯" {
  boss_on; rm "$B/notes.md"
  printf '#!/usr/bin/env bash\necho HALF\nsleep 31.6\n' > "$DK_ROOT/bin/dk-boss"; unset DK_SESSION_BOARD_SEC
  a=$(date +%s); run start resume; b=$(date +%s); [ $((b - a)) -le 3 ]
  [[ "$output" == *"自己先跑 $DK_ROOT/bin/dk-boss status"* ]]; [[ "$output" != *HALF* ]]; refute pgrep -f 'sleep 31.6'
}
@test "boss AC2: 長度門檻固定 150000（不看 settings），訊息叫它記進 notes" {
  boss_on; setkey DK_CTX_WARN 0
  transcript 149999; quiet stop; transcript 163456
  run stop; [ "$(jq -r .systemMessage <<< "$output")" = "對話已約 163k token。先叫我把重點記進 notes，再打 /clear" ]
  quiet stop
}
@test "hostlocal: DK_CTX_WARN 認本機那份" {
  setkey DK_CTX_WARN 0; transcript 163456; echo 'DK_CTX_WARN="150000"   # 這台' > "$DK_ROOT/settings.local.env"
  run stop; [ "$status" -eq 0 ]; [[ "$output" == *163k* ]]
}
@test "subworker fix2: 子代理任務交棒後也是執行領導、讀 run 篇；自由文字提到不算" {
  echo "2026-09-10T11:00 ruling: handoff run-leader subagents" >> "$d/process.md"
  echo "2026-09-10T11:00 handoff run-leader subagents 之後再說" >> "$d/process.md"
  run start compact; [[ "${lines[0]}" == *"規劃領導"* ]]
  echo "2026-09-10T11:01 handoff run-leader subagents" >> "$d/process.md"
  run start compact sid-2; [ "$status" -eq 0 ]
  [[ "${lines[0]}" == *"執行領導"* ]]; [[ "$output" == *"skills/run/SKILL.md"* ]]; [[ "$output" != *"skills/plan/SKILL.md"* ]]
}
