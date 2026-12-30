# shellcheck shell=bash
# 50_boss.bats 與 50_boss_b.bats 共用的函式與 setup。
# dk-boss：看板、待決、收單、排程、入列、代跑。ws、產品、herdr 全是假的（在 $BATS_TEST_TMPDIR），
# dk-queue 與 dk-pending 用產品裡真的那一份。排程器是真的背景行程，間隔 0.2 秒；多數測試直接叫一輪（--tick）。
setup_file() { # 產品的樣板只做一次：發佈內容、沒有舊任務
  setup_project
  local t="$BATS_FILE_TMPDIR/tpl"
  mkdir "$t"; cp -r "$DK_ROOT" "$t/.dkbo"
  rm -rf "$t"/.dkbo/tasks/[0-9]*
  printf '| 日期 | 任務 | 類型 | 狀態 | 備註 |\n|---|---|---|---|---|\n' > "$t/.dkbo/tasks/INDEX.md"
  cp "$t/.dkbo/templates/seed/settings.seed.env" "$t/.dkbo/settings.env"
  git -C "$t" init -q; git -C "$t" symbolic-ref HEAD refs/heads/main
  git -C "$t" add -A; git -C "$t" -c user.name=t -c user.email=t@t commit -q -m base
  cd /; teardown_project
}
setup() {
  setup_project
  T=$(cd "$BATS_TEST_TMPDIR" && pwd -P)
  export DK_WS="$T/ws" GIT_CONFIG_GLOBAL="$T/gitconfig" GIT_CONFIG_NOSYSTEM=1 HERDR_STUB_TAB_SEQ=1 BOSS_WAKE_MS=100
  git config --global user.name t; git config --global user.email t@t
  mkdir -p "$DK_WS"; B="$DK_WS/.boss"; REQ="$T/req.md"; printf '人要修 #1\n' > "$REQ"
  W="把這幾題做完"
}
teardown() {
  local f p i v
  for f in "$DK_WS"/.boss/state/sched.pid "$DK_WS"/*/.dkbo/.sessions/queue.pid; do
    p=$(cat "$f" 2>/dev/null || true); [ -n "$p" ] || continue
    kill "$p" 2>/dev/null || true; i=0
    while [ "$i" -lt 50 ] && kill -0 "$p" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  done
  for f in "$DK_WS"/*/.dkbo/tasks/*/.task.env; do
    [ -f "$f" ] || continue
    for v in DK_WATCH_PID DK_EVENTS_PID; do p=$(sed -n "s/^$v=\"\([0-9]*\)\"$/\1/p" "$f"); [ -z "$p" ] || kill "$p" 2>/dev/null || true; done
  done
  # 排程器代跑的子行程可能還在寫檔；不等它們停就交給 bats 清，bats 會刪到一半撞上新檔（Directory not empty）而整檔算紅
  i=0; while [ "$i" -lt 50 ] && ! rm -rf "$DK_WS" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  teardown_project
}
boss() { "$DK_ROOT/bin/dk-boss" "$@"; }
ok() { run boss "$@"; [ "$status" -eq 0 ] || { echo "dk-boss $* → $status"; echo "$output"; return 1; }; }
code() { local want="$1"; shift; run boss "$@"; [ "$status" -eq "$want" ] || { echo "dk-boss $* → $status（要 $want）"; echo "$output"; return 1; }; }
has() { [[ "$output" == *"$1"* ]] || { echo "輸出沒有「$1」："; echo "$output"; return 1; }; }
hasnt() { [[ "$output" != *"$1"* ]] || { echo "輸出不該有「$1」："; echo "$output"; return 1; }; }
until_ok() { local i=0; while [ "$i" -lt 200 ]; do if "$@" >/dev/null 2>&1; then return 0; fi; sleep 0.1; i=$((i+1)); done
  echo "until_ok 逾時：$*" >&2; cat "$B/state/boss.json" "$B/state/sched.log" >&2 || true; return 1; }
product() { local p; for p in "$@"; do cp -r "$BATS_FILE_TMPDIR/tpl" "$DK_WS/$p"; done; }
enrolled() { product "$@"; local p; for p in "$@"; do boss enroll "$p" "這個產品可以派工" >/dev/null; done; }
in_p() { # 產品 指令 參數… — 像人在那個產品裡打指令
  local p="$DK_WS/$1" c="$2" v; shift 2
  ( for v in ${!DK_@}; do unset "$v"; done; export DK_NO_WATCH=1; cd "$p" && ".dkbo/bin/$c" "$@" )
}
D() { echo "$DK_WS/$1/.dkbo"; }
tdir() { echo "$(D "$1")/tasks/$(date +%F)-$2"; }
ev() { echo "$(date +%Y-%m-%dT%H:%M) ${*:3}" >> "$(tdir "$1" "$2")/process.md"; }
task() { # 產品 短名 [顯示名] — 建一個規劃中的任務（替身：不經 dk-task-new）
  local d; d=$(tdir "$1" "$2"); mkdir -p "$d/state"; : > "$d/.panes"; : > "$d/messages.log"; : > "$d/brief.md"
  printf 'DK_SHORT="%s"\nDK_DISPLAY="%s"\nDK_TASK_TAB=""\nDK_LEADER_PANE="wB:p1"\nDK_WAVE=""\n' "$2" "${3:-任務$2}" > "$d/.task.env"
  ev "$1" "$2" "task-new $2"
  echo "| $(date +%F) | ${3:-任務$2} | task | running | - |" >> "$(D "$1")/tasks/INDEX.md"
}
hold() { # 產品 短名 — 照 dk-task-new --gate1 --auto 停下的順序：待決項、hpend、process
  local n; n=$(in_p "$1" dk-pending add --auth --task "$(basename "$(tdir "$1" "$2")")" "關卡①停下：任務 $2。同意開工的話請講明")
  [ ! -d "$(D "$1")/.sessions/queue/$2" ] || echo "$n" > "$(D "$1")/.sessions/queue/$2/hpend"
  ev "$1" "$2" "gate1-held: 有兩波"
}
qst() { cat "$(D "$1")/.sessions/queue/$2/state" 2>/dev/null || true; }
qis() { [ "$(qst "$1" "$2")" = "$3" ]; }
up() { until_ok qis "$1" "$2" running; task "$1" "$2"; }   # 產品 短名 — 等它的執行器真的取了這一項，再替規劃領導建任務
it() { jq -r --arg i "$1" --arg k "${2:-state}" '.items[] | select(.id == $i) | .[$k] // ""' "$B/state/boss.json"; }
is() { [ "$(it "$1")" = "$2" ]; }
state_is() { is "$@" || { echo "$1 是 $(it "$1")（$(it "$1" reason)），要 $2"; return 1; }; }
tick() { boss --tick --queue-interval 0.2 "$@" || { echo "tick → $?"; return 1; }; }
wakes() { grep -c '^agent prompt .*\[BOSS\]' "$HERDR_STUB_LOG" || true; }
snap() { ( cd "$DK_WS" && find . -path ./.boss -prune -o -type f -print | LC_ALL=C sort | tr '\n' '\0' | xargs -0 cksum ); }
order_of() { # 一張單，題照「產品:短名」排，印單號
  local n x; n=$(boss order "$W"); for x in "$@"; do boss add "$n" "${x%%:*}" "${x#*:}" "任務${x#*:}" --from "$REQ" >/dev/null; done; echo "$n"
}
held_and_busy() { # shop 的題停在關卡①，blog 有人手動起的任務在跑
  enrolled shop blog; n=$(order_of shop:pay); boss go "$n" >/dev/null; tick; up shop pay; hold shop pay; tick; state_is "$n.1" held
  task blog man; ev blog man "handoff run-leader pane x"
}

# --- AC7：叫醒與通知（單輪）-------------------------------------------------------
outbox() { jq -c '[.outbox[] | "\(.k):\(.v)"]' "$B/state/boss.json"; }

# --- AC1、AC7、AC8：座位、排程器、端到端（真的背景排程器）--------------------------------------
FAST="--interval 0.2 --queue-interval 0.2"
spid() { cat "$B/state/sched.pid"; }
sched_gone() { [ ! -f "$B/state/sched.pid" ]; }
wake_n() { [ "$(wakes)" -eq "$1" ]; }
last_wake() { grep '^agent prompt .*\[BOSS\]' "$HERDR_STUB_LOG" | tail -1; }
settle() { # 等三次心跳：第一次可能是正在做的那一輪，第二次是完整的一輪，第三次讓背景的叫醒也送完
  local i; for i in 1 2 3; do : > "$T/mark"; until_ok test "$B/state/sched.beat" -nt "$T/mark"; done
}

# --- 波 1 審查 --------------------------------------------------------------------
GONE="leader-one wB:p1"   # 領導的註冊名與 pane 都查不到
halted() { # 原因 — shop 的 1.1 已交棒才停住（逾時、領導不見都是這個樣子），blog 有題排著
  enrolled shop blog; n=$(order_of shop:one blog:two); boss go "$n" >/dev/null; tick; up shop one; ev shop one "handoff run-leader pane wB:p1"; tick
  local q; q="$(D shop)/.sessions/queue/one"; echo choice > "$q/pkind"; echo "$1" > "$q/reason"; echo stopped > "$q/state"
}
HOLDING="領導還在跑、占著名額，要到該產品結案、放棄或領導退出才會放掉"
