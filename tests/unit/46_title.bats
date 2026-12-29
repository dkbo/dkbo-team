load ../helpers
# 自動取名與遠端控制：lib/title.sh（標題推導、tab 更新）、dk-title、dk-leader 的 session 名與 RC。
# 假 herdr 會記住每個 tab 的 label（.tab_label.<id>），human 直接改它來演「人改了 tab 名」。
setup() {
  setup_project; export DK_TAB_CLOSE_DELAY=0
  P=$(basename "$PROJECT"); d=$(fixture_task login 使用者登入); export DK_TASK_DIR="$d"; N=$(basename "$d")
}
teardown() { teardown_project; }
T() { ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/title.sh"; "$@" ); }
ev() { echo "2026-12-24T10:00 $*" >> "$d/process.md"; }
env_set() { sed -i "s|^$1=.*|$1=\"$2\"|" "$d/.task.env"; }
st() { T dk_title_status "$d"; }
is() { local s; s=$(st); [ "$s" = "$1" ] || { echo "狀態是「$s」，要「$1」"; false; }; }
label() { cat "$HERDR_STUB_RESPONSES/.tab_label.$1"; }
human() { printf '%s' "$2" > "$HERDR_STUB_RESPONSES/.tab_label.$1"; }
renames() { grep -c '^tab rename ' "$HERDR_STUB_LOG" || true; }
tab_on() { env_set DK_TASK_TAB wB:t9; human wB:t9 "${1:-dk/login}"; ev 'handoff run-leader pane wB:p1'; }
argv() { sed '1,/^--$/d' "$HERDR_STUB_RESPONSES/.argv.agent_start"; }
mk() { # 一個過了關卡①、還沒交棒的任務 pay（顯示名含空白）
  unset DK_TASK_DIR; dk-task-new pay "${1:-金流 改版}" >/dev/null
  dk-process "brief-review skipped: 單元測試"; dk-task-new pay --gate1 >/dev/null
  d="$DK_ROOT/tasks/$(date +%F)-pay"; N=$(basename "$d")
}

# --- AC1：狀態 ---------------------------------------------------------------------
@test "AC1 狀態：計畫中 → 準備中 → 波N → 波N審查 → 波N → 收尾 → 已完成" {
  is 計畫中
  ev 'gate1 approved'; is 計畫中
  ev 'handoff run-leader pane wB:p1'; is 準備中
  ev 'wave-open 1 base abc1234 members backend(M)'; env_set DK_WAVE 1; is 波1
  ev 'review 1 spawned login-reviewer-a(claude)'; is 波1審查
  ev 'review 1 verdict a: ok'; is 波1
  ev 'wave-close 1 tests failed (make)'; env_set DK_WAVE ""; is 準備中
  ev 'wave-close 1 tests ok (make) 2 agents closed'; is 收尾
  ev 'task-close merged abc1234'; is 已完成
}
@test "AC1 狀態：in-tree 是已完成、abandoned 是已放棄" {
  ev 'task-close in-tree abc1234'; is 已完成
  ev 'task-close abandoned: 不做了'; is 已放棄
}
@test "AC1 狀態：審查改記 skipped: 之後回到波N；別的波的審查行不算" {
  env_set DK_WAVE 2; ev 'review 1 spawned x'; is 波2
  ev 'review 2 spawned x'; is 波2審查
  ev 'review 1 verdict a: ok'; is 波2審查
  ev 'review 2 skipped: all kinds down'; is 波2
  ev 'review 2 spawned x'; is 波2審查
}
@test "AC1 狀態：退回、合併失敗、本地變更、合併衝突、關卡①停下都是等你決定；merge-failed 不是已完成" {
  ev 'handoff run-leader pane x'
  for e in 'auto-declined: 結案方式是等人' 'task-close merge-failed merged: failed: main not-attempted:' 'task-close local-changes: main' 'merge-conflict dk/login repos: main'; do
    cp "$d/process.md" "$PROJECT/p.bak"; ev "$e"; is 等你決定; cp "$PROJECT/p.bak" "$d/process.md"
  done
  : > "$d/process.md"; ev 'gate1-held: 波次表有 2 波'; is 等你決定
  ev 'gate1 approved'; is 計畫中
}
@test "AC1 狀態：退回後又開修復波 → 波N（退回時佇列建的待決項還沒答也一樣）" {
  ev 'auto-declined: x'
  printf '{"op":"add","n":1,"kind":"auth","task":"%s","q":"x","opts":[],"at":"2026-12-24T10:00"}\n' "$N" > "$DK_ROOT/.sessions/pending.log"
  is 等你決定
  echo '2026-12-24T10:05 wave-open 2 base abc1234 members backend(M)' >> "$d/process.md"; env_set DK_WAVE 2; is 波2
}
@test "AC1 狀態：未決的待決項是等你決定，答完就不是；別的任務的不算" {
  ev 'handoff run-leader pane x'
  dk-pending add --task - 題目 甲 乙 >/dev/null; is 準備中
  n=$(dk-pending add --task "$N" 題目 甲 乙); is 等你決定
  dk-pending answer "${n}A" >/dev/null; is 準備中
}
@test "AC1 狀態：自由文字行提到同樣字樣不算" {
  for e in 'task-close merged abc1234' 'auto-declined: x' 'gate1-held: x' 'handoff run-leader pane x' 'merge-conflict x'; do ev "ruling: $e"; ev "note $e"; done
  is 計畫中
  env_set DK_WAVE 1; ev 'ruling: review 1 spawned x'; is 波1
}

# --- AC1：標題 ---------------------------------------------------------------------
@test "AC1 標題：tab 三段、session 兩段；產品空就用資料夾名；繼承的環境變數不算" {
  [ "$(T dk_title_make "$d" tab)" = "$P・使用者登入・計畫中" ]
  [ "$(T dk_title_make "$d" session)" = "$P・使用者登入" ]
  [ "$(DK_PRODUCT=壞 T dk_title_make "$d" session)" = "$P・使用者登入" ]
  sed -i 's/^DK_PRODUCT=.*/DK_PRODUCT="我的 店"/' "$DK_ROOT/settings.env"
  [ "$(T dk_title_make "$d" session)" = "我的 店・使用者登入" ]
  [ "$(T dk_title_compose 店 金流)" = "店・金流" ]; [ "$(T dk_title_compose 店 金流 計畫中)" = "店・金流・計畫中" ]
}
@test "AC1 標題：換行與控制字元換成空白、連續空白併成一個；名字不被展開" {
  [ "$(T dk_title_compose 店 $' a\n\n\tb\x01  c ')" = "店・a b c" ]
  [ "$(T dk_title_compose 店 'a|b $(touch hacked) `x` * "q"')" = '店・a|b $(touch hacked) `x` * "q"' ]; refute test -e hacked
}
@test "AC1 標題：超過 60 個字元只截任務名、不切半個字元；產品太長時任務名留 1 個字加…" {
  long=$(printf '長%.0s' $(seq 1 80)); p50=$(printf '店%.0s' $(seq 1 58))
  t=$(T dk_title_compose 店 "$long" 計畫中)
  [ "$(printf '%s' "$t" | iconv -f UTF-8 -t UTF-32LE | wc -c)" -eq 240 ]
  [[ "$t" == "店・長"*"長…・計畫中" ]]
  [ "$(T dk_title_compose "$p50" "$long" 計畫中)" = "$p50・長…・計畫中" ]
  fit=$(printf '長%.0s' $(seq 1 54)); [ "$(T dk_title_compose 店 "$fit" 計畫中)" = "店・$fit・計畫中" ]   # 剛好 60
  [ "$(LC_ALL=C T dk_title_compose 店 "$long" 計畫中)" = "$t" ]
}

# --- AC2：tab 自動更新 -------------------------------------------------------------
@test "AC2: 標題有變才 rename 一次，沒變不呼叫 herdr；DK_TASK_TAB 空就不動" {
  dk-watch --once; refute_grep '^tab ' "$HERDR_STUB_LOG"
  tab_on; dk-watch --once; [ "$(label wB:t9)" = "$P・使用者登入・準備中" ]   # 沒有記錄、label 是 dk/<短名> → 接手
  : > "$HERDR_STUB_LOG"; dk-watch --once; refute_grep '^tab ' "$HERDR_STUB_LOG"
  env_set DK_WAVE 1; dk-watch --once; dk-watch --once
  [ "$(label wB:t9)" = "$P・使用者登入・波1" ]; [ "$(renames)" -eq 1 ]
}
@test "AC2: 人改過就不再覆蓋，記下後連改回去也不接手" {
  tab_on; dk-watch --once; human wB:t9 我的名字; env_set DK_WAVE 1; dk-watch --once
  [ "$(label wB:t9)" = 我的名字 ]; [ "$(renames)" -eq 1 ]
  human wB:t9 "$P・使用者登入・準備中"; env_set DK_WAVE 2; dk-watch --once; [ "$(renames)" -eq 1 ]
}
@test "AC2: 沒有記錄而 label 不是 dk/<短名> → 視為人改過" {
  tab_on 人取的; dk-watch --once; [ "$(label wB:t9)" = 人取的 ]; [ "$(renames)" -eq 0 ]
}
@test "AC2: 比較前去頭尾空白、併連續空白" {
  tab_on; dk-watch --once; human wB:t9 "  $P・使用者登入・準備中 "; env_set DK_WAVE 1; dk-watch --once
  [ "$(label wB:t9)" = "$P・使用者登入・波1" ]
}
@test "AC2: rename 失敗不算人改過、指令不回非零、只記一次 log，下一輪成功" {
  tab_on
  HERDR_STUB_FAIL="tab rename" run dk-watch --once; [ "$status" -eq 0 ]
  HERDR_STUB_FAIL="tab rename" dk-watch --once
  [ "$(grep -c 'title: ' "$DK_ROOT/.sessions/$N.watch.log")" -eq 1 ]; refute_grep 'title' "$d/process.md"
  dk-watch --once; [ "$(label wB:t9)" = "$P・使用者登入・準備中" ]
}
@test "AC2: 讀不到 label 這一輪就不動，也不判人改過" {
  tab_on; HERDR_STUB_FAIL="tab get" run dk-watch --once; [ "$status" -eq 0 ]; [ "$(renames)" -eq 0 ]
  dk-watch --once; [ "$(label wB:t9)" = "$P・使用者登入・準備中" ]
}
@test "AC2: rename 之後、寫完記錄之前中斷 → 下一輪仍認得是自己設的" {
  tab_on; dk-watch --once; env_set DK_WAVE 1
  # rename 真的生效，但行程在 herdr 還沒返回時就被殺
  mkdir "$PROJECT/killbin"; cat > "$PROJECT/killbin/herdr" <<S
#!/usr/bin/env bash
"$REPO_ROOT/tests/stub/herdr" "\$@"; rc=\$?
if [ "\$1 \$2" = "tab rename" ]; then kill -9 \$PPID; fi
exit \$rc
S
  chmod +x "$PROJECT/killbin/herdr"
  PATH="$PROJECT/killbin:$PATH" dk-watch --once 2>/dev/null || true
  [ "$(label wB:t9)" = "$P・使用者登入・波1" ]
  env_set DK_WAVE 2; dk-watch --once; [ "$(label wB:t9)" = "$P・使用者登入・波2" ]
}
@test "AC2: 交棒建立的任務 tab 用準備中，第一次輪詢不判人改過" {
  mk; dk-leader pay --run >/dev/null; export DK_TASK_DIR="$d"
  [ "$(label wB:t2)" = "$P・金流 改版・準備中" ]
  dk-watch --once; [ "$(renames)" -eq 0 ]
  env_set DK_WAVE 1; dk-watch --once; [ "$(label wB:t2)" = "$P・金流 改版・波1" ]
}
@test "AC2: 任務 tab 的記錄在寫入 DK_TASK_TAB 之前就在；交棒途中輪詢不閃成計畫中" {
  mk; HERDR_STUB_FAIL="agent start" run dk-leader pay --run; [ "$status" -ne 0 ]; export DK_TASK_DIR="$d"
  dk-watch --once; [ "$(label wB:t2)" = "$P・金流 改版・準備中" ]; [ "$(renames)" -eq 0 ]
}
queue_plan() { # 佇列規劃：dk-leader --queue 開 tab，規劃領導在裡面 dk-task-new
  unset DK_TASK_DIR; export HERDR_STUB_TAB_SEQ=1
  echo 需求 > "$PROJECT/req.md"; dk-queue add pay "金流 改版" --from "$PROJECT/req.md" >/dev/null
  q="$DK_ROOT/.sessions/queue/pay"; echo running > "$q/state"
  dk-leader pay "金流 改版" --queue "$q/request.md" >/dev/null
  export HERDR_PANE_ID; HERDR_PANE_ID=$(cat "$q/pane"); dk-task-new pay "金流 改版" >/dev/null
  d="$DK_ROOT/tasks/$(date +%F)-pay"; N=$(basename "$d"); export DK_TASK_DIR="$d"; pt=$(cat "$q/tab")
}
@test "AC2: 佇列規劃 tab 建立時是計畫中，關卡①停下後下一輪變成等你決定" {
  queue_plan; [ "$(label "$pt")" = "$P・金流 改版・計畫中" ]
  dk-watch --once; [ "$(renames)" -eq 0 ]
  ev 'gate1-held: 波次表有 2 波'; dk-watch --once; [ "$(label "$pt")" = "$P・金流 改版・等你決定" ]
  ev 'gate1 approved'; dk-watch --once; [ "$(label "$pt")" = "$P・金流 改版・計畫中" ]
}
@test "AC2: 人改過規劃 tab，交棒後的任務 tab 照常更新" {
  queue_plan; human "$pt" 我的規劃; ev 'gate1-held: x'; dk-watch --once; [ "$(label "$pt")" = 我的規劃 ]
  dk-process "brief-review skipped: 單元測試"; dk-task-new pay --gate1 >/dev/null
  dk-leader pay --run >/dev/null; tt=$(sed -n 's/^DK_TASK_TAB="\(.*\)"$/\1/p' "$d/.task.env"); [ "$tt" != "$pt" ]
  env_set DK_WAVE 1; dk-watch --once; [ "$(label "$tt")" = "$P・金流 改版・波1" ]; [ "$(label "$pt")" = 我的規劃 ]
}
@test "AC2: 交棒失敗還原後，規劃 tab 照常更新" {
  queue_plan; ev 'gate1-held: x'; dk-watch --once
  dk-process "brief-review skipped: 單元測試"; dk-task-new pay --gate1 >/dev/null
  HERDR_STUB_FAIL="agent rename" run dk-leader pay --run; [ "$status" -ne 0 ]
  dk-watch --once; [ "$(label "$pt")" = "$P・金流 改版・計畫中" ]
}
@test "AC2: 規劃領導的 tab（DK_LAYOUT=tabs）label 是 <產品>・<任務>・計畫中" {
  echo 'DK_LAYOUT="tabs"' >> "$DK_ROOT/settings.env"; run dk-leader pay "金 流"; [ "$status" -eq 0 ]
  [ "$(label wB:t2)" = "$P・金 流・計畫中" ]
}
close_ready() { echo '# r' > "$d/report.md"; printf '| 2026-09-10 | 使用者登入 | task | running | — |\n' >> "$DK_ROOT/tasks/INDEX.md"; }
@test "AC2: dk-task-close 合併後自己更新成已完成；rename 失敗不影響退出碼" {
  tab_on; close_ready; run dk-task-close; [ "$status" -eq 0 ]; [ "$(label wB:t9)" = "$P・使用者登入・已完成" ]
}
@test "AC2: dk-task-close 放棄 → 已放棄；rename 失敗照樣 exit 0" {
  tab_on; HERDR_STUB_FAIL="tab rename" run dk-task-close --abandon 不做了; [ "$status" -eq 0 ]
  T dk_title_sync "$d"; [ "$(label wB:t9)" = "$P・使用者登入・已放棄" ]
}
@test "AC2: --auto 退回當場更新成等你決定" {
  tab_on; close_ready; run dk-task-close --auto; [ "$status" -eq 6 ]; [ "$(label wB:t9)" = "$P・使用者登入・等你決定" ]
}

# --- AC3：dk-title -----------------------------------------------------------------
@test "AC3: dk-title 印 tab 與 session 標題、是否被人改過；短名與省略都行" {
  tab_on; run dk-title; [ "$status" -eq 0 ]
  [[ "$output" == *"$P・使用者登入・準備中"* && "$output" == *"自動更新"* ]]
  dk-watch --once; human wB:t9 我的; run dk-title login; [ "$status" -eq 0 ]; [[ "$output" == *"人改過"* ]]
  [ "$(renames)" -eq 1 ]
}
@test "AC3: set 改名並立刻更新 tab（人改過的也重新接手），不動 .task.env、INDEX、brief；auto 恢復" {
  tab_on; dk-watch --once; human wB:t9 我的; env_set DK_WAVE 1; dk-watch --once
  a=$(cat "$d/.task.env" "$d/brief.md" "$DK_ROOT/tasks/INDEX.md" | cksum)
  run dk-title set "新 名|字"; [ "$status" -eq 0 ]; [ "$(label wB:t9)" = "$P・新 名|字・波1" ]
  [[ "$output" == *"/rename $P・新 名|字"* ]]
  [ "$(cat "$d/.task.env" "$d/brief.md" "$DK_ROOT/tasks/INDEX.md" | cksum)" = "$a" ]
  env_set DK_WAVE 2; dk-watch --once; [ "$(label wB:t9)" = "$P・新 名|字・波2" ]
  run dk-title set login 再改; [ "$status" -eq 0 ]; [ "$(label wB:t9)" = "$P・再改・波2" ]
  run dk-title auto login; [ "$status" -eq 0 ]; [ "$(label wB:t9)" = "$P・使用者登入・波2" ]
}
@test "AC3: 壞名字與壞用法 exit 2、沒有這個任務 exit 1，都不寫入" {
  for bad in '' '  ' $'a\nb' 'a"b' 'a$b' 'a`b' 'a\b'; do run dk-title set login "$bad"; [ "$status" -eq 2 ] || { echo "收了：$bad"; false; }; done
  run dk-title set; [ "$status" -eq 2 ]; run dk-title set a b c; [ "$status" -eq 2 ]
  run dk-title Bad/../x; [ "$status" -eq 2 ]; run dk-title auto a b; [ "$status" -eq 2 ]; run dk-title --what; [ "$status" -eq 2 ]
  run dk-title nosuch; [ "$status" -eq 1 ]; run dk-title set nosuch x; [ "$status" -eq 1 ]
  unset DK_TASK_DIR; HERDR_PANE_ID=wB:none run dk-title; [ "$status" -eq 1 ]
  refute compgen -G "$DK_ROOT/.sessions/title/*.name"
}
@test "AC3: 沒有 tab 或 rename 失敗，set 仍 exit 0 且名字有記下" {
  run dk-title set 新名; [ "$status" -eq 0 ]; [ "$(T dk_title_make "$d" session)" = "$P・新名" ]
  tab_on; HERDR_STUB_FAIL="tab rename" run dk-title set 新名二; [ "$status" -eq 0 ]
  dk-watch --once; [ "$(label wB:t9)" = "$P・新名二・準備中" ]
}

@test "AC3: 人改過的 tab，set 當下讀不到 label → 下一輪仍重新接手" {
  tab_on; dk-watch --once; human wB:t9 我的; env_set DK_WAVE 1; dk-watch --once
  HERDR_STUB_FAIL="tab get" run dk-title set 新名; [ "$status" -eq 0 ]
  dk-watch --once; [ "$(label wB:t9)" = "$P・新名・波1" ]
}

@test "AC3: 沒有記錄的 tab 也答對：佇列規劃 tab 被人改過、升級前的任務 tab 被人改過；沒改就是自動更新" {
  tab_on; run dk-title; [[ "$output" == *"tab 名：自動更新"* ]]                # dk/<短名>：守望會接手
  human wB:t9 人取的; run dk-title; [[ "$output" == *"tab 名：人改過"* ]]
  dk-watch --once; run dk-title; [[ "$output" == *"tab 名：人改過"* ]]         # 守望比對之後答案一樣
  queue_plan; dk-watch --once; run dk-title; [[ "$output" == *"tab 名：自動更新"* ]]
  human "$pt" 我的規劃; run dk-title; [[ "$output" == *"tab 名：人改過"* ]]
}
@test "AC3: 人改過的 tab，set 當下拿不到鎖 → 下一輪仍重新接手" {
  tab_on; dk-watch --once; human wB:t9 我的; env_set DK_WAVE 1; dk-watch --once
  mkdir "$PROJECT/nolock"; printf '#!/bin/sh\nexit 1\n' > "$PROJECT/nolock/flock"; chmod +x "$PROJECT/nolock/flock"
  PATH="$PROJECT/nolock:$PATH" run dk-title set 新名; [ "$status" -eq 0 ]; [ "$(label wB:t9)" = 我的 ]
  dk-watch --once; [ "$(label wB:t9)" = "$P・新名・波1" ]
  human wB:t9 又改了; env_set DK_WAVE 2; dk-watch --once; [ "$(label wB:t9)" = 又改了 ]   # 接手只算一次
}
@test "AC2: 交棒寫任務 tab 的記錄要等鎖，不被同時在寫的守望蓋掉" {
  mk; t="$DK_ROOT/.sessions/title"; mkdir -p "$t" "$PROJECT/raced"
  # tab create 返回前，另一個行程拿住鎖並讀了舊記錄，1 秒後才整份寫回
  cat > "$PROJECT/raced/herdr" <<S
#!/usr/bin/env bash
if [ "\$1 \$2" = "tab create" ]; then
  ( flock 9; : > "$PROJECT/held"; sleep 1; printf 'wB:t1\tauto\t舊\t\n' > "$t/$N"; : > "$PROJECT/done" ) 9>"$t/$N.lock" >/dev/null 2>&1 </dev/null 3>&- &
  while [ ! -e "$PROJECT/held" ]; do sleep 0.05; done
fi
exec "$REPO_ROOT/tests/stub/herdr" "\$@"
S
  chmod +x "$PROJECT/raced/herdr"
  PATH="$PROJECT/raced:$PATH" run dk-leader pay --run; [ "$status" -eq 0 ]
  while [ ! -e "$PROJECT/done" ]; do sleep 0.05; done
  grep -q '^wB:t2' "$t/$N"; grep -q '^wB:t1' "$t/$N"
}

# --- AC4／AC5：session 名與 RC ------------------------------------------------------
@test "AC4+AC5: 執行領導帶 --name 與 --remote-control，含空白的標題各是一個參數" {
  mk; run dk-leader pay --run; [ "$status" -eq 0 ]
  [ "$(argv)" = "$(printf '%s\n' --model opus --effort medium --permission-mode auto --add-dir "$PROJECT" --settings "$DK_ROOT/hooks/claude-leader.settings.json" --name "$P・金流 改版" --remote-control "$P・金流 改版")" ]
}
@test "AC4+AC5: 規劃領導只帶 --name；自訂名進執行領導的 session 標題" {
  run dk-leader pay '金 * 流'; [ "$status" -eq 0 ]
  [ "$(argv | tail -2)" = "$(printf '%s\n' --name "$P・金 * 流")" ]; refute_grep -- '--remote-control' "$HERDR_STUB_LOG"
  mk; dk-title set pay "新 名" >/dev/null; dk-leader pay --run >/dev/null
  [ "$(argv | tail -1)" = "$P・新 名" ]
}
@test "AC5: DK_RC 不是 1、讀不到、或只在環境變數裡 → 不帶" {
  mk; cp "$DK_ROOT/settings.env" "$PROJECT/s.bak"
  for v in 'DK_RC="0"' 'DK_RC=""' 'DK_RC="yes"' ''; do
    grep -v '^DK_RC=' "$PROJECT/s.bak" > "$DK_ROOT/settings.env"; echo "$v" >> "$DK_ROOT/settings.env"
    rm -f "$HERDR_STUB_RESPONSES"/agent_get.*.json
    DK_RC=1 run dk-leader pay --run; [ "$status" -eq 0 ]; [ "$(argv | tail -2 | head -1)" = --name ]
  done
  refute_grep -- '--remote-control' "$HERDR_STUB_LOG"
}
@test "AC5: codex、agy 沒有 RC 旗標；員工不帶" {
  mk; dk-leader pay --run --kind codex >/dev/null; refute_grep -- '--remote-control' "$HERDR_STUB_LOG"
  refute grep -q 'kind_rc_args' "$DK_ROOT/bin/dk-spawn" "$DK_ROOT/bin/dk-chore"
}
@test "AC5: agent start 失敗與首段提示失敗各印自己那句；沒帶 RC 時不印" {
  mk; HERDR_STUB_FAIL="agent start" run dk-leader pay --run; [ "$status" -eq 1 ]
  [[ "$output" == *"RC 確認"*"離開 claude"*"dk-leader pay --run"*"不支援"*'DK_RC="0"'* ]]; [[ "$output" != *"重送提示"* ]]
  HERDR_STUB_FAIL="agent prompt" run dk-leader pay --run; [ "$status" -eq 1 ]
  [[ "$output" == *"RC 確認"*"重送提示"*'DK_RC="0"'* ]]; [[ "$output" != *"離開 claude"* ]]
  rm -f "$HERDR_STUB_RESPONSES"/agent_get.*.json; echo 'DK_RC="0"' >> "$DK_ROOT/settings.env"
  for f in "agent start" "agent prompt"; do
    HERDR_STUB_FAIL="$f" run dk-leader pay --run; [ "$status" -eq 1 ]; [[ "$output" != *"RC"* ]]
    rm -f "$HERDR_STUB_RESPONSES"/agent_get.*.json
  done
}
@test "AC5: agent start 失敗後照提示離開 claude 再重跑 --run，走得完交棒而且不多開 tab" {
  mk; HERDR_STUB_FAIL="agent start" run dk-leader pay --run; [ "$status" -eq 1 ]
  run dk-leader pay --run; [ "$status" -eq 0 ]; [[ "$output" != *"已交棒"* ]]
  grep -q 'handoff run-leader pane wB:p10' "$d/process.md"; grep -q '^agent prompt leader-pay ' "$HERDR_STUB_LOG"
  [ "$(grep -c '^tab create' "$HERDR_STUB_LOG")" -eq 1 ]
}
@test "AC5: seed 與本倉 settings 的 DK_PRODUCT 都是空；DK_RC 本倉開、新安裝關（會上傳對話，要人自己開）" {
  s="$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"
  for f in "$REPO_ROOT/.dkbo/settings.env" "$s"; do grep -q '^DK_PRODUCT=""' "$f"; done
  grep -q '^DK_RC="1"' "$REPO_ROOT/.dkbo/settings.env"; grep -q '^DK_RC="0"' "$s"
}
