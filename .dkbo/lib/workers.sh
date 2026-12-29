# shellcheck shell=bash
# 子代理模式（.task.env 的 DK_TASK_WORKERS=subagents）共用的東西，加上兩種模式共用的「本波 dev 交齊了沒」。
# 需要先 source common.sh、frontmatter.sh、brief.sh，並載入 .task.env。判斷是不是子代理模式用 common.sh 的 dk_subagents。
#
# 記錄的形狀：`.panes` 一列 `<agent> subagent <epoch> <group> 0 0`；process.md 一行 `agent-id <agent> <id>`，
# 領導派出子代理後自己用 dk-process 記，同一位以最後一條為準。

DK_WORKER_TYPE="dkbo-worker"   # .claude/agents/dkbo-worker.md 的 name

dk_agent_id() { # AGENT → 最後一條 agent-id 記錄的 id；沒有就印空
  awk -v a="$1" '$2 == "agent-id" && $3 == a { id = $4 } END { if (id != "") print id }' "$(dk_task_dir)/process.md" 2>/dev/null || true
}
dk_agent_id_stale() { # AGENT → 0＝最後一條 agent-id 之後又 spawn 過：那個 id 是上一位的
  awk -v a="$1" '$2 == "agent-id" && $3 == a { i = NR } $2 == "spawn" && $3 == a { s = NR } END { exit !(i && s > i) }' \
    "$(dk_task_dir)/process.md" 2>/dev/null
}
dk_sub_stopped() { # AGENT_ID → 0＝有正面證據它停著（hooks/dk-subagent-mark 留的標記）；查不出、標記壞掉一律非 0
  local f l
  [[ "${1:-}" =~ ^[A-Za-z0-9_-]+$ ]] || return 1
  f="$DK_ROOT/.sessions/subagents/$1"
  [ -f "$f" ] || return 1
  l=$(cat "$f" 2>/dev/null) || return 1
  [[ "$l" =~ ^stopped\ ([A-Za-z0-9_-]+)\ [0-9]+$ ]] && [ "${BASH_REMATCH[1]}" = "$1" ]
}
dk_round_delivered() { # AGENT → 0＝這一輪寫了 status: done：不是派出或重新指派當下就在檔裡的那一份
  local s="$DK_TASK_DIR/.blocked/$1.spawn"
  round_done "$1" || return 1
  [ ! -f "$s" ] || [ "$(cksum < "$DK_TASK_DIR/state/${1#"$DK_SHORT"-}.md")" != "$(cat "$s")" ]
}
dk_worker_ended() { # AGENT → 0＝確定已結束：停著，而且領導最後一次傳話之後他交過件。查不出就非 0
  # 只看標記不夠：續傳訊之後、他第一次用工具之前，舊標記還在。
  # 他還沒交件時領導就又傳話，之後的 [DONE] 分不出是哪一件的，話也可能還沒送到：這一任都當還在跑，重派才重新算。
  local id from; id=$(dk_agent_id "$1")
  [ -n "$id" ] || return 1
  from=$(cat "$DK_TASK_DIR/.blocked/$1.since" 2>/dev/null) || from=0   # dk-spawn 記的：派他當下 messages.log 有幾行
  [[ "$from" =~ ^[0-9]+$ ]] || return 1
  if dk_agent_id_stale "$1"; then return 1; fi
  dk_sub_stopped "$id" && dk_round_delivered "$1" || return 1
  awk -v a="$1" -v l="$(dk_leader_name)" -v from="$from" 'NR <= from + 0 { next }
    $2 == l && $3 == "->" && $4 == a { if (!ok) mixed = 1; ok = 0 }
    $2 == a && $3 == "->" && $4 == l && ($5 == "[DONE]" || $5 == "[FIXED]") { ok = 1 }
    END { exit !(ok && !mixed) }' "$DK_TASK_DIR/messages.log" 2>/dev/null
}
dk_overdue_line() { # AGENT 起算EPOCH 上限分鐘 → 超過就印一行到 stderr；上限 0 或數字不對不印，一律回 0
  local now
  [[ "${2:-}" =~ ^[0-9]+$ ]] && [[ "${3:-}" =~ ^[0-9]+$ ]] || return 0
  now=$(date +%s)
  if [ $((10#$3)) -gt 0 ] && [ $((now - 10#$2)) -gt $((10#$3 * 60)) ]; then
    echo "dk: 超時提醒：$1 已經 $(( (now - 10#$2) / 60 )) 分鐘還沒交件（上限 $((10#$3)) 分鐘）。去看他在做什麼；卡住就先用 TaskStop 停掉再重派" >&2
  fi
  return 0
}
dk_overdue_report() { # 名單上超時還沒交件的子代理各印一行（common.sh 的 dk__overdue 在領導跑 dk-* 時叫）
  local agent pane epoch group s max
  [ -f "$DK_TASK_DIR/.panes" ] || return 0
  dk_settings   # 門檻在設定裡；載任務時呼叫端多半還沒載。會蓋掉設定變數，所以只在子殼裡叫這支
  while read -r agent pane epoch group _; do
    [ "$pane" = subagent ] || continue
    s="${agent#"$DK_SHORT"-}"
    if dk_advisor "$s" || dk_round_delivered "$agent"; then continue; fi
    # 待命的人閒著是在等 qa；真的被指派過才算
    case "$(standby_list)" in *" $s "*) [ -f "$DK_TASK_DIR/.blocked/$agent.redispatch" ] || continue;; esac
    max="$DK_WAVE_TIMEOUT_MIN"
    if [ "$group" = review ]; then case "$s" in reviewer|reviewer-*) max="$DK_REVIEW_TIMEOUT_MIN";; esac; fi
    dk_overdue_line "$agent" "$epoch" "$max"
  done < "$DK_TASK_DIR/.panes"
}
dk_stop_old_note() { # AGENT CMD [ENDED] — 名單拿掉不等於人停了：腳本停不了子代理，提醒領導自己停（印到 stderr）
  # 確定已結束的不用停。ENDED 給重派之後才印的呼叫端：1＝重派前就判過已結束，0＝沒有；沒帶就現在判
  local id
  case "${3:-}" in 1) return 0;; 0) ;; *) if dk_worker_ended "$1"; then return 0; fi;; esac
  id=$(dk_agent_id "$1")
  if [ -n "$id" ]; then echo "$2: $1：先用 TaskStop 停掉舊的 $id，確認停了再派" >&2
  else echo "$2: $1：沒有記 agent-id；上一位要是還在跑，先停掉、確認停了再派" >&2; fi
}
dk_advisor() { # SNAME → 0＝角色檔寫 worktree: false 的顧問（如 pm）：不算波的成員
  local r; r=$(dk_member_role "$1" 2>/dev/null) || return 1
  [ "$(dk_fm "$DK_ROOT/roles/${r%% *}.md" worktree)" = false ]
}
dk_respawn_cmd() { # AGENT → 照最後一條 spawn 行組出重派的指令
  local s="${1#"$DK_SHORT"-}" r line tier rest cmd
  r=$(dk_member_role "$s" 2>/dev/null) || r="$s "
  cmd="dk-spawn ${r%% *}"; [ -z "${r#* }" ] || cmd="$cmd ${r#* }"
  line=$(awk -v a="$1" '$2 == "spawn" && $3 == a { l = $0 } END { print l }' "$(dk_task_dir)/process.md" 2>/dev/null || true)
  if [[ "$line" =~ \(claude\ ([SML])\)(.*)$ ]]; then
    tier="${BASH_REMATCH[1]}"; rest=" ${BASH_REMATCH[2]} "
    cmd="$cmd --tier $tier"
    case "$rest" in *" override-kind "*) cmd="$cmd --kind claude";; esac
    if [[ "$rest" =~ \ override-model\ ([^ ]+)\  ]]; then cmd="$cmd --model ${BASH_REMATCH[1]}"; fi
    if [[ "$rest" =~ \ override-effort\ ([^ ]+)\  ]]; then cmd="$cmd --effort ${BASH_REMATCH[1]}"; fi
    case "$rest" in *" isolated "*) cmd="$cmd --isolated";; esac
  fi
  printf '%s --resume' "$cmd"
}
dk_workers_kinds_ok() { # KINDS CMD → 子代理模式的 reviewer 名單只能有 claude；有別的就說明並回 1
  local k bad=""
  dk_subagents || return 0
  for k in $1; do [ "$k" = claude ] || bad="$bad $k"; done
  [ -n "$bad" ] || return 0
  echo "$2: 這個任務是子代理模式，只支援 claude；名單裡有${bad}，一位都沒派。改用 $2 --kinds claude（要幾位就寫幾次，如 --kinds \"claude claude\"）" >&2
  return 1
}
dk_model_override_note() { # 環境變數會蓋掉每次指定的 model／effort 時警告並記下來：模型行記的是指定值
  local v
  for v in CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_EFFORT_LEVEL; do
    [ -n "${!v:-}" ] || continue
    echo "dk-spawn: 警告：環境變數 $v 有設，會蓋掉下面指定的 model／effort；模型行記的是指定值，不是實際值" >&2
    dk_process "model-override $v"
  done
}
dk_agent_call() { # AGENT MODEL EFFORT DISPATCH_FILE — 印給領導照抄的 Agent 工具參數
  cat <<A
── 照抄去叫 Agent 工具（$1）──
subagent_type: $DK_WORKER_TYPE
description: $1
model: $2
effort: $3
run_in_background: true
prompt: 讀 $4 並照做
── 派出後把回傳的 agentId 記下來 ──
dk-process "agent-id $1 <agentId>"
A
}

# ── 本波 dev 交齊了沒 ────────────────────────────────────────────────────────
# 這一波的交付，不是上一波留在檔裡的 status: done。state 檔跨波共用而 `.devdone` 標記逐波，
# 只看 `^status: done` 的話，開波到員工動筆之間的空窗就會被判成「dev 全員完成」——
# 誤發之後標記寫成 delivered，真完成時永遠不再通知（BACKLOG 2026-09-19，flowgap 波 3／4 實測）。
# 判準不用 state 的 `wave:` 欄：員工漏填會靜默永不通知，比誤報更糟。改比 dk-spawn 當下存的
# 內容快照（cksum；不用 mtime，`date -r` 在 GNU 與 BSD 語義不同）。
# 認定過就落一個逐波的 latch：重派會以當下內容重取快照，沒有 latch 的話已完成的成員會被打回
# 未完成，同波其他人交齊了也沒人通知領導。沒有快照檔（legacy 任務、手寫的 .panes）就照舊只看
# status，不平白讓整波啞掉。
# 以下都用 $DK_TASK_DIR（呼叫端在最前面就 export 了）。
dev_delivered() { # AGENT SNAME — 這一波真的交了嗎
  local agent="$1" sname="$2" sf snap latch
  sf="$DK_TASK_DIR/state/$sname.md"; snap="$DK_TASK_DIR/.blocked/$agent.spawn"; latch="$DK_TASK_DIR/.blocked/wave-$DK_WAVE.$sname.done"
  # latch 只豁免「內容與快照相同」那一關，不豁免 status: done 本身：交過一次之後被退回
  # working，不能再算已交付（reviewer-a Important 1，qa 退件會重現跟開波空窗一樣的誤發）。
  [ -f "$latch" ] && { grep -q '^status: done' "$sf" 2>/dev/null; return $?; }
  grep -q '^status: done' "$sf" 2>/dev/null || return 1
  if [ -f "$snap" ] && [ "$(cksum < "$sf")" = "$(cat "$snap")" ]; then return 1; fi
  : > "$latch"
}
round_done() { # agent — 這一輪真的交了嗎（畫面判定、reviewer 逾時、qa 閒置共用的判準）
  # 快照不在＝沒被重新指派過，或 dk-msg 已因他回覆 leader 而撤掉（見 dk-msg 的 round_answered）
  local sf="$DK_TASK_DIR/state/${1#"$DK_SHORT"-}.md" rd="$DK_TASK_DIR/.blocked/$1.redispatch"
  grep -q '^status: done' "$sf" 2>/dev/null || return 1
  [ ! -f "$rd" ] || [ "$(cksum < "$sf")" != "$(cat "$rd" 2>/dev/null)" ]
}
standby_list() { # → 本波型態「待命」的成員短名，前後與之間各一個空白（brief 讀不到就是「 」）
  printf ' %s ' "$(dk_brief_wave_standby "$DK_TASK_DIR/brief.md" "${DK_WAVE:-0}" 2>/dev/null | tr '\n' ' ')"
}
# 交齊了就記一行 `dev-done wave N (…)` 並落標記 wave-N.devdone；回 0＝交齊而標記在。設 DD_CNT、DD_DEVS、
# DD_WAITING 給呼叫端組訊息，DD_NEW=1 是這一次才記的。真相來源跟 dk-wave-close 的 gate 0 同一個：各自的 state 檔。
# shellcheck disable=SC2034  # DD_* 由呼叫端讀
dk_dev_done_note() { # NOW
  local all=1 sb resent=0 sent was sums="" m agent group sname x subs=0
  DD_CNT=0; DD_DEVS=""; DD_WAITING=""; DD_NEW=0
  dk_subagents && subs=1
  sb=$(standby_list); m="$DK_TASK_DIR/.blocked/wave-$DK_WAVE.devdone"
  while read -r agent _ _ group _; do
    [ "${group:-}" = dev ] || continue
    sname="${agent#"$DK_SHORT"-}"
    if [ "$subs" = 1 ] && dk_advisor "$sname"; then continue; fi
    case "$sb" in *" $sname "*) DD_WAITING="${DD_WAITING:+$DD_WAITING, }$sname"; continue;; esac
    DD_CNT=$((DD_CNT+1))
    # 推過之後他又送了一則 [DONE]：送出時的內容跟推的當時不同，就是返工後又交。先 mv 認領再讀，
    # 每一則只算一次。舊版留下的 devdone 沒有 state= 行，比不出來就不重推。
    sent="$DK_TASK_DIR/.blocked/wave-$DK_WAVE.$sname.sent"
    if mv "$sent" "$sent.claim" 2>/dev/null; then
      was=$(sed -n "s/^state=$sname //p" "$m" 2>/dev/null | head -1 || true)
      if [ -n "$was" ] && [ "$was" != "$(cat "$sent.claim")" ]; then resent=1; fi
      rm -f "$sent.claim"
    fi
    if dev_delivered "$agent" "$sname"; then
      DD_DEVS="${DD_DEVS:+$DD_DEVS, }$sname"; sums="${sums}state=$sname $(cksum < "$DK_TASK_DIR/state/$sname.md")"$'\n'
    else all=0; break; fi
  done < "$DK_TASK_DIR/.panes"
  # 子代理一位一位派：先派的可能在後面的還沒上名單時就做完，要照波次表看還有誰沒派
  if [ "$subs" = 1 ] && [ "$all" = 1 ]; then
    for x in $(dk_brief_wave_upstream "$DK_TASK_DIR/brief.md" "$DK_WAVE" 2>/dev/null); do
      case "$sb" in *" $x "*) continue;; esac
      if dk_advisor "$x"; then continue; fi
      grep -q "^$DK_SHORT-$x " "$DK_TASK_DIR/.panes" || all=0
    done
  fi
  [ "$DD_CNT" -gt 0 ] || return 1
  # 有人把 state 改離 done（自己返工、被退件），上一則「全員完成」就不成立了：標記不清的話，他再交時
  # 不會再推（shipci 波 1）。還沒送到的那一則也跟著作廢。各人的 .done latch 不動。
  if [ "$all" = 0 ] || [ "$resent" = 1 ]; then rm -f "$m"; fi
  [ "$all" = 1 ] || return 1
  if [ ! -f "$m" ]; then
    # at= 是 qa 閒置計時的起點（AC2）；不用 mtime，delivered 行的追加會改掉它
    dk_process "dev-done wave $DK_WAVE ($DD_CNT: $DD_DEVS)${DD_WAITING:+ standby: $DD_WAITING}"
    printf 'notified\nat=%s\n%s' "$1" "$sums" > "$m"; DD_NEW=1
  fi
}
dk_waiting_qa() { # → 這一波還沒交、在等上游的 qa（group review、排在波次表裡）短名，空白分隔
  local agent group s out="" members snap
  members=$(dk_brief_wave_members "$DK_TASK_DIR/brief.md" "$DK_WAVE" 2>/dev/null | sed 's/(.*//') || members=""
  while read -r agent _ _ group _; do
    [ "${group:-}" = review ] || continue
    s="${agent#"$DK_SHORT"-}"
    grep -qx -- "$s" <<< "$members" || continue
    # .spawn 是派他當下的內容：還一樣就是上一波留下的 done
    if round_done "$agent"; then
      snap="$DK_TASK_DIR/.blocked/$agent.spawn"
      [ -f "$snap" ] && [ "$(cksum < "$DK_TASK_DIR/state/$s.md")" = "$(cat "$snap")" ] || continue
    fi
    out="${out:+$out }$s"
  done < "$DK_TASK_DIR/.panes"
  printf '%s' "$out"
}

# ── 主樹有沒有被寫到（子代理的起始目錄是領導的目錄，忘了 cd 就會寫進主樹）────────────────
# 清單檔一行 `<repo>\t<cksum|->\t<路徑>`；檔不在或是資料夾記 -。每個 repo 另有一行 `<repo>\tHEAD\t<sha>`。
dk__sums() { # ROOT，stdin＝NUL 分隔的路徑 → 每個路徑一行 `<cksum|->\t<路徑>`
  local list; list=$(mktemp) || return 1
  cat > "$list"
  if [ -s "$list" ]; then
    { (cd "$1" && xargs -0 cksum -- < "$list" 2>/dev/null) || true; echo; tr '\0' '\n' < "$list"; } | awk '
      !p && $0 == "" { p = 1; next }
      !p { v = $1 " " $2; sub(/^[0-9]+ [0-9]+ /, ""); s[$0] = v; next }
      { print (($0 in s) ? s[$0] : "-") "\t" $0 }'
  fi
  rm -f "$list"
}
dk__main_dirty() { # ROOT → 工作樹有改動與未追蹤的檔，NUL 分隔；任務紀錄與 session 狀態不算
  git --no-optional-locks -C "$1" status --porcelain --untracked-files=all --no-renames -z \
    -- . ':(exclude).dkbo/tasks' ':(exclude).dkbo/.sessions' 2>/dev/null \
    | while IFS= read -r -d '' l; do printf '%s\0' "${l:3}"; done
}
dk__main_rows() { # REPO_ROWS → worktree 跟主樹不同的 repo，一行 `<名> <根>`
  awk '$1 != "" && $3 != "" && $3 != "-" && $2 != $3 { print $1, $2 }' <<< "$1"
}
dk_main_snapshot() { # REPO_ROWS OUTFILE
  local n root
  : > "$2"
  while read -r n root; do
    [ -n "$n" ] && [ -d "$root" ] || continue
    printf '%s\tHEAD\t%s\n' "$n" "$(git -C "$root" rev-parse HEAD 2>/dev/null)" >> "$2"
    dk__main_dirty "$root" | dk__sums "$root" | sed "s/^/$n	/" >> "$2"
  done <<< "$(dk__main_rows "$1")"
}
dk_main_drift() { # REPO_ROWS SNAPFILE → 快照之後多出來或內容變了的路徑，一行一個（多 repo 帶 <名>: 前綴）
  local n root old pre
  [ -f "$2" ] || return 0
  while read -r n root; do
    [ -n "$n" ] && [ -d "$root" ] || continue
    pre=""; ! dk_repos_multi || pre="$n:"
    old=$(awk -F'\t' -v n="$n" '$1 == n && $2 != "HEAD" { sub(/^[^\t]*\t/, ""); print }' "$2")
    # 快照裡的檔照路徑重算（還原成 HEAD 的也看得到），現在才髒的一律算多出來
    { printf '%s\n' "$old"; echo "=="; printf '%s\n' "$old" | awk 'NF { sub(/^[^\t]*\t/, ""); print }' | tr '\n' '\0' | dk__sums "$root"
      echo "=="; dk__main_dirty "$root" | tr '\0' '\n'; } | awk -v pre="$pre" '
        $0 == "==" { sec++; next }
        $0 == "" { next }
        sec < 2 { p = $0; sub(/^[^\t]*\t/, "", p); v = $0; sub(/\t.*/, "", v) }
        sec == 0 { was[p] = v; next }
        sec == 1 { if (was[p] != v) print pre p; next }
        !($0 in was) { print pre $0 }'
  done <<< "$(dk__main_rows "$1")" | sort -u
}
dk_main_commits() { # REPO_ROWS SNAPFILE → 快照之後主樹新 commit 動到的檔，一行一個（只動任務紀錄的不算）
  local n root was pre
  [ -f "$2" ] || return 0
  while read -r n root; do
    [ -n "$n" ] && [ -d "$root" ] || continue
    pre=""; ! dk_repos_multi || pre="$n:"
    was=$(awk -F'\t' -v n="$n" '$1 == n && $2 == "HEAD" { print $3; exit }' "$2")
    [ -n "$was" ] || continue
    git -C "$root" -c core.quotePath=false log --no-renames --name-only --format= "$was..HEAD" \
      -- . ':(exclude).dkbo/tasks' ':(exclude).dkbo/.sessions' 2>/dev/null | awk -v pre="$pre" 'NF { print pre $0 }'
  done <<< "$(dk__main_rows "$1")" | sort -u
}
