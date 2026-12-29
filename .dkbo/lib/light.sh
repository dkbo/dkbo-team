# shellcheck shell=bash
# 輕量雜務（dk-chore --light）：1 位做、1 位審、測試綠才合併。Source，不要執行。
# 需要先 source common.sh；派人與核對還要 frontmatter、kinds、prompt、repos、tier、workers（見 dk-chore）。
#
# 執行記錄 .sessions/chores/<agent> 比一般雜務多這些鍵（dk_light_set 改寫，同一個鍵以最後一行為準）：
#   light=1 workers= files= outside= tests= tsha=測試紅的 commit ｜ 做的人 spec= wid= wline= wat= whand=
#   wmix=1／rmix=1：子代理還沒停就又被指派過，之後的 [DONE] 分不出是哪一件的（見 dk_light_stopped）
#   審的人 rkind= rspec= rid= rpane= rline= rat= rhand= ｜ round=第幾輪 rsha=審過（或正在審）的 commit
# wline／rline 是最後一次指派當下 messages.log 的行數：只有之後的 [DONE] 才算數。wat／rat 是當下的 epoch。
# 審查用的檔放 .sessions/light/<agent>/（.sessions/chores/ 每個檔都算一件在跑的雜務）：
#   dev.dispatch.md、review.dispatch.md、r<輪>.diff、r<輪>.report.md

dk_light_rec() { printf '%s' "$DK_ROOT/.sessions/chores/$1"; }
dk_light_dir() { printf '%s' "$DK_ROOT/.sessions/light/$1"; }
dk_light_get() { { sed -n "s/^$2=//p" "$(dk_light_rec "$1")" 2>/dev/null || true; } | tail -1; }   # AGENT KEY
dk__light_line() { printf '%s' "$1" | tr '\r\n' '  '; }
dk_light_settings() { # 載入設定，測試指令只認專案那份 settings.env
  # 前面載過一次的話，本機那條 DK_TEST_CMD_<名> 還在環境裡，--project-tests 不會清它。一般雜務照舊吃得到，只有輕量要清
  local v
  for v in ${!DK_TEST_CMD_@}; do unset "$v"; done
  dk_settings --project-tests
}
# ── 鎖 ────────────────────────────────────────────────────────────────────────
# macOS 沒有 flock：先把 pid 寫進自己的檔，再用 ln 佔位（目標在就失敗，內容一出現就是完整的）。
# 鎖放 .sessions/light/：.sessions/chores/ 每個檔都會被當成一件雜務。
dk__light_stale() { # LOCK → 0＝持有的行程不在了，或放超過 10 分鐘（正常只要幾秒；pid 可能被別人撿去用）
  local p
  p=$(cat "$1" 2>/dev/null) || return 1
  if ! [[ "$p" =~ ^[0-9]+$ ]] || ! kill -0 "$p" 2>/dev/null; then [ -e "$1" ]; return; fi
  [ -n "$(find "$1" -mmin +10 2>/dev/null)" ]
}
dk_light_lock() { # 名字 最多等幾秒 → 0＝拿到；等不到就說明並回 1，呼叫端不得往下寫
  local dir="$DK_ROOT/.sessions/light" l t n=0 max
  max=$(( ${DK_LIGHT_LOCK_WAIT:-$2} * 10 )); l="$dir/$1.lock"
  mkdir -p "$dir" && t=$(mktemp "$dir/.lock.XXXXXX") || return 1
  echo "$$" > "$t" || { rm -f "$t"; return 1; }
  while ! ln "$t" "$l" 2>/dev/null; do
    # 清殘留的鎖要先佔 .steal，拿到後再查一次：不然兩個人同時清，後到的會清掉先到的新鎖
    if dk__light_stale "$l" && mkdir "$l.steal" 2>/dev/null; then
      if dk__light_stale "$l"; then rm -f "$l"; fi
      rmdir "$l.steal"; continue
    fi
    if [ -n "$(find "$l.steal" -prune -mmin +10 2>/dev/null)" ]; then rmdir "$l.steal" 2>/dev/null || true; fi
    if [ "$n" -ge "$max" ]; then
      rm -f "$t"
      echo "dk: 等不到鎖 $l（行程 $(cat "$l" 2>/dev/null || echo ?) 拿著），什麼都沒寫；稍後重跑。確定沒有別的 dk-chore 在跑，就刪掉這個檔再重跑" >&2; return 1
    fi
    n=$((n + 1)); sleep 0.1
  done
  rm -f "$t"
}
dk_light_unlock() { # 名字 — 只放自己的
  local l="$DK_ROOT/.sessions/light/$1.lock"
  if [ "$(cat "$l" 2>/dev/null)" = "$$" ]; then rm -f "$l"; fi
}
dk_light_set() { # AGENT KEY VALUE [KEY VALUE…] — 一次換掉幾個鍵；鎖著改暫存檔再 mv，任何一步失敗就回 1、記錄不動
  local who="$1" rc=0
  dk_light_lock "$who" 10 || return 1
  dk__light_write "$@" || rc=1
  dk_light_unlock "$who"
  [ "$rc" = 0 ] || echo "dk: $who 的執行記錄沒寫成（$(dk_light_rec "$who") 讀不到或寫不進去）" >&2
  return "$rc"
}
dk__light_write() { # 同上，呼叫端已拿著鎖
  local f t rc; f=$(dk_light_rec "$1"); shift
  t=$(mktemp "$DK_ROOT/.sessions/light/.rec.XXXXXX") || return 1
  if ! cp "$f" "$t" 2>/dev/null; then rm -f "$t"; return 1; fi
  while [ $# -ge 2 ]; do
    rc=0; grep -v "^$1=" "$t" > "$t.new" || rc=$?   # 1＝剛好沒有別的行；其他都是讀檔失敗，不能當成空的
    if [ "$rc" -gt 1 ] || ! printf '%s=%s\n' "$1" "$(dk__light_line "$2")" >> "$t.new" || ! mv "$t.new" "$t"; then
      rm -f "$t" "$t.new"; return 1
    fi
    shift 2
  done
  mv "$t" "$f" || { rm -f "$t"; return 1; }
}
dk_light_is() { grep -qx 'light=1' "$(dk_light_rec "$1")" 2>/dev/null; }
dk__light_tail() { printf '%s' "${1##*/tasks/_chores/}"; }   # 雜務檔路徑 → <日期>/<檔>，不含專案根
dk_light_orphans() { # → INDEX 上還沒關、又找不到執行記錄的輕量雜務，一行「<模式> <日期>/<檔>」
  # INDEX 那一列只有領導這邊會寫。收尾會把裡面的專案根換成 <專案根> 或 ~，所以只比 _chores/ 之後的尾段
  local m p a live=$'\n'
  for a in "$DK_ROOT/.sessions/chores/"*; do
    a=$(basename "$a"); case "$a" in *.*) continue;; esac
    if dk_light_is "$a"; then live="$live$(dk__light_tail "$(dk_light_get "$a" file)")"$'\n'; fi
  done
  while read -r m p; do
    p=$(dk__light_tail "$p")
    [ -z "$m" ] || [[ "$live" == *$'\n'"$p"$'\n'* ]] || echo "$m $p"
  done <<< "$(sed -n 's/^.*| chore | working | 輕量（\([a-z]*\)）：\(.*\) |$/\1 \2/p' "$DK_ROOT/tasks/INDEX.md" 2>/dev/null || true)"
}
dk_light_lost() { # AGENT → 記錄檔不見、還沒關閉的輕量雜務：一行「<模式> <雜務檔>」；不是就印空
  # 雜務檔員工可以改掉、改名、搬走：對不上檔名時，只要 INDEX 還有找不到記錄的輕量雜務，就當成是它
  local f m o x orphans out=""
  orphans=$(dk_light_orphans)
  for f in "$DK_ROOT/tasks/_chores/"*.md "$DK_ROOT/tasks/_chores/"*/*.md; do
    [ -f "$f" ] && grep -q "^成員：$1 " "$f" && ! grep -q '^關閉：' "$f" || continue
    m=$(sed -n 's/^輕量：\([a-z]*\)$/\1/p' "$f" | head -1)
    while read -r o x; do
      if [ -n "$o" ] && [ "$x" = "$(dk__light_tail "$f")" ]; then m="$o"; fi
    done <<< "$orphans"
    if [ -z "$m" ] && [ -n "$orphans" ]; then m="${orphans%% *}"; fi
    [ -z "$m" ] || out="$m $f"
  done
  printf '%s' "$out"
}
dk_light_mode() { # AGENT → panes｜subagents；不是輕量雜務就印空
  local l
  [[ "$1" =~ ^[a-z][a-z0-9_-]{0,31}$ ]] || return 0
  if [ -f "$(dk_light_rec "$1")" ]; then
    if dk_light_is "$1"; then dk_light_get "$1" workers; fi
  else l=$(dk_light_lost "$1"); printf '%s' "${l%% *}"; fi
}
dk_light_no_employee() { # 做什麼 — 派工、審查、收尾是領導的事
  [ -z "${DK_AGENT:-}${DK_CHORE_FILE:-}" ] || dk_die "員工（${DK_AGENT:-DK_CHORE_FILE 有值}）不能$1；需要就 dk-msg leader"
}

# ── 完成訊號與審查報告 ────────────────────────────────────────────────────────
dk_light_log() { printf '%s' "$DK_ROOT/tasks/_chores/messages.log"; }
dk_light_lines() { local f; f=$(dk_light_log); if [ -f "$f" ]; then wc -l < "$f" | tr -d ' '; else echo 0; fi; }
dk_light_done() { # 名字 行數 → 0＝那一行之後他回過 [DONE]（格式同 dk-chore-close：錨定行首的時間與寄件人）
  local f; f=$(dk_light_log)
  [ -f "$f" ] && [[ "${2:-}" =~ ^[0-9]+$ ]] || return 1
  awk -v who="$1" -v from="$2" 'NR > from && $2 == who && $3 == "->" && ($5 == "[DONE]" || ($5 == "[UNDELIVERED]" && $6 == "[DONE]")) { ok = 1 } END { exit !ok }' "$f"
}
dk_light_must() { # REPORT → 必改數；格式不對就印原因、回 1
  [ -s "$1" ] || { echo "報告還沒寫：$1"; return 1; }
  awk '
    { sub(/[ \t\r]+$/, "") }
    /^## / { s = ($0 == "## 結論") ? 1 : ($0 == "## 必改") ? 2 : 0; if (s == 1) c++; if (s == 2) m++; next }
    s == 1 && !got && NF { got = 1; line = $0 }
    s == 2 && /^- / { n++; next }
    s == 2 && NF && $0 != "無" && $0 != "無。" { other++ }
    END {
      if (c != 1) { print "要剛好一段「## 結論」"; exit 1 }
      if (m != 1) { print "要剛好一段「## 必改」"; exit 1 }
      if (line !~ /^必改 [0-9]+ 條$/) { print "「## 結論」的第一行要是「必改 N 條」"; exit 1 }
      split(line, w, " "); k = w[2] + 0
      if (k != n + 0) { print "結論寫必改 " k " 條，「## 必改」卻列了 " n + 0 " 條（一條一行，用「- 」開頭；沒有就只寫「無」）"; exit 1 }
      if (k == 0 && other) { print "結論寫必改 0 條，「## 必改」底下卻有別的內容（沒有就只寫「無」）"; exit 1 }
      print k
    }' "$1"
}
dk_light_musts() { # AGENT long|short → 每一輪的必改數
  local i=1 n out="" round; round=$(dk_light_get "$1" round)
  while [ "$i" -le "${round:-0}" ]; do
    n=$(dk_light_must "$(dk_light_dir "$1")/r$i.report.md") || n=""
    if [ "$2" = long ]; then
      if [ -n "$n" ]; then out="${out:+$out、}第 $i 輪 $n 條"; else out="${out:+$out、}第 $i 輪沒交"; fi
    else out="${out:+$out→}${n:-沒交}"; fi
    i=$((i + 1))
  done
  printf '%s' "${out:-沒審過}"
}

# ── 檔案範圍與 DK_RISK_PATHS ─────────────────────────────────────────────────
dk__light_match() { # PATH GLOB → 0＝命中；* 會跨 /，**/ 開頭也比沒有上層的
  local g="$2"
  # shellcheck disable=SC2254  # $g 就是樣式
  case "$1" in $g) return 0;; esac
  case "$g" in '**/'*) g="${g#'**/'}"
    # shellcheck disable=SC2254
    case "$1" in $g) return 0;; esac;;
  esac
  return 1
}
dk_light_files() { # REPO "檔或 glob…" ROOT → 整理過的清單，空白分隔（資料夾名補成 <名>/**）；看不懂的寫法回 1 並印原因
  local g n out=""; local -a gs=()
  read -r -a gs <<< "$(printf '%s' "$2" | tr '\r\n\t' '   ')"
  [ "${#gs[@]}" -gt 0 ] || { echo "--files 是空的：寫上預計要改的檔或 glob"; return 1; }
  for g in "${gs[@]}"; do
    if dk_repos_multi; then
      n=$(dk_glob_split "$g"); g="${n#*$'\t'}"; n="${n%%$'\t'*}"
      [ -z "$n" ] || [ "$n" = "$1" ] || { echo "--files 的 $n:$g 不在 repo $1 裡"; return 1; }
    fi
    while :; do case "$g" in ./*) g="${g#./}";; *//*) g="${g//\/\///}";; *) break;; esac; done
    case "/$g/" in
      //*|*/../*|*/./*|*[{}\\]*) echo "--files 看不懂「$g」：寫 repo 裡的相對路徑或 glob，不要用 ..、{}、反斜線或絕對路徑"; return 1;;
    esac
    case "$g" in */) g="$g**";; *) [ ! -d "$3/$g" ] || g="$g/**";; esac
    out="${out:+$out }$g"
  done
  printf '%s' "$out"
}
dk_light_overlap() { # REPO 整理過的清單 → 0＝可能碰到 DK_RISK_PATHS，印「<glob><TAB><危險樣式>」
  # 兩個樣式有沒有共同的路徑：? 當成 *，第一個 [ 到最後一個 ] 整段也當成 *，只會多擋、不會漏
  local r s n rs=""; local -a rps=()
  read -r -a rps <<< "$(printf '%s' "${DK_RISK_PATHS:-}" | tr '\n\t' '  ')"
  [ "${#rps[@]}" -gt 0 ] || return 1
  for r in "${rps[@]}"; do
    s=$(dk_glob_split "$r"); n="${s%%$'\t'*}"; s="${s#*$'\t'}"
    [ -z "$n" ] || [ "$n" = "$1" ] || continue
    s="${s#./}"; case "$s" in */) s="$s**";; esac
    rs="$rs$s"$'\n'
  done
  G="$2" R="$rs" awk '
    function toks(p, t,   i, k, c, last) { # 切成一個字一格，* 自成一格；回長度
      k = 0; last = 0
      for (i = 1; i <= length(p); i++) if (substr(p, i, 1) == "]") last = i
      for (i = 1; i <= length(p); i++) {
        c = substr(p, i, 1)
        if (c == "[" && last > i) { i = last; c = "*" }
        else if (c == "?") c = "*"
        if (c == "*" && k > 0 && t[k] == "*") continue
        t[++k] = c
      }
      return k
    }
    function meet(p, q,   n, m, i, j, x, y, f, v) {
      n = toks(p, x); m = toks(q, y)
      for (i = n + 1; i >= 1; i--) for (j = m + 1; j >= 1; j--) {
        if (i > n && j > m) v = 1
        else {
          v = 0
          if (i <= n && x[i] == "*") v = f[i + 1, j] || (j <= m && f[i, j + 1])
          if (!v && j <= m && y[j] == "*") v = f[i, j + 1] || (i <= n && f[i + 1, j])
          if (!v && i <= n && j <= m && x[i] == y[j]) v = f[i + 1, j + 1]
        }
        f[i, j] = v ? 1 : 0
      }
      return f[1, 1]
    }
    function forms(p, t,   k) { # 樣式本身、去掉開頭的 **/
      k = 0; t[++k] = p
      if (substr(p, 1, 3) == "**/") t[++k] = substr(p, 4)
      return k
    }
    BEGIN {
      ng = split(ENVIRON["G"], g, " "); nr = split(ENVIRON["R"], r, "\n")
      for (a = 1; a <= ng; a++) { nf = forms(g[a], gf)
        for (b = 1; b <= nr; b++) { if (r[b] == "") continue
          for (c = 1; c <= nf; c++) {
            hit = meet(gf[c], r[b])
            if (!hit && substr(r[b], 1, 3) == "**/") hit = meet(gf[c], substr(r[b], 4))
            if (hit) { print g[a] "\t" r[b]; exit 0 }
          } } }
      exit 1
    }'
}
dk_light_start_risk() { # ROOT REPO 清單 → 0＝開頭就擋，印說明
  local hit g r f ex=""
  hit=$(dk_light_overlap "$2" "$3") || return 1
  g="${hit%%$'\t'*}"; r="${hit#*$'\t'}"
  # 已追蹤的檔裡找一個例子，人才看得出是哪個檔
  while IFS= read -r -d '' f; do
    if dk__light_match "$f" "$g" && dk_risk_path "$2" "$f"; then ex="，例如 $f"; break; fi
  done < <(git -C "$1" ls-files -z 2>/dev/null)
  echo "--files 的「$g」會碰到（或可能碰到）DK_RISK_PATHS 的「$r」$ex：輕量路線不能改這些檔，改走完整流程（/dkbo-plan）；其實不會碰到就把 --files 寫窄一點"
}
dk__light_changed() { # AGENT ROOT SHA → 寫 changed（NUL 分隔）：分支比主分支多改的檔；失敗回 1
  local base; mkdir -p "$(dk_light_dir "$1")"
  base=$(git -C "$2" merge-base HEAD "$3" 2>/dev/null) || return 1
  git -C "$2" diff --no-ext-diff --no-renames --ignore-submodules=none --name-only -z "$base" "$3" > "$(dk_light_dir "$1")/changed" 2>/dev/null
}
dk_light_risk() { # AGENT ROOT REPO SHA → 0＝不能走輕量（碰到專案指定路徑，或判不出來），印說明；1＝沒碰到
  local f
  if ! dk__light_changed "$1" "$2" "$4"; then echo "查不出 $4 改了哪些檔，當成碰到危險路徑，不放行"; return 0; fi
  while IFS= read -r -d '' f; do
    dk_risk_path "$3" "$f" || continue
    echo "碰到專案指定的危險路徑 $f（DK_RISK_PATHS）：輕量路線不能改，--allow-risk 也不放行。改走完整流程（/dkbo-plan），或先把這個檔還原"; return 0
  done < "$(dk_light_dir "$1")/changed"
  return 1
}
dk_light_outside() { # AGENT — 照剛算好的 changed 記下 --files 以外的檔，有就提醒（不擋）
  local f g hit out=""; local -a gs=()
  read -r -a gs <<< "$(dk_light_get "$1" files)"
  while IFS= read -r -d '' f; do
    hit=0
    for g in "${gs[@]}"; do if dk__light_match "$f" "$g"; then hit=1; break; fi; done
    [ "$hit" = 1 ] || out="${out:+$out、}$f"
  done < "$(dk_light_dir "$1")/changed"
  dk_light_set "$1" outside "$out"
  [ -z "$out" ] || echo "輕量提醒：改到 --files 以外的檔：$out（不擋，會記進紀錄）" >&2
}

# ── 收尾的核對 ────────────────────────────────────────────────────────────────
# dk-chore-close 的每個放行點都過這一支；判不出來一律擋。測試綠不綠由呼叫端另外守。
dk_light_gate() { # AGENT ROOT REPO SHA → 0＝這個 commit 審過、必改 0、沒碰危險路徑；否則印原因、回 1
  local a="$1" round n rep
  if dk_light_risk "$1" "$2" "$3" "$4"; then return 1; fi
  if ! dk_light_done "$a" "$(dk_light_get "$a" wline)"; then echo "$a 最後一次指派之後還沒回報 [DONE]"; return 1; fi
  round=$(dk_light_get "$a" round)
  if ! [[ "$round" =~ ^[1-9][0-9]*$ ]]; then echo "還沒審過：先 dk-chore --review $a"; return 1; fi
  if ! dk_light_done "$a-rv" "$(dk_light_get "$a" rline)"; then echo "$a-rv 第 $round 輪還沒回報 [DONE]"; return 1; fi
  rep="$(dk_light_dir "$a")/r$round.report.md"
  if ! n=$(dk_light_must "$rep"); then echo "第 $round 輪審查報告不能用（$rep）：$n"; return 1; fi
  if [ "$n" != 0 ]; then echo "還有必改 $n 條（$rep）：dk-chore --fix $a \"<一句>\"，修完再 dk-chore --review $a"; return 1; fi
  if [ -z "$4" ] || [ "$4" != "$(dk_light_get "$a" rsha)" ]; then
    echo "要合併的 commit 不是審過的那個（審過 $(dk_light_get "$a" rsha | cut -c1-7)，現在 ${4:0:7}）：再 dk-chore --review $a"; return 1
  fi
}
dk_light_advance() { # AGENT WT 接之前的commit 主分支commit — 腳本自己乾淨接進主分支：審過的 commit 往前推
  local new; new=$(git -C "$2" rev-parse HEAD) || return 1
  [ "$3" = "$(dk_light_get "$1" rsha)" ] || return 1
  [ "$(git -C "$2" rev-list --parents -n 1 "$new")" = "$new $3 $4" ] || return 1
  dk_light_set "$1" rsha "$new"
}
dk_light_stopped() { # AGENT STOPPED worker|reviewer… → 0＝可以動他們的工作目錄；否則印要先停誰、回 1
  # 三項都要：有停下標記、最後一次指派之後交過件、這一任沒有「還沒停就又被指派」過
  local a="$1" given="$2" w name id line mix bad=0; shift 2
  [ "$(dk_light_get "$a" workers)" = subagents ] && [ "$given" = 0 ] || return 0   # 多窗格：關 pane 就停了
  for w in "$@"; do
    if [ "$w" = worker ]; then name="$a"; id=$(dk_light_get "$a" wid); line=$(dk_light_get "$a" wline); mix=$(dk_light_get "$a" wmix)
    else
      name="$a-rv"; id=$(dk_light_get "$a" rid); line=$(dk_light_get "$a" rline); mix=$(dk_light_get "$a" rmix)
      [ "$(dk_light_get "$a" round)" != 0 ] || continue
    fi
    if [ -n "$id" ] && [ -z "$mix" ] && dk_sub_stopped "$id" && dk_light_done "$name" "$line"; then continue; fi
    bad=1
    if [ -n "$id" ]; then echo "$name 可能還在跑：先用 TaskStop 停掉 $id"
    else echo "$name 沒有記 agent-id，看不出停了沒：還在跑就先用 TaskStop 停掉"; fi
  done
  [ "$bad" = 1 ] || return 0
  echo "什麼都沒動；確認停了再帶 --stopped 重跑"
  return 1
}
dk_light_overdue() { # 領導跑 dk-chore／dk-chore-close 時：輕量的子代理跑超過門檻還沒交件就提醒（stderr）
  local f a round
  [ -z "${DK_AGENT:-}${DK_CHORE_FILE:-}" ] || return 0
  for f in "$DK_ROOT/.sessions/chores/"*; do
    a=$(basename "$f"); case "$a" in *.*) continue;; esac   # 測試 log 與寫到一半的暫存檔
    dk_light_is "$a" && [ "$(dk_light_get "$a" workers)" = subagents ] || continue
    ( dk_settings >/dev/null 2>&1; round=$(dk_light_get "$a" round)
      dk_light_done "$a" "$(dk_light_get "$a" wline)" || dk_overdue_line "$a" "$(dk_light_get "$a" wat)" "${DK_WAVE_TIMEOUT_MIN:-0}"
      [ "${round:-0}" = 0 ] || dk_light_done "$a-rv" "$(dk_light_get "$a" rline)" \
        || dk_overdue_line "$a-rv" "$(dk_light_get "$a" rat)" "${DK_REVIEW_TIMEOUT_MIN:-0}" ) || true
  done
}
dk_light_record() { # AGENT 結果 → 機器寫的紀錄，接在雜務檔後面
  local a="$1" h="" t o; t=$(dk_light_get "$a" tests); o=$(dk_light_get "$a" outside)
  [ -z "$(dk_light_get "$a" whand)" ] || h="做的人：$(dk_light_get "$a" whand)"
  [ -z "$(dk_light_get "$a" rhand)" ] || h="${h:+$h；}審的人：$(dk_light_get "$a" rhand)"
  printf '\n## 輕量紀錄（機器寫）\n'
  printf -- '- 做：%s（%s %s）\n' "$a" "$(dk_light_get "$a" kind)" "$(dk_light_get "$a" spec)"
  if [ "$(dk_light_get "$a" round)" = 0 ]; then echo "- 審：沒派"
  else printf -- '- 審：%s-rv（%s %s）\n' "$a" "$(dk_light_get "$a" rkind)" "$(dk_light_get "$a" rspec)"; fi
  printf -- '- 換人：%s\n- 必改：%s\n' "${h:-沒有}" "$(dk_light_musts "$a" long)"
  printf -- '- 預計改：%s\n- 範圍外：%s\n' "$(dk_light_get "$a" files)" "${o:-沒有}"
  printf -- '- 測試：%s\n- 結果：%s\n' "${t:-沒跑}" "$2"
}

# ── 派人 ──────────────────────────────────────────────────────────────────────
dk_light_spec() { # KIND MODEL EFFORT → 驗過的 model/effort；claude 預設 sonnet/medium，其他用該 kind 的 S 檔
  local s=sonnet/medium
  dk_kind_load "$1"
  [ "$1" = claude ] || s=$(tr ' ' '\n' <<< "$KIND_DEFAULT_TIERS" | sed -n 's/^S=//p')
  s="${2:-${s%%/*}}/${3:-${s##*/}}"
  dk_kind_args "$1" "$s" >/dev/null || return 1
  printf '%s' "$s"
}
dk_light_subs_ready() { # 子代理模式的前置（同 dk-task-new）；缺的一次列完
  local v miss=""
  [ "${CLAUDECODE:-}" = 1 ] || miss="$miss；現在不是在 Claude Code 裡跑"
  v=$(claude --version 2>/dev/null </dev/null | awk 'NR == 1 { print $1 }') || v=""
  if ! [[ "$v" =~ ^[0-9]+\.[0-9]+ ]]; then miss="$miss；讀不到 claude --version"
  elif ! dk_ver_ge "$v" "$DK_CLAUDE_MIN"; then miss="$miss；Claude Code $v 太舊，要 $DK_CLAUDE_MIN 以上"; fi
  [ -f "$DK_PROJECT_ROOT/.claude/agents/dkbo-worker.md" ] || miss="$miss；沒有 .claude/agents/dkbo-worker.md（在專案根跑 .dkbo/install.sh）"
  [ -z "$miss" ] || dk_die "子代理模式還不能用：${miss#；}。要用多窗格就帶 --workers panes（需要 herdr）"
}
dk_light_dispatch() { # AGENT worker|reviewer 換人原因 接手要做的事 [輪] — 照範本寫派工檔
  local a="$1" d cf name="$1" role tpl=light-dev out=dev iso=0 extra="" wt round; d=$(dk_light_dir "$a"); mkdir -p "$d"
  cf=$(dk_light_get "$a" file); role=$(dk_light_get "$a" role); wt=$(dk_light_get "$a" wt); round="${5:-$(dk_light_get "$a" round)}"
  if [ "$2" = reviewer ]; then name="$a-rv"; role=reviewer; tpl=light-review; out=review; iso=1; fi
  [ -z "$3" ] || extra="你是接手的人（換人原因：$3）。上一位做到一半，先看 worktree 的 git log 與 git status，不要重做已經好的。"
  [ -z "$4" ] || extra="$extra"$'\n'"這一次要做的：$4"
  dk_render "$DK_ROOT/templates/$tpl.md" "NAME=$name" "ROLE=$role" "ROOT=$DK_ROOT" "MAIN=$DK_PROJECT_ROOT" "WT=$wt" "WTQ=$(dk__sq "$wt")" \
    "BRANCH=$(dk_light_get "$a" branch)" "FILES=$(dk_light_get "$a" files)" "RISK=${DK_RISK_PATHS:-（沒有設）}" "CF=$cf" "EXTRA=$extra" \
    "DIFF=$d/r$round.diff" "REPORT=$d/r$round.report.md" "ROUND=$round" \
    "ENV=export DK_ROOT=$(dk__sq "$DK_ROOT") DK_ROLE=$(dk__sq "$role") DK_AGENT=$(dk__sq "$name") DK_LEADER=$(dk__sq "$(dk_light_get "$a" leader)") DK_CHORE_FILE=$(dk__sq "$cf") DK_CHORE_CODE=1 DK_ISOLATED=$iso" \
    "INSTR=$(cat "$d/instr" 2>/dev/null || dk_light_get "$a" instr)" > "$d/$out.dispatch.md"
}
dk_light_call() { # NAME SPEC DISPATCH — 印給領導照抄的 Agent 工具參數
  local v
  for v in CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_EFFORT_LEVEL; do
    [ -z "${!v:-}" ] || echo "dk-chore: 警告：環境變數 $v 有設，會蓋掉下面指定的 model／effort；紀錄寫的是指定值" >&2
  done
  cat <<A
── 照抄去叫 Agent 工具（$1）──
subagent_type: $DK_WORKER_TYPE
description: $1
model: ${2%%/*}
effort: ${2##*/}
run_in_background: true
prompt: 讀 $3 並照做
── 派出後把回傳的 agentId 記下來 ──
dk-chore --agent-id $1 <agentId>
A
}
dk__light_mark() { # worker|reviewer → 這一刻的指派起點，「鍵 值 鍵 值」
  local k=w; [ "$1" = worker ] || k=r
  printf '%s' "${k}line $(dk_light_lines) ${k}at $(date +%s)"
}
dk__light_spawn() { # AGENT worker|reviewer 記錄要改的鍵值… — 派一位新的人進已經有的 worktree；多窗格先關掉舊的 pane
  local a="$1" who="$2" name="$1" role pkey=pane kind spec d args old pane split wt f=dev; shift 2
  d=$(dk_light_dir "$a"); wt=$(dk_light_get "$a" wt); role=$(dk_light_get "$a" role)
  kind=$(dk_light_get "$a" kind); spec=$(dk_light_get "$a" spec)
  if [ "$who" = reviewer ]; then name="$a-rv"; role=reviewer; pkey=rpane; f=review; kind=$(dk_light_get "$a" rkind); spec=$(dk_light_get "$a" rspec); fi
  if [ "$(dk_light_get "$a" workers)" = subagents ]; then
    # shellcheck disable=SC2046  # 四個不含空白的字
    dk_light_set "$a" $(dk__light_mark "$who") "$@"; dk_light_call "$name" "$spec" "$d/$f.dispatch.md"; return 0
  fi
  args=$(dk_kind_args "$kind" "$spec") || return 1
  dk_kind_load "$kind"; args="$args $(kind_session_args "$name") $(kind_guard_args)"
  old=$(dk_light_get "$a" "$pkey"); [ -z "$old" ] || herdr pane close "$old" >/dev/null 2>&1 </dev/null || true
  split=$(dk_fm "$DK_ROOT/roles/$role.md" split)
  local -a env_args=(--env "DK_ROOT=$DK_ROOT" --env "DK_ROLE=$role" --env "DK_AGENT=$name" --env "DK_CHORE_FILE=$(dk_light_get "$a" file)"
    --env "DK_LEADER=$(dk_light_get "$a" leader)" --env "DK_CHORE_CODE=1" --env "HERDR_ENV=1")
  [ "$who" = worker ] || env_args+=(--env "DK_ISOLATED=1")
  if dk_tabs_mode; then
    pane=$(herdr tab create --workspace "${HERDR_WORKSPACE_ID:-${HERDR_PANE_ID%%:*}}" --cwd "$wt" --label "$name" --no-focus "${env_args[@]}" | dk_json '.result.root_pane.pane_id // empty')
  else pane=$(herdr pane split --current --direction "${split:-right}" --cwd "$wt" --no-focus "${env_args[@]}" | dk_json '.result.pane.pane_id // empty'); fi
  [ -n "$pane" ] || dk_die "開不出 $name 的 pane；記錄沒動，重跑一次（要換人就帶 --handoff）"
  # shellcheck disable=SC2086
  if ! herdr agent start "$name" --kind "$kind" --pane "$pane" -- $args >/dev/null; then
    herdr pane close "$pane" >/dev/null 2>&1 </dev/null || true
    dk_die "$name 起不來（pane $pane 已關）；記錄沒動，重跑一次（要換人就帶 --handoff）"
  fi
  # shellcheck disable=SC2046
  if ! dk_light_set "$a" "$pkey" "$pane" $(dk__light_mark "$who") "$@"; then
    herdr pane close "$pane" >/dev/null 2>&1 </dev/null || true
    dk_die "$name 沒有派成：起來了，但執行記錄寫不進去，所以剛開的 pane $pane 已關掉${old:+（換掉的那位 pane $old 也已經關了）}。重跑一次同一條指令"
  fi
  "$DK_ROOT/bin/dk-watch" --chores --ensure >/dev/null 2>&1 || true
  if ! dk_prompt_start "$name" "讀 $d/$f.dispatch.md 並照做"; then
    echo "dk-chore: $name 沒收到首段提示；pane $pane 留著 —— herdr agent read $name 看它卡在哪，再重送「讀 $d/$f.dispatch.md 並照做」" >&2; return 1
  fi
  echo "$name $pane"
}
dk__light_again() { # AGENT worker|reviewer 型別 內文 記錄要改的鍵值… — 續用原本那位
  local a="$1" who="$2" type="$3" body="$4" name="$1" id log ldr k mix=wmix; shift 4
  local -a old=()
  log=$(dk_light_log); ldr=$(dk_light_get "$a" leader); id=$(dk_light_get "$a" wid)
  if [ "$who" = reviewer ]; then name="$a-rv"; id=$(dk_light_get "$a" rid); mix=rmix; fi
  if [ "$(dk_light_get "$a" workers)" = subagents ]; then
    [ -n "$id" ] || dk_die "沒有 $name 的 agent-id，續不了：先 dk-chore --agent-id $name <agentId>；找不到那個 id 就帶 --handoff \"<原因>\" 換人"
    # 交過件不等於停了：他可能還在收尾、再補一則 [DONE]，那一則會被當成這一次的。記號留到換人為止
    dk_sub_stopped "$id" || set -- "$@" "$mix" 1
    # shellcheck disable=SC2046
    dk_light_set "$a" $(dk__light_mark "$who") "$@"; echo "$(dk_now) $ldr -> $name [$type] $body" >> "$log"
    printf '還要你用 SendMessage 送（沒載入就先用 ToolSearch 載）：\nto: %s\n內文：\n[%s] from leader: %s\n' "$id" "$type" "$body"
    echo "回 No transcript found（換過 session）就改帶 --handoff \"換過 session\" --stopped 重派。"
    return 0
  fi
  herdr agent wait "$name" --until idle --until "done" --timeout "${DK_MSG_WAIT_MS:-300000}" >/dev/null 2>&1 \
    || dk_die "$name 一直沒閒下來，沒有送；記錄沒動，稍後重跑"
  # 送不到就把這幾個鍵換回去；不整份還原，免得蓋掉這段時間別人寫的
  # shellcheck disable=SC2046
  for k in $(dk__light_mark "$who" | awk '{ print $1, $3 }') round rsha; do old+=("$k" "$(dk_light_get "$a" "$k")"); done
  # shellcheck disable=SC2046
  dk_light_set "$a" $(dk__light_mark "$who") "$@"   # 等他閒了才記：之前的 [DONE] 都不算這一次
  if ! herdr agent prompt "$name" "[$type] from leader: $body" >/dev/null 2>&1; then
    if [ -z "${old[7]}" ]; then unset 'old[6]' 'old[7]'; fi   # 還沒審過就沒有 rsha
    dk_light_set "$a" "${old[@]}" \
      || dk_die "送不到 $name，記錄也換不回去：現在寫成已指派，但他沒收到。改帶 --handoff \"<原因>\" 換人重派"
    dk_die "送不到 $name；記錄沒動，稍後重跑，或帶 --handoff \"<原因>\" 換人"
  fi
  echo "$(dk_now) $ldr -> $name [$type] $body" >> "$log"
  echo "$name 續用原本那位，已送出"
}

# ── dk-chore --review／--fix／--agent-id ──────────────────────────────────────
dk_light_root() { # REPO → 雜務所在 repo 的根；空字串＝主樹
  local r
  [ -n "$1" ] || { printf '%s' "$DK_PROJECT_ROOT"; return 0; }
  r=$(dk_repos_parse | awk -v n="$1" '$1==n{p=$2} END{print p}')
  [ -n "$r" ] || dk_die "DK_REPOS 裡沒有 repo「$1」"
  printf '%s' "$r"
}
dk__light_pack() { # AGENT ROOT WT SHA 輪 — 寫這一輪的差異包，綁定 SHA
  local base last out; out="$(dk_light_dir "$1")/r$5.diff"
  base=$(git -C "$2" merge-base HEAD "$4") || return 1
  last=$(dk_light_get "$1" rsha)
  local -a df=(git -C "$2" -c core.quotePath=false diff --no-ext-diff --no-textconv --no-color)
  {
    echo "# $1 第 $5 輪 — commit $4（從 ${base:0:7} 起）"; echo
    echo "## commits"; git -C "$2" log --oneline "$base..$4" || return 1; echo
    echo "## stat"; "${df[@]}" --stat "$base" "$4" || return 1; echo
    if [ "$5" -gt 1 ] && [ -n "$last" ] && [ "$last" != "$4" ]; then
      echo "## 上一輪（${last:0:7}）之後新改的"; "${df[@]}" -U10 "$last" "$4" || return 1; echo
    fi
    echo "## 全部差異（-U10）"; "${df[@]}" -U10 "$base" "$4" || return 1
  } > "$out"
}
dk__light_review() { # AGENT 換人原因 STOPPED
  local a="$1" why="$2" root repo wt sha round n d msg body
  repo=$(dk_light_get "$a" repo); root=$(dk_light_root "$repo") || exit 1; wt=$(dk_light_get "$a" wt); d=$(dk_light_dir "$a")
  round=$(dk_light_get "$a" round); n=$((round + 1))
  [ -z "$why" ] || [ "$round" != 0 ] || dk_die "還沒派過審查員，不用 --handoff"
  dk_light_done "$a" "$(dk_light_get "$a" wline)" || dk_die "$a 最後一次指派之後還沒回報 [DONE]，先等他做完"
  if [ "$(git -C "$wt" symbolic-ref -q HEAD 2>/dev/null)" != "refs/heads/$(dk_light_get "$a" branch)" ]; then
    dk_die "$wt 不在分支 $(dk_light_get "$a" branch) 上（被刪掉，或員工切走了？），沒有派審查"
  fi
  msg=$(git -C "$wt" status --porcelain 2>&1) || dk_die "查不出 $wt 乾不乾淨：$msg"
  [ -z "$msg" ] || dk_die "$wt 有沒 commit 的檔，先讓 $a 收乾淨（沒有派審查）："$'\n'"$msg"
  sha=$(git -C "$wt" rev-parse HEAD)
  [ "$(git -C "$root" rev-list --count "HEAD..$sha")" != 0 ] || dk_die "分支沒有 commit，沒東西可審"
  if msg=$(dk_light_risk "$a" "$root" "${repo:-main}" "$sha"); then dk_die "$msg"; fi
  if [ "$round" != 0 ] && [ -z "$why" ]; then
    dk_light_done "$a-rv" "$(dk_light_get "$a" rline)" || dk_die "$a-rv 第 $round 輪還沒回報 [DONE]：先等他，或帶 --handoff \"<原因>\" 換人"
  fi
  [ -z "$why" ] || dk_light_stopped "$a" "$3" reviewer || exit 1
  dk_light_outside "$a"
  dk__light_pack "$a" "$root" "$wt" "$sha" "$n" || dk_die "做不出差異包，沒有派審查"
  rm -f "$d/r$n.report.md"
  local -a kv=(round "$n" rsha "$sha")
  if [ "$round" = 0 ] || [ -n "$why" ]; then
    dk_light_dispatch "$a" reviewer "$why" "" "$n"
    [ -z "$why" ] || kv+=(rid "" rmix "" rhand "$(dk__light_join "$(dk_light_get "$a" rhand)" "$why")")
    dk__light_spawn "$a" reviewer "${kv[@]}"
  else
    body="第 $n 輪複看：讀 $d/r$n.diff，逐條核對上一輪的必改有沒有真的修好、有沒有修出新問題；報告寫到 $d/r$n.report.md（格式同派工檔，不要改上一輪的），再照派工檔回 [DONE]。"
    dk__light_again "$a" reviewer TASK "$body" "${kv[@]}"
  fi
}
dk__light_join() { printf '%s' "${1:+$1、}$2"; }
dk__light_fix() { # AGENT 一句 換人原因 STOPPED
  local a="$1" body why="$3" d round rep; d=$(dk_light_dir "$a"); body=$(dk__light_line "$2")
  [ -n "${body//[[:space:]]/}" ] || dk_die "--fix 後面要接一句要修什麼"
  round=$(dk_light_get "$a" round); rep="$d/r$round.report.md"
  [ ! -s "$rep" ] || body="$body（審查報告：$rep）"
  # 測試紅的那個 commit 之後有新的，舊 log 就會誤導
  if [[ "$(dk_light_get "$a" tests)" == 紅* ]] && [ "$(git -C "$(dk_light_get "$a" wt)" rev-parse HEAD 2>/dev/null)" = "$(dk_light_get "$a" tsha)" ]; then
    body="$body（測試 log：$(dk_light_rec "$a").test.log）"
  fi
  body="$body 修完 commit，再回 [DONE] <一句根因>。"
  if [ -n "$why" ]; then
    dk_light_stopped "$a" "$4" worker || exit 1
    dk_light_dispatch "$a" worker "$why" "$body"
    dk__light_spawn "$a" worker wid "" wmix "" whand "$(dk__light_join "$(dk_light_get "$a" whand)" "$why")"
  else
    dk_light_done "$a" "$(dk_light_get "$a" wline)" \
      || dk_die "$a 上一次指派還沒回報 [DONE]：先等他（要回他的問題就直接送訊息給他），或帶 --handoff \"<原因>\" 換人"
    dk__light_again "$a" worker BUG "$body"
  fi
}
dk_light_cmd() { # --review|--fix|--agent-id …（dk-chore 的三個子指令）
  local verb="$1" name="${2:-}" a text="" why="" stopped=0
  local usage='usage: dk-chore --review <agent> [--handoff "原因"] [--stopped] | --fix <agent> "一句" [--handoff "原因"] [--stopped] | --agent-id <agent 或審查員名> <id>'
  dk_light_no_employee "跑 dk-chore $verb"
  [[ "$name" =~ ^[a-z][a-z0-9_-]{0,31}$ ]] || dk_die "$usage"
  shift 2; a="$name"; [ "$verb" != --agent-id ] || a="${name%-rv}"
  if [ "$verb" != --review ]; then [ $# -ge 1 ] || dk_die "$usage"; text="$1"; shift; fi
  while [ $# -gt 0 ]; do case "$1" in
    --handoff) case "${2---}" in --*) dk_die "--handoff 後面要接原因（$usage）";; esac
      why=$(dk__light_line "$2"); [ -n "${why//[[:space:]]/}" ] || dk_die "--handoff 的原因不得空"; shift 2;;
    --stopped) stopped=1; shift;;
    *) dk_die "不認得的參數 $1（$usage）";;
  esac; done
  dk_light_is "$a" || dk_die "$a 不是在跑的輕量雜務（只有 dk-chore --light 派的可以用 $verb）"
  if [ "$verb" = --agent-id ]; then
    [ "$(dk_light_get "$a" workers)" = subagents ] || dk_die "$a 是多窗格，不用記 agent-id"
    [[ "$text" =~ ^[A-Za-z0-9_-]+$ ]] || dk_die "agentId「$text」不像 Agent 工具回傳的 id"
    if [ "$name" = "$a" ]; then dk_light_set "$a" wid "$text"
    else [ "$(dk_light_get "$a" round)" != 0 ] || dk_die "$a 還沒派過審查員"; dk_light_set "$a" rid "$text"; fi
    dk_light_overdue; return 0
  fi
  [ "$(dk_light_get "$a" workers)" = subagents ] || dk_require_herdr
  dk_settings; dk_light_overdue
  case "$verb" in --review) dk__light_review "$a" "$why" "$stopped";; --fix) dk__light_fix "$a" "$text" "$why" "$stopped";; esac
}
