load ../helpers
# 自動佇列（dk-queue）、規劃領導（dk-leader --queue）、自動過關卡①（dk-task-new --gate1 --auto）。
# 執行器是真的背景行程，輪詢間隔調到 0.2 秒；dk-pending 一律用真的腳本。
setup() {
  setup_project
  export HERDR_STUB_TAB_SEQ=1 DK_TAB_CLOSE_DELAY=0
  Q="$DK_ROOT/.sessions/queue"; REQ="$PROJECT/req.md"; printf '人要修 #1\n' > "$REQ"
}
teardown() {
  local p i=0
  p=$(cat "$DK_ROOT/.sessions/queue.pid" 2>/dev/null || true)
  if [ -n "$p" ]; then
    kill "$p" 2>/dev/null || true
    while [ "$i" -lt 30 ] && kill -0 "$p" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  fi
  teardown_project
}
until_ok() { # CMD… — 最多等 20 秒（每次 0.1 秒），逾時把佇列與 log 印出來
  local i=0
  while [ "$i" -lt 200 ]; do if "$@" >/dev/null 2>&1; then return 0; fi; sleep 0.1; i=$((i+1)); done
  echo "until_ok 逾時：$*" >&2; dk-queue >&2 || true; cat "$DK_ROOT/.sessions/queue.log" >&2 || true; return 1
}
st() { cat "$Q/$1/state"; }
is() { [ "$(st "$1")" = "$2" ]; }
runner_gone() { [ ! -f "$DK_ROOT/.sessions/queue.pid" ]; }
runner_up() { local p; p=$(cat "$DK_ROOT/.sessions/queue.pid" 2>/dev/null) && kill -0 "$p" 2>/dev/null; }
tdir() { echo "$DK_ROOT/tasks/$(date +%F)-$1"; }
qput() { mkdir -p "$Q/$1"; printf '%s\n' "$3" > "$Q/$1/$2"; }   # 直接擺一個狀態（不經執行器）
add() { dk-queue add "$1" "${2:-任務$1}" --from "$REQ"; }
plan() { # SHORT — 替身：規劃領導在自己的 pane 裡建任務
  HERDR_PANE_ID=$(cat "$Q/$1/pane") dk-task-new "$1" "$(cat "$Q/$1/display")" --from "$Q/$1/request.md" >/dev/null
}
ev() { echo "$(date +%Y-%m-%dT%H:%M) ${*:2}" >> "$(tdir "$1")/process.md"; }
launched() { grep -q "^agent prompt leader-$1 " "$HERDR_STUB_LOG"; }

# --- AC4：排入與查看 ---------------------------------------------------------------
@test "AC4: add 複製需求檔、list 列序號／短名／顯示名／狀態／原因與執行器狀態" {
  run dk-queue; [ "$status" -eq 0 ]; [[ "$output" == *"沒在跑"* && "$output" == *"佇列是空的"* ]]
  run add pay 金流; [ "$status" -eq 0 ]
  run add cart 購物車; [ "$status" -eq 0 ]
  cmp "$REQ" "$Q/pay/request.md"
  run dk-queue list; [ "$status" -eq 0 ]
  [[ "$output" == *"1. pay「金流」 queued — "* ]]; [[ "$output" == *"2. cart「購物車」 queued — "* ]]
}
@test "AC4: add 拒絕壞短名、壞顯示名、沒有需求檔、重複、已有任務，exit 2 且不寫入" {
  for bad in Pay 1pay abcdefghijklm ../x ''; do run dk-queue add "$bad" x --from "$REQ"; [ "$status" -eq 2 ]; done
  for bad in '' 'a"b' 'a$b' 'a`b' 'a\b' $'a\nb'; do run dk-queue add pay "$bad" --from "$REQ"; [ "$status" -eq 2 ]; done
  run dk-queue add pay x; [ "$status" -eq 2 ]
  run dk-queue add pay x --from "$PROJECT/nope"; [ "$status" -eq 2 ]
  : > "$PROJECT/empty"; run dk-queue add pay x --from "$PROJECT/empty"; [ "$status" -eq 2 ]
  refute test -d "$Q/pay"
  add pay; run add pay; [ "$status" -eq 2 ]; [[ "$output" == *"已在佇列"* ]]
  mkdir -p "$DK_ROOT/tasks/2026-01-01-old"; run add old; [ "$status" -eq 2 ]; [[ "$output" == *"已有任務"* ]]
}
@test "AC4: remove 只收 queued、held、stopped；不在佇列印一句 exit 0" {
  for s in queued held stopped; do add pay; qput pay state "$s"; run dk-queue remove pay; [ "$status" -eq 0 ]; refute test -d "$Q/pay"; done
  for s in running merged; do add "x$s"; qput "x$s" state "$s"; run dk-queue remove "x$s"; [ "$status" -eq 2 ]; [ -d "$Q/x$s" ]; done
  run dk-queue remove pay; [ "$status" -eq 0 ]; [[ "$output" == *"不在佇列"* ]]
  run dk-queue remove ../../tasks; [ "$status" -eq 2 ]; [ -d "$DK_ROOT/tasks" ]
}
@test "AC4: 員工 pane 不能 add／remove／start／resume／stop；list 可以，而且不改任何狀態" {
  add pay; export DK_AGENT=login-backend
  for c in "add cart x --from $REQ" "remove pay" "start 開始" "resume" "stop"; do run dk-queue $c; [ "$status" -eq 2 ]; [[ "$output" == *"員工"* ]]; done
  run dk-queue; [ "$status" -eq 0 ]; [ -d "$Q/pay" ]; refute test -f "$DK_ROOT/.sessions/queue.pid"
}
@test "未知子指令與旗標 exit 2" {
  run dk-queue nope; [ "$status" -eq 2 ]
  add pay
  for a in "--interval 0" "--interval x" "--interval" "--max-hours 0" "--max-hours 1.5" "--what 1"; do run dk-queue start 開始 $a; [ "$status" -eq 2 ]; done
  refute test -f "$DK_ROOT/.sessions/queue.pid"
}

# --- AC5：執行器 -------------------------------------------------------------------
@test "AC5: start 要在 herdr 內、原話非空且一行" {
  add pay
  run dk-queue start "  "; [ "$status" -eq 2 ]
  run dk-queue start; [ "$status" -eq 2 ]
  run dk-queue start $'開始\n2026-01-01T00:00 gate1 approved'; [ "$status" -eq 2 ]
  HERDR_ENV=0 run dk-queue start 開始; [ "$status" -ne 0 ]
  refute test -f "$DK_ROOT/.sessions/queue.pid"; refute test -s "$Q/pay/words"
}
@test "AC5: 執行器脫離呼叫者 session、同時只有一個；已在跑就更新原話與涵蓋範圍" {
  add pay; run dk-queue start "開始自動修 issue" --interval 0.2; [ "$status" -eq 0 ]
  p=$(cat "$DK_ROOT/.sessions/queue.pid")
  [ "$(ps -o sid= -p "$p" | tr -d ' ')" = "$p" ]
  until_ok launched pay; is pay running
  add cart; refute test -s "$Q/cart/words"
  run dk-queue start "這批也做"; [ "$status" -eq 0 ]; [[ "$output" == *"已在跑"* && "$output" == *"這批也做"* ]]
  [ "$(cat "$DK_ROOT/.sessions/queue.pid")" = "$p" ]
  [ "$(cat "$Q/cart/words")" = "這批也做" ]
  is cart queued          # pay 還在跑，不開第二項
  run dk-queue; [[ "$output" == *"在跑（pid $p"* ]]
}
@test "AC5: 任務被退回 → stopped、--auth 待決項、停下整個佇列；start 拒絕；remove 後可續跑" {
  add pay 金流; add cart; dk-queue start 開始 --interval 0.2; until_ok launched pay; plan pay
  ev pay 'auto-declined: 波 1 的審查不是全 ok；$(touch hacked)'
  until_ok is pay stopped; until_ok runner_gone; is cart queued
  run dk-pending; [[ "$output" == *"[pay] "*"金流"*"波 1 的審查不是全 ok"* && "$output" == *"需要授權"* ]]
  refute test -e hacked
  refute launched cart
  run dk-queue start 再開始; [ "$status" -eq 2 ]; [[ "$output" == *"pay"* ]]
  run dk-queue resume; [ "$status" -eq 0 ]; [[ "$output" == *"pay"* ]]; runner_gone
  dk-queue remove pay; run dk-queue resume; [ "$status" -eq 0 ]
  until_ok launched cart
}
@test "AC5: merge-failed、local-changes、abandoned 都停；ruling 裡提到這些字不算" {
  for e in "task-close merge-failed merged: x" "task-close local-changes: main" "task-close abandoned: 不做了"; do
    add pay; qput pay state running; qput pay words 開始; qput pay pane wB:p1
    mkdir -p "$(tdir pay)"; printf 'DK_SHORT="pay"\n' > "$(tdir pay)/.task.env"
    ev pay "ruling: $e"; dk-queue >/dev/null; is pay running
    ev pay "$e"; dk-queue >/dev/null; is pay stopped
    dk-queue remove pay; rm -r "$(tdir pay)"
  done
  [ "$(dk-pending | grep -c '需要授權')" -eq 2 ]; [ "$(dk-pending | grep -c '   A（建議）看過原因後移除')" -eq 1 ]
}
@test "AC5: 停住之後補跑合併成功 → merged，start 不再擋" {
  add pay; qput pay state running; qput pay words 開始; mkdir -p "$(tdir pay)"; : > "$(tdir pay)/.task.env"
  ev pay "auto-declined: x"; dk-queue >/dev/null; is pay stopped
  dk-queue >/dev/null; [ "$(dk-pending | grep -c 需要授權)" -eq 1 ]      # 對帳幾次都只有一條
  ev pay "task-close merged abc1234"; run dk-queue; is pay merged; [[ "$output" == *"merged"*"abc1234"* ]]
  run dk-queue start 開始; [ "$status" -eq 0 ]
}
@test "AC5: 開不起領導 → stopped，待決項不綁任務、題目帶短名" {
  add pay; HERDR_STUB_FAIL="tab create" dk-queue start 開始 --interval 0.2
  until_ok is pay stopped; until_ok runner_gone
  run dk-pending; [[ "$output" == *"[-] "*"pay"* && "$output" == *"B 保留"* ]]
}
@test "AC5: 領導 pane 連續 3 次查不到 → stopped" {
  add pay; qput pay state running; qput pay words 開始; qput pay since "$(date +%Y-%m-%dT%H:%M)"; qput pay pane wB:p101
  HERDR_STUB_MISSING="leader-pay" dk-queue resume --interval 0.2; sleep 1.2; is pay running   # 名字查不到但 pane 還在：不算
  dk-queue stop; until_ok runner_gone
  HERDR_STUB_MISSING="leader-pay wB:p101" dk-queue resume --interval 0.2
  until_ok is pay stopped; [[ "$(cat "$Q/pay/reason")" == *"查不到"* ]]
}
@test "AC5: 單項超過 --max-hours → stopped；held 放行後從放行起算" {
  add pay; dk-queue start 開始 --interval 0.2 --max-hours 1; until_ok launched pay; plan pay
  qput pay since 2026-01-01T00:00
  until_ok is pay stopped; [[ "$(cat "$Q/pay/reason")" == *"1 小時"* ]]; until_ok runner_gone
  dk-queue remove pay; rm -r "$(tdir pay)"
  add pay; qput pay state running; qput pay words 開始; qput pay since 2026-01-01T00:00; qput pay pane wB:p1
  mkdir -p "$(tdir pay)"; : > "$(tdir pay)/.task.env"; ev pay "gate1-held: x"; ev pay "gate1 approved"
  dk-queue resume --interval 0.2; sleep 1; is pay running; runner_up
}
@test "AC5: held 不擋下一項；held 後 abandoned 直接移出佇列、不停佇列" {
  add pay; add cart; dk-queue start 開始 --interval 0.2; until_ok launched pay; plan pay
  ev pay "gate1-held: 改到 .github"; until_ok launched cart; is pay held; is cart running
  refute_grep '^tab close' "$HERDR_STUB_LOG"
  ev pay "task-close abandoned: 不做了"; until_ok test ! -d "$Q/pay"
  sleep 0.5; is cart running; runner_up
}
@test "AC5: stop 之後執行器退出、不動正在跑的任務；start 接著看，不重開" {
  add pay; add cart; dk-queue start 開始 --interval 0.2; until_ok launched pay; plan pay
  run dk-queue stop; [ "$status" -eq 0 ]; until_ok runner_gone; is pay running
  run dk-queue stop; [ "$status" -eq 0 ]; [[ "$output" == *"沒在跑"* ]]
  dk-queue resume; until_ok runner_up; sleep 0.6
  [ "$(grep -c '^agent prompt leader-pay ' "$HERDR_STUB_LOG")" -eq 1 ]
  p=$(cat "$DK_ROOT/.sessions/queue.pid"); kill -9 "$p"; until_ok refute kill -0 "$p"
  run dk-queue; [[ "$output" == *"沒在跑"* ]]
  dk-queue start 繼續 --interval 0.2; [ "$(cat "$DK_ROOT/.sessions/queue.pid")" != "$p" ]
  ev pay "task-close merged abc1234"; until_ok launched cart
  [ "$(grep -c '^agent prompt leader-pay ' "$HERDR_STUB_LOG")" -eq 1 ]
}
@test "AC5: resume 沒事做就印一句；沒涵蓋的 queued 不算；resume 沿用上次的旗標" {
  run dk-queue resume; [ "$status" -eq 0 ]; [ -n "$output" ]; runner_gone
  add pay; run dk-queue resume; [ "$status" -eq 0 ]; runner_gone
  run dk-queue resume 開始; [ "$status" -eq 2 ]
  dk-queue start 開始 --interval 0.3 --max-hours 2; until_ok launched pay; dk-queue stop; until_ok runner_gone
  dk-queue resume; [ "$(cat "$DK_ROOT/.sessions/queue.run")" = "0.3 2" ]
}
@test "AC5: resume 收 --interval／--max-hours：蓋過這一次、不改 start 記下的值；壞值 exit 2" {
  add pay; dk-queue start 開始 --interval 0.3 --max-hours 2; until_ok launched pay; dk-queue stop; until_ok runner_gone
  for a in "--interval 0" "--interval x" "--interval" "--max-hours 0" "--what 1"; do run dk-queue resume $a; [ "$status" -eq 2 ]; done
  runner_gone
  dk-queue resume --interval 0.2 --max-hours 5; runner_up; [ "$(cat "$DK_ROOT/.sessions/queue.run")" = "0.2 5" ]
  p=$(cat "$DK_ROOT/.sessions/queue.pid")
  run dk-queue resume --max-hours 7; [ "$status" -eq 0 ]; [[ "$output" == *"已在跑"* ]]
  [ "$(cat "$DK_ROOT/.sessions/queue.pid")" = "$p" ]; [ "$(cat "$DK_ROOT/.sessions/queue.run")" = "0.2 7" ]
  dk-queue stop; until_ok runner_gone
  dk-queue resume; [ "$(cat "$DK_ROOT/.sessions/queue.run")" = "0.3 2" ]     # 省略＝沿用上一次 start
}
@test "AC5: 沒有 flock 也能跑" {
  mkdir "$PROJECT/nb"; ln -s /usr/bin/* "$PROJECT/nb/"; rm "$PROJECT/nb/flock"; [ -e "$PROJECT/nb/jq" ] || ln -s "$(type -P jq)" "$PROJECT/nb/jq"
  old="$PATH"; export PATH="$REPO_ROOT/tests/stub:$DK_ROOT/bin:$PROJECT/nb"
  refute command -v flock
  add pay; run dk-queue start 開始 --interval 0.2; [ "$status" -eq 0 ]; until_ok launched pay
  export PATH="$old"
}

# --- AC6：規劃領導 -----------------------------------------------------------------
@test "AC6: dk-leader --queue 一律開新 tab（label 是標題）、提示指向需求檔與佇列任務段、id 記進佇列項" {
  add pay 金流
  HERDR_WORKSPACE_ID=wZ run dk-leader pay 金流 --queue "$Q/pay/request.md"; [ "$status" -eq 0 ]
  grep -q "^tab create --workspace wZ .*--label $(basename "$PROJECT")・金流・計畫中 --no-focus" "$HERDR_STUB_LOG"
  [ "$(cat "$Q/pay/tablabel")" = "$(basename "$PROJECT")・金流・計畫中" ]
  refute_grep '^pane split' "$HERDR_STUB_LOG"
  p=$(grep '^agent prompt leader-pay ' "$HERDR_STUB_LOG")
  [[ "$p" == *"LEADER.md"* && "$p" == *"skills/plan/SKILL.md"* && "$p" == *"佇列任務"* ]]
  [[ "$p" == *"dk-task-new pay \"金流\" --from \"$Q/pay/request.md\""* ]]
  [ "$(cat "$Q/pay/tab")" = wB:t101 ]; [ "$(cat "$Q/pay/pane")" = wB:p101 ]
  run dk-leader pay 金流 --queue "$PROJECT/nope"; [ "$status" -ne 0 ]
}
approve() { HERDR_PANE_ID=$(cat "$Q/$1/pane"); export HERDR_PANE_ID; dk-process "brief-review skipped: 測試"; dk-task-new "$1" --gate1 >/dev/null; }
@test "AC6: 佇列任務 --run 成功後背景關規劃 tab，只關它；非佇列任務不關任何東西" {
  add pay; dk-leader pay 任務pay --queue "$Q/pay/request.md"; plan pay; approve pay
  run dk-leader pay --run; [ "$status" -eq 0 ]
  until_ok grep -q '^tab close wB:t101$' "$HERDR_STUB_LOG"
  refute_grep '^tab close wB:t102$' "$HERDR_STUB_LOG"
  : > "$HERDR_STUB_LOG"; dk-leader pay --run; sleep 0.5; refute_grep '^tab close' "$HERDR_STUB_LOG"
  HERDR_PANE_ID=wB:p1; dk-task-new cart 購物車 >/dev/null; dk-process "brief-review skipped: 測試"; dk-task-new cart --gate1 >/dev/null
  dk-leader cart --run; sleep 0.5; refute_grep '^tab close' "$HERDR_STUB_LOG"
}

# --- AC7：自動過關卡① --------------------------------------------------------------
g1() { # 一個六條都過的佇列任務；之後每條測試各弄壞一項
  dk-queue add login 使用者登入 --from "$REQ"; qput login words "開始自動修 issue"; qput login state running
  dk-task-new login 使用者登入 --from "$REQ" >/dev/null; d=$(tdir login)
  fixture_brief "$d"
  sed -i '/^| 2 | 實作/d; s/^分支：.*/&\n結案方式：自動合併並關 tab/' "$d/brief.md"
  dk-process "brief-review round 1 p1"; printf '## 結論\n可以開工\n' > "$d/state/reviewer-p1.report.md"
  dk-process "brief-review verdict p1: 可以開工"
  printf 'DK_GATE1_AUTO="1"\nDK_GATE1_HOLD=".github/** .dkbo/roles/**"\n' >> "$DK_ROOT/settings.env"
}
auto() { run dk-task-new login --gate1 --auto; }
held() { # 原因片段 — exit 6、記 held、不放行、INDEX 不動、一條 auth 待決項
  [ "$status" -eq 6 ] || { echo "status=$status $output"; return 1; }
  grep -Eq "^[^ ]+ gate1-held: .*$1" "$d/process.md" || { cat "$d/process.md"; return 1; }
  refute_grep -E 'gate1 approved|gate1-auto:' "$d/process.md"; refute_grep '^DK_FINISH=' "$d/.task.env"
  grep -q '| 使用者登入 | task | planning |' "$DK_ROOT/tasks/INDEX.md"
  [ "$(dk-pending | grep -c 需要授權)" -eq 1 ]
}
owners() { sed -i "s#^| backend | src/api/\*\* |#| backend | $1 |#" "$d/brief.md"; }
owner1() { # 只換 backend 那一列的可改欄，換幾次都行
  G="$1" awk -F'|' 'BEGIN{OFS="|"} $2==" backend " && !x {$3=" " ENVIRON["G"] " "; x=1} {print}' "$d/brief.md" > b.tmp; cp b.tmp "$d/brief.md"
}
@test "AC7: 六條都成立 → 先記 gate1-auto 原話，再 gate1 approved 與 finish" {
  g1; auto; [ "$status" -eq 0 ]
  [ "$(tail -3 "$d/process.md" | cut -d' ' -f2-)" = $'gate1-auto: 開始自動修 issue\ngate1 approved\nfinish merge-close' ]
  grep -q '| 使用者登入 | task | running |' "$DK_ROOT/tasks/INDEX.md"
  run dk-pending; [ "$output" = 沒有待決事項 ]
}
@test "AC7 (a): DK_GATE1_AUTO 不是 1（含讀不到鍵、環境繼承）→ held" {
  g1; echo 'DK_GATE1_AUTO="0"' >> "$DK_ROOT/settings.env"; auto; held DK_GATE1_AUTO
  auto; [ "$status" -eq 6 ]; [ "$(dk-pending | grep -c 需要授權)" -eq 1 ]       # 未決的不重建
  sed -i '/^DK_GATE1/d' "$DK_ROOT/settings.env"; DK_GATE1_AUTO=1 run dk-task-new login --gate1 --auto; [ "$status" -eq 6 ]
}
@test "AC7 (b): 沒被 start 涵蓋、不是佇列任務 → held" {
  g1; rm "$Q/login/words"; auto; held 涵蓋
  rm -r "$Q/login"; auto; [ "$status" -eq 6 ]; [[ "$output" == *"不是佇列任務"* ]]
}
@test "review I1: 停住（stopped）的佇列項不自動過關卡①" {
  g1; qput login state stopped; auto; held '佇列項目前是 stopped'
}
@test "review I1: 還沒開跑（queued）的佇列項不自動過關卡①" {
  g1; qput login state queued; auto; held '佇列項目前是 queued'
}
@test "review I1: 首段提示失敗而停住的規劃領導接著做，也過不了關" {
  dk-queue add login 使用者登入 --from "$REQ"; HERDR_STUB_FAIL="agent prompt" dk-queue start 開始 --interval 0.2
  until_ok is login stopped; until_ok runner_gone
  cp -r "$Q/login" "$PROJECT/item"; rm -r "$Q/login"; g1; rm -r "$Q/login"; cp -r "$PROJECT/item" "$Q/login"
  auto; [ "$status" -eq 6 ]; [[ "$output" == *"stopped"* ]]; refute_grep 'gate1 approved' "$d/process.md"
}
@test "review M4: 提示逾時的原因講得出是提示失敗、pane 還活著" {
  add pay; HERDR_STUB_FAIL="agent prompt" dk-queue start 開始 --interval 0.2; until_ok is pay stopped
  [[ "$(cat "$Q/pay/reason")" == *"first prompt"*"wB:p101 還活著"* ]]
}
@test "review M3: 執行器在鎖內讀 queue.run——持鎖的人寫到一半不會讓它死" {
  add pay; dk-queue start 開始 --interval 0.2; until_ok launched pay
  ( flock 8; : > "$DK_ROOT/.sessions/queue.run"; sleep 1; echo "0.2 6" > "$DK_ROOT/.sessions/queue.run" ) 8>"$DK_ROOT/.sessions/queue.lock"
  sleep 0.6; runner_up; is pay running
}
@test "review M6: 可改欄用反引號、引號或大括號包路徑 → held" {
  g1
  for g in '`.dkbo/roles/qa.md`' '".github/x"' '{.github,src}/x'; do
    sed -i '/gate1-held/d' "$d/process.md"
    G="$g" awk -F'|' 'BEGIN{OFS="|"} $2==" backend " && !x {$3=" " ENVIRON["G"] " "; x=1} {print}' "$d/brief.md" > b.tmp; cp b.tmp "$d/brief.md"
    auto; [ "$status" -eq 6 ] || { echo "漏放：$g"; false; }; grep -q '判不了' "$d/process.md"
  done
}
@test "review M7: 關卡①停下時待決項沒建成 → 對帳補建一條；決定過之後不再補" {
  g1; echo 'DK_GATE1_AUTO="0"' >> "$DK_ROOT/settings.env"
  mv "$DK_ROOT/bin/dk-pending" "$PROJECT/dk-pending.real"; printf '#!/bin/sh\nexit 1\n' > "$DK_ROOT/bin/dk-pending"; chmod +x "$DK_ROOT/bin/dk-pending"
  auto; [ "$status" -eq 6 ]; grep -q ' gate1-held: ' "$d/process.md"
  cp "$PROJECT/dk-pending.real" "$DK_ROOT/bin/dk-pending"
  dk-queue >/dev/null; is login held; [ "$(dk-pending | grep -c 需要授權)" -eq 1 ]
  dk-queue >/dev/null; [ "$(dk-pending | grep -c 需要授權)" -eq 1 ]
  dk-pending grant 1 "同意照這樣做"; dk-queue >/dev/null; [ "$(dk-pending)" = 沒有待決事項 ]
}
@test "review M7: 待決項有建成時，對帳不重複建" {
  g1; echo 'DK_GATE1_AUTO="0"' >> "$DK_ROOT/settings.env"; auto; held DK_GATE1_AUTO
  dk-queue >/dev/null; is login held; [ "$(dk-pending | grep -c 需要授權)" -eq 1 ]
}
@test "AC7 (c): 計畫審查全是 skipped → held" {
  g1; sed -i '/brief-review/d' "$d/process.md"; dk-process "brief-review skipped: 太小"; auto; held 審
}
@test "AC7 (d)(e): 等人、兩波、四位成員 → held，原因以「；」串起" {
  g1; sed -i 's/^結案方式：.*/結案方式：等人/; s/^| 1 | 實作 | qa .*/&\n| 2 | 實作 | frontend | x | S | x | |/' "$d/brief.md"; auto; held '等人.*；.*2 波'
}
@test "AC7 (e): 一波四位成員 → held" {
  g1; for m in a b; do sed -i "s/^| 1 | 實作 | qa .*/&\n| 1 | 實作 | frontend-$m | x | S | x | |/" "$d/brief.md"; done; auto; held '4 位'
}
big() { # 原話 — 兩波、四位成員，其餘六條都過
  g1; qput login words "$1"
  sed -i "s/^| 1 | 實作 | qa .*/&\n| 1 | 實作 | frontend-a | x | S | x | |\n| 2 | 實作 | frontend-b | x | S | x | |\n| 2 | 實作 | frontend-c | x | S | x | |/" "$d/brief.md"
}
@test "大任務：原話說過做到合併 → 多波、四人以上也放行" {
  big "開始，一路做到合併，中間不用問我"; auto; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(tail -3 "$d/process.md" | cut -d' ' -f2-)" = $'gate1-auto: 開始，一路做到合併，中間不用問我\ngate1 approved\nfinish merge-close' ]
}
@test "大任務：原話沒說做到合併 → held，波數與人數都列" {
  big "開始自動修 issue"; auto; held '2 波.*；.*5 位'
}
@test "大任務：碰到 HOLD、DK_RISK_PATHS 或危險類別的路徑照樣停下；一波的小題不多看這一道" {
  big "做到合併"; owners '.github/**'; auto; held '碰到要人看的'
  for g in 'src/billing/x.js' 'src/login/**' 'db/migrations/**'; do
    sed -i '/gate1-held/d' "$d/process.md"; owner1 "$g"; auto; [ "$status" -eq 6 ] || { echo "漏放：$g"; false; }
    grep -q '危險類別' "$d/process.md"
  done
  sed -i '/gate1-held/d' "$d/process.md"; owner1 'src/core/**'; echo 'DK_RISK_PATHS="src/core/ledger.js"' >> "$DK_ROOT/settings.env"
  auto; [ "$status" -eq 6 ]; grep -q 'DK_RISK_PATHS 的 src/core/ledger.js' "$d/process.md"
  sed -i '/^| 2 | 實作/d; /^| 1 | 實作 | frontend-a/d' "$d/brief.md"; auto; [ "$status" -eq 0 ]
}
mkf() { local f; for f in "$@"; do mkdir -p "$PROJECT/$(dirname "$f")"; echo x > "$PROJECT/$f"; done; git -C "$PROJECT" add -A; git -C "$PROJECT" commit -qm files; }
@test "大任務：可改範圍寫成資料夾，裡面現有的危險檔也要停；點名是哪一個檔" {
  big "做到合併"; mkf src/store/lock.js src/store/items.js pkg/a/b/userLogin.ts pkg/util/x.ts
  while IFS='|' read -r g f k; do
    sed -i '/gate1-held/d' "$d/process.md"; owner1 "$g"; auto; [ "$status" -eq 6 ] || { echo "漏放：$g"; false; }
    grep -qF "可改範圍 $g 裡的 $f 看起來是危險類別「$k」" "$d/process.md" || { cat "$d/process.md"; false; }
  done <<'T'
src/store/**|src/store/lock.js|併發與鎖
src/store|src/store/lock.js|併發與鎖
src/**|src/store/lock.js|併發與鎖
pkg/**|pkg/a/b/userLogin.ts|登入與權限
T
  echo x > "$PROJECT/pkg/util/refund.ts"   # 還沒 add 的也看
  sed -i '/gate1-held/d' "$d/process.md"; owner1 'pkg/util/**'; auto; [ "$status" -eq 6 ]; grep -q 'pkg/util/refund.ts' "$d/process.md"
}
@test "大任務：一般資料夾、還不存在的資料夾、只有測試或文件帶到危險字的照樣放行" {
  big "做到合併"; mkf src/ui/list.js src/ui/lock.test.js src/ui/login.md src/ui/tests/auth.js 'src/ui/中文 檔.js' src/store/lock.js
  owner1 'src/ui/**, src/new/**, src/store/items.js'; auto; [ "$status" -eq 0 ] || { echo "$output"; false; }
}
@test "大任務：多 repo 時照前綴看對的 repo；repo 不在清單上就停" {
  big "做到合併"; mkf src/store/items.js; mkdir "$PROJECT/web"; git -C "$PROJECT/web" init -q; mkdir -p "$PROJECT/web/src/store"; echo x > "$PROJECT/web/src/store/lock.js"
  echo 'DK_REPOS="api=. web=web"' >> "$DK_ROOT/settings.env"
  run bash -c '. "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/repos.sh"; . "$DK_ROOT/lib/tier.sh"; dk_tier_tree_risks "$PROJECT" "src/**"; echo --; dk_tier_tree_risks "$PROJECT/web" "src/**"; echo --; dk_tier_tree_risks /nope "src/**" || echo 列不出'
  [ "$output" = $'--\n併發與鎖\tsrc/store/lock.js\n--\n列不出' ] || { echo "$output"; false; }
  owner1 'web:src/store/**'; auto; [ "$status" -eq 6 ]; grep -qF '可改範圍 web:src/store/** 裡的 src/store/lock.js' "$d/process.md"
  sed -i '/gate1-held/d' "$d/process.md"; owner1 'nope:src/store/**'; auto; [ "$status" -ne 0 ]; refute_grep 'gate1 approved' "$d/process.md"
}
@test "大任務：計畫沒審過、結案方式等人，說過做到合併也停" {
  big "做到合併"; sed -i '/brief-review/d' "$d/process.md"; dk-process "brief-review skipped: 太小"
  sed -i 's/^結案方式：.*/結案方式：等人/' "$d/brief.md"; auto; held '沒有審過.*；.*等人'
}
@test "大任務：dk_says_merge 只認講明了的，拿不準當沒說" {
  . "$DK_ROOT/lib/common.sh"
  while IFS= read -r l; do dk_says_merge "$l" || { echo "該認卻沒認：$l"; false; }; done <<'T'
做到合併
開始，一路做到合併，中間不用問我
都做到合并，不用再问我
中間不用問我直接做到合併
做完就合併
開始，把 req.md 這一題排進去，一路做到合併回 main，中間不用問我。
做到合併進 beta 為止
直接合併到主分支
開始自動修 issue，做完直接合併
T
  while IFS= read -r l; do if dk_says_merge "$l"; then echo "不該認卻認了：$l"; false; fi; done <<'T'
開始
開始自動修 issue
不要做到合併
先不要合併
做到合併前問我
做到合併前停下來
做到合併，但合併要我同意
可以做到合併嗎
要做到合併？
修好直接合併的 bug
做到合併回 main 的按鈕
直接合併到主分支會壞
做到合併衝突那題就停
別直接合併
做完合併不了的先跳過
T
}
@test "AC7 (f): 可改範圍碰到 HOLD、整倉、判不了的樣式 → held" {
  g1; owners '.dkbo/**'; auto; held '\.dkbo/roles'
  for g in '**' 'src/*.ts' '.git*/x' 'src/?.ts' 'src/[ab].ts' 'a/**/b' '*/**' './.github/x' 'src/../.github/x' '/abs/**' '.github/workflows/ci.yml'; do
    sed -i '/gate1-held/d' "$d/process.md"
    awk -v g="$g" -F'|' 'BEGIN{OFS="|"} $2==" backend " && $3 !~ /範例/ && !x {$3=" " g " "; x=1} {print}' "$d/brief.md" > b.tmp; cp b.tmp "$d/brief.md"
    auto; [ "$status" -eq 6 ] || { echo "漏放：$g"; false; }
  done
}
@test "AC7 (f): HOLD 裡判不了的樣式 → held，不靜默放行；HOLD 空字串照放" {
  g1; echo 'DK_GATE1_HOLD="*.lock"' >> "$DK_ROOT/settings.env"; auto; held 'DK_GATE1_HOLD'
  echo 'DK_GATE1_HOLD=""' >> "$DK_ROOT/settings.env"; auto; [ "$status" -eq 0 ]
}
@test "AC7 (f): 多 repo 的 <名>: 前綴去掉再比" {
  g1; owners 'api:.github/workflows/**'; auto; held '\.github'
}
@test "AC7: 既有的閘照舊 exit 1；到審查上限改記 held，grant 後 --over-cap 放行" {
  g1; printf '## 結論\n要改 2 處\n' > "$d/state/reviewer-p1.report.md"; auto; [ "$status" -eq 1 ]; refute_grep gate1-held "$d/process.md"
  for i in 2 3 4; do dk-process "brief-review round $i p1"; printf '## 結論\n要改 1 處\n' > "$d/state/reviewer-p1.r$i.report.md"; dk-process "brief-review verdict p1: 要改 1 處"; done
  auto; held '上限'
  dk-pending grant 1 "照現狀開工吧"
  run dk-task-new login --gate1 --over-cap "照現狀開工吧"; [ "$status" -eq 0 ]; grep -Eq '^[^ ]+ gate1 approved$' "$d/process.md"
}
@test "AC7: --auto 不能配 --over-cap、不能單獨用" {
  g1; run dk-task-new login --gate1 --auto --over-cap 好; [ "$status" -eq 1 ]
  run dk-task-new cart x --auto; [ "$status" -eq 1 ]; refute test -d "$(tdir cart)"
}
settled_queue() { # 佇列任務：級別：中、第 1 輪必改 1、settled 齊全、dk-brief-check 會過 —— 人開的任務這樣就能收尾
  g1; sed -i 's/^分支：.*/&\n級別：中/; s/^- \[ \] .*/&（檢查：跑測試）/' "$d/brief.md"; dk-brief-check
  printf '## 結論\n要改 1 處\n' > "$d/state/reviewer-p1.report.md"
  dk-process "brief-review verdict p1: 要改 1 處"; dk-process "brief-review settled 1: p1#1: 改了"
  mkdir -p "$d/briefs"; cp "$d/brief.md" "$d/briefs/brief.r1.md"
}
@test "lanes AC6: 佇列任務 settled 齊全，--gate1 不放行；dk-queue remove 移出佇列後照樣不放行" {
  settled_queue; run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"沒收斂"* ]]
  refute_grep -E 'gate1 approved| level ' "$d/process.md"
  qput login state stopped; dk-queue remove login; refute test -d "$Q/login"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"沒收斂"* ]]; refute_grep -E 'gate1 approved| level ' "$d/process.md"
  sed -i '/^DK_QUEUED=/d' "$d/.task.env"; run dk-task-new login --gate1; [ "$status" -eq 0 ]   # 對照：擋下的只有那個記號
}
@test "review b-I1: 人開的任務（沒進過佇列）.task.env 沒有佇列記號" {
  dk-task-new login 使用者登入 >/dev/null; refute_grep DK_QUEUED "$(tdir login)/.task.env"
}
@test "lanes AC6: 佇列任務 settled 齊全，--gate1 --auto 不放行" {
  settled_queue; auto; [ "$status" -eq 1 ]; [[ "$output" == *"沒收斂"* ]]
  refute_grep -E 'gate1 approved|gate1-auto:| level ' "$d/process.md"
}
@test "lanes AC7: 佇列任務自動放行時 level 行在 gate1-auto 之前" {
  g1; sed -i 's/^分支：.*/&\n級別：中/' "$d/brief.md"; auto; [ "$status" -eq 0 ]
  [ "$(tail -4 "$d/process.md" | cut -d' ' -f2-)" = $'level 中\ngate1-auto: 開始自動修 issue\ngate1 approved\nfinish merge-close' ]
}
@test "AC7: 兩個設定鍵的出貨值" {
  grep -q '^DK_GATE1_AUTO="1"' "$REPO_ROOT/.dkbo/settings.env"
  grep -qF 'DK_GATE1_HOLD=".github/** .dkbo/roles/**"' "$REPO_ROOT/.dkbo/settings.env"
  s="$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"; grep -q '^DK_GATE1_AUTO="0"' "$s"
  grep -qF 'DK_GATE1_HOLD=".github/** .dkbo/roles/** .dkbo/PROTOCOL.md .dkbo/LEADER.md"' "$s"
}

# --- AC9：接起來 -------------------------------------------------------------------
@test "AC9: 兩項依序跑完：第一項合併、第二項 held → grant → 放行合併；後加的第三項不執行" {
  add one 第一; add two 第二; dk-queue start "開始自動修 issue" --interval 0.2
  until_ok launched one; is two queued; add three 第三
  plan one; ( approve one; dk-leader one --run )
  until_ok grep -q '^tab close wB:t101$' "$HERDR_STUB_LOG"      # 規劃 tab 有關
  sleep 0.5; is one running; is two queued; refute launched two   # 不同時 running
  ev one "task-close merged abc1234"
  until_ok launched two; is one merged; is two running
  plan two; run env HERDR_PANE_ID="$(cat "$Q/two/pane")" dk-task-new two --gate1; [ "$status" -eq 1 ]
  # 第二項走真的 --gate1 --auto 停下（兩波、沒審過）
  ( HERDR_PANE_ID=$(cat "$Q/two/pane"); export HERDR_PANE_ID; dk-process "brief-review skipped: 太小" )
  run env HERDR_PANE_ID="$(cat "$Q/two/pane")" dk-task-new two --gate1 --auto; [ "$status" -eq 6 ]
  until_ok is two held; until_ok runner_gone
  is three queued; refute launched three
  [ "$(grep -n '^agent prompt leader-one ' "$HERDR_STUB_LOG" | head -1 | cut -d: -f1)" -lt "$(grep -n '^agent prompt leader-two ' "$HERDR_STUB_LOG" | cut -d: -f1)" ]
  grep -q '^notification show dkbo: 佇列.*合併 1 項.*等人 1 項.*停了 0 項' "$HERDR_STUB_LOG"
  grep -q '合併 1 項' "$DK_ROOT/.sessions/queue.log"
  run dk-pending; [ "$(grep -c 需要授權 <<< "$output")" -eq 1 ]; [[ "$output" == "1. [two] "* ]]
  run dk-pending grant 1 "同意照這樣做"; [ "$status" -eq 0 ]
  grep -Eq '^[^ ]+ pending-grant 1: .* → 同意照這樣做$' "$(tdir two)/process.md"
  ev two "gate1 approved"; ev two "task-close merged def5678"
  run dk-queue list; [ "$status" -eq 0 ]; is two merged; [[ "$output" == *"two「第二」 merged"* ]]
}
@test "AC9: 執行器結束後放行 held 項、resume、再退回 → stopped 且多一條 --auth 待決項" {
  add one; dk-queue start 開始 --interval 0.2; until_ok launched one; plan one
  ( HERDR_PANE_ID=$(cat "$Q/one/pane"); export HERDR_PANE_ID; dk-process "brief-review skipped: 太小" )
  run env HERDR_PANE_ID="$(cat "$Q/one/pane")" dk-task-new one --gate1 --auto; [ "$status" -eq 6 ]
  until_ok runner_gone; is one held
  dk-pending grant 1 "同意照這樣做"
  run env HERDR_PANE_ID="$(cat "$Q/one/pane")" dk-task-new one --gate1; [ "$status" -eq 0 ]
  run dk-queue resume; [ "$status" -eq 0 ]; runner_up; is one running
  ev one "auto-declined: 合併有衝突"
  until_ok is one stopped; until_ok runner_gone
  run dk-pending; [[ "$output" == "2. [one] "*"合併有衝突"*"需要授權"* ]]
}
