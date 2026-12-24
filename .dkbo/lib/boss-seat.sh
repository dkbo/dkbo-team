# shellcheck shell=bash
# BOSS 的座位：建 <DK_WS>/.boss/、開 tab、起 claude、查它在不在、叫醒它。只定義函式，由 bin/dk-boss source。
#
#   boss_home                印 .boss/ 的絕對路徑，不存在就建
#   boss_seat_start <dkbo>   開或重起座位，stdout 只有 pane id。0 成功；1 執行失敗（claude 已開、只差首段提示時
#                            pane id 照印）；2 前置不過（不在 herdr、沒有 claude、ws 不存在、路徑不是 dkbo）。不起排程器
#   boss_seat_alive          0 在、1 不在；不印東西、不建家
#   boss_wake "<一行文字>"    等它閒下來再送。送達 0、送不到 1；只試一次，重試由呼叫者決定
#   boss_env <鍵> <預設>      讀 boss.env 的一個鍵；檔案只當資料讀，不執行
#
# 座位的紀錄在 .boss/state/：seat.tab、seat.pane、seat.root（那個 pane 的 DK_ROOT，環境變數開了就改不了）、
# seat.pending（claude 開了、首段提示還沒送到）。訊息一律走 stderr。

boss__say() { echo "dk-boss: $*" >&2; }
boss__herdr() { herdr "$@" 2>/dev/null </dev/null 9>&-; }   # 9 是座位鎖，不讓子行程帶走

boss__ws() { # → ws 根的絕對路徑（規則同 dk-ws）；不能用就回 2
  local ws="${DK_WS:-$HOME/ws}"; ws="${ws%/}"
  case "$ws" in /*) ;; *) ws="$PWD/$ws";; esac
  [ -d "$ws" ] || { boss__say "ws 根 $ws 不存在：先用 dk-ws init <產品> 建第一個產品"; return 2; }
  ws=$(cd "$ws" && pwd -P) || return 2
  case "$ws" in *[[:space:]]*) boss__say "ws 根 $ws 含空白"; return 2;; esac
  printf '%s\n' "$ws"
}
boss_home() {
  local h
  h=$(boss__ws) || return 2
  h="$h/.boss"
  mkdir -p "$h/drafts" "$h/state" || { boss__say "建不出 $h"; return 1; }
  [ -e "$h/boss.env" ] || cat > "$h/boss.env" <<'ENV' || return 1
# BOSS 的設定，只有這兩個鍵
BOSS_MAX="1"   # 全機同時跑幾個任務
BOSS_RC="1"    # 1＝BOSS 開 Remote Control（對話會上傳，手機可接）；0＝不開
ENV
  [ -e "$h/notes.md" ] || printf '# BOSS 的筆記\n' > "$h/notes.md" || return 1
  printf '%s\n' "$h"
}
boss__entry() { # HOME DKBO — CLAUDE.md 只維護指向 boss 篇的那一行，其他行是人的。不用 @ 引入：外部檔會跳確認
  local f="$1/CLAUDE.md" line="讀 $2/skills/boss/SKILL.md 並依其行事。你是 BOSS。"
  [ -e "$f" ] || : > "$f" || return 1
  L="$line" awk '
    /^讀 .*\/skills\/boss\/SKILL\.md / { if (!hit) print ENVIRON["L"]; hit = 1; next }
    { print }
    END { if (!hit) print ENVIRON["L"] }' "$f" > "$f.tmp.$$" && mv "$f.tmp.$$" "$f"
}
boss_env() { # KEY DEFAULT
  local h v=""
  h=$(boss__ws 2>/dev/null) || h=""
  if [ -n "$h" ] && [ -f "$h/.boss/boss.env" ]; then
    v=$(sed -n "s/^$1=\"\{0,1\}\([^\"#[:space:]]*\).*/\1/p" "$h/.boss/boss.env" | tail -n 1)
  fi
  printf '%s\n' "${v:-$2}"
}
boss__get() { if [ -f "$1/state/seat.$2" ]; then cat "$1/state/seat.$2"; fi; }   # HOME 鍵
boss__set() { printf '%s\n' "$3" > "$1/state/seat.$2.tmp" && mv "$1/state/seat.$2.tmp" "$1/state/seat.$2"; }   # HOME 鍵 值

boss__agent() { # TARGET → 設 A_NAME A_KIND A_PANE A_CWD；herdr 不認得就回 1
  local out
  A_NAME=""; A_KIND=""; A_PANE=""; A_CWD=""
  out=$(boss__herdr agent get "$1") || return 1
  { IFS= read -r A_NAME; IFS= read -r A_KIND; IFS= read -r A_PANE; IFS= read -r A_CWD; } < <(
    jq -r '.result.agent // {} | [.name, .agent, .pane_id, .cwd] | map(. // "") | .[]' <<< "$out" 2>/dev/null) || true
  [ -n "$A_PANE" ]
}
boss__find() { # HOME → 印 pane id。0 在；1 不在；3 boss 這個名字在別的資料夾的 session 上（也印它的 pane）
  local h="$1" p A_NAME A_KIND A_PANE A_CWD
  p=$(boss__get "$h" pane)
  if [ -n "$p" ] && boss__agent "$p" && [ "$A_PANE" = "$p" ]; then
    # 沒有名字的 claude：第一次停在信任確認、按過之後就是這樣（agent start 已經判失敗）
    if [ "$A_NAME" = boss ] || { [ -z "$A_NAME" ] && [ "$A_KIND" = claude ] && { [ -z "$A_CWD" ] || [ "$A_CWD" = "$h" ]; }; }; then
      printf '%s\n' "$p"; return 0
    fi
  fi
  boss__agent boss && [ "$A_NAME" = boss ] || return 1
  printf '%s\n' "$A_PANE"
  [ -z "$A_CWD" ] || [ "$A_CWD" = "$h" ] || return 3
}
boss_seat_alive() {
  local h
  h=$(boss__ws 2>/dev/null) || return 1
  [ -d "$h/.boss" ] && boss__find "$h/.boss" >/dev/null || return 1
}
boss_wake() {
  local h pane text="${1:-}"
  text="${text//$'\r'/}"; text="${text//$'\n'/ }"
  [ -n "$text" ] || return 1
  h=$(boss__ws 2>/dev/null) || return 1
  [ -d "$h/.boss" ] && pane=$(boss__find "$h/.boss") || return 1
  # 停在確認畫面時 herdr 回 blocked，等不到 idle，所以不會往確認畫面打字
  boss__herdr agent wait "$pane" --until idle --until "done" --timeout "${BOSS_WAKE_MS:-30000}" >/dev/null || return 1
  boss__herdr agent prompt "$pane" "$text" >/dev/null || return 1
}

boss__argv() ( # DKBO RC → claude 的參數，一行一個。乾淨的子 shell：呼叫者的 DK_* 不混進來
  for v in ${!DK_@}; do unset "$v"; done
  DK_ROOT="$1"; DK_PROJECT_ROOT=$(dirname "$1"); export DK_ROOT DK_PROJECT_ROOT
  . "$1/lib/common.sh"; . "$1/lib/kinds.sh"
  dk_kind_load claude
  tier=$(tr ' ' '\n' <<< "$KIND_DEFAULT_TIERS" | awk -F= '$1 == "L" { print $2 }')
  # shellcheck disable=SC2034  # kinds.sh 的 dk_add_dirs 讀它：BOSS 只要讀得到自己這份 dkbo，不給整個專案
  DK_ADD_DIRS="$1"
  args=$(dk_kind_args claude "$tier") || exit 1
  read -r -a a <<< "$args"; printf '%s\n' "${a[@]}"
  kind_leader_args
  read -r -a a <<< "$(kind_session_args BOSS)"; printf '%s\n' "${a[@]}"
  if [ "$2" = 1 ]; then kind_rc_args BOSS; fi
)
boss__pane_env() { # PANE → 它的 shell 有沒有 DK_BOSS=1：0 有；1 確定沒有；2 查不到（herdr 失敗、沒有 /proc）
  # herdr 重啟後還原的 pane id 不變，但沒有 tab create 帶的環境變數（作法同 dk-resume 的 stale_panes）
  local pid envs
  pid=$(boss__herdr pane process-info --pane "$1" | jq -r '.result.process_info.shell_pid // empty' 2>/dev/null) || return 2
  [[ "$pid" =~ ^[0-9]+$ ]] || return 2
  envs=$(tr '\0' '\n' 2>/dev/null < "/proc/$pid/environ") 2>/dev/null || return 2
  [ -n "$envs" ] || return 2
  case $'\n'"$envs"$'\n' in *$'\nDK_BOSS=1\n'*) return 0;; esac
  return 1
}
boss__reusable() { # HOME DKBO → 上次那個 pane 還能用就印它：tab 與 pane 都在、DK_ROOT 相同、停在 .boss/ 的 shell、環境變數還在
  local t p out rc=0 ptab="" pcwd="" A_NAME A_KIND A_PANE A_CWD
  t=$(boss__get "$1" tab); p=$(boss__get "$1" pane)
  [ -n "$t" ] && [ -n "$p" ] && [ "$(boss__get "$1" root)" = "$2" ] || return 1
  boss__herdr tab get "$t" >/dev/null || return 1
  out=$(boss__herdr pane get "$p") || return 1
  { IFS= read -r ptab; IFS= read -r pcwd; } < <(
    jq -r '.result.pane // {} | [.tab_id, .foreground_cwd // .cwd] | map(. // "") | .[]' <<< "$out" 2>/dev/null) || true
  [ -z "$ptab" ] || [ "$ptab" = "$t" ] || return 1
  [ -z "$pcwd" ] || [ "$pcwd" = "$1" ] || return 1
  if boss__agent "$p" && [ "$A_PANE" = "$p" ]; then return 1; fi   # 上面跑著別的 agent
  boss__pane_env "$p" || rc=$?
  [ "$rc" != 1 ] || return 1   # 查不到時照舊重用
  printf '%s\n' "$p"
}
boss__open_tab() { # HOME DKBO → 開 tab、記下來、印 pane id
  local out t p ws="${HERDR_WORKSPACE_ID:-}"
  [ -n "$ws" ] || { ws="${HERDR_PANE_ID:-}"; ws="${ws%%:*}"; }
  out=$(boss__herdr tab create --workspace "$ws" --cwd "$1" --label BOSS --no-focus \
          --env "DK_ROOT=$2" --env DK_BOSS=1 --env "DK_WS=${1%/.boss}" --env HERDR_ENV=1) || out=""
  t=$(jq -r '.result.tab.tab_id // empty' <<< "$out" 2>/dev/null) || t=""
  p=$(jq -r '.result.root_pane.pane_id // empty' <<< "$out" 2>/dev/null) || p=""
  [ -n "$t" ] && [ -n "$p" ] || { boss__say "herdr tab create 沒有回 tab_id／root_pane：$out"; return 1; }
  boss__set "$1" tab "$t" && boss__set "$1" pane "$p" && boss__set "$1" root "$2" || return 1
  printf '%s\n' "$p"
}
boss__hint() { boss__say "先看 pane ${1}：第一次在 .boss/ 開 claude 會問是否信任這個資料夾，開 Remote Control 也可能要確認。在那裡按過之後再跑一次 dk-boss start；claude 已經退出也是再跑一次（不想開 RC 就把 boss.env 改成 BOSS_RC=\"0\"）"; }
boss__first_prompt() { # HOME DKBO PANE
  if ! boss__herdr agent prompt "$3" "讀 $2/skills/boss/SKILL.md，你是 BOSS；然後執行 $2/bin/dk-boss status，簡短回報現況，接著等人說話。" \
      --wait --until working --timeout 15000 >/dev/null; then
    boss__say "首段提示沒有送到"; boss__hint "$3"; return 1
  fi
  rm -f "$1/state/seat.pending"
}
boss__start() { # HOME DKBO — 在鎖內
  local h="$1" dkbo="$2" pane rc=0 a argv=() root A_NAME A_KIND A_PANE A_CWD
  pane=$(boss__find "$h") || rc=$?
  if [ "$rc" = 3 ]; then boss__say "herdr 裡已經有一個叫 boss 的 session（pane $pane），不是從 $h 起的；先關掉它再開"; return 1; fi
  if [ "$rc" = 0 ]; then
    [ "$(boss__get "$h" pane)" = "$pane" ] || boss__set "$h" pane "$pane"
    if boss__agent "$pane" && [ -z "$A_NAME" ]; then
      boss__herdr agent rename "$pane" boss >/dev/null || boss__say "pane $pane 註冊不了 boss 這個名字，先用 pane id 聯絡它"
    fi
    printf '%s\n' "$pane"
    rc=0; boss__pane_env "$pane" || rc=$?
    [ "$rc" != 1 ] || boss__say "pane $pane 沒有 BOSS 的環境變數（多半是 herdr 重啟後還原的），清對話後補不回進度：關掉那個 tab 再跑 dk-boss start"
    [ -e "$h/state/seat.pending" ] || return 0
    boss__herdr agent wait "$pane" --until idle --until "done" --timeout 5000 >/dev/null || { boss__hint "$pane"; return 1; }
    root=$(boss__get "$h" root); boss__first_prompt "$h" "${root:-$dkbo}" "$pane"; return
  fi
  boss__entry "$h" "$dkbo" || { boss__say "寫不了 $h/CLAUDE.md"; return 1; }
  while IFS= read -r a; do argv+=("$a"); done < <(boss__argv "$dkbo" "$(boss_env BOSS_RC 1)")
  [ "${#argv[@]}" -gt 0 ] || { boss__say "組不出 claude 的參數（$dkbo/kinds/claude.sh）"; return 1; }
  pane=$(boss__reusable "$h" "$dkbo") || pane=$(boss__open_tab "$h" "$dkbo") || return 1
  : > "$h/state/seat.pending" || return 1
  if ! herdr agent start boss --kind claude --pane "$pane" -- "${argv[@]}" >/dev/null </dev/null 9>&-; then   # herdr 自己的錯誤訊息留著
    boss__say "herdr agent start boss 失敗（pane $pane）"; boss__hint "$pane"; return 1
  fi
  printf '%s\n' "$pane"
  boss__first_prompt "$h" "$dkbo" "$pane"
}
boss_seat_start() {
  local dkbo h
  [ "${HERDR_ENV:-}" = 1 ] || { boss__say "要在 herdr 裡執行（HERDR_ENV 不是 1）"; return 2; }
  command -v claude >/dev/null 2>&1 || { boss__say "找不到 claude；BOSS 只支援 claude"; return 2; }
  dkbo=$(cd "${1:-/nonexistent}" 2>/dev/null && pwd -P) && [ -f "$dkbo/kinds/claude.sh" ] \
    || { boss__say "${1:-（空）} 不是 dkbo 資料夾"; return 2; }
  case "$dkbo" in *[[:space:]]*) boss__say "dkbo 路徑 $dkbo 含空白"; return 2;; esac
  ( . "$dkbo/lib/common.sh"; dk_herdr_check ) || return 1
  h=$(boss_home) || return $?
  (
    if command -v flock >/dev/null 2>&1; then flock -w 90 9 || { boss__say "另一個 dk-boss start 還在跑"; exit 1; }; fi
    boss__start "$h" "$dkbo"
  ) 9>"$h/state/seat.lock"
}
