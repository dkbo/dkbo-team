load ../helpers
# dk-queue 不在 herdr 裡：由目前的 Claude Code 對話用子代理一題接一題做（沒有背景執行器）。
setup() {
  setup_project; claude_host sess-a; no_herdr
  sed -i '/^DK_WORKERS=/d' "$DK_ROOT/settings.env"; echo 'DK_WORKERS="auto"' >> "$DK_ROOT/settings.env"
  S="$DK_ROOT/.sessions"; Q="$S/queue"; REQ="$PROJECT/req.md"; printf '人要修 #1\n' > "$REQ"
}
teardown() { teardown_project; }
st() { cat "$Q/$1/state"; }
qput() { printf '%s\n' "$3" > "$Q/$1/$2"; }
add() { dk-queue add "$1" "任務$1" --from "$REQ" >/dev/null; }
tdir() { echo "$DK_ROOT/tasks/$(date +%F)-$1"; }
open_task() { dk-task-new "$1" "任務$1" --from "$Q/$1/request.md" >/dev/null; }
ev() { echo "$(date +%Y-%m-%dT%H:%M) ${*:2}" >> "$(tdir "$1")/process.md"; }
ok() { run "$@"; [ "$status" -eq 0 ] || { echo "$* → $status：$output"; return 1; }; }
no() { run "$@"; [ "$status" -eq 2 ] || { echo "$* → $status（要 2）：$output"; return 1; }; }
says() { local s; for s in "$@"; do [[ "$output" == *"$s"* ]] || { echo "沒有「$s」：$output"; return 1; }; done; }

@test "兩題依序：start 不起執行器、next 印第一題、合併後給第二題、做完報結果" {
  add pay; add cart; ok dk-queue start 開始; says 'dk-queue next'; [ ! -e "$S/queue.pid" ]
  ok dk-queue next; says 'dk-task-new pay' "$Q/pay/request.md" 'dk-queue watch pay'; [ "$(st pay)" = running ]; [ "$(st cart)" = queued ]
  open_task pay; grep -qx 'DK_TASK_WORKERS="subagents"' "$(tdir pay)/.task.env"
  ok dk-queue next; says 'dk-resume pay'; [ "$(st cart)" = queued ]   # 還沒合併就叫它接著做，不跳題
  ev pay "task-close merged abc1234"; ok dk-queue next; says 'dk-task-new cart'; [ "$(st pay)" = merged ]
  open_task cart; ev cart "task-close merged abc1235"; ok dk-queue next; says '做完了' '合併 2 項'; [ ! -e "$S/queue.session" ]
  no dk-queue next
}
@test "停在關卡①等人的先跳過；放行後 resume，next 叫它接著做" {
  add pay; add cart; dk-queue start 開始 >/dev/null; dk-queue next >/dev/null; open_task pay
  ev pay "gate1-held: 測試"; ok dk-queue next; says 'dk-task-new cart'; [ "$(st pay)" = held ]
  open_task cart; ev cart "task-close merged abc1235"; ok dk-queue next; says '等人 1 項'
  ev pay "gate1 approved"; ok dk-queue resume; ok dk-queue next; says 'dk-resume pay'; [ "$(st pay)" = running ]
}
@test "退回就停住整個佇列，留待決項，不取下一題" {
  add pay; add cart; dk-queue start 開始 >/dev/null; dk-queue next >/dev/null; open_task pay
  ev pay "auto-declined: 測試紅過"; ok dk-queue next; says '佇列停住' pay; [ "$(st cart)" = queued ]
  [ -n "$(cat "$Q/pay/pend")" ]; no dk-queue start 再來
  ok dk-queue remove pay; ok dk-queue resume; ok dk-queue next; says 'dk-task-new cart'
}
@test "另一個對話不能搶：next 與 start 擋下，resume 才接手，時限重算" {
  add pay; dk-queue start 開始 >/dev/null; dk-queue next >/dev/null; open_task pay; qput pay since 2026-01-01T00:00
  export CLAUDE_CODE_SESSION_ID=sess-b
  no dk-queue next; says resume; no dk-queue start 我要; says '另一個對話'
  ok dk-queue; says '另一個對話' '沒動'
  ok dk-queue resume; ok dk-queue next; says 'dk-resume pay'; [ "$(st pay)" = running ]; ok dk-queue; says '由這個對話'
  export CLAUDE_CODE_SESSION_ID=sess-a; no dk-queue next
}
@test "超過時限：watch 說要停子代理，next 停下這一題" {
  add pay; dk-queue start 開始 --max-hours 1 >/dev/null; dk-queue next >/dev/null; open_task pay
  export DK_QUEUE_WATCH_ROUNDS=1 DK_QUEUE_WATCH_SEC=0
  ok dk-queue watch pay; says '還在時限內' 'dk-queue watch pay'
  qput pay since 2026-01-01T00:00; ok dk-queue watch pay; says '超過 1 小時' TaskStop; [ "$(st pay)" = running ]
  ok dk-queue next; says '佇列停住'; [ "$(st pay)" = stopped ]; ok dk-queue watch pay; says '已經不在執行中'
}
@test "stop 之後不取下一題；清單說沒有人在做；resume 接回來" {
  add pay; dk-queue start 開始 >/dev/null; dk-queue next >/dev/null
  ok dk-queue stop; says pay; no dk-queue next; ok dk-queue; says '目前沒有對話在做'; ok dk-queue resume; ok dk-queue next; says pay
}
@test "對話做到一半的題目，herdr 的執行器不能接手" {
  add pay; dk-queue start 開始 >/dev/null; dk-queue next >/dev/null
  export HERDR_ENV=1 HERDR_PANE_ID=wB:p1 PATH="$REPO_ROOT/tests/stub:$PATH"
  no dk-queue start 開始; says pay '不能接手'; no dk-queue resume; [ ! -e "$S/queue.pid" ]; no dk-queue next
}
@test "寫死 panes、不在 Claude Code 裡 → exit 2 說怎麼補，什麼都沒開始" {
  add pay; CLAUDECODE= no dk-queue start 開始; says 'Claude Code'
  echo 'DK_WORKERS="panes"' >> "$DK_ROOT/settings.env"; no dk-queue start 開始; says 'DK_WORKERS="auto"'
  [ ! -e "$S/queue.session" ]; [ ! -e "$Q/pay/words" ]
}
@test "待決項答覆後：不記送不到，告訴這個對話怎麼接著做" {
  add pay; dk-queue start 開始 >/dev/null; dk-queue next >/dev/null; open_task pay
  dk-pending add --auth --task "$(basename "$(tdir pay)")" "關卡①停下：同意開工的話請講明" >/dev/null
  ok dk-pending grant 1 "同意開工"; says 'dk-queue resume' 'dk-queue next'
  grep -q 'pending-grant 1' "$(tdir pay)/process.md"; refute_grep 'undelivered' "$(tdir pay)/process.md"
}
@test "員工不能跑 next、watch" { add pay; export DK_AGENT=x-dev; no dk-queue next; no dk-queue watch pay; }
