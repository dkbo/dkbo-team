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
dk_bind_note() { # 任務資料夾名 — 覆寫 .sessions/<鍵> 之前叫：原本綁的是別的、還沒結案的任務就提醒一句
  # 子代理的領導一直是同一個 session，默默換掉綁定，之後的 dk-process 會記到別的任務。兩邊都是多窗格就不出聲
  local key old=""
  key=$(dk_bind_key) || return 0
  [ -f "$DK_ROOT/.sessions/$key" ] || return 0
  old=$(cat "$DK_ROOT/.sessions/$key")
  [ -n "$old" ] && [ "$old" != "$1" ] && [ -f "$DK_ROOT/tasks/$old/.panes" ] || return 0   # 沒有 .panes＝已結案
  dk_sub_mode "$DK_ROOT/tasks/$old" || dk_sub_mode "$DK_ROOT/tasks/$1" || return 0
  old="${old#????-??-??-}"
  echo "dk: 這個 session 原本在跑 $old，現在換成 ${1#????-??-??-}；回去先 dk-resume $old" >&2
}
dk_sub_tell_leader() { # 任務目錄 內文 — 腳本要通知子代理任務的領導：沒有 pane 可送，dk-msg 又只收 --as，
  # 所以照 dk-msg 送不到時的格式落盤，dk-resume 的「未處理訊息」看得到
  local l="${1##*/}"; l="leader-${l#????-??-??-}"
  echo "$(dk_now) $l -> $l [UNDELIVERED] [DECISION] $2" >> "$1/messages.log"
  echo "$(dk_now) undelivered $l [DECISION]" >> "$1/process.md"
}
