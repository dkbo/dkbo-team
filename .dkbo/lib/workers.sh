# shellcheck shell=bash
# 子代理模式（DK_WORKERS=subagent）的共用函式；是不是子代理任務由 lib/common.sh 的 dk_subagent_task 判斷。
# shellcheck disable=SC2154  # $dir 由 source 它的腳本設
# 需要先 source common.sh；dk_dev_* 另外要 brief.sh，而且 $dir、DK_SHORT、DK_WAVE 已經有值。
DK_CLAUDE_EFFORT_MIN="2.1.292"   # Agent 工具從這一版起才收 effort；更舊的會靜默跑成別的 effort

dk_workers_valid() { case "${1:-}" in panes|subagent) return 0;; *) return 1;; esac; }
dk_workers_leader_check() { # 只有 Claude Code 的 session 有 Agent 工具可以派人
  [ -n "${CLAUDE_CODE_SESSION_ID:-}" ] \
    || dk_die "子代理模式的領導要是 Claude Code：在它的 Bash 工具裡跑（這裡沒有 CLAUDE_CODE_SESSION_ID）。別的工具或一般終端機請用 --workers panes"
}
dk_workers_kinds_check() { # KINDS 怎麼改 — 子代理任務只收 claude；panes 任務不管
  local k
  dk_subagent_task || return 0
  for k in $1; do
    [ "$k" = claude ] || dk_die "這個任務用子代理，員工只能是 claude，得到 kind $k。$2；要用 $k 就另開一個多窗格任務（dk-task-new --workers panes）"
  done
}
dk_subagent_cli_check() { # claude 的版本收不收 effort：太舊就停，查不到只警告
  local v
  v=$(claude --version 2>/dev/null </dev/null | sed -n '1s/^\([0-9][0-9.]*\).*/\1/p') || v=""
  if [ -z "$v" ]; then
    echo "dk-spawn: 查不到 claude --version；子代理的 effort 要 Claude Code $DK_CLAUDE_EFFORT_MIN 以上才有效，請自己確認" >&2
  elif ! dk_ver_ge "$v" "$DK_CLAUDE_EFFORT_MIN"; then
    dk_die "Claude Code $v 太舊：派子代理要帶 effort，需要 $DK_CLAUDE_EFFORT_MIN 以上。先 claude update 再重開 session，或改用多窗格開任務"
  fi
}
dk_subagent_env_warn() { # AGENT MODEL EFFORT — 會蓋過派工單的環境變數：警告並記進 process
  local over=""
  case "${CLAUDE_CODE_SUBAGENT_MODEL_FORCE:-}" in
    ""|0|false|no|off) ;;
    *) [ "${CLAUDE_CODE_SUBAGENT_MODEL:-}" = "$2" ] \
         || over="CLAUDE_CODE_SUBAGENT_MODEL_FORCE 把模型換成 ${CLAUDE_CODE_SUBAGENT_MODEL:-主對話的模型}";;
  esac
  case "${CLAUDE_CODE_EFFORT_LEVEL:-}" in
    ""|"$3") ;;
    *) over="${over:+$over；}CLAUDE_CODE_EFFORT_LEVEL 把 effort 換成 $CLAUDE_CODE_EFFORT_LEVEL";;
  esac
  if [ -n "$over" ]; then
    echo "dk-spawn: 警告：$1 要求的是 $2/$3，但環境變數會蓋過它（$over）；要照檔位跑就先拿掉" >&2
    dk_process "model-override $1 要求 $2/$3：$over"
  fi
  if [ "${CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS:-}" = 1 ]; then
    echo "dk-spawn: 警告：開著 agent teams 時，帶 name 的 Agent 呼叫會變成 teammate 而不是子代理，dkbo 沒有驗過；建議關掉 CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS" >&2
  fi
}
dk_subagent_dispatch() { # AGENT MODEL EFFORT PROMPT_FILE — 印派工單：一行說明＋一行 JSON（Agent 工具的參數）
  echo "派工單（人還沒開工）：現在用 Agent 工具開這位員工，下面每一欄照填，model 與 effort 都要帶"
  jq -cn --arg n "$1" --arg m "$2" --arg e "$3" --arg f "$4" \
    '{name: $n, description: ("dkbo " + $n), subagent_type: "general-purpose", model: $m, effort: $e, prompt: ("讀 " + $f + " 並照做。")}'
}
dk_subagent_send() { # AGENT TEXT — 印領導要用 SendMessage 送的那一則
  echo "還沒送出：現在用 SendMessage 送給 $1，照填下面這一行。被拒而且說名字現在是別的代理：to 改用它的 agent ID 重送，不要重派；它被人停掉或換過對話才看 dk-resume 怎麼重派"
  jq -cn --arg n "$1" --arg t "$2" '{to: $n, message: $t}'
}

# state 檔跨波、跨輪共用：派了人（或送了 [TASK]／[BUG]）之後內容跟當時的快照一模一樣，就是還沒有人動過它，
# 裡面的 status: done 是上一輪的。核對後沒東西要改的人回 [DONE]／[FIXED] 時，dk-msg 會撤掉快照。
dk_sub_pending() { # AGENT — 子代理任務：派了但還沒交（或還沒動筆）
  local sf="$DK_TASK_DIR/state/${1#"$DK_SHORT"-}.md" cur s
  [ -f "$sf" ] || return 1
  cur=$(cksum < "$sf")
  for s in redispatch spawn; do
    if [ -f "$DK_TASK_DIR/.blocked/$1.$s" ] && [ "$(cat "$DK_TASK_DIR/.blocked/$1.$s")" = "$cur" ]; then return 0; fi
  done
  return 1
}
dk_sub_verdict_check() { # "review … verdict …" 整行 — 還沒交的 reviewer 不能有結果，只能記 skipped；不過就印原因回非零
  local agent al
  while read -r agent _; do
    al="${agent#"$DK_SHORT"-reviewer-}"; [ "$al" != "$agent" ] || continue
    case " $1" in *" $al: skipped"*) continue;; *" $al:"*) ;; *) continue;; esac
    if dk_sub_pending "$agent" \
       || { [ ! -f "$DK_TASK_DIR/state/reviewer-$al.md" ] && [ ! -s "$DK_TASK_DIR/state/reviewer-$al.report.md" ]; }; then
      echo "$agent 派了但還沒交，不能記它的結果：照派工單開人、等它回 [DONE]；真的不等就寫「$al: skipped (<理由>)」"; return 1
    fi
  done < "$DK_TASK_DIR/.panes"
}
dk_sub_stop_note() { # [all] — 提醒領導把還在跑的停掉（腳本停不了子代理）；all＝這個任務派過的每一位，省略＝還在名單上的
  local names
  if [ "${1:-}" = all ]; then names=$(awk '$2=="spawn" {print $3}' "$DK_TASK_DIR/process.md" 2>/dev/null) || names=""
  else names=$(cat "$DK_TASK_DIR/.panes" 2>/dev/null) || names=""; fi
  names=$(awk 'NF && !seen[$1]++ {printf "%s%s", s, $1; s="、"}' <<< "$names")
  [ -z "$names" ] || echo "子代理還在跑的話用 TaskStop 停掉（/tasks 看得到）：$names"
}

# ── 本波 dev 交了沒（dk-watch、dk-msg、dk-resume 共用）────────────────────────────
dk_dev_standby() { # → 本波型態「待命」的成員短名，前後與之間各一個空白（brief 讀不到就是「 」）
  printf ' %s ' "$(dk_brief_wave_standby "$dir/brief.md" "${DK_WAVE:-0}" 2>/dev/null | tr '\n' ' ')"
}
# 這一波的交付，不是上一波留在檔裡的 status: done。state 檔跨波共用而 `.devdone` 標記逐波，
# 只看 `^status: done` 的話，開波到員工動筆之間的空窗就會被判成「dev 全員完成」——
# 誤發之後標記寫成 delivered，真完成時永遠不再通知（BACKLOG 2026-09-19，flowgap 波 3／4 實測）。
# 判準不用 state 的 `wave:` 欄：員工漏填會靜默永不通知，比誤報更糟。改比 dk-spawn 當下存的
# 內容快照（cksum；不用 mtime，`date -r` 在 GNU 與 BSD 語義不同）。
# 認定過就落一個逐波的 latch（由呼叫端寫）：重派會以當下內容重取快照，沒有 latch 的話已完成的成員會被
# 打回未完成，同波其他人交齊了也沒人通知領導。沒有快照檔（legacy 任務、手寫的 .panes）就照舊只看
# status，不平白讓整波啞掉。
dk_dev_delivered() { # AGENT SNAME — 這一波真的交了嗎（只讀）
  local sf="$dir/state/$2.md" snap="$dir/.blocked/$1.spawn"
  grep -q '^status: done' "$sf" 2>/dev/null || return 1
  # latch 只豁免「內容與快照相同」那一關，不豁免 status: done 本身：交過一次之後被退回
  # working，不能再算已交付（reviewer-a Important 1，qa 退件會重現跟開波空窗一樣的誤發）。
  [ ! -f "$dir/.blocked/wave-$DK_WAVE.$2.done" ] || return 0
  ! { [ -f "$snap" ] && [ "$(cksum < "$sf")" = "$(cat "$snap")" ]; }
}
dk_dev_tally() { # → 四行：人數、交了的、還沒交的、待命的（名單以「, 」分隔）
  local agent group sname sb cnt=0 done_="" left="" wait=""
  sb=$(dk_dev_standby)
  while read -r agent _ _ group _; do
    [ "${group:-}" = dev ] || continue
    sname="${agent#"$DK_SHORT"-}"
    case "$sb" in *" $sname "*) wait="${wait:+$wait, }$sname"; continue;; esac
    cnt=$((cnt+1))
    if dk_dev_delivered "$agent" "$sname"; then done_="${done_:+$done_, }$sname"; else left="${left:+$left, }$sname"; fi
  done < "$dir/.panes"
  printf '%s\n' "$cnt" "$done_" "$left" "$wait"
}
dk_dev_done_note() { # 子代理任務沒有守望：dev 送 [DONE] 時由 dk-msg 叫它，全員交齊就記跟守望同一種 dev-done 行
  local m="$dir/.blocked/wave-$DK_WAVE.devdone" cnt devs left wait s sums=""
  mkdir -p "$dir/.blocked"
  ( flock -w 5 9 || true   # 兩位同時交，只記一次
    { read -r cnt; read -r devs || true; read -r left || true; read -r wait || true; } <<< "$(dk_dev_tally)"
    [ "$cnt" -gt 0 ] && [ -z "$left" ] || exit 0
    for s in ${devs//,/}; do sums="${sums}state=$s $(cksum < "$dir/state/$s.md")"$'\n'; done
    [ "$(sed -n '/^state=/p' "$m" 2>/dev/null)" != "${sums%$'\n'}" ] || exit 0
    dk_process "dev-done wave $DK_WAVE ($cnt: $devs)${wait:+ standby: $wait}"
    printf 'notified\nat=%s\n%sdelivered\n' "$(date +%s)" "$sums" > "$m"
    echo "本波 dev 全員完成（$cnt 位：$devs）：最後的回覆把這句也告訴領導"
  ) 9>"$dir/.blocked/devdone.lock"
}
