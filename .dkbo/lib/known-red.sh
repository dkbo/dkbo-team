# shellcheck shell=bash
# shellcheck disable=SC2034  # KR_* 是給呼叫端讀的結果
# 已知的紅測試：任務開工前就紅的測試，登記過才放行。dk-known-red 登記，dk-wave-close 的 gate c 與
# dk-task-close 接主分支後的重測放行，兩邊用同一套判讀（dk_kr_simple＋dk_kr_parse）。
# 原則：認不出來就擋。這裡每一條「擋」都是為了不把「沒跑完」「別的東西壞了」當成「只有那幾條紅」。
# 需要先 source common.sh、procs.sh。dk_kr_at 會借用 EXIT／INT／TERM／HUP 的 trap，不能放在 $(…) 裡叫。
#
# 登記檔 <任務>/known-red：四行標頭（# dkbo known-red v1、task、base、cmd），之後一行一條「測試檔<TAB>測試名稱」。
# process.md：known-red add K base <短sha> sum <校驗值> (<指令>)、known-red test …、known-red recheck …、known-red pass …、
# known-red env …（登記時乾淨 worktree 少了什麼）

KR_WHY=""; KR_SAY=""; KR_RED=""; KR_LIST=""; KR_PASS=""; KR_K=0; KR_RC=0; KR_OUT=""; KR_BASE=""; KR_CMD=""
KR_MISS=""; KR_N=0; KR_ENV=""; KR_ENV_LIST=""
KR_TMP=""; KR_PIDS=""
KR_NL=$(printf '\nx'); KR_NL="${KR_NL%x}"

dk_kr_sum() { cksum < "$1" | awk '{print $1 "-" $2}'; }
dk_kr_count() { printf '%s' "$1" | grep -c . || true; }
dk_kr_show() { printf '%s\n' "$1" | sed "s/$(printf '\t')/: /; s/^/  /"; }   # 清單 → 「  檔: 名稱」
# A 的每一行都在 B 裡才回 0；其餘非零，不在的放 KR_MISS（A 是空的也不算過，那時 KR_MISS 是空的）。
# 刻意只用 bash 內建：放行靠這支，外部工具壞掉（被 kill、開不了檔）不能變成「沒有多的紅」。
dk_kr_in() { # A B
  local LC_ALL=C rest="$1$KR_NL" l n=0
  KR_MISS=""
  while [ -n "$rest" ]; do
    l="${rest%%"$KR_NL"*}"; rest="${rest#*"$KR_NL"}"
    [ -n "$l" ] || continue
    case "$KR_NL$2$KR_NL" in
      *"$KR_NL$l$KR_NL"*) n=$((n + 1));;
      *) KR_MISS="${KR_MISS:+$KR_MISS$KR_NL}$l";;
    esac
  done
  KR_N="$n"
  [ -z "$KR_MISS" ] && [ "$n" -gt 0 ]
}
dk_kr_say() { KR_SAY="${KR_SAY:+$KR_SAY
}$1"; }

dk_kr_simple() { # CMD → 0＝單一條簡單指令；不是就把原因放 KR_WHY
  # 複合指令的退出碼分不出是誰紅的：`bats a && npm test` 紅在 bats 時後半根本沒跑。
  case "$1" in
    *[![:space:]]*) ;;
    *) KR_WHY="測試指令是空的"; return 1;;
  esac
  case "$1" in *[[:cntrl:]]*|*[\;\&\|\<\>\`\(\)]*)
    KR_WHY="測試指令不是單一條簡單指令（不能有 ; & | < > 反引號、括號、換行）：$1"; return 1;;
  esac
}

dk_kr_parse() { # STDOUT檔 退出碼 WORKTREE → 0＝認得：KR_RED（照 TAP 順序的「檔<TAB>名稱」）、KR_GREEN；認不得＝非零，原因在 KR_WHY
  local r phys tab a b want n=0
  tab=$(printf '\t'); KR_RED=""; KR_GREEN=0
  if [ "$2" != 1 ]; then KR_WHY="退出碼是 $2 不是 1，測試沒有正常跑完"; return 1; fi
  a=$(tr -d '\000' < "$1" | wc -c) || a=""; b=$(wc -c < "$1") || b=""
  if [ -z "$a" ] || [ "$a" != "$b" ]; then KR_WHY="stdout 有 NUL 字元，或讀不到"; return 1; fi
  phys=$(cd "$3" 2>/dev/null && pwd -P) || phys="$3"
  # 路徑走 ENVIRON：awk -v 會把反斜線當跳脫
  r=$(KR_A="${3%/}/" KR_B="${phys%/}/" LC_ALL=C awk '
    function bad(w) { if (why == "") { gsub(/[[:cntrl:]]/, "?", w); why = w } }
    function done_() { if (open) bad("抓不到是哪個測試檔：" name); open = 0 }
    function strip(f, p) { return index(f, p) == 1 ? substr(f, length(p) + 1) : f }
    /bats warning:/ { bad("bats 印了警告：" $0) }
    /# timeout after/ { bad("有測試逾時：" $0) }
    /^$/ { next }
    /^1\.\.[0-9]+$/ { done_(); plans++; n = substr($0, 4) + 0; next }
    /^(not )?ok [0-9]+( |$)/ {
      done_()
      red = ($1 == "not"); num = red ? $3 : $2
      if (num != ++seen "") bad("測試編號不連續（第 " seen " 條印的是 " num "）")
      name = $0; sub(/^(not )?ok [0-9]+ ?/, "", name)
      if (!red) { if (name !~ /# [sS][kK][iI][pP]/) green++; next }   # 跳過的不算綠
      reds++; open = 1; head = 0
      if (name == "") bad("有一條紅的測試沒有名稱")
      if (name ~ / in [0-9]+ms$/) bad("測試名稱帶了時間，每次都不一樣；把測試指令的 -T／--timing 拿掉：" name)
      if (name ~ /[[:cntrl:]]/) bad("測試名稱有 tab 或控制字元：" name)
      if (name ~ /^(setup|teardown)_(file|suite)( failed)?$/ || name == "bats-gather-tests") bad("不是單條測試的紅：" name)
      next
    }
    /^#/ {
      if (!open) next
      if (!head && /^# tags:/) bad("紅的測試帶 bats tag，不支援（bats:focus 這類 tag 會讓 bats 只跑一部分）：" name "，" $0)
      # bats 緊接在 not ok 後面印堆疊：「# (…,」「#  …,」…，最後一行是「in test file <檔>, line N)」。
      # 只認這一塊，後面測試自己印的東西不看。
      if ($0 !~ (head ? "^#  " : "^# [(]")) { done_(); next }
      head = 1
      if (match($0, /in test file .+, line [0-9]+\)$/)) {
        f = substr($0, RSTART + 13); sub(/, line [0-9]+\)$/, "", f)
        f = strip(strip(f, ENVIRON["KR_A"]), ENVIRON["KR_B"])
        while (index(f, "./") == 1) f = substr(f, 3)
        if (f ~ /^\// || f ~ /(^|\/)\.\.(\/|$)/) bad("測試檔不在 worktree 裡：" f)
        if (f ~ /[[:cntrl:]]/) bad("測試檔名有 tab 或控制字元：" f)
        key = f "\t" name
        if (key in got) bad("同一個檔有兩條同名的紅：" f ": " name)
        got[key] = 1; list = list "R\t" key "\n"; open = 0
      } else if ($0 !~ /,$/) done_()
      next
    }
    { bad(/^Bail out!/ ? "測試中途放棄：" $0 : "stdout 有 TAP 以外的內容：" $0) }
    END {
      done_()
      if (plans != 1) bad("TAP 的 1..N 要剛好一行，這次有 " plans + 0 " 行")
      else if (n < 1) bad("一條測試都沒有（1..0）")
      else if (seen != n) bad("計畫 " n " 條，只有 " seen + 0 " 條結果")
      if (!reds) bad("退出碼 1 卻沒有紅的測試，是別的東西壞了")
      if (why != "") print "E\t" why; else printf "G\t%d\t%d\n%sZ\n", green, reds, list
    }' "$1") || { KR_WHY="判讀失敗"; return 1; }
  case "$r" in
    "E$tab"*) KR_WHY="${r#*"$tab"}"; return 1;;
    "G$tab"*) ;;
    *) KR_WHY="判讀失敗"; return 1;;
  esac
  # 拆的時候核對條數與結尾記號：少一條紅就可能誤放
  a="${r%%"$KR_NL"*}"; r="${r#*"$KR_NL"}"; a="${a#"G$tab"}"; want="${a#*"$tab"}"
  while case "$r" in "R$tab"*) ;; *) false;; esac; do
    KR_RED="${KR_RED:+$KR_RED$KR_NL}$(b="${r%%"$KR_NL"*}"; printf '%s' "${b#"R$tab"}")"; n=$((n + 1)); r="${r#*"$KR_NL"}"
  done
  if [ "$r" != Z ] || [ "$n" != "$want" ] || [ "$n" = 0 ]; then KR_RED=""; KR_WHY="判讀的輸出不完整"; return 1; fi
  KR_GREEN="${a%%"$tab"*}"
}

dk_kr_clean() { # → KR_CLEAN：剝掉 DK_*、HERDR_* 的 env 前綴（同 dk-wave-close 的 gate c）
  local v
  KR_CLEAN=(env)
  # shellcheck disable=SC2086  # 要斷詞，一個變數名一個元素
  for v in ${!DK_@} ${!HERDR_@}; do KR_CLEAN+=(-u "$v"); done
}
dk_kr_exec() { # DIR CMD LOG — 有登記檔時的跑法：stdout 另外留一份在 KR_OUT 給判讀，LOG 照舊兩者都有。退出碼放 KR_RC
  dk_kr_clean; KR_RC=0; KR_OUT="$3.out"; rm -f "$3.out"   # 開不了檔時不能讀到上一次的
  (cd "$1" && "${KR_CLEAN[@]}" bash -c "$2") > "$3.out" 2> "$3.err" </dev/null 7>&- || KR_RC=$?
  cat "$3.err" "$3.out" > "$3"; rm -f "$3.err"   # TAP 放後面：擋下時印的是最後 20 行
  [ "$KR_RC" != 0 ] || rm -f "$KR_OUT"
}

# ── 在某個 commit 的乾淨 worktree 跑一次 ────────────────────────────────────────────
dk_kr_tied() { # PATH → 還綁在它上面的 pid（cwd 在裡面，或命令列寫著它）。PATH 是 mktemp 的唯一路徑，不會認錯人
  local self pid
  self=$(dk__self_chain)
  { if [ -d /proc/self ]; then
      # shellcheck disable=SC2012  # 一次列完所有行程的 cwd；逐一 readlink 太慢
      ls -l /proc/[0-9]*/cwd 2>/dev/null | KR_A="$1" awk '(i = index($0, " -> ")) && index(substr($0, i + 4) "/", ENVIRON["KR_A"] "/") == 1 {
        s = substr($0, 1, i - 1); sub(/\/cwd$/, "", s); sub(/.*\/proc\//, "", s); print s }' || true
    elif command -v lsof >/dev/null 2>&1; then
      lsof -a -d cwd -Fpn 2>/dev/null | KR_A="$1" awk '/^p/ { p = substr($0, 2) } /^n/ && index(substr($0, 2) "/", ENVIRON["KR_A"] "/") == 1 { print p }' || true
    fi
    ps -axww -o pid=,args= 2>/dev/null | KR_A="$1" awk 'index($0, ENVIRON["KR_A"] "/") { print $1 }' || true
  } | sort -u | while read -r pid; do
    case "$self" in *" $pid "*) ;; *) echo "$pid";; esac
  done
}
dk_kr_alive() { # → 還活著的行程群組（-pid）與綁在 KR_TMP 上的 pid
  local p
  for p in $KR_PIDS; do if kill -0 -- "-$p" 2>/dev/null; then echo "-$p"; fi; done
  [ -z "$KR_TMP" ] || dk_kr_tied "$KR_TMP"
}
dk_kr_cleanup() { # 收掉背景行程與 worktree。只動自己開的那一個，不跑 worktree prune（會動到別人的）
  local p i left
  trap '' INT TERM HUP
  left=$(dk_kr_alive)
  if [ -n "$left" ]; then
    for p in $left; do kill -TERM -- "$p" 2>/dev/null || true; done
    for ((i = 0; i < 20; i++)); do
      left=$(dk_kr_alive); [ -n "$left" ] || break
      sleep 0.1
    done
    for p in $left; do kill -KILL -- "$p" 2>/dev/null || true; done
  fi
  KR_PIDS=""
  if [ -n "$KR_TMP" ]; then
    if ! git -C "$DK_PROJECT_ROOT" worktree remove --force --force "$KR_TMP/wt" >/dev/null 2>&1; then
      # 有 submodule、唯讀目錄這類 git 不肯刪的：先自己刪掉資料夾，再讓 git 忘記它。
      # 只改目錄的權限：檔案可能是套件快取的硬連結，改了會動到外面那一份
      find "$KR_TMP" -type d -exec chmod u+rwx {} \; 2>/dev/null || true; rm -rf "$KR_TMP/wt" || true
      git -C "$DK_PROJECT_ROOT" worktree remove --force --force "$KR_TMP/wt" >/dev/null 2>&1 || true
    fi
    rm -rf "$KR_TMP" || true
    KR_TMP=""
  fi
}
dk_kr_bg() { # DIR CMD OUT ERR — 自己一個行程群組、放背景等：INT／TERM 才會當場處理，不必等測試跑完
  local p left=""
  KR_RC=0
  set -m
  (cd "$1" && exec "${KR_CLEAN[@]}" bash -c "$2") > "$3" 2> "$4" </dev/null 7>&- &
  KR_PIDS="$KR_PIDS $!"
  set +m
  wait "$!" || KR_RC=$?
  # 群組已經空了的就忘掉：pid 會被系統回收再用，留著之後可能殺到別人
  for p in $KR_PIDS; do if kill -0 -- "-$p" 2>/dev/null; then left="$left $p"; fi; done
  KR_PIDS="$left"
}
dk_kr_at() { # SHA CMD LOG前綴 [任務WORKTREE] → 0＝有認得的紅（KR_RED、KR_GREEN）；2＝退出碼 0、沒有紅；1＝不能用，原因在 KR_WHY
  local rc=0
  KR_WHY=""; KR_RED=""; KR_GREEN=0; KR_TMP=""; KR_PIDS=""; KR_ENV=""; KR_ENV_LIST=""
  dk_kr_simple "$2" || return 1
  dk_kr_clean
  trap dk_kr_cleanup EXIT; trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP
  dk_kr__at "$@" || rc=$?
  dk_kr_cleanup; trap - EXIT INT TERM HUP
  return "$rc"
}
# 任務 worktree 有、乾淨 worktree 沒有的被忽略檔（.env、手動裝的依賴）：測試可能只是因為少了它們才紅。
# 只提醒不擋。KR_ENV＝記進 process.md 的那一句（沒少東西是空的），KR_ENV_LIST＝前 5 個，一行一個。
dk_kr_env() { # 任務WORKTREE 乾淨WORKTREE
  local p n=0 names=""
  if ! git -C "$1" ls-files -o -i --exclude-standard --directory -z > "$KR_TMP/ignored" 2>/dev/null; then
    KR_ENV="unknown: 查不出乾淨 worktree 少了哪些被忽略的檔"; return 0
  fi
  while IFS= read -r -d '' p; do
    case "$p" in .dkbo/*|.worktrees/*) continue;; esac   # dkbo 自己的
    if [ -e "$2/${p%/}" ] || [ -L "$2/${p%/}" ]; then continue; fi
    n=$((n + 1)); [ "$n" -le 5 ] || continue
    p="${p//[[:cntrl:]]/?}"
    KR_ENV_LIST="${KR_ENV_LIST:+$KR_ENV_LIST$KR_NL}$p"; names="${names:+$names、}$p"
  done < "$KR_TMP/ignored"
  [ "$n" = 0 ] || KR_ENV="missing $n: 乾淨 worktree 少了被忽略的 $names$([ "$n" -le 5 ] || echo " 等 $n 個")$([ -n "${DK_SETUP_CMD:-}" ] || echo "；DK_SETUP_CMD 是空的")"
}
dk_kr__at() {
  local t
  mkdir -p "$(dirname "$3")"
  KR_TMP=$(mktemp -d "${TMPDIR:-/tmp}/dkbo-known-red.XXXXXX") || { KR_WHY="開不了暫存目錄"; return 1; }
  t=$(cd "$KR_TMP" && pwd -P) || { KR_WHY="進不去暫存目錄"; return 1; }
  KR_TMP="$t"
  if ! git -C "$DK_PROJECT_ROOT" worktree add --detach "$KR_TMP/wt" "$1" > "$3.setup.log" 2>&1 </dev/null 7>&-; then
    KR_WHY="在 ${1:0:7} 開不了 worktree（見 $3.setup.log）"; return 1
  fi
  if [ -n "${DK_SETUP_CMD:-}" ]; then
    dk_kr_bg "$KR_TMP/wt" "$DK_SETUP_CMD" "$3.setup.log" "$3.setup.err"
    cat "$3.setup.err" >> "$3.setup.log"; rm -f "$3.setup.err"
    if [ "$KR_RC" != 0 ]; then KR_WHY="依賴鉤子 DK_SETUP_CMD 失敗（見 $3.setup.log）"; return 1; fi
  fi
  [ -z "${4:-}" ] || dk_kr_env "$4" "$KR_TMP/wt"
  rm -f "$3.test.log.out"
  dk_kr_bg "$KR_TMP/wt" "$2" "$3.test.log.out" "$3.test.log.err"
  cat "$3.test.log.err" "$3.test.log.out" > "$3.test.log"; rm -f "$3.test.log.err"
  if [ "$KR_RC" = 0 ]; then t=2
  elif dk_kr_parse "$3.test.log.out" "$KR_RC" "$KR_TMP/wt"; then t=0
  else KR_WHY="$KR_WHY（log：$3.test.log）"; t=1; fi
  rm -f "$3.test.log.out"
  return "$t"
}

# ── 登記檔 ─────────────────────────────────────────────────────────────────────
dk_kr_valid() { # TASK_DIR → 0＝登記有效（KR_BASE、KR_CMD、KR_LIST）；非零時原因在 KR_WHY
  local f="$1/known-red" last now
  [ -f "$f" ] || { KR_WHY="沒有登記"; return 1; }
  last=$(awk '$2 == "known-red" && $3 == "add" { s = $8 } END { print s }' "$1/process.md" 2>/dev/null) || last=""
  if [ -z "$last" ] || [ "$(dk_kr_sum "$f")" != "$last" ]; then
    KR_WHY="登記檔的內容跟 process.md 最後一次登記的對不上，可能被改過"; return 1
  fi
  if [ "$(sed -n 1,2p "$f")" != "# dkbo known-red v1
task $DK_SHORT" ]; then KR_WHY="登記檔不是這個任務的"; return 1; fi
  KR_BASE=$(sed -n '3s/^base //p' "$f"); KR_CMD=$(sed -n '4s/^cmd //p' "$f"); KR_LIST=$(sed 1,4d "$f")
  now=""; [ -z "${DK_BASE:-}" ] || now=$(git -C "$DK_PROJECT_ROOT" rev-parse -q --verify "$DK_BASE^{commit}" 2>/dev/null) || now=""
  if [ -z "$now" ] || [ "$KR_BASE" != "$now" ]; then KR_WHY="登記的起點不是任務現在的起點"; return 1; fi
  [ -n "$KR_CMD" ] && [ -n "$KR_LIST" ] || { KR_WHY="登記檔缺指令或測試"; return 1; }
}

# 放行判定。先用 dk_kr_exec 跑過、KR_RC 非零才叫。0＝這次的紅全都登記過（KR_PASS、KR_K）；
# 非零＝照擋。要給人看的話都在 KR_SAY，由呼叫端印。
dk_kr_allow() { # TASK_DIR 標籤(wave N｜main-sync) CMD WORKTREE
  local out="$KR_OUT" red list base cmd mb rc=0 k
  KR_SAY=""; KR_PASS=""; KR_K=0
  if ! dk_kr_valid "$1"; then rm -f "$out"; dk_kr_say "已知紅的登記無效，照擋：$KR_WHY。要用就重跑 dk-known-red add"; return 1; fi
  list="$KR_LIST"; base="$KR_BASE"; cmd="$KR_CMD"
  if ! dk_kr_simple "$3" || ! dk_kr_parse "$out" "$KR_RC" "$4"; then
    rm -f "$out"; dk_kr_say "有已知紅的登記，但認不出這次的結果，照擋：$KR_WHY"; return 1
  fi
  rm -f "$out"; red="$KR_RED"
  if ! dk_kr_in "$red" "$list"; then dk_kr_say "這些紅沒有登記，照擋："; dk_kr_say "$(dk_kr_show "$KR_MISS")"; return 1; fi
  k="$KR_N"
  # 接過較新的主分支：某條測試可能在主分支已經修好、合起來才又紅。只看舊起點會誤放，所以在
  # 「已經接進來的主分支」那個 commit 再跑一次，那裡也還是紅的才算數。
  if [ "$4" != "$DK_PROJECT_ROOT" ]; then
    git -C "$4" rev-parse -q --verify MERGE_HEAD >/dev/null 2>&1 || rc=$?   # 1＝沒有；其他＝git 壞了，一樣擋
    if [ "$rc" != 1 ]; then
      dk_kr_say "worktree 有還沒 commit 的 merge，分不出接到哪裡，照擋；先把 merge commit 完再重跑"; return 1
    fi
    mb=$(git -C "$4" merge-base --all HEAD "$(git -C "$DK_PROJECT_ROOT" rev-parse HEAD)" 2>/dev/null) || mb=""
    if [ "$(dk_kr_count "$mb")" != 1 ]; then dk_kr_say "任務分支與主分支的共同起點不是剛好一個，照擋"; return 1; fi
    if [ "$mb" != "$base" ]; then
      echo "已知紅：任務已接進較新的主分支，在 ${mb:0:7} 再確認一次（$cmd）" >&2
      rc=0; dk_kr_at "$mb" "$cmd" "$1/waves/known-red.${mb:0:7}" || rc=$?
      case "$rc" in
        0) rc=0; dk_kr_in "$red" "$KR_RED" || rc=1;;
        2) KR_MISS="$red";;
        *) dk_process "known-red recheck $2 ${mb:0:7} blocked ($cmd)"
           dk_kr_say "在主分支的 ${mb:0:7} 再確認時認不出結果，照擋：$KR_WHY"; return 1;;
      esac
      if [ "$rc" != 0 ]; then
        dk_process "known-red recheck $2 ${mb:0:7} blocked ($cmd)"
        dk_kr_say "這些測試在主分支上（${mb:0:7}）已經是綠的或沒跑到，是合起來才紅，照擋："; dk_kr_say "$(dk_kr_show "$KR_MISS")"; return 1
      fi
      dk_process "known-red recheck $2 ${mb:0:7} ok ($cmd)"
    fi
  fi
  KR_BASE="$base"; KR_PASS="$red"; KR_K="$k"
  dk_kr_say "有 $KR_K 條起點就紅的測試，不是全過（已登記，放行）："; dk_kr_say "$(dk_kr_show "$red")"
}
dk_kr_note_pass() { # 標籤 — 放行的逐條記進 process.md
  local file name
  while IFS=$'\t' read -r file name; do dk_process "known-red pass $1: $file: $name"; done <<< "$KR_PASS"
}
dk_kr_passed() { # TASK_DIR → 放行過的測試，去重，一行一條
  sed -nE 's/^[^ ]+ known-red pass (wave [^ :]+|main-sync): //p' "$1/process.md" 2>/dev/null | LC_ALL=C sort -u
}
dk_kr_ever() { # TASK_DIR → 0＝有任一波或接主分支是靠登記放行的
  local rc=0
  grep -qE '^[^ ]+ (wave-close [^ ]+|main-sync) tests known-red ' "$1/process.md" 2>/dev/null || rc=$?
  [ "$rc" != 1 ]   # 查不出來當成有：--auto 寧可退回等人
}

dk_kr_any() { # TASK_DIR → 0＝登記過或放行過（看 process.md，登記檔事後不見也算）
  local rc=0
  [ -f "$1/process.md" ] || return 1
  grep -qE '^[^ ]+ (known-red (add|pass) |(wave-close [^ ]+|main-sync) tests known-red )' "$1/process.md" 2>/dev/null || rc=$?
  [ "$rc" != 1 ]
}

# 內容全部取自 process.md：它是只加不改的紀錄，登記檔事後不見也寫得出來。
dk_kr_report() { # TASK_DIR — 把「## 已知的紅測試」整段寫進 report.md；沒登記過也沒放行過就完全不動
  local p="$1/process.md" r="$1/report.md" sec where base cmd env now
  [ -f "$r" ] && dk_kr_any "$1" || return 0
  where=$(awk '
    $2 == "wave-close" && $4 == "tests" && $5 == "known-red" { k = "波 " $3; n = $6 }
    $2 == "main-sync" && $3 == "tests" && $4 == "known-red" { k = "接主分支"; n = $5 }
    k != "" { if (!(k in c)) o[++m] = k; c[k] = n; k = "" }
    END { for (i = 1; i <= m; i++) printf "%s%s（%s 條）", (i > 1 ? "、" : ""), o[i], c[o[i]] }' "$p") || where="（process.md 讀不出來）"
  base=$(awk '$2 == "known-red" && $3 == "add" { b = $6 } END { print b }' "$p") || base=""
  [ -z "$base" ] || base=$(git -C "$DK_PROJECT_ROOT" rev-parse -q --verify "$base^{commit}" 2>/dev/null) || base="（查不到）"
  cmd=$(sed -nE 's/^[^ ]+ known-red add [0-9]+ base [^ ]+ sum [^ ]+ \((.*)\)$/\1/p' "$p" | tail -n 1) || cmd=""
  # 只看最後一次登記的
  env=$(awk '$2 == "known-red" && $3 == "add" { e = "" } $2 == "known-red" && $3 == "env" { e = $0; sub(/^[^ ]+ known-red env /, "", e) } END { print e }' "$p") || env=""
  now=$(awk '$2 == "known-red" && $3 == "add" { l = "" } $2 == "known-red" && $3 == "test" { t = $0; sub(/^[^ ]+ known-red test /, "", t); l = l t "\n" } END { printf "%s", l }' "$p") || now=""
  dk_kr_in "$(dk_kr_passed "$1")" "$now" || true
  sec=$(mktemp) || return 0
  { echo '## 已知的紅測試'
    echo '這不是測試全過：下面這些測試在任務開工前就是紅的，登記後照樣放行，沒有修好。'
    [ -f "$1/known-red" ] || echo '- 登記檔已經不在，以下取自 process.md 的紀錄'
    echo "- 起點：${base:-（沒有紀錄）}"
    echo "- 登記用的指令：${cmd:-（沒有紀錄）}"
    [ -z "$env" ] || echo "- 登記時的環境：$env"
    echo "- 放行過：${where:-還沒有}"
    echo "- 登記的測試（$(dk_kr_count "$now") 條）："
    [ -z "$now" ] || printf '%s\n' "$now" | sed 's/^/  - /'
    if [ -n "$KR_MISS" ]; then echo '- 之前登記並放行過、現在的登記裡沒有的：'; printf '%s\n' "$KR_MISS" | sed 's/^/  - /'; fi
  } > "$sec"
  # 位置：「## 驗證」那段之後；沒有就在「## 時間」之前；都沒有就放最後
  awk 'NR == FNR { s = s $0 "\n"; next }
    $0 == "## 已知的紅測試" { skip = 1; next }
    /^## / { skip = 0 }
    skip { next }
    { l[++n] = $0
      if (v && !at && /^## /) at = n
      if (/^## 驗證/) v = 1
      if (!t && /^## 時間/) t = n }
    END { if (!at) at = (!v && t) ? t : n + 1
      for (i = 1; i <= n; i++) { if (i == at) printf "%s", s; print l[i] }
      if (at > n) printf "%s", s }' "$sec" "$r" > "$r.tmp" && mv "$r.tmp" "$r"
  rm -f "$sec"
}
