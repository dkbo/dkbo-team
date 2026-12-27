# shellcheck shell=bash
# 05_task_new.bats 與 05_task_new_b.bats 共用的函式與 setup。
setup() { setup_project; }
teardown() { teardown_project; }

# --- 結案方式：關卡①凍結成 DK_FINISH ----------------------------------------
gate1_with() { # 結案方式那一行的內容（空字串＝刪掉那一行）；建任務、改 brief、跑 --gate1，留下 $d 與 $status
  dk-task-new login "使用者登入" >/dev/null; d="$DK_ROOT/tasks/$(date +%F)-login"
  dk-process "brief-review skipped: 單元測試"
  if [ -n "$1" ]; then sed -i "s/^結案方式：.*/結案方式：$1/" "$d/brief.md"; else sed -i '/^結案方式：/d' "$d/brief.md"; fi
  run dk-task-new login --gate1
}

# --- brloop：關卡①擋未收斂（AC2）與到上限照現狀開工（AC3）------------------------
bl() { dk-process "brief-review $*"; }
rep() { # ALIAS ROUND 結論行
  local f="$d/state/reviewer-$1.report.md"; [ "$2" = 1 ] || f="$d/state/reviewer-$1.r$2.report.md"
  mkdir -p "$d/state"; printf '## 結論\n%s\n' "$3" > "$f"
}
newtask() { dk-task-new login "使用者登入" >/dev/null; d="$DK_ROOT/tasks/$(date +%F)-login"; }
rounds_of() { # 「n1 n2 …」：p1 逐輪的必改數（每輪報告＋verdict），全都記在同一位 p1 身上
  local i=0 n
  for n in "$@"; do i=$((i+1)); bl "round $i p1"; rep p1 "$i" "要改 $n 處"; bl "verdict p1: 要改 $n 處"; done
}

# --- lanes：收尾（AC6）、級別凍結（AC7）、端到端（AC9）------------------------------------
lvtask() { # 級別值（空字串＝沒有這一行）— 一份 dk-brief-check 會過的 brief
  newtask; fixture_brief "$d"
  sed -i "s/^- \[ \] .*/&（檢查：跑測試）/; /^| 2 | 實作/d" "$d/brief.md"
  [ -z "$1" ] || sed -i "s/^分支：.*/&\n級別：$1   （說明）/" "$d/brief.md"
  mkdir -p "$d/briefs"; cp "$d/brief.md" "$d/briefs/brief.r1.md"   # 第 1 輪的快照（真的跑時由 dk-brief-review 存）
}
g1() { run dk-task-new login --gate1 "$@"; }
blocked() { # 訊息片段… — exit 1、沒放行、沒記 level
  [ "$status" -eq 1 ] || { echo "status=$status $output"; return 1; }
  local s; for s in "$@"; do [[ "$output" == *"$s"* ]] || { echo "缺「$s」：$output"; return 1; }; done
  refute_grep -E '^[^ ]+ (gate1 approved|level .*)$' "$d/process.md"
}

# --- subworker：--workers 與凍結 ---------------------------------------------------------
td() { echo "$DK_ROOT/tasks/$(date +%F)-${1:-login}"; }
set_workers() { sed -i '/^DK_WORKERS=/d' "$DK_ROOT/settings.env"; echo "DK_WORKERS=\"$1\"" >> "$DK_ROOT/settings.env"; }
