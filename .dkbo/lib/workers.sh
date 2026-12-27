# shellcheck shell=bash
# 員工怎麼跑（用法與限制見 .dkbo/SUBAGENTS.md）。由 common.sh source，不執行。
#   panes      多窗格：每位員工一個 herdr pane（預設，也是沒有任何鍵時的行為）
#   subagents  子代理：領導自己用 Claude Code 的 Agent 工具派，單一任務不需要 herdr
# 開任務時決定一次：dk-task-new --workers ＞ settings.env 的 DK_WORKERS ＞ panes。選了 subagents 才在
# .task.env 寫 DK_TASK_WORKERS，之後只認那一行：設定檔、旗標、環境變數都改不動，一個任務中途不會混用。

dk_workers_valid() { # VALUE 來源 → 不是兩個值之一就死；打錯字不猜
  case "$1" in panes|subagents) return 0;; esac
  dk_die "$2 是 '$1'：只能是 panes（多窗格）或 subagents（子代理）"
}
dk_workers_default() { # → settings.env 的 DK_WORKERS；在子殼讀，不動呼叫端的設定
  # settings.env 是會執行的檔：它印到 stdout 的字不能混進回傳值；出錯就把錯誤原樣印出再停。成功時的警告
  # 丟掉，留給呼叫端之後的 dk_settings 印，才不會印兩次。值放在最後一行、前面加記號，其餘都是 stderr。
  local out v
  [ ! -f "$DK_ROOT/settings.env" ] || bash -n "$DK_ROOT/settings.env" || exit $?
  # shellcheck disable=SC2030  # 刻意只在子殼生效
  out=$( ( dk_settings >/dev/null; printf '\n@%s' "$DK_WORKERS" ) 2>&1 ) || out="${out%$'\n'@*}"$'\n'
  v="${out##*$'\n'}"
  case "$v" in
    @*) v="${v#@}";;
    *) out="${out%$'\n'}"; [ -z "$out" ] || { printf '%s\n' "$out" >&2; exit 1; }
       dk_die "$DK_ROOT/settings.env 沒有讀完就結束，不知道員工用哪一種";;
  esac
  dk_workers_valid "$v" "$DK_ROOT/settings.env 的 DK_WORKERS"
  printf '%s' "$v"
}
dk_workers_of() { # TASK_DIR → 這個任務用哪一種；沒有鍵（舊任務、多窗格任務）＝panes
  local v
  v=$(sed -n 's/^DK_TASK_WORKERS=//p' "$1/.task.env" 2>/dev/null | tail -1) || v=""
  [ -n "$v" ] || { printf panes; return 0; }
  v="${v#\"}"; v="${v%\"}"
  dk_workers_valid "$v" "$1/.task.env 的 DK_TASK_WORKERS"
  printf '%s' "$v"
}
dk_is_sub() { # TASK_DIR → 0 子代理、1 多窗格；.task.env 看不懂就結束整支，不落到任一邊。不要包在 $( ) 裡用
  local w; w=$(dk_workers_of "$1") || exit 1
  [ "$w" = subagents ]
}
dk_bind_key() { # → .sessions/ 底下「這個 session 綁哪個任務」的檔名
  # 在 herdr 裡是 pane id；不在就用 Claude Code 給每個 Bash 指令的 session id（子代理與領導同一個）
  local s="${CLAUDE_CODE_SESSION_ID:-}"
  if [ -n "${HERDR_PANE_ID:-}" ]; then printf '%s' "$HERDR_PANE_ID"
  elif [[ "$s" =~ ^[A-Za-z0-9_-]+$ ]]; then printf 'sid-%s' "$s"
  else printf none; fi
}
dk_sub_bind_key() { # → 子代理任務要寫綁定時用這支：認不出 session 就死，不寫進大家共用的 none
  local k; k=$(dk_bind_key)
  [ "$k" != none ] || dk_die "認不出目前的 session（沒有 CLAUDE_CODE_SESSION_ID）：子代理模式的領導就是 Claude Code，這個指令要在 Claude Code 裡跑"
  printf '%s' "$k"
}
dk_bound_dir() { # → 目前綁定的任務資料夾；沒綁就空（不死，給挑後端用）
  local f
  if [ -n "${DK_TASK_DIR:-}" ]; then printf '%s' "$DK_TASK_DIR"; return 0; fi
  f="$DK_ROOT/.sessions/$(dk_bind_key)"
  [ ! -f "$f" ] || printf '%s' "$DK_ROOT/tasks/$(cat "$f")"
}
dk_require_backend() { # [TASK_DIR] — 多窗格任務照舊要在 herdr 裡；子代理任務不要求
  local d="${1:-}" w=panes
  [ -n "$d" ] || d=$(dk_bound_dir)
  [ -z "$d" ] || w=$(dk_workers_of "$d") || exit 1
  case "$w" in subagents) dk_no_herdr;; panes) dk_require_herdr;; *) dk_workers_valid "$w" DK_TASK_WORKERS;; esac
}
# 子代理任務的 .panes 記的是假 pane（sub:<agent>）。每個呼叫點都已避開 herdr，這支是最後一道：
# 漏掉的也只會得到失敗，不會真的打到 herdr。只在本行程有效，不 export，專案的測試指令看不到。
dk_no_herdr() {
  # shellcheck disable=SC2317,SC2329
  herdr() { return 1; }
}
dk_sub() { [ "${DK_TASK_WORKERS:-}" = subagents ]; }   # 要先 dk_task_env
dk_sub_kind() { # KIND 誰 怎麼改 — 子代理就是 Claude Code 自己，別的 CLI 派不出來
  [ "$1" = claude ] || dk_die "子代理模式只支援 claude，$2 是 $1：$3；一定要用 $1 就改用多窗格（dk-task-new … --workers panes，已開的任務不能中途換）"
}
dk_sub_role_fix() { printf '%s' "把 roles/$1.md 的 kind 與 tiers 改成 claude 的"; }   # brief 檢查與派工說同一句
dk_sub_kinds() { # KINDS 從哪裡來 — 整份名單有一個不是 claude 就停，不濾掉、不改派
  local k
  for k in $1; do dk_sub_kind "$k" "$2" "把它改成只有 claude"; done
}

# ── agent 定義 ────────────────────────────────────────────────────────────────
DK_SUB_AGENTS="dkbo-worker dkbo-reviewer"
dk_sub_wire() { # [check] — .claude/agents/ 接到 .dkbo/agents/（同 skill 的做法）。check：只看能不能接
  local a f new=""
  for a in $DK_SUB_AGENTS; do
    f="$DK_PROJECT_ROOT/.claude/agents/$a.md"
    if [ -L "$f" ] && [ "$(readlink "$f")" = "../../.dkbo/agents/$a.md" ]; then continue; fi
    if [ -L "$f" ] || [ -e "$f" ]; then dk_die "$f 已經存在而且不是 dkbo 的連結，不覆蓋：把它改名或移走再試"; fi
    [ "${1:-}" != check ] || continue
    mkdir -p "$DK_PROJECT_ROOT/.claude/agents" && ln -s "../../.dkbo/agents/$a.md" "$f" || dk_die "接不上 $f"
    new="$new $a"
  done
  [ -z "$new" ] || echo "dk: 已接上 agent 定義${new}（.claude/agents/）。Agent 工具還說沒有這個 type 就等幾秒；仍沒有就重開 claude，再 dk-resume <任務>" >&2
}

# ── 派工 ──────────────────────────────────────────────────────────────────────
dk_sub_identity() { # TASK_DIR AGENT ROLE ISOLATED → 身分指令的路徑
  # 子代理跟領導共用同一個行程的環境，沒有自己的 DK_AGENT：不帶身分跑 dk-msg 會被認成領導。
  # 所以每位員工一支小腳本把身分帶好，只放行兩個指令。路徑用 %q 跳脫，資料夾名有空白、引號都不會被執行。
  local d="$1/.blocked/sub" f
  f="$d/$2.sh"; mkdir -p "$d"
  # shellcheck disable=SC2016  # 寫進檔案的字面內容，由那支腳本自己展開
  {
    printf '#!/usr/bin/env bash\n# %s 的身分指令（dk-spawn 產生）：<本檔> dk-msg …｜<本檔> dk-whoami\n' "$2"
    printf 'c="${1:-}"; case "$c" in dk-msg|dk-whoami) shift;; *) echo "只能跑 dk-msg 與 dk-whoami" >&2; exit 2;; esac\n'
    printf 'unset DK_CHORE_FILE DK_PROJECT_ROOT DK_MSG_BG DK_MSG_QUEUED\n'
    printf 'export DK_ROOT=%q DK_TASK_DIR=%q DK_ROLE=%q DK_AGENT=%q DK_LEADER=%q DK_ISOLATED=%q\n' \
      "$DK_ROOT" "$1" "$3" "$2" "${DK_SHORT:+leader-$DK_SHORT}" "$4"
    printf 'exec "$DK_ROOT/bin/$c" "$@"\n'
  } > "$f"
  chmod +x "$f"; printf '%s' "$f"
}
dk_sub_prompt() { # IDENTITY CWD GROUP TEXT ISOLATED → 首段提示全文。TEXT 是多窗格那一份（dk_first_prompt），只換不適用的字
  local id cwd="$2" t="$4" old new
  id=$(printf '%q' "$1")
  old="$DK_ROOT/bin/dk-msg"; new="$id dk-msg"; t=${t//"$old"/"$new"}
  # shellcheck disable=SC2016  # 找的就是字面的 $DK_ROOT：子代理的 shell 沒有這個變數
  old='$DK_ROOT'; new="$DK_ROOT"; t=${t//"$old"/"$new"}
  old='你的 pane 在'; new='你要在這裡工作：'; t=${t//"$old"/"$new"}
  printf '%s\n' "$t" "" "## 你是子代理" \
    "- 你是領導用 Agent 工具派出來的員工，不是領導。專案的 CLAUDE.md／AGENTS.md 叫你讀 .dkbo/ENTRY.md 的那一段不用照做。" \
    "- 規範裡的 \`dk-msg …\` 一律改打 \`$id dk-msg …\`（身分已經帶好）；直接跑 dk-msg 會被認成領導。規範裡的 \`\$DK_ROOT\` 就是 $DK_ROOT，「你的 pane」就是你自己。" \
    "- 你的 shell 每次都從領導的資料夾開始，不是你的工作目錄：每個指令開頭都寫 \`cd $(printf '%q' "$cwd") &&\`，讀寫檔一律用絕對路徑。" \
    "- 不得再開子代理，也不要用 SendMessage；要找人就 dk-msg（只落紀錄，由領導轉達）。要等領導回答時，送完 [QUESTION]／[ESCALATE] 就結束，領導回覆會叫你起來續作。"
  [ "$3" != review ] || [ "$5" = 0 ] || printf '%s\n' "- 你只讀：除了 state 與 report 兩個檔，專案與 worktree 裡的任何檔都不寫、不改。"
  printf '%s\n' \
    "- 不要留背景行程等結果；做完、卡住或在等人就結束。**最後回覆**就是領導收到的通知，五行以內：狀態（done／blocked／等答覆）、report 路徑、有沒有要領導轉給誰的訊息。細節寫檔案，不要貼在回覆裡。"
}
dk_sub_warn() { # AGENT — 前兩個環境變數會蓋掉派工指定的 model／effort，紀錄上的檔位就不準；agent teams 會換掉整個跑法
  local v bad=""
  for v in CLAUDE_CODE_EFFORT_LEVEL CLAUDE_CODE_SUBAGENT_MODEL_FORCE; do [ -z "${!v:-}" ] || bad="$bad $v"; done
  [ -z "$bad" ] || echo "dk-spawn: 環境變數${bad} 會蓋掉這次指定的 model／effort，實際跑的可能不是下面寫的" >&2
  v="${CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS:-0}"
  if [ "$v" != 0 ]; then
    bad="$bad CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS"
    echo "dk-spawn: agent teams 開著（CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=$v）：互動 session 裡有名字的子代理會變成 teammate，不照子代理的規則跑。設成 0 再重開 claude" >&2
  fi
  [ -n "$bad" ] || return 0
  dk_process "workers-override $1:$bad"
}
dk_sub_dup() { # AGENT 角色加別名 — 名單上已經有他：再派一位會兩個人用同一份派工檔、寫同一個 state
  dk_die "$1 已經派過、還在名單上，什麼都沒動。要他繼續做：dk-msg $1 \"[TASK] …\"，再照印出的 SendMessage 送。接不回或要換人：先用 TaskStop 停掉舊的，再 dk-spawn $2 --resume（換人用 --handoff \"<原因>\"）。不要他了：dk-wave-close --agent $1"
}
dk_sub_params() { # AGENT TYPE MODEL EFFORT PROMPT_FILE → 給領導照抄的 Agent 工具參數
  printf '%s\n' "現在用 Agent 工具派出（逐項照抄；沒呼叫就等於沒派）：" \
    "  subagent_type: $2" "  name: $1" "  description: $1" "  model: $3" "  effort: $4" "  run_in_background: true" \
    "  prompt: 先完整讀 $5，照它做。"
}
dk_sub_send() { # AGENT TEXT → 給領導照抄的 SendMessage 參數
  printf '%s\n' "已落紀錄，但還沒送到。現在用 SendMessage 送出：" "  to: $1" "  message: $2" \
    "（名字找不到就改用派出時拿到的 agentId；對話清過或 session 換過就照 dk-resume 印的指令重派）"
}
dk_sub_state() { # DIR AGENT → 這位這一輪的狀態：done｜其他 state 值｜no-state
  local sf="$1/state/${2#"$DK_SHORT"-}.md" rd="$1/.blocked/$2.redispatch" sp="$1/.blocked/$2.spawn" st
  [ -f "$sf" ] || { printf 'no-state'; return 0; }
  st=$(sed -n 's/^status: *//p' "$sf" | head -1)
  # done 要是這一輪寫的：內容跟派工（或重新指派）當下一樣，就是上一輪留下的
  if [[ "$st" == done* ]]; then
    [ ! -f "$rd" ] || rd=$(cat "$rd"); [ ! -f "$sp" ] || sp=$(cat "$sp")
    case "$(cksum < "$sf")" in "$rd"|"$sp") st="上一輪的 done";; *) st="done";; esac
  fi
  printf '%s' "${st:-no-state}"
}
