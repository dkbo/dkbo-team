# shellcheck shell=bash
# 員工怎麼派：herdr（多窗格）或 subagent（領導用 Claude Code 的 Agent 工具派）。common.sh 會 source 這支。
# 任務開始時凍結成 .task.env 的 DK_TASK_STAFF，之後不再看 settings.env 的 DK_STAFF。
DK__LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"   # 不用 DK_ROOT，理由見 common.sh
dk_staff_sub() { [ "${DK_TASK_STAFF:-}" = subagent ]; }   # 先跑過 dk_task_env 才準
dk_seat() { # 這個領導的綁定鍵：.sessions/ 底下的檔名
  local id="${CLAUDE_CODE_SESSION_ID:-}"
  id="${id//[^A-Za-z0-9_-]/}"
  if [ -n "${HERDR_PANE_ID:-}" ]; then echo "$HERDR_PANE_ID"
  elif [ -n "$id" ]; then echo "cc-$id"
  else echo none; fi
}
dk_seat_bind() { # TASK_FOLDER — 把目前席位綁到這個任務
  mkdir -p "$DK_ROOT/.sessions"; echo "$1" > "$DK_ROOT/.sessions/$(dk_seat)"
}
dk_seat_drop() { # TASK_FOLDER — 結案：清掉綁著這個任務的席位（/clear 過就不只一個），綁別的任務的不動
  local f
  for f in "$DK_ROOT/.sessions"/cc-* "$DK_ROOT/.sessions/$(dk_seat)"; do
    if [ -f "$f" ] && [ "$(cat "$f")" = "$1" ]; then rm -f "$f"; fi
  done
}
dk_require_host() { # MODE — 先決定是哪個任務，再拿它的模式來問
  if [ "${1:-}" = subagent ]; then
    [ "${CLAUDECODE:-}" = 1 ] || dk_die "子代理模式要在 Claude Code 裡跑（CLAUDECODE 不是 1）：從 Claude Code 的 session 執行，或用 herdr 模式開任務（--staff herdr）"
    [ "$(dk_seat)" != none ] || dk_die "子代理模式拿不到 session id（CLAUDE_CODE_SESSION_ID 是空的），綁不了任務：更新 Claude Code 再試"
    return 0
  fi
  if [ "${HERDR_ENV:-}" != 1 ] && [ "${CLAUDECODE:-}" = 1 ]; then
    dk_die "not running inside herdr (HERDR_ENV!=1)；接著做子代理任務先跑 dk-resume <任務>，開新的子代理任務加 --staff subagent"
  fi
  dk_require_herdr
}
dk_task_staff() { # [TASK_DIR] → 該任務凍結的模式；只當資料讀，不 source
  local d="${1:-}" v=""
  [ -n "$d" ] || d=$(dk_task_dir 2>/dev/null) || { echo herdr; return 0; }
  if [ -f "$d/.task.env" ]; then v=$(sed -n 's/^DK_TASK_STAFF="\([^"]*\)".*/\1/p' "$d/.task.env" | tail -1); fi
  if [ "$v" = subagent ]; then echo subagent; else echo herdr; fi
}
dk_staff_kind_check() { # KIND WHO
  [ "$1" = claude ] || dk_die "子代理模式只能派 claude：$2 的 kind 是 $1。明寫 --kind claude，或用 herdr 模式開任務（dk-task-new … --staff herdr）"
}
dk_staff_dev_done() { # TASK_DIR WAVE — 這一波的 dev 都交了才回 0；待命的不算
  local d="$1" n="$2" short m agent sf snap standby cnt=0
  # shellcheck disable=SC1091
  { declare -F dk_fm >/dev/null || . "$DK__LIB/frontmatter.sh"
    declare -F dk_brief_wave_upstream >/dev/null || . "$DK__LIB/brief.sh"; }
  [ -f "$d/brief.md" ] && [ -f "$d/.panes" ] || return 1
  short=$(sed -n 's/^DK_SHORT="\([^"]*\)".*/\1/p' "$d/.task.env" | tail -1)
  standby=" $(dk_brief_wave_standby "$d/brief.md" "$n" | tr '\n' ' ') "
  for m in $(dk_brief_wave_upstream "$d/brief.md" "$n"); do
    [[ "$standby" != *" $m "* ]] || continue
    agent="$short-$m"; sf="$d/state/$m.md"; snap="$d/.blocked/$agent.spawn"
    awk -v a="$agent" '$1 == a { f = 1 } END { exit !f }' "$d/.panes" || return 1
    grep -q '^status: done' "$sf" 2>/dev/null || return 1
    # 內容跟派工當下一樣，是上一波留下的 done；沒有快照＝dk-msg 收過 [DONE]，算已交
    if [ -f "$snap" ] && [ "$(cksum < "$sf")" = "$(cat "$snap")" ]; then return 1; fi
    cnt=$((cnt + 1))
  done
  [ "$cnt" -gt 0 ]
}
