# shellcheck shell=bash
# Shared helpers for dkbo bin scripts. Source, do not execute. No `set` here: bats sources this too.
case "${LC_ALL:-}" in *UTF-8*|*utf8*) ;; *) export LC_ALL=C.UTF-8;; esac
DK_ROOT="${DK_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DK_PROJECT_ROOT="${DK_PROJECT_ROOT:-$(dirname "$DK_ROOT")}"
export DK_ROOT DK_PROJECT_ROOT

dk_die() { echo "dk: $*" >&2; exit 1; }
dk_now() { date +%Y-%m-%dT%H:%M; }
# 同一瞬間的「epoch 與本地時間」。分兩次叫 date 會剛好跨過整分，換算就差一分鐘。
dk_now_both() { date '+%s %Y-%m-%dT%H:%M'; }
dk_today() { date +%Y-%m-%d; }
# "YYYY-MM-DDTHH:MM" → 自 epoch 起的分鐘數。純算術是刻意的：`date -d` 只有 GNU 有、
# `date -j` 只有 BSD 有、`mktime` 只有 gawk 有 —— 三條路各自會在另外兩種機器上斷掉。
# 曆法用 days_from_civil：把三月當成一年的開頭，閏日就落在年尾，跨月與跨年都不必特判。
# 兩個時間戳相減才有意義（時區一致即可）；格式不對回非零、不印東西。
dk_ts_minutes() {
  local y m d hh mi yy era yoe doy doe days
  [[ "$1" =~ ^([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2})$ ]] || return 1
  y=$((10#${BASH_REMATCH[1]})); m=$((10#${BASH_REMATCH[2]})); d=$((10#${BASH_REMATCH[3]}))
  hh=$((10#${BASH_REMATCH[4]})); mi=$((10#${BASH_REMATCH[5]}))   # 10# so 08/09 stay decimal
  ((m >= 1 && m <= 12 && d >= 1 && d <= 31 && hh <= 23 && mi <= 59)) || return 1
  yy=$((m <= 2 ? y - 1 : y))
  era=$(( (yy >= 0 ? yy : yy - 399) / 400 ))
  yoe=$(( yy - era * 400 ))
  doy=$(( (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1 ))
  doe=$(( yoe * 365 + yoe / 4 - yoe / 100 + doy ))
  days=$(( era * 146097 + doe - 719468 ))
  echo $(( days * 1440 + hh * 60 + mi ))
}
dk_span() { # START_TS END_TS → "Nm"；任一端缺或壞掉就 "—"
  # 缺來源印「—」而不是 0：沒量到和量到零是兩件事，印 0 會讓時間表憑空多出一段假的即時完成。
  local a b
  [ -n "${1:-}" ] && [ -n "${2:-}" ] || { echo "—"; return 0; }
  a=$(dk_ts_minutes "$1") || { echo "—"; return 0; }
  b=$(dk_ts_minutes "$2") || { echo "—"; return 0; }
  echo "$((b - a))m"
}
dk_ts_pick() { # FILE TOK2 [TOK3] [TOK4] → 最後一筆第 2/3/4 欄依序相等的行的時間戳；空字串＝該欄不限
  # 比對欄位而不是把 awk 條件當字串傳進來：條件字串裡的 $2 對 shellcheck 是沒展開的 shell
  # 變數（SC2016），而且引號怎麼下會散在每個呼叫端。process.md 的 token 本來就是靠欄位定位的。
  awk -v a="${2:-}" -v b="${3:-}" -v c="${4:-}" '
    (a == "" || $2 == a) && (b == "" || $3 == b) && (c == "" || $4 == c) { t = $1 }
    END { if (t != "") print t }' "$1"
}
dk_dev_done_at() { # FILE WAVE → dev 時長的終點；空字串＝這一波還沒交件
  # 第一次派審查之前的最後一次「全員完成」。審查之後的返工與補件也會再推 dev-done，拿最後一筆算
  # 就把等審查的時間也算成 dev（donelatch：實際 14 分鐘，印成 25）。交件前就派了審查時，取派了之後
  # 的第一次交件；沒派審查的波取最後一次。照行序比，不比時間：時間戳只到分。
  awk -v n="$2" '
    $2 == "wave-open" && $3 == n { t = ""; r = 0 }
    $2 == "review" && $3 == n && $4 == "spawned" { r = 1 }
    $2 == "dev-done" && $3 == "wave" && $4 == n && !(r && t != "") { t = $1 }
    END { if (t != "") print t }' "$1"
}
# Minor process 行的格式：'<ts> minor: <一句>' 或 '<ts> minor N: <一句>'。dk-review
# 與 dk-task-close 共用這一份，避免漏冒號的行被其中一邊看見、另一邊看不見。
DK_MINOR_RE='^[^ ]+ minor(: | [0-9]+: )'
dk_minor_lines() { grep -E "$DK_MINOR_RE" "$1" 2>/dev/null || true; }
dk_minor_count() { dk_minor_lines "$1" | grep -c . || true; }
# May return empty when the input has no a-z characters; callers must supply a fallback name.
dk_slug() {
  local s
  s=$(printf '%s' "$1" | tr '\n[:upper:]' ' [:lower:]' | sed -E 's/[^a-z0-9_-]+/-/g; s/^[^a-z]+//; s/-{2,}/-/g; s/-$//')
  printf '%s' "${s:0:32}"
}
# dkbo drives herdr for everything and its herdr failures are deliberately swallowed
# (dk_layout_even || true, agent list || return 0), so a wrong herdr shows up as a crooked
# layout or a watcher that silently never fires. These two say what has actually been verified.
DK_HERDR_MIN="0.9.0"        # below this dkbo refuses to run
# shellcheck disable=SC2034  # dk-task-new 用
DK_CLAUDE_MIN="2.1.292"     # 子代理模式要的 Claude Code：Agent 工具從這一版起收 effort
DK_HERDR_VERIFIED="0.9"     # the series tests/integration/herdr-real.sh confirmed the JSON shapes of
dk_ver_ge() { # A B → 0 when version A >= B. Pure bash: `sort -V` is a GNU extension macOS's sort may lack,
  # and a lexical compare would call 0.10.0 older than 0.9.0. Deliberately unlike sort -V, 0.9 equals
  # 0.9.0 here: for a version floor a short version is not an older one.
  local a b i x y
  IFS=. read -ra a <<< "${1%%[!0-9.]*}"   # drop any -rc1 / +build suffix
  IFS=. read -ra b <<< "${2%%[!0-9.]*}"
  for ((i = 0; i < ${#a[@]} || i < ${#b[@]}; i++)); do
    x=$((10#0${a[i]:-0})) ; y=$((10#0${b[i]:-0}))   # 10# so a leading zero is decimal, not octal
    if ((x > y)); then return 0; fi
    if ((x < y)); then return 1; fi
  done
  return 0
}
dk_release_ge() { # A B → 0 when dkbo release A >= B。數字部分同 dk_ver_ge；同一個 x.y.z 時 -beta.N 比正式版舊、
  # N 照數字比。dk_ver_ge 刻意不看尾綴（herdr、git 的下限用它），拿來比 dkbo 自己的版本會讓 beta 升不到正式版。
  local va="$1" vb="$2" x=0 y=0
  dk_ver_ge "$va" "$vb" || return 1
  dk_ver_ge "$vb" "$va" || return 0
  case "$va" in *-*) ;; *) return 0;; esac
  case "$vb" in *-*) ;; *) return 1;; esac
  [[ "$va" =~ ([0-9]+)$ ]] && x=$((10#${BASH_REMATCH[1]}))
  [[ "$vb" =~ ([0-9]+)$ ]] && y=$((10#${BASH_REMATCH[1]}))
  ((x >= y))
}
dk_herdr_check() { # version floor + a one-shot warning above the verified series; no HERDR_ENV requirement
  local v
  v=$(herdr --version 2>/dev/null | awk 'NR==1{print $2}')
  [[ "$v" =~ ^[0-9]+\.[0-9]+ ]] || dk_die "cannot read 'herdr --version' (got '${v:-nothing}'); dkbo drives herdr for every command"
  dk_ver_ge "$v" "$DK_HERDR_MIN" || dk_die "herdr $v is older than the $DK_HERDR_MIN dkbo needs"
  case "$v" in
    "$DK_HERDR_VERIFIED"|"$DK_HERDR_VERIFIED".*) ;;
    *) if [ -z "${DK_HERDR_WARNED:-}" ]; then
         echo "dk: herdr $v is newer than the $DK_HERDR_VERIFIED.x series dkbo verified; run tests/integration/herdr-real.sh (zero tokens) to confirm the JSON shapes" >&2
         DK_HERDR_WARNED=1; export DK_HERDR_WARNED
       fi;;
  esac
}
dk_require_herdr() { [ "${HERDR_ENV:-}" = 1 ] || dk_die "not running inside herdr (HERDR_ENV!=1)"; dk_herdr_check; }
# 子代理模式（.task.env 的 DK_TASK_WORKERS=subagents）的任務不需要 herdr。直接讀綁定任務的檔，不看環境變數：
# 這支在腳本最前面、還沒 dk_task_env 時就要能用。沒綁任務、讀不到檔、舊任務沒有這個鍵＝多窗格。
dk_subagents() {
  local d; d=$(dk_task_dir 2>/dev/null) || return 1
  [ "$(sed -n 's/^DK_TASK_WORKERS="\(.*\)"$/\1/p' "$d/.task.env" 2>/dev/null | tail -1)" = subagents ]
}
# DK_WORKERS／--workers 的值 → panes 或 subagents。auto：在 herdr 裡用多窗格，不在就用子代理。其他值原樣印回，由呼叫端擋
dk_workers_pick() {
  if [ "$1" != auto ]; then printf '%s\n' "$1"
  elif [ "${HERDR_ENV:-}" = 1 ]; then echo panes
  else echo subagents; fi
}
# 專案設定寫死 panes、人又不在 herdr 裡：在既有的錯誤之後補一句出路
dk_require_herdr_for_panes() {
  if [ "${HERDR_ENV:-}" != 1 ]; then
    echo "dk: not running inside herdr (HERDR_ENV!=1)。這次要用多窗格；沒有 herdr 就加 --workers subagents，或把 $DK_ROOT/settings.env 改成 DK_WORKERS=\"auto\"（在 herdr 裡用多窗格，不在就用子代理）" >&2; exit 1
  fi
  dk_require_herdr
}
dk_require_host() { dk_subagents || dk_require_herdr; }
# .sessions/ 底下「這個 session 綁哪個任務」的檔名。hooks/dk-guard 照同一個順序找，改這裡要一起改。
dk_session_key() {
  if [ -n "${HERDR_PANE_ID:-}" ]; then echo "$HERDR_PANE_ID"
  elif [[ "${CLAUDE_CODE_SESSION_ID:-}" =~ ^[A-Za-z0-9_-]+$ ]]; then echo "cc-$CLAUDE_CODE_SESSION_ID"
  else echo none; fi
}
dk_json() { jq -r "$1"; }

dk_task_dir() {
  # return 0 而不是裸 return：bash 規定 trap handler 裡執行的裸 return 回的是「觸發 trap 的
  # 那個狀態」，不是函式最後一個指令的狀態。dk_env_set 的第一行是 `d=$(dk_task_dir) || return 1`，
  # 所以掛了 rollback 型 trap EXIT 的失敗路徑上，每一次 dk_env_set 都在第一行靜默退出。
  if [ -n "${DK_TASK_DIR:-}" ]; then echo "$DK_TASK_DIR"; return 0; fi
  local f; f="$DK_ROOT/.sessions/$(dk_session_key)"
  [ -f "$f" ] || dk_die "no task bound to this pane; run dk-task-new or dk-resume <task>"
  echo "$DK_ROOT/tasks/$(cat "$f")"
}
dk_task_env() {
  local d; d=$(dk_task_dir) || return 1
  unset DK_TASK_WORKERS   # 舊任務沒有這個鍵：不能吃到環境繼承值
  # shellcheck disable=SC1091
  set -a; . "$d/.task.env"; set +a
  dk__overdue "$d"
}
dk__overdue() { # TASK_DIR — 子代理模式沒有守望：領導跑 dk-* 時順便提醒誰超時沒交件（只寫 stderr，不影響結果）
  # 一次指令只印一次：旗標會傳給裡面再叫的 dk-*。員工自己跑的不印。
  [ -z "${DK_OVERDUE_DONE:-}${DK_AGENT:-}${DK_CHORE_FILE:-}" ] && [ "${DK_TASK_WORKERS:-}" = subagents ] || return 0
  export DK_OVERDUE_DONE=1
  # 子殼：設定與函式不留給呼叫端。載入時的警告丟掉，呼叫端自己載設定時會印
  # shellcheck disable=SC1091
  ( set +eu; exec 3>&2 2>/dev/null; DK_TASK_DIR="$1"
    . "$DK_ROOT/lib/frontmatter.sh"; . "$DK_ROOT/lib/brief.sh"; . "$DK_ROOT/lib/workers.sh"
    dk_overdue_report 2>&3 ) </dev/null >/dev/null || true
}
dk_process() { local d; d=$(dk_task_dir) || return 1; echo "$(dk_now) $*" >> "$d/process.md"; }
dk_leader_name() { echo "leader-${DK_SHORT:?}"; }
dk_agent_name() { local n="${DK_SHORT:?}-$1"; [ -n "${2:-}" ] && n="$n-$2"; echo "$n"; }
dk_state_name() { local n="$1"; [ -n "${2:-}" ] && n="$n-$2"; echo "$n"; }

dk_render() { # TEMPLATE_FILE KEY=VALUE... → stdout with every {{KEY}} replaced; values may contain any character
  local c kv; c=$(<"$1"); shift
  for kv in "$@"; do c=${c//"{{${kv%%=*}}}"/"${kv#*=}"}; done
  printf '%s\n' "$c"
}
dk_index_add() { local name="${2//|/／}"; name="${name//$'\n'/ }"; printf '| %s | %s | %s | %s | %s |\n' "$1" "$name" "$3" "$4" "$5" >> "$DK_ROOT/tasks/INDEX.md"; }
dk_index_set() { # NAME STATUS NOTE  — rewrite the row whose name column matches ('|' in NAME is stored as '／')
  # 非零＝沒有任何一列被改到。名稱是主鍵，而主鍵對不上是靜默的 —— 呼叫端必須接住這個非零。
  # 六個呼叫點的警告字串近乎逐字重複，是刻意的（與 dk_commit_memory 的既有體例一致）：
  # 要改措辭就六處一起改，不要只改一處。
  local name="${1//|/／}" status="$2" note="$3" f="$DK_ROOT/tasks/INDEX.md" rc=0
  awk -F'|' -v n="$name" -v s="$status" -v o="$note" 'BEGIN{OFS="|"}
    { if ($3 == " " n " ") { $5=" " s " "; $6=" " o " "; hit=1 } print }
    END { exit !hit }' "$f" > "$f.tmp" || rc=$?
  case "$rc" in
    0|1) mv "$f.tmp" "$f"; return "$rc";;    # 0 命中、1 沒命中；兩種情況 $f.tmp 都是完整的
    *)   rm -f "$f.tmp"; dk_die "dk_index_set: awk failed (rc=$rc) on $f";;
  esac
}

dk_says_merge() { # 人的原話 → 0＝講明了一路做到合併。拿不準一律當沒說（多停一次，不會多放一次）
  local s="$1" w nl=$'\n'
  s="${s//[[:space:]]/}"; s="${s//併/并}"; s="${s//問/问}"
  for w in 不用再问 不用问 不必再问 不必问 不要再问 不要问 別再问 別问 别再问 别问 不用停 不要停; do s="${s//$w/}"; done
  for w in ， 。 ； 、 ！ ',' ';' '!'; do s="${s//"$w"/$nl}"; done
  # 還要問、要等、要確認，或這句本身是問句
  case "$s" in *问*|*等我*|*等人*|*確認*|*确认*|*同意*|*'?'*|*？*|*嗎*|*吗*|*合并前*|*合并之前*) return 1;; esac
  while IFS= read -r w; do
    case "$w" in *不*合并*|*別*合并*|*别*合并*|*勿*合并*|*沒*合并*|*没*合并*|*禁*合并*|*合并*不*) return 1;; esac
  done <<< "$s"
  s="$s$nl"   # 後面接「的、衝突、功能」這類字的是在講題目，不是交代
  [[ "$s" =~ (到|直接|做完|跑完|完成|做好)(後|后|之後|之后|就|了)?(直接|自動|自动)?合并((回|回到|回去|進|进|到|入)(主分支|主線|主线|主幹|主干|去|[A-Za-z0-9_./-]+)?)?(為止|为止|完|完成|掉|吧|就好|$nl) ]]
}

# settings.local.env：這一台主機專用、不進版控，蓋在 settings.env 上面。只當資料讀，不執行；一行一條
# KEY="值"（後面可接 # 註解），值照字面，不展開、不得含雙引號。只認下面這些鍵：審查人數、審查檔位、
# 員工 guard、關卡①、repo 清單是專案的規矩，某一台主機不得放寬。
DK_LOCAL_KEYS=" DK_RC DK_LAYOUT DK_TAB1_SLOTS DK_LEADER_KIND DK_REVIEW_KINDS DK_REVIEW_TIMEOUT_MIN DK_WAVE_TIMEOUT_MIN DK_CTX_WARN DK_TEST_CMD DK_SETUP_CMD DK_GH DK_PUSH_MAIN DK_PRIVATE_WORDS "
dk__settings_local() { # [--project-tests] — 測試指令跟專案那份不同的鍵記進 DK_TEST_LOCAL
  local f="$DK_ROOT/settings.local.env" l k v bad=""
  local re='^([A-Za-z_][A-Za-z0-9_]*)="([^"]*)"[[:space:]]*(#.*)?$' dyn='^DK_(TEST|SETUP)_CMD_[a-z][a-z0-9_]{0,15}$'
  DK_TEST_LOCAL=""
  [ -f "$f" ] || return 0
  while IFS= read -r l || [ -n "$l" ]; do
    l="${l%$'\r'}"
    case "$l" in ''|'#'*) continue;; esac
    if ! [[ "$l" =~ $re ]]; then bad="$bad ${l%%=*}（格式）"; continue; fi
    k="${BASH_REMATCH[1]}"; v="${BASH_REMATCH[2]}"
    if [[ "$DK_LOCAL_KEYS" != *" $k "* ]] && ! [[ "$k" =~ $dyn ]]; then bad="$bad $k"; continue; fi
    case "$k" in DK_TEST_CMD*)
      [ "${1:-}" != --project-tests ] || continue
      if [ "$v" != "${!k:-}" ]; then DK_TEST_LOCAL="$DK_TEST_LOCAL $k"; fi;;
    esac
    printf -v "$k" '%s' "$v"
  done < "$f"
  DK_TEST_LOCAL="${DK_TEST_LOCAL# }"
  if [ -n "$bad" ] && [ -z "${DK_LOCAL_WARNED:-}" ]; then
    echo "dk: $f 有不能在本機設定的鍵或看不懂的行，略過：${bad# }" >&2; DK_LOCAL_WARNED=1; export DK_LOCAL_WARNED
  fi
}
# Claude Code 雲端的 GitHub 經過代理：只有 gh api（REST）能用，gh auth status 會誤報沒登入。
dk_gh_default() { if [ "${CLAUDE_CODE_REMOTE:-}" = true ]; then echo api; else echo auto; fi; }
dk_settings() { # [--project-tests] load .dkbo/settings.env over the defaults, then settings.local.env (--project-tests: 測試指令只認專案那份); warn once per process tree when the file is missing
  DK_TEST_CMD=""; DK_REVIEW_KINDS="claude"; DK_REVIEW_MIN="1"; DK_REVIEW_TIMEOUT_MIN="20"; DK_TAB1_SLOTS="4"; DK_LEADER_KIND="claude"; DK_WAVE_TIMEOUT_MIN="60"; DK_REVIEW_TIER="L"; DK_PROFILE="efficient"
  DK_LAYOUT="grid"; DK_WORKERS="panes"
  DK_REPOS=""; DK_SETUP_CMD=""
  DK_PRODUCT=""; DK_RC="0"   # 讀不到 DK_RC＝不開：RC 會上傳對話，升級的既有專案不能沒講就開始
  DK_GH=$(dk_gh_default); DK_PUSH_MAIN="1"   # 這台主機的 GitHub 能力，見 dk-ship
  DK_PR_BASE=""; DK_PRIVATE_WORDS=""   # PR 交付的收件分支（空＝不走）與私有字，見 dk-ship deliver
  DK_GATE1_AUTO="0"; DK_GATE1_HOLD=""   # 沒有這兩個鍵（舊的 settings.env）＝不自動過關卡①
  export DK_RISK_PATHS=""   # 專案自己的危險路徑，見 dk-tier
  if [ -f "$DK_ROOT/settings.env" ]; then
    # shellcheck disable=SC1091
    . "$DK_ROOT/settings.env"
  elif [ -z "${DK_SETTINGS_WARNED:-}" ]; then
    echo "dk: $DK_ROOT/settings.env missing; using defaults (run /dkbo-init)" >&2; DK_SETTINGS_WARNED=1
  fi
  if [ -n "$DK_PRIVATE_WORDS" ]; then   # settings.env 會進版控、會公開，私有字寫在那裡就等於公開
    if [ -z "${DK_PRIVATE_WARNED:-}" ]; then
      echo "dk: $DK_ROOT/settings.env 的 DK_PRIVATE_WORDS 不算數（這個檔會公開），移到 settings.local.env" >&2; DK_PRIVATE_WARNED=1; export DK_PRIVATE_WARNED
    fi
    DK_PRIVATE_WORDS=""
  fi
  dk__settings_local "${1:-}"
  export DK_TEST_CMD DK_REVIEW_KINDS DK_REVIEW_MIN DK_REVIEW_TIMEOUT_MIN DK_TAB1_SLOTS DK_LEADER_KIND DK_WAVE_TIMEOUT_MIN DK_REVIEW_TIER DK_PROFILE DK_LAYOUT DK_WORKERS DK_SETTINGS_WARNED
  export DK_REPOS DK_SETUP_CMD DK_GATE1_AUTO DK_GATE1_HOLD DK_PRODUCT DK_RC DK_GH DK_PUSH_MAIN DK_TEST_LOCAL DK_PR_BASE DK_PRIVATE_WORDS
  # DK_TEST_CMD_<名> 與 DK_SETUP_CMD_<名> 是每個 repo 一條的動態鍵，沒辦法在預設區列舉；
  # source 完之後一起 export，子行程（dk-wave-close 起的 gate c、dk-leader 起的鉤子）才看得見。
  local v
  for v in ${!DK_TEST_CMD_@} ${!DK_SETUP_CMD_@}; do export "${v?}"; done
}
# 結案腳本在合併成功、最後一次紀錄 commit 之後叫：PR 交付的專案在背景交付（或提醒還沒交付）。呼叫前要先 dk_settings。
# 交付的成敗不影響結案；7>&- 是呼叫端手上的 merge.lock，不能讓背景行程帶走。
dk_deliver_after_close() {
  [ -n "${DK_PR_BASE:-}" ] || return 0
  "$DK_ROOT/bin/dk-ship" --after-close 7>&- </dev/null || true
}
# DK_LAYOUT=tabs：每位員工、pm、雜務、規劃領導各開一個 herdr tab，不切窗格。其他值（含空、打錯）一律當 grid。
dk_tabs_mode() { [ "${DK_LAYOUT:-grid}" = tabs ]; }
dk_commit_memory() { # <message> <path…> — commit只有這幾條路徑（任務／雜務記憶）到主樹
  # 記憶是 markdown、可 grep、進 git —— 但在這之前沒有任何一步真的把它們放進 git，
  # 結案後整個 tasks/<t>/ 還是 untracked，一個 git clean 就抹掉所有裁定理由。
  local msg="$1"; shift
  local p; local -a paths=()
  for p in "$@"; do [ -e "$p" ] && paths+=("$p"); done
  [ "${#paths[@]}" -gt 0 ] || return 0
  [ -n "$(git -C "$DK_PROJECT_ROOT" status --porcelain -- "${paths[@]}" 2>/dev/null)" ] || return 0
  git -C "$DK_PROJECT_ROOT" add -- "${paths[@]}" >/dev/null 2>&1 || return 1
  git -C "$DK_PROJECT_ROOT" commit -q -m "$msg" -- "${paths[@]}" >/dev/null 2>&1 || return 1
}
dk_scrub_home() { # PATH… — 把檔案（或資料夾底下每個文字檔）裡的家目錄路徑換成 ~。只給已經結案的紀錄用：
  # 還在跑的任務，.task.env、.repos 與切片裡的絕對路徑是要拿來用的。waves/ 不進版控，不掃。
  # 就地寫回（不換 inode），檔案權限與還開著它的行程都不受影響。家目錄後面要是路徑邊界才換：/home/al 不動 /home/alice。
  # 走 PR 交付的專案（DK_PR_BASE）連專案根也換成 <專案根>：它不一定在家目錄底下，留著會擋下每一次交付。
  dk__scrub "${HOME:-}" "~" "$@"
  if [ -n "${DK_PR_BASE:-}" ]; then dk__scrub "$DK_PROJECT_ROOT" "<專案根>" "$@"; fi
}
dk__scrub() { # 路徑 換成什麼 PATH…
  local h="${1%/}" to="$2" f t re
  shift 2
  case "$h" in /*) ;; *) return 0;; esac   # 空的或 /：沒東西可換
  re=$(printf '%s' "$h" | sed 's/[][\.*^$#+?(){}|]/\\&/g')
  t=$(mktemp) || return 0
  while IFS= read -r -d '' f; do
    grep -qIF -- "$h" "$f" 2>/dev/null || continue
    sed -E -e ':a' -e "s#$re(/|[^A-Za-z0-9._-]|\$)#$to\\1#" -e 'ta' "$f" > "$t" && cat "$t" > "$f"
  done < <(find "$@" -type d -name waves -prune -o -type f -print0 2>/dev/null)
  rm -f "$t"
}
dk_env_set() { # KEY VALUE — rewrite KEY="VALUE" in the bound task's .task.env (append when missing). flock-serialised: dk-watch (background) and the leader's scripts both write this file.
  local d f lock; d=$(dk_task_dir) || return 1; f="$d/.task.env"; lock="$DK_ROOT/.sessions/$(basename "$d").lock"
  case "$2" in *[\"\\\$\`]*) dk_die "dk_env_set $1: value must not contain \" \\ \$ or backtick";; esac
  mkdir -p "$DK_ROOT/.sessions"
  (
    flock -w 5 9 || echo "dk_env_set: lock timeout on $lock; writing anyway" >&2
    if grep -q "^$1=" "$f"; then
      awk -v k="$1" -v v="$2" 'index($0, k "=")==1 {print k "=\"" v "\""; next} {print}' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
    else echo "$1=\"$2\"" >> "$f"; fi
  ) 9>"$lock"
}
dk_legacy_task() { # task folder created before the wave-review scripts
  local d; d=$(dk_task_dir) || return 1; ! grep -q '^DK_BASE=' "$d/.task.env"
}
dk_wave_base() { # TASK_DIR N [REPO] → the base sha dk-wave-open recorded for wave N (empty when absent)
  # 帶 REPO 時讀 per-repo 那一行（`wave-open N repo <名> base <sha>`），不帶時行為與 0.9.2 相同
  # （`wave-open N base <sha>`，記的是主 repo）。REPO 先過名字的形狀才拼進 sed —— 這個值
  # 最終來自 settings.env 與 .repos，不該有機會變成 sed 的表示式。
  [[ "${2:-}" =~ ^[0-9]+$ ]] || return 0
  if [ -n "${3:-}" ]; then
    [[ "$3" =~ ^[a-z][a-z0-9_]{0,15}$ ]] || return 0
    sed -n "s/^[^ ]* wave-open $2 repo $3 base \([0-9a-f]*\).*/\1/p" "$1/process.md" | tail -1
  else
    sed -n "s/^[^ ]* wave-open $2 base \([0-9a-f]*\).*/\1/p" "$1/process.md" | tail -1
  fi
}
# ── 自動佇列的項目（dk-queue 擁有；dk-leader 與 dk-task-new 也要讀寫）──────────────────
# 一項一個資料夾 .sessions/queue/<短名>/，一個鍵一個檔：值是任意字串（人的原話、別人寫的原因），
# 只當資料讀寫，不 source、不 eval。words 非空＝這一項被 dk-queue start 的原話涵蓋。
dk_queue_dir() { echo "$DK_ROOT/.sessions/queue/$1"; }
dk_queue_get() { # SHORT KEY → 值；沒有這一項或這個鍵就印空
  local f; f="$(dk_queue_dir "$1")/$2"
  if [ -f "$f" ]; then cat "$f"; fi
}
dk_queue_set() { # SHORT KEY VALUE — 不在佇列裡就什麼都不做（不會憑空長出一項）
  local d; d=$(dk_queue_dir "$1")
  [ -d "$d" ] || return 0
  printf '%s\n' "$3" > "$d/$2.tmp.$$" && mv "$d/$2.tmp.$$" "$d/$2"
}
