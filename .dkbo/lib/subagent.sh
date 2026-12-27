# shellcheck shell=bash
# 子代理模式（DK_TASK_WORKERS＝subagents）：領導用 Claude Code 內建的 Agent 工具當員工，不碰 herdr。
# Source，不執行。需要先 source common.sh；用到 brief、角色檔的函式還要 frontmatter.sh 與 brief.sh。
#
# .panes 照舊六欄 <agent> <pane> <epoch> <group> <tab> <slot>，pane 欄放 sub:pending，登記後是 sub:<agent-id>。
# 「哪個 session 登記的」只放 .sessions/sub/<任務資料夾名>/<agent>（一行「<agent-id> <session id>」）：
# 任務目錄會進版控，session id 不得寫進去。

dk_sub_claude_only() { # KIND（可多個，空白分隔） SOURCE FLAG — 混到非 claude 就整個擋下
  local k bad=""
  for k in $1; do [ "$k" = claude ] || bad="$bad $k"; done
  [ -z "$bad" ] || dk_die "子代理模式只能派 claude，$2 是「$1」（不支援：${bad# }）；沒有派任何人。兩條出路：明寫 $3 claude；或改開窗格模式的任務（dk-task-new <短名> \"<名>\" --workers panes）"
}
dk_sub_kind_notice() { # 開任務時列出專案裡非 claude 的角色與 DK_REVIEW_KINDS（只提醒）
  local f k roles=""
  for f in "$DK_ROOT"/roles/*.md; do
    [ -f "$f" ] || continue
    k=$(dk_fm "$f" kind); [ -z "$k" ] || [ "$k" = claude ] || roles="$roles${roles:+、}$(basename "$f" .md)（$k）"
  done
  [ -z "$roles" ] || echo "dk-task-new: 子代理模式只能派 claude，這些角色派工時要帶 --kind claude：$roles" >&2
  for k in ${DK_REVIEW_KINDS:-}; do
    [ "$k" = claude ] || { echo "dk-task-new: DK_REVIEW_KINDS 是「$DK_REVIEW_KINDS」，子代理模式只能派 claude，派審查時要帶 --kinds claude" >&2; break; }
  done
}

# ── 登記的 agent id ───────────────────────────────────────────────────────────
dk_sub_reg() { echo "$DK_ROOT/.sessions/sub/$(basename "$DK_TASK_DIR")/$1"; }   # AGENT → 登記檔
dk_sub_id() { local f; f=$(dk_sub_reg "$1"); [ ! -f "$f" ] || awk 'NR==1{print $1}' "$f"; }   # 沒登記印空
dk_sub_here() { # AGENT → 0＝這個 session 登記的，SendMessage 與 TaskStop 叫得到
  # 比 CLAUDE_CODE_SESSION_ID 而不是綁定鍵：在 herdr 裡 /clear 之後 pane 沒變、session 卻是新的
  local f; f=$(dk_sub_reg "$1")
  [ -f "$f" ] && [ -n "${CLAUDE_CODE_SESSION_ID:-}" ] && [ "$(awk 'NR==1{print $2}' "$f")" = "$CLAUDE_CODE_SESSION_ID" ]
}
dk_sub_forget() { rm -f "$(dk_sub_reg "$1")"; }
dk_sub_idle() { # AGENT → 0＝這一輪已交（state 是 done，而且不是派工或重新指派當下留著的那一份）
  # state 檔跨波共用。他說過 [DONE]／[FIXED] 的話，dk-msg 的 round_answered 已經撤掉內容相同的快照
  local sf="$DK_TASK_DIR/state/${1#"$DK_SHORT"-}.md" b="$DK_TASK_DIR/.blocked/$1" cur s
  grep -q '^status: done' "$sf" 2>/dev/null || return 1
  cur=$(cksum < "$sf")
  for s in "$b.spawn" "$b.redispatch"; do
    if [ -f "$s" ] && [ "$(cat "$s")" = "$cur" ]; then return 1; fi
  done
}
dk_sub_stop_hint() { # AGENT — 換人、收尾之前提醒停掉舊的。只提醒、不擋
  local id
  if dk_sub_idle "$1"; then return 0; fi
  id=$(dk_sub_id "$1")
  if [ -z "$id" ]; then echo "dk: $1 沒登記 agent id，先確認沒有派出去的還在跑" >&2
  elif dk_sub_here "$1"; then echo "dk: $1 還沒交件：先用 TaskStop 停掉 $id" >&2
  else echo "dk: $1 還沒交件（agent id $id 是別的 session 登記的）：這個 session 停不掉它，先確認它已停" >&2; fi
}

dk_respawn_hint() { # AGENT → 這位該怎麼重派（dk-resume 與 dk-msg 共用）
  local sname role alias ra kind tier spec
  sname="${1#"$DK_SHORT"-}"
  ra=$(dk_member_role "$sname") || ra="$sname "
  role=${ra%% *}; alias=${ra#* }
  if [ "$role" = reviewer ]; then
    if [[ "$alias" =~ ^p[0-9]+$ ]]; then printf '先 dk-wave-close --agent %s，再 dk-brief-review 補派（該輪已裁定則 --recheck）' "$1"
    else printf '先 dk-wave-close --agent %s，再 dk-review %s 補派' "$1" "${DK_WAVE:---task}"; fi
    return 0
  fi
  printf 'dk-spawn %s%s --resume' "$role" "${alias:+ $alias}"
  # dk-spawn --resume 不沿用原本的派工參數：照最後一條 model 行全帶，貼上就是同一組合
  read -r kind tier spec <<< "$(awk -v a="$1" '$2=="model" && $4==a {v=$6 " " $7 " " $8} END{print v}' "$DK_TASK_DIR/process.md")" || true
  if [ -n "${spec:-}" ]; then printf ' --kind %s --tier %s --model %s --effort %s' "$kind" "$tier" "${spec%/*}" "${spec##*/}"
  else printf '（原本帶過 --kind／--tier 等參數的要一起補）'; fi
}

# ── dev 交件 ──────────────────────────────────────────────────────────────────
dk_sub_dev_done() { # NAME — 某位 dev 交件之後看本波非待命的 dev 是不是到齊，到齊記一行 dev-done（格式同 dk-watch）
  # 沒有守望輪詢，改在員工留話的當下判。標記檔 wave-N.devdone 與快照跟 dk-watch 同一套：重新指派、派新 dev 都會刪它。
  [ -n "${DK_WAVE:-}" ] || return 0
  local dir="$DK_TASK_DIR" m
  m="$dir/.blocked/wave-$DK_WAVE.devdone"; mkdir -p "$dir/.blocked"
  (
    flock -w 5 9 || true
    local agent group sname sb devs="" cnt=0 waiting="" sums=""
    sb=$(printf ' %s ' "$(dk_brief_wave_standby "$dir/brief.md" "$DK_WAVE" 2>/dev/null | tr '\n' ' ')")
    while read -r agent _ _ group _; do
      [ "${group:-}" = dev ] || continue
      sname="${agent#"$DK_SHORT"-}"
      case "$sb" in *" $sname "*) waiting="${waiting:+$waiting, }$sname"; continue;; esac
      # 有人還沒交：上一次的「全員完成」不成立了，之後到齊要再記一次
      if ! dk_sub_delivered "$agent" "$sname"; then rm -f "$m"; exit 0; fi
      cnt=$((cnt+1)); devs="${devs:+$devs, }$sname"; sums="${sums}state=$sname $(cksum < "$dir/state/$sname.md")"$'\n'
    done < "$dir/.panes"
    [ "$cnt" -gt 0 ] || exit 0
    if [ -f "$m" ] && [ "$(cat "$m")" = "${sums%$'\n'}" ]; then exit 0; fi   # 同一份內容再說一次，不重記
    printf '%s' "$sums" > "$m"
    dk_process "dev-done wave $DK_WAVE ($cnt: $devs)${waiting:+ standby: $waiting}"
    echo "dk-msg: 本波 dev 全員交件（$devs）"
  ) 9>"$dir/.blocked/devdone.lock"
}
dk_sub_delivered() { # AGENT SNAME — 這一波真的交了嗎（判準同 dk-watch 的 dev_delivered）
  local sf="$DK_TASK_DIR/state/$2.md" snap="$DK_TASK_DIR/.blocked/$1.spawn" latch="$DK_TASK_DIR/.blocked/wave-$DK_WAVE.$2.done"
  grep -q '^status: done' "$sf" 2>/dev/null || return 1
  [ ! -f "$latch" ] || return 0
  if [ -f "$snap" ] && [ "$(cksum < "$sf")" = "$(cat "$snap")" ]; then return 1; fi
  : > "$latch"
}
dk_sub_find() { # AGENT → 每個符合的子代理任務一行「<任務目錄><TAB><完整 agent 名>」；有全名符合的就只列全名的
  # 員工與領導同一個 session id，而領導的 session 可能已經綁到別的任務，所以認 .panes 不認綁定
  local p d short full="" abbr=""
  for p in "$DK_ROOT"/tasks/*/.panes; do
    [ -s "$p" ] || continue
    d=$(dirname "$p"); dk_task_is_sub "$d" || continue
    short=$(sed -n 's/^DK_SHORT="\(.*\)"$/\1/p' "$d/.task.env" | tail -1)
    if awk -v a="$1" '$1==a{f=1} END{exit !f}' "$p"; then full="$full$d"$'\t'"$1"$'\n'
    elif awk -v a="$short-$1" '$1==a{f=1} END{exit !f}' "$p"; then abbr="$abbr$d"$'\t'"$short-$1"$'\n'; fi
  done
  printf '%s' "${full:-$abbr}"
}

# ── 首段提示 ──────────────────────────────────────────────────────────────────
dk_sub_replace() { # TEXT FROM TO — 逐字全部取代。不用 ${x//a/b}：bash 5.2 把 TO 的 & 當成比中的原文，加引號 3.2 又會留下引號
  local rest="$1" out=""
  while [[ "$rest" == *"$2"* ]]; do out="$out${rest%%"$2"*}$3"; rest="${rest#*"$2"}"; done
  printf '%s' "$out$rest"
}
dk_sub_first_prompt() { # CWD AGENT ROLE …（從 AGENT 起同 dk_first_prompt）→ prompts/<agent>.md 的內文
  # 子代理沒有自己的 pane 與 DK_* 環境變數，dk_first_prompt 靠它們的地方在這裡講清楚。
  local cwd="$1" agent="$2" tdir="$4" body lit
  shift
  # shellcheck disable=SC2016  # 要找的就是沒展開的那幾個字
  lit='$DK_ROOT'
  body=$(dk_first_prompt "$@")
  body=$(dk_sub_replace "$body" "$lit" "$DK_ROOT")
  body="${body//你的 pane 在/你的工作目錄在}"
  body="${body//禁止使用 subagent、禁止自行開 pane。/不得再開子代理（不用 Agent 工具）。}"
  body=$(dk_sub_replace "$body" "所有訊息用 $DK_ROOT/bin/dk-msg。" "所有訊息用 $DK_ROOT/bin/dk-msg --as $agent。")
  cat <<P
你是 dkbo 員工 $agent，由領導用 Agent 工具派出。先看這幾條，它們蓋過你之後讀到的文件：
- 工作目錄是 $cwd。每次 Bash 都是新的 shell，\`cd\` 與 \`export\` 不會留到下一次：每個指令自己先 \`cd $cwd && …\`。
- 文件裡寫的環境變數 DK_ROOT 指 $DK_ROOT，你的 shell 沒有這個變數：看到它就換成這個絕對路徑。那是主樹，只讀文件、跑它的 bin、寫你自己的 state 與 report，不得當編輯程式的路徑。任務目錄是 $tdir。
- 傳訊一律帶身分：\`$DK_ROOT/bin/dk-msg --as $agent <leader|同波夥伴> "[類型] 內文"\`。切片與文件裡不帶 \`--as\` 的 dk-msg 也要加上 \`--as $agent\`。
- 訊息只會記下來，不會叫醒任何人；由領導在你結束後轉達。需要答案或決定（QUESTION、ESCALATE）時：先寫好 state，留話，然後結束這一輪，領導會再叫你。要等別人的產出時也一樣，不要空等或輪詢。
- 不得再開子代理。\`dk-whoami\` 會印 leader，那不算數：你是員工，不派工、不結波、不 commit。
- 最後的回覆只寫一句結果（例：做完了，見 report；或：卡在 X，已留 [ESCALATE]），細節都在 state 與 report。

$body
P
}
