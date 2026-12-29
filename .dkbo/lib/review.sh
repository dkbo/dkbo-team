# shellcheck shell=bash
# 審查共用：kind 選擇、檔位驗證與 spawn 迴圈。dk-review（差異包）與 dk-brief-review（計畫）共用這一份。
# 需要先 source common.sh（dk_die）、載入 .task.env（DK_KIND_DOWN）與 settings.env（DK_REVIEW_TIER）。
# dk-review／dk-brief-review 沒有 source lib/kinds.sh（AC3 之前它們不需要），這裡的專案層查詢
# 要用到 dk_kind_down_notice —— 補一道 source 讓它自給自足，不必去改那兩支呼叫端（不屬於本檔所有權）。
# shellcheck disable=SC1091
[ -n "${DK_KIND_LOADED:-}" ] || { . "$DK_ROOT/lib/kinds.sh"; DK_KIND_LOADED=1; }
# 從自己的目錄載：dk-metrics --all 會帶別的專案的 DK_ROOT 進來，那裡不一定有這支
# shellcheck disable=SC1091
. "$(dirname "${BASH_SOURCE[0]}")/workers.sh"

dk_review_tier() { # TIER_FLAG → M|L；空字串表示沒給 --tier，改取 settings.env
  local tier="${1:-}" src="--tier"
  [ -n "$tier" ] || { tier="${DK_REVIEW_TIER:-}"; src="settings.env 的 DK_REVIEW_TIER"; }
  [[ "$tier" =~ ^[ML]$ ]] || dk_die "$src 是 '$tier'：reviewer 檔位只能是 M 或 L"
  printf '%s' "$tier"
}

dk_review_kinds() { # WANT CMD LABEL → 可用的 kind（≤3，濾掉本任務已熔斷與專案層已熔斷的）；全滅回非零
  local want="$1" cmd="$2" label="$3" k use="" notice
  dk_workers_kinds_ok "$want" "$cmd" || return 1   # 子代理模式只支援 claude：整張名單擋下，不挑著派
  for k in $want; do
    if [[ " ${DK_KIND_DOWN:-} " == *" $k "* ]]; then
      echo "$cmd: kind $k is down for this task; skipped" >&2; continue
    fi
    if notice=$(dk_kind_down_notice "$k"); then echo "$cmd: $notice" >&2; continue; fi
    use="$use $k"
  done
  # shellcheck disable=SC2086  # split kinds on purpose
  use=$(printf '%s\n' $use | head -3 | tr '\n' ' ')
  if [ -z "${use// /}" ]; then
    echo "$cmd: no reviewer kind available; record: dk-process \"$label skipped: all kinds down\"" >&2
    return 1
  fi
  printf '%s' "$use"
}

dk_review_prev() { # LABEL → 最新一行 `<LABEL> spawned` 的名單（前導空白、原樣 token）；沒有就空
  # dk-wave-close 與 dk-task-new --gate1 都只讀最後一行，所以補派時新行要帶著這份舊名單（AC4）
  local p="${DK_TASK_DIR:-}/process.md"
  [ -f "$p" ] || return 0
  { grep "^[^ ]* $1 spawned " "$p" || true; } | tail -1 | sed "s/^[^ ]* $1 spawned//"
}

dk_review_aliases() { # ALL_ALIASES KINDS [LABEL] → 前 N 個別名（N = kind 數），與 KINDS 一一對應；
  # 給 LABEL 時跳過它最新 spawned 行已用過的別名。池不夠分就死：重用別名等於在同名 reviewer 上再開一個
  local all="$1" n=0 k out="" used="" al tok
  # shellcheck disable=SC2086  # split kinds on purpose
  for k in $2; do n=$((n+1)); done
  if [ -n "${3:-}" ]; then
    for tok in $(dk_review_prev "$3"); do tok="${tok%%(*}"; used="$used ${tok##*-reviewer-} "; done
  fi
  for al in $all; do
    [ "$n" -gt 0 ] || break
    [[ "$used" == *" $al "* ]] && continue
    out="${out:+$out }$al"; n=$((n-1))
  done
  [ "$n" -eq 0 ] || dk_die "reviewer 別名用完了（池：$all；${3:-} 已派：${used:-無}）—— 關 pane 不會把別名還回來（已派名單只增不減），只能記 dk-process \"${3:-review} skipped: <理由>\" 收掉這一輪"
  printf '%s' "$out"
}

dk_review_spec_check() { # KINDS TIER MODEL EFFORT CMD — 指定的 model／effort 對每個 kind 都要合法；有一個不合法就說明並回 1
  # 沒給的那一半照 dk-spawn 的規矩取檔位值。dk-spawn 自己也會驗，但那時前面幾位已經派出去了
  local k spec err rf="$DK_ROOT/roles/reviewer.md" bad=0
  for k in $1; do
    if ! err=$( { dk_kind_load "$k"
      if [ "$k" = "$(dk_fm "$rf" kind)" ]; then spec=$(dk_fm_tier "$rf" "$2")
      else spec=$(printf '%s\n' "$KIND_DEFAULT_TIERS" | tr ' ' '\n' | awk -F= -v t="$2" '$1==t{print $2}'); fi
      dk_kind_args "$k" "${3:-${spec%%/*}}/${4:-${spec##*/}}" >/dev/null; } 2>&1 ); then
      echo "$5: ${err#dk: }" >&2; bad=1
    fi
  done
  [ "$bad" = 0 ] || { echo "$5: 指定的 --model／--effort 不是名單裡每個 kind 都能用，一位都沒派。改值，或用 --kinds 只留能用的" >&2; return 1; }
}

# 兩支審查腳本的差別只在「審什麼」：切片用哪份範本、別名怎麼取、訊息裡叫什麼名字。
# 派工本身（逐位 spawn、rc 與空輸出的三種下場、spawned 累積、全滅才死）完全一樣。
# 切法是兩段：呼叫端自己跑 render 迴圈把切片產齊，這一支只管派 —— 它假設
# briefs/reviewer-<別名>.md 已經在那裡。沒有回呼、沒有 eval，bash 3.2 相容。
dk_review_spawn() { # KINDS ALIASES TIER CMD LABEL [EFFORT] [ROUND] [MODEL] — ALIASES 與 KINDS 一一對應（見 dk_review_aliases）；
  # 切片須已產在 briefs/reviewer-<別名>.md。EFFORT 非空就照傳 dk-spawn --effort（檔位照實記），MODEL 同理傳 --model。
  # ROUND 非空（計畫審查第 2 輪起）就把該輪的報告路徑傳給 dk-spawn --report，首段提示才與切片一致
  local kinds="$1" tier="$3" cmd="$4" label="$5" effort="${6:-}" round="${7:-}" model="${8:-}"
  local k al out rc rpt spawned="" failed=""
  # 用位置參數走訪別名：函式的 $@ 在上面五個值存進 local 之後就沒人要了，而 bash 3.2
  # 沒有好用的「取陣列第 n 個」寫法。
  # shellcheck disable=SC2086  # split aliases on purpose
  set -- $2
  for k in $kinds; do
    al="$1"; shift
    rpt=""; [ -z "$round" ] || rpt=$(dk_brief_report "$DK_TASK_DIR" "$round" "$al")
    if out=$("$DK_ROOT/bin/dk-spawn" reviewer "$al" --isolated --kind "$k" --tier "$tier" ${model:+--model "$model"} ${effort:+--effort "$effort"} ${rpt:+--report "$rpt"}); then rc=0; else rc=$?; fi
    if [ -n "$out" ] && [ "$rc" = 0 ]; then
      spawned="$spawned ${out%% *}($k)"
    elif [ -n "$out" ]; then
      spawned="$spawned ${out%% *}($k,prompt-failed)"
      echo "$cmd: first prompt to ${out%% *} failed; herdr agent read it, then re-prompt" >&2
    else
      echo "$cmd: could not spawn reviewer $al ($k)" >&2; failed="$failed $k"
    fi
  done
  [ -n "$spawned" ] || dk_die "no reviewer spawned (dk-spawn failed for:$failed); $(if dk_subagents; then echo 看上面 dk-spawn 的訊息; else echo check herdr; fi), then retry $cmd or record: dk-process \"$label skipped: <理由>\""
  spawned="$(dk_review_prev "$label")$spawned"   # 補派：新行＝舊名單＋這次派的（AC4）
  dk_process "$label spawned$spawned"
  echo "$label:$spawned"
}

# ---- 計畫審查收斂迴圈（輪、必改數、走勢）--------------------------------------------
# 名詞照任務 brief 的「名詞」一節：每開一輪或輪內補派記一條 `brief-review round <N> <別名…>`，
# 同一個 N 以最後一條為準；verdict／skipped 行屬於它之前最後一條 round 行的那一輪；第一條
# round 行之前的一切（舊制）算第 1 輪。dk-task-new --gate1 與 dk-brief-review 都只用這幾支，
# 不各寫一份解析。上面的 dk_review_prev／dk_review_aliases 是波審查也在用的，這裡一個字都不碰。
DK_BRIEF_CAP=4   # 有效輪上限：到了還沒收斂就停下來交人決定

dk_brief_events() { # DIR → 每條 brief-review 行一列 "<輪> <類型> <brief-review 之後的原文>"
  # 類型：round｜spawned｜verdict｜skipped｜over-cap｜settled｜other（走勢之類的自由註記）
  local p="$1/process.md"
  [ -f "$p" ] || return 0
  awk '$2 == "brief-review" {
    rest = $0; sub(/^[^ ]+ brief-review /, "", rest); t = $3
    if (t == "round" && $4 ~ /^[0-9]+$/) cur = $4 + 0
    else if (t == "spawned" || t == "verdict") { }
    else if (t == "skipped:") t = "skipped"
    else if (t == "over-cap:") t = "over-cap"
    else if (t == "settled" && $4 ~ /^[0-9]+:$/) { }
    else t = "other"
    print (cur ? cur : 1), t, rest
  }' "$p"
}

dk_brief_members() { # DIR → 每輪一列 "<N> <別名…>"，N 遞增；一輪都沒有就不印
  # 第 1 輪沒有 round 1 行（舊制）時，成員取第一條 round 行之前最後一條 spawned 名單。例外：舊制任務
  # --recheck 派替補時，替補的 spawned 行緊接在 round 2 行之前、名單已含替補 —— 那一條屬於第 2 輪，
  # 改取它前一條 spawned。只有三件事都成立才算替補：那條 spawned 比前一條多出的別名全在 round 行裡、
  # 都不在前一條 spawned 裡，而且前一條 spawned 裡沒出現在 round 行的人（被替補者）不少於新增的人數。
  # 舊制 verdict 後補派、還沒裁定就 --recheck（全員續看、沒人被替補）不符合第三條，補派的人仍算第 1 輪。
  dk_brief_events "$1" | awk '
    function aliases(s,   out, i, n, tok, a) {
      n = split(s, tok, " "); out = ""
      for (i = 1; i <= n; i++) if (match(tok[i], /reviewer-p[0-9]+/)) {
        a = substr(tok[i], RSTART + 9, RLENGTH - 9); out = out " " a
      }
      return out
    }
    function has(list, a) { return index(list " ", " " a " ") > 0 }
    function replaced(prev, cur, rl,   tok, i, n, add, gone) { # cur 比 prev 多出的人是替補嗎
      n = split(cur, tok, " "); add = 0
      for (i = 1; i <= n; i++) if (!has(prev, tok[i])) { if (!has(rl, tok[i])) return 0; add++ }
      n = split(prev, tok, " "); gone = 0
      for (i = 1; i <= n; i++) if (!has(rl, tok[i])) gone++
      return add > 0 && gone >= add
    }
    $2 == "round" {
      n = $4 + 0; m = ""; for (i = 5; i <= NF; i++) m = m " " $i
      if (!(n in mem)) ord[++k] = n
      mem[n] = m
      if (!first) { first = n; if (n >= 2 && lastsp && replaced(prevsp, sp, m)) sp = prevsp }
      lastsp = 0; next
    }
    $2 == "spawned" && !first { prevsp = sp; sp = aliases($0); lastsp = 1; next }
    { lastsp = 0 }
    END {
      if (!(1 in mem) && sp != "") { mem[1] = sp; ord[++k] = 1 }
      for (i = 1; i <= k; i++) for (j = i + 1; j <= k; j++) if (ord[j] < ord[i]) { t = ord[i]; ord[i] = ord[j]; ord[j] = t }
      for (i = 1; i <= k; i++) if (mem[ord[i]] != "") print ord[i] mem[ord[i]]
    }'
}

dk_brief_decisions() { # DIR N → 屬於第 N 輪的 verdict／skipped 行（brief-review 之後的原文），照記錄順序
  dk_brief_events "$1" | awk -v n="$2" '$1 == n && ($2 == "verdict" || $2 == "skipped") { sub(/^[^ ]+ [^ ]+ /, ""); print }'
}

dk_brief_report() { # DIR N ALIAS → 第 N 輪報告路徑（第 1 輪沿用舊路徑）
  if [ "$2" = 1 ]; then printf '%s' "$1/state/reviewer-$3.report.md"
  else printf '%s' "$1/state/reviewer-$3.r$2.report.md"; fi
}

dk_brief_snap() { # DIR N → 第 N 輪 reviewer 讀的那一份 brief（dk-brief-review 開輪時存）
  printf '%s' "$1/briefs/brief.r$2.md"
}

dk_brief_conclusion() { # REPORT → 必改數（可以開工＝0）；檔不在、沒有 ## 結論、或比對不上印空
  local line re='^(可以開工|要改 *([0-9]+) *處)'
  [ -f "$1" ] || return 0
  line=$(awk 'f && NF { print; exit } /^## *結論/ { f = 1 }' "$1")
  line="${line#"${line%%[![:space:]]*}"}"; line="${line%"${line##*[![:space:]]}"}"
  line="${line#\`}"   # 成對反引號的前一半；後一半落在前綴之後，比對本來就不看
  [[ "$line" =~ $re ]] || return 0
  if [ -n "${BASH_REMATCH[2]}" ]; then printf '%s' "$((10#${BASH_REMATCH[2]}))"; else printf 0; fi
}

dk_brief_mentions() { # ALIAS → 讀 stdin 的 verdict 行，印錨定提到 <別名>: 的那幾行
  # 錨定：緊接在開頭的 `verdict ` 之後，或在 `/` 之後（前後可有任意空白）。自由文字裡的 p2: 不算。
  grep -E "(^verdict[[:space:]]+|/[[:space:]]*)$1:" || true
}

dk_brief_alias_must() { # DIR N ALIAS → 數字｜skip｜none（沒交代）
  # 0 只能來自報告：報告有結論就以它為準；沒有才看該輪 verdict 的回退值，而回退值只認「要改 N」。
  local c v rest re='^[[:space:]]*要改[[:space:]]*([0-9]+)'
  c=$(dk_brief_conclusion "$(dk_brief_report "$1" "$2" "$3")")
  [ -z "$c" ] || { printf '%s' "$c"; return 0; }
  v=$(dk_brief_decisions "$1" "$2" | { grep '^verdict' || true; } | dk_brief_mentions "$3" | tail -1)
  [ -n "$v" ] || { printf none; return 0; }
  rest=$(printf '%s\n' "$v" | sed -E "s#^verdict[[:space:]]+$3:#/$3:#; s#^.*/[[:space:]]*$3:##")
  if [[ "$rest" =~ $re ]]; then printf '%s' "$((10#${BASH_REMATCH[1]}))"; else printf skip; fi
}

dk_brief_rounds() { # DIR → 每輪一列 "<N> <必改數|skip> <該輪別名…>"；非有效輪（全員略過）印 skip
  local n als a m sum valid
  while read -r n als; do
    [ -n "$n" ] || continue
    sum=0; valid=0
    for a in $als; do
      m=$(dk_brief_alias_must "$1" "$n" "$a")
      case "$m" in skip|none) ;; *) sum=$((sum + m)); valid=1;; esac
    done
    if [ "$valid" = 1 ]; then echo "$n $sum $als"; else echo "$n skip $als"; fi
  done <<< "$(dk_brief_members "$1")"
}

dk_brief_trend() { # DIR → 「必改數走勢：第1輪 4 → 第2輪 0」；沒有有效輪印空
  dk_brief_rounds "$1" | awk '$2 != "skip" { s = s (s == "" ? "" : " → ") "第" $1 "輪 " $2 }
    END { if (s != "") print "必改數走勢：" s }'
}

dk_brief_tally() { # stdin＝dk_brief_rounds 的輸出 → "<有效輪數> <最後有效輪必改數|-> <最後一輪 N|0>"
  # 收斂＝有效輪數 0 或最後有效輪必改數 0
  awk '{ last = $1 } $2 != "skip" { v++; m = $2 } END { print v + 0, (v ? m : "-"), last + 0 }'
}

dk_brief_queued() { # DIR SHORT — 佇列（含 BOSS）派的題嗎：佇列目錄在，或建任務時留了記號。
  # 只看目錄不夠：held、stopped 的項目可以 dk-queue remove，任務還在，不能因此就能收尾。
  [ -d "$(dk_queue_dir "$2")" ] || grep -q '^DK_QUEUED="1"$' "$1/.task.env" 2>/dev/null
}

dk_brief_settled() { # DIR N → 第 N 輪最後一條 verdict 之後的 settled 交代，一列一條「<別名>#<i>: <怎麼處理>」
  # 錨定同 dk_brief_mentions：緊接在 `settled <N>:` 或 `/` 之後的 <別名>#<i>: 才算；怎麼處理是空白、或照抄範例的「<怎麼處理>」不算。
  dk_brief_events "$1" | awk -v n="$2" '
    function emit(k, v) { sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v); if (k != "" && v != "" && index(v, "<怎麼處理>") == 0) out = out k ": " v "\n" }
    $2 == "verdict" && $1 == n { seen = 1; out = ""; next }
    $2 == "settled" && seen && $4 + 0 == n + 0 {
      s = $0; sub(/^[^ ]+ settled settled [0-9]+:/, "", s); s = "/" s; key = ""
      while (match(s, /\/[ \t]*p[0-9]+#[0-9]+:/)) {
        emit(key, substr(s, 1, RSTART - 1))
        key = substr(s, RSTART + 1, RLENGTH - 2); gsub(/[ \t]/, "", key); s = substr(s, RSTART + RLENGTH)
      }
      emit(key, s)
    }
    END { printf "%s", out }'
}

dk_brief_unsettled() { # DIR N SETTLED 別名… → 第 N 輪還沒交代的必改「p1#2、p2#1」；都交代了印空
  local dir="$1" n="$2" have="$3" a m i miss=""; shift 3
  for a in "$@"; do
    m=$(dk_brief_alias_must "$dir" "$n" "$a")
    case "$m" in skip|none) continue;; esac
    i=1
    while [ "$i" -le "$m" ]; do
      [[ $'\n'"$have" == *$'\n'"$a#$i: "* ]] || miss="$miss${miss:+、}$a#$i"
      i=$((i + 1))
    done
  done
  printf '%s' "$miss"
}

dk_brief_overcap_check() { # TEXT — 人的原話：不得為空、不得含換行或 " $ ` \（它要原樣落進 process.md 的一行）
  [ -n "$1" ] || dk_die "--over-cap 要帶人的原話（不能是空的）"
  case "$1" in
    *$'\n'*|*\"*|*\$*|*\`*|*\\*) dk_die "--over-cap 的原話不得含換行、\"、\$、反引號或反斜線：改寫成一行再帶";;
  esac
}

dk_brief_cap_msg() { # TREND → 到上限時的整段訊息（dk-task-new --gate1 與 dk-brief-review --recheck 共用）
  printf '%s\n%s\n%s\n%s\n%s' "$1" \
    "已到上限 $DK_BRIEF_CAP 輪，停下來把走勢給人看，由人決定（領導不得自己判斷「夠了」）：" \
    "  照現狀開工 → 把人的原話給人看過、關掉 reviewer pane 後 dk-task-new $DK_SHORT --gate1 --over-cap \"<人的原話>\"" \
    "  再審一輪 → dk-brief-review --recheck --over-cap \"<人的原話>\"" \
    "  不做了 → dk-task-close --abandon"
}
