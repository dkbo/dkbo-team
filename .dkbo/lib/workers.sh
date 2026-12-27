# shellcheck shell=bash
# 員工方式：panes（herdr 多窗格，預設）或 subagents（領導用 Claude Code 內建子代理）。由 common.sh 尾端 source。
# 值在 dk-task-new 凍結進 .task.env 的 DK_TASK_WORKERS，之後只讀那個檔，不看 settings.env 與環境變數。
dk_workers_of() { # DIR → panes|subagents；沒有這個鍵（舊任務）或讀不到＝panes
  local v
  v=$(sed -n 's/^DK_TASK_WORKERS="\{0,1\}\([a-z]*\)"\{0,1\}$/\1/p' "$1/.task.env" 2>/dev/null | tail -1) || v=""
  if [ "$v" = subagents ]; then echo subagents; else echo panes; fi
}
dk_sub_mode() { # [DIR] → 0＝子代理模式。沒有綁定任務時安靜回非零
  local d="${1:-}"
  if [ -z "$d" ]; then d=$(dk_task_dir 2>/dev/null) || return 1; fi
  [ "$(dk_workers_of "$d")" = subagents ]
}
dk_require_workers() { # 綁定的是子代理任務就不需要 herdr，其餘照舊
  if dk_sub_mode; then return 0; fi
  dk_require_herdr
}
dk_session_mark() { # → 目前 Claude Code session 的 id；沒有或含怪字元就空
  if [[ "${CLAUDE_CODE_SESSION_ID:-}" =~ ^[A-Za-z0-9_-]+$ ]]; then echo "$CLAUDE_CODE_SESSION_ID"; fi
}
dk_bind_key() { # → .sessions/ 底下的綁定檔名：herdr pane 優先，否則 cc-<session>；都沒有回非零
  local s
  if [ -n "${HERDR_PANE_ID:-}" ]; then echo "$HERDR_PANE_ID"; return 0; fi
  s=$(dk_session_mark); [ -n "$s" ] || return 1
  echo "cc-$s"
}
