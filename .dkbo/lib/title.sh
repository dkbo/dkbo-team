# shellcheck shell=bash
# 給人看的標題：任務 tab 是「產品・任務・狀態」，session 與 RC 是「產品・任務」。Source，不執行。
# 狀態不另外記，每次從 process.md 與 .task.env 的事實推導。取名是錦上添花：這裡的失敗一律不往上傳，
# 只在 .sessions/<任務資料夾名>.watch.log 記一行，同一句不重複記。
#
# .sessions/title/ 底下（不進版控）：
#   <任務資料夾名>        tab 記錄，一個 tab 一列：tab id、auto|manual、上次設的 label、將要設的 label
#                         （tab 字元分隔）。逐 tab 記，所以交棒換 tab 就自然重新開始，交棒失敗退回規劃 tab 也接得上。
#   <任務資料夾名>.name   dk-title set 的自訂名
#   <任務資料夾名>.take   人要 dkbo 重新接手 tab 名，還沒做成（拿不到鎖、讀不到 label）；做成就刪
#   <任務資料夾名>.lock   鎖：改記錄檔一律在鎖內（dk_title_locked）
command -v dk_utf8_trunc >/dev/null 2>&1 || . "$DK_ROOT/lib/kinds.sh"

dk_title_file() { echo "$DK_ROOT/.sessions/title/$1"; }
dk_title_env() { # DIR KEY → .task.env 的值。不 source：這裡常要看不是自己綁定的任務，不能蓋掉呼叫端的 DK_*
  sed -n "s/^$2=\"\(.*\)\"\$/\1/p" "$1/.task.env" 2>/dev/null | tail -1 || true
}
dk_title_clean() { # TEXT → 換行與控制字元換成空白、連續空白併成一個、去頭尾空白
  local s="${1//[[:cntrl:]]/ }"
  while [[ "$s" == *"  "* ]]; do s=${s//  / }; done
  s=${s# }; printf '%s' "${s% }"
}
dk_title_len() { printf '%s' "$1" | LC_ALL=C tr -d '\200-\277' | wc -c | tr -d ' '; }   # 字元數：不數 UTF-8 延續位元組，不靠 locale
dk_title_product() { # 每次重讀 settings.env：守望是常駐的，產品名中途改了也要跟上。繼承來的環境變數不算
  local v
  v=$(
    DK_PRODUCT=""
    # shellcheck disable=SC1091
    [ ! -f "$DK_ROOT/settings.env" ] || . "$DK_ROOT/settings.env" >/dev/null 2>&1
    printf '%s' "$DK_PRODUCT"
  ) || v=""
  v=$(dk_title_clean "$v")
  [ -n "$v" ] || v=$(dk_title_clean "$(basename "$DK_PROJECT_ROOT")")
  printf '%s' "$v"
}
dk_title_compose() { # PRODUCT TASK [STATUS] → 標題。超過 60 個字元只截任務名，至少留 1 個字元加「…」
  local p t s="${3:-}" keep
  p=$(dk_title_clean "$1"); t=$(dk_title_clean "$2"); [ -z "$s" ] || s="・$s"
  while [[ "$p" == -* ]]; do p=${p#-}; done   # 開頭的 - 會被 CLI 當成旗標
  keep=$((60 - $(dk_title_len "$p・$s")))      # 任務名放得下的字元數
  if [ "$(dk_title_len "$t")" -gt "$keep" ]; then
    keep=$((keep - 1)); [ "$keep" -ge 1 ] || keep=1
    if [ "$(dk_title_len "$t")" -gt $((keep + 1)) ]; then t=$(dk_utf8_trunc "$t" "$keep"); t="${t% }…"; fi
  fi
  printf '%s・%s%s\n' "$p" "$t" "$s"
}
dk_title_task() { # DIR → 任務名：自訂名 > DK_DISPLAY > 短名
  local v
  v=$(cat "$(dk_title_file "$(basename "$1")").name" 2>/dev/null) || v=""
  [ -n "$v" ] || v=$(dk_title_env "$1" DK_DISPLAY)
  [ -n "$(dk_title_clean "$v")" ] || v=$(dk_title_env "$1" DK_SHORT)
  printf '%s' "$v"
}
dk_title_pending() { # DIR SINCE → 0 表示有 SINCE（空＝不限）之後建的未決待決項
  local log="$DK_ROOT/.sessions/pending.log" name r
  name=$(basename "$1")
  grep -qF "\"$name\"" "$log" 2>/dev/null || return 1
  r=$(jq -Rn --arg t "$name" --arg since "$2" '[inputs | fromjson?] | reduce .[] as $r ({};
        if $r.op == "add" then .[$r.n | tostring] = $r else del(.[$r.n | tostring]) end)
      | any(.[]; .task == $t and .at >= $since)' "$log" 2>/dev/null) || return 1
  [ "$r" = true ]
}
dk_title_status() { # DIR → 狀態字。只比對 process.md 的欄位，自由文字行（ruling:、minor: …）提到同樣字樣不算
  local n fin ask rev hand closed since
  n=$(dk_title_env "$1" DK_WAVE); [[ "$n" =~ ^[0-9]+$ ]] || n=""
  read -r fin ask rev hand closed since <<< "$(awk -v n="$n" '
    $2 == "task-close" && ($3 == "merged" || $3 == "in-tree") { fin = "已完成"; next }
    $2 == "task-close" && $3 == "abandoned:" { fin = "已放棄"; next }
    $2 == "auto-declined:" || $2 == "merge-conflict" { ask = 1; next }
    $2 == "task-close" && $3 ~ /^(merge-failed|local-changes):?$/ { ask = 1; next }
    $2 == "gate1-held:" { held = 1; next }
    $2 == "gate1" && $3 == "approved" && NF == 3 { held = 0; next }
    $2 == "wave-open" && $3 ~ /^[0-9]+$/ { ask = 0; held = 0; since = $1; next }
    $2 == "review" && n != "" && $3 == n && $4 == "spawned" { rev = 1; next }
    $2 == "review" && n != "" && $3 == n && ($4 == "verdict" || $4 == "skipped:") { rev = 0; next }
    $2 == "handoff" && $3 == "run-leader" { hand = 1; next }
    ($2 == "wave-close" || $2 == "wave-close:") && / agents closed$/ { closed = 1 }
    END { print (fin == "" ? "-" : fin), (ask || held) + 0, rev + 0, hand + 0, closed + 0, since }' "$1/process.md" 2>/dev/null)" || true
  if [ "${fin:--}" != - ]; then echo "$fin"
  elif [ "${ask:-0}" = 1 ] || dk_title_pending "$1" "${since:-}"; then echo 等你決定
  elif [ -n "$n" ]; then if [ "${rev:-0}" = 1 ]; then echo "波${n}審查"; else echo "波$n"; fi
  elif [ "${hand:-0}" = 1 ]; then if [ "${closed:-0}" = 1 ]; then echo 收尾; else echo 準備中; fi
  else echo 計畫中; fi
}
dk_title_make() { # DIR tab|session [STATUS] → 標題
  local s=""
  if [ "$2" = tab ]; then
    s="${3:-$(dk_title_status "$1")}"
    # 任務 tab 已經開好、handoff 行還沒寫的那幾秒（或交棒失敗）：照建立時的「準備中」，不要閃回計畫中
    if [ "$s" = 計畫中 ] && [ -n "$(dk_title_env "$1" DK_TASK_TAB)" ]; then s=準備中; fi
  fi
  dk_title_compose "$(dk_title_product)" "$(dk_title_task "$1")" "$s"
}

# ── tab 更新 ──────────────────────────────────────────────────────────────────
dk_title_tab() { # DIR → 這個任務的 tab id：任務 tab；還沒交棒的佇列任務是規劃 tab；都沒有就空
  local t; t=$(dk_title_env "$1" DK_TASK_TAB)
  [ -n "$t" ] || t=$(dk_queue_get "$(dk_title_env "$1" DK_SHORT)" tab)
  printf '%s' "$t"
}
dk_title_row() { # NAME TAB → 「auto|manual<TAB>上次設的<TAB>將要設的」；沒有記錄就空
  T="$2" awk -F'\t' '$1 == ENVIRON["T"] { r = $2 "\t" $3 "\t" $4 } END { if (r != "") print r }' "$(dk_title_file "$1")" 2>/dev/null || true
}
dk_title_record() { # NAME TAB auto|manual SET [PENDING] — 取代這個 tab 的那一列。讀整檔再寫回，要在鎖內叫
  local f; f=$(dk_title_file "$1")
  mkdir -p "$DK_ROOT/.sessions/title" || return 1
  { if [ -f "$f" ]; then T="$2" awk -F'\t' '$1 != ENVIRON["T"]' "$f"; fi
    printf '%s\t%s\t%s\t%s\n' "$2" "$3" "$4" "${5:-}"; } > "$f.tmp.$$" && mv "$f.tmp.$$" "$f"
}
dk_title_live() { # TAB → herdr 上現在的 label（已正規化）；讀不到回非零
  local l
  l=$(herdr tab get "$1" 2>/dev/null </dev/null) || return 1
  l=$(printf '%s' "$l" | jq -r '.result.tab.label // empty' 2>/dev/null) || return 1
  l=$(dk_title_clean "$l"); [ -n "$l" ] || return 1
  printf '%s' "$l"
}
dk_title_note() { # NAME TEXT — 同一句只記一次
  local f="$DK_ROOT/.sessions/$1.watch.log"
  grep -qF "title: $2" "$f" 2>/dev/null || echo "$(dk_now) title: $2" >> "$f" 2>/dev/null || true
}
dk_title_locked() { # NAME CMD… — 在這個任務的標題鎖內跑 CMD；等 5 秒拿不到就不跑、回非零。沒有 flock 就不鎖
  local name="$1"; shift
  mkdir -p "$DK_ROOT/.sessions/title" 2>/dev/null || return 1
  (
    if command -v flock >/dev/null 2>&1; then flock -w 5 9 || exit 1; fi
    "$@"
  ) 9>"$(dk_title_file "$name").lock"
}
dk_title_last() { # DIR TAB → 同 dk_title_row 的形狀，但沒有記錄時補上「dkbo 最後設的應該是什麼」
  local row short set=""
  row=$(dk_title_row "$(basename "$1")" "$2")
  if [ -z "$row" ]; then
    short=$(dk_title_env "$1" DK_SHORT)
    # 規劃 tab 建立時還沒有任務資料夾，建立時的 label 記在佇列項裡；都沒有＝升級前就在跑的任務，label 是 dk/<短名>
    [ "$2" != "$(dk_queue_get "$short" tab)" ] || set=$(dk_queue_get "$short" tablabel)
    row="auto"$'\t'"${set:-dk/$short}"$'\t'
  fi
  printf '%s\n' "$row"
}
dk_title_touched() { # DIR TAB CUR WANT → 0＝人改過。CUR 空＝讀不到，只看記錄。守望與 dk-title 共用這一個判法
  local st set pend
  [ ! -e "$(dk_title_file "$(basename "$1")").take" ] || return 1
  IFS=$'\t' read -r st set pend <<< "$(dk_title_last "$1" "$2")"
  [ "$st" != manual ] || return 0
  [ -n "$3" ] && [ "$3" != "$4" ] && [ "$3" != "$set" ] && [ "$3" != "$pend" ]
}
dk_title_sync() { # DIR [force] — 讓 tab 名跟上現在的標題；force（dk-title 用）連人改過的也重新接手
  # 永遠回 0。讀 label、rename、寫記錄都在同一把鎖內，標題也在鎖內才算：守望與 dk-title／dk-task-close
  # 同時跑時，後拿到鎖的一定用最新的事實，不會把舊狀態蓋回去。
  local name; name=$(basename "$1")
  [ "$(dk_task_workers "$1")" = panes ] || return 0   # 子代理模式沒有 tab，也不碰 herdr
  [ -n "$(dk_title_tab "$1")" ] || return 0
  # 接手的意思先落檔再搶鎖：這次做不成，守望下一輪也會照做
  if [ "${2:-}" = force ]; then { mkdir -p "$DK_ROOT/.sessions/title" && : > "$(dk_title_file "$name").take"; } 2>/dev/null || true; fi
  dk_title_locked "$name" dk__title_sync_locked "$1" "$name" || true
  return 0
}
dk__title_sync_locked() { # DIR NAME
  local tab want cur st set pend take; take="$(dk_title_file "$2").take"
  tab=$(dk_title_tab "$1"); want=$(dk_title_make "$1" tab)
  IFS=$'\t' read -r st set pend <<< "$(dk_title_last "$1" "$tab")"
  if [ ! -e "$take" ]; then
    [ "$st" != manual ] || return 0
    if [ "$set" = "$want" ] && [ -z "$pend" ]; then return 0; fi
  fi
  if ! cur=$(dk_title_live "$tab"); then dk_title_note "$2" "讀不到 tab $tab 的名字"; return 0; fi
  if dk_title_touched "$1" "$tab" "$cur" "$want"; then dk_title_record "$2" "$tab" manual "$cur"; return 0; fi
  # 先記下將要設的值再 rename：做到一半被殺，下一輪看到新 label 才知道是自己設的
  dk_title_record "$2" "$tab" auto "$cur" "$want" || return 0
  rm -f "$take"   # 記錄已經是 auto，接手做成了；rename 失敗下一輪照一般路徑重試
  if [ "$cur" != "$want" ] && ! herdr tab rename "$tab" "$want" >/dev/null 2>&1 </dev/null; then
    dk_title_note "$2" "tab $tab 改名失敗"; return 0
  fi
  dk_title_record "$2" "$tab" auto "$want" || true
}
