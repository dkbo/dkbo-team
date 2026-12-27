# shellcheck shell=bash
# 派員工的方式：panes（herdr 多窗格，預設）或 subagents（領導用 Claude Code 的 Agent 工具派）。
# 由 common.sh 在檔尾 source。模式在建任務時凍結進 .task.env 的 DK_TASK_WORKERS；這裡只認那一份，
# 環境變數與之後改的設定都不算。沒有這個鍵（舊任務、多窗格任務）＝panes。

dk_task_workers() { # DIR → panes|subagents。用 sed 讀、不 source：也要能看不是自己綁定的任務
  local v=""
  [ ! -f "$1/.task.env" ] || v=$(sed -n 's/^DK_TASK_WORKERS="\(.*\)"$/\1/p' "$1/.task.env" | tail -1)
  if [ "$v" = subagents ]; then echo subagents; else echo panes; fi
}
dk_subagents() { # 目前任務是子代理模式就回 0；判不出是哪個任務回 1
  local d; d=$(dk_task_dir 2>/dev/null) || return 1
  [ "$(dk_task_workers "$d")" = subagents ]
}
dk_require_backend() { # 任務腳本的前置檢查：子代理模式不需要 herdr
  if dk_subagents; then return 0; fi
  dk_require_herdr
}
dk_session_key() { # → 綁定檔 .sessions/<鍵> 的鍵：herdr 的 pane id，否則 cc-<Claude Code session id>；都沒有回 1
  if [ -n "${HERDR_PANE_ID:-}" ]; then echo "$HERDR_PANE_ID"; return 0; fi
  # 會拿來組檔名，形狀不對的不用
  [[ "${CLAUDE_CODE_SESSION_ID:-}" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] || return 1
  echo "cc-$CLAUDE_CODE_SESSION_ID"
}
# shellcheck disable=SC2034  # source 它的腳本在用
DK_NO_KEY_MSG="沒有 HERDR_PANE_ID 也沒有 CLAUDE_CODE_SESSION_ID，認不出是哪個 session：子代理模式要在 Claude Code 的對話裡跑"

dk_worker_id() { # DIR AGENT → 領導綁過的 agent id；沒綁印空
  if [ -s "$1/.workers/$2.id" ]; then head -1 "$1/.workers/$2.id"; fi
}
dk_relay_count() { # DIR AGENT → 待轉給這位的訊息數
  if [ ! -f "$1/.workers/relay" ]; then echo 0; return 0; fi
  awk -F'\t' -v a="$2" '$1 == a { n++ } END { print n + 0 }' "$1/.workers/relay"
}
dk_subagent_kind_bad() { # KIND 來源 怎麼改 → 不是 claude 就印一句原因並回 0；是 claude 回 1
  [ "$1" != claude ] || return 1
  echo "子代理模式只支援 claude，但 $2 是 $1；$3（要用 $1 就改開多窗格任務：dk-task-new --workers panes）"
}
