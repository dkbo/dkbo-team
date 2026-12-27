# shellcheck shell=bash
# 員工怎麼開：panes（herdr 多窗格，預設）或 subagents（領導用 Claude Code 的 Agent 工具開子代理）。
# 由 common.sh source。兩種模式的分岔全部收在這裡：其他腳本只叫 dk_subagents 或下面的函式，不自己讀設定。
#
# 專案預設是 settings.env 的 DK_WORKERS；開任務時凍結成 .task.env 的 DK_TASK_WORKERS，之後任何腳本只看凍結值
# （兩個鍵名不同是刻意的：dk_settings 在 dk_task_env 之後 source，同名會被蓋掉）。沒有這個鍵的舊任務＝panes。
#
# 子代理模式的「在線名單」照用 .panes 的六欄格式，pane 那一欄寫 subagent、tab 欄寫 1（worktree:false 的顧問照舊 0），
# 所以 dk-wave-open、dk-wave-close、關卡①、dk-task-close 的既有閘不用改。登記不等於開了：腳本開不了子代理，
# 只能把 Agent 工具的參數印給領導。員工開工第一步會報到（.blocked/<員工>.up），dk-resume 據此指出漏開的人。

# ── 模式 ──────────────────────────────────────────────────────────────────────
dk_workers_check() { # VALUE 來源 — 不合法就擋
  case "$1" in panes|subagents) ;; *) dk_die "$2 的值不合法：「$1」。只能是 panes（herdr 多窗格）或 subagents（Claude Code 子代理）";; esac
}
dk_workers_of() { # TASK_DIR → panes|subagents；沒有任務、沒有這個鍵＝panes
  local v=""
  [ ! -f "${1:-}/.task.env" ] || v=$(sed -n 's/^DK_TASK_WORKERS="\(.*\)"$/\1/p' "$1/.task.env" | tail -1)
  v="${v:-panes}"; dk_workers_check "$v" "$1/.task.env 的 DK_TASK_WORKERS"
  echo "$v"
}
dk_subagents() { [ "${DK_TASK_WORKERS:-panes}" = subagents ]; }   # 要先 dk_task_env
dk_workers_of_short() { # SHORT → 這個短名的任務的模式；沒有這個任務＝panes
  local d
  d=$(compgen -G "$DK_ROOT/tasks/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]-${1:-}" | tail -1 || true)
  dk_workers_of "$d"
}
dk_task_peek() { # → 綁著的任務資料夾；沒有就空（不死）
  local k f
  if [ -n "${DK_TASK_DIR:-}" ]; then echo "$DK_TASK_DIR"; return 0; fi
  k=$(dk_session_key); f="$DK_ROOT/.sessions/$k"
  if [ -n "$k" ] && [ -f "$f" ]; then echo "$DK_ROOT/tasks/$(cat "$f")"; fi
}
dk_require_workers() { # 子代理模式的任務不需要 herdr；其餘（含沒有綁任務、雜務）照舊要
  local m=panes
  if [ -z "${DK_CHORE_FILE:-}" ]; then m=$(dk_workers_of "$(dk_task_peek)") || exit 1; fi
  [ "$m" != subagents ] || return 0
  [ "${HERDR_ENV:-}" = 1 ] || dk_sub_hint
  dk_require_herdr
}
dk_new_mode() { # dk-task-new 的參數 → 這次要不要 herdr（panes 要）。只看不死：不合法的值留給後面擋
  local short="${1:-}" explicit="" gate=0
  shift || true
  while [ $# -gt 0 ]; do case "$1" in --workers) explicit="${2:-}"; [ $# -lt 2 ] || shift;; --gate1) gate=1;; esac; shift; done
  if [ "$gate" = 1 ]; then dk_workers_of_short "$short" 2>/dev/null || echo invalid; return 0; fi
  if [ -n "$explicit" ]; then echo "$explicit"; return 0; fi
  if [ -d "$(dk_queue_dir "$short")" ]; then echo panes; return 0; fi
  ( dk_settings >/dev/null 2>&1; echo "$DK_WORKERS" )
}

# ── 只支援 claude ─────────────────────────────────────────────────────────────
dk_sub_kind_check() { # KIND 哪裡設的 怎麼改
  [ "$1" = claude ] || dk_die "子代理模式只支援 claude，$2 是 $1。$3；要用 $1 就得用多窗格：這個任務 dk-task-close --abandon 後以 dk-task-new … --workers panes 重開"
}
dk_sub_kinds_check() { # "k1 k2" 哪裡設的 怎麼改
  local k
  for k in $1; do dk_sub_kind_check "$k" "$2" "$3"; done
}

# ── 領導的 session 綁定 ───────────────────────────────────────────────────────
dk_session_key() { # → 綁定用的鍵：herdr 的 pane id；沒有 herdr 就用 Claude Code 給 Bash 的 session id；都沒有就空
  local s="${CLAUDE_CODE_SESSION_ID:-}"
  if [ -n "${HERDR_PANE_ID:-}" ]; then echo "$HERDR_PANE_ID"; return 0; fi
  if [[ "$s" =~ ^[A-Za-z0-9_-]{1,64}$ ]]; then echo "cc-$s"; fi
}
dk_sub_require_cc() { # 子代理只有 Claude Code 開得了：看 session 編號，不看 HERDR_PANE_ID（codex、agy 的窗格也有）
  [[ "${CLAUDE_CODE_SESSION_ID:-}" =~ ^[A-Za-z0-9_-]{1,64}$ ]] \
    || dk_die "子代理模式的領導只能是 Claude Code：這個 shell 沒有 CLAUDE_CODE_SESSION_ID（codex、agy 或一般終端機都沒有）。在 claude 裡重跑，或改用多窗格"
}
dk_sub_hint() { # 沒綁任務時指路：只在有進行中的子代理任務時印（其他專案的訊息不變）
  local d n
  for d in "$DK_ROOT"/tasks/*/; do
    d="${d%/}"; [ -f "$d/.panes" ] || continue
    [ "$(dk_workers_of "$d" 2>/dev/null)" = subagents ] || continue
    n="${d##*/}"
    echo "dk: 子代理模式的任務 ${n#????-??-??-} 沒有綁在這個 session（/clear 或開新 session 之後編號會變）。你是它的領導就跑 dk-resume ${n#????-??-??-} --take；不在 Claude Code 裡就在指令前面加 DK_TASK_DIR=$d" >&2
  done
}
dk_sub_owner() { # TASK_DIR → 目前綁著它的鍵（一行一個）
  local f n; n=$(basename "$1")
  for f in "$DK_ROOT"/.sessions/*; do
    [ -f "$f" ] && [ "$(head -c 100 "$f" 2>/dev/null | tr -d '\0')" = "$n" ] || continue
    echo "${f##*/}"
  done
}
dk_sub_unbind() { # TASK_DIR [留下的鍵] — 拿掉綁著這個任務的 session 記錄
  local o
  while IFS= read -r o; do
    if [ -n "$o" ] && [ "$o" != "${2:-}" ]; then rm -f "${DK_ROOT:?}/.sessions/${o:?}"; fi
  done <<< "$(dk_sub_owner "$1")"
}
dk_sub_bind() { # TASK_DIR — 這個 session 接手；別的 session 的綁定拿掉，同一個任務不會有兩個領導
  local k; dk_sub_require_cc; k=$(dk_session_key)
  mkdir -p "$DK_ROOT/.sessions"
  dk_sub_unbind "$1" "$k"
  basename "$1" > "$DK_ROOT/.sessions/$k"
}
dk_sub_claim_check() { # TASK_DIR 1＝帶了--take 接手指令 — 任務綁在別的 session、又沒明講要接手，就擋
  local o k; k=$(dk_session_key)
  [ "$2" != 1 ] || return 0
  while IFS= read -r o; do
    [ -z "$o" ] || [ "$o" = "$k" ] || dk_die "這個任務綁在另一個 session，什麼都沒動。你剛 /clear 或開新 session、確定由這邊接手，就跑 $3；那邊還在跑就不要動"
  done <<< "$(dk_sub_owner "$1")"
}
dk_leader_release() { # TASK_DIR — 結案：解除綁定
  if dk_subagents; then dk_sub_unbind "$1"; return 0; fi
  rm -f "${DK_ROOT:?}/.sessions/${HERDR_PANE_ID:?}"
  herdr agent rename "$HERDR_PANE_ID" --clear >/dev/null 2>&1 || true
}
dk_task_notify() { # TASK_DIR herdr-notification-參數… — 桌面通知；子代理模式的任務不碰 herdr
  local d="$1"; shift
  [ "$(dk_workers_of "$d" 2>/dev/null)" != subagents ] || return 0
  herdr notification show "$@" >/dev/null 2>&1 </dev/null || true
}
dk_worker_close() { # PANE — 子代理沒有窗格要關
  if dk_subagents; then return 0; fi
  herdr pane close "$1" >/dev/null </dev/null
}
dk_sub_tell_leader() { # TASK_DIR 寄件人 內文 — 領導叫不醒，寫進 messages.log，他下次 dk-resume 會看到
  local n; n=$(basename "$1")
  echo "$(dk_now) $2 -> leader-${n#????-??-??-} $3" >> "$1/messages.log"
}

# ── 子代理定義檔（.claude/agents/）─────────────────────────────────────────────
dk_agents_link() { # PROJECT_ROOT — 冪等；回 3＝資料夾是這次才建的（已開著的 Claude Code session 讀不到，要重開）
  local a t d="$1/.claude/agents" new=0
  [ -d "$d" ] || new=1
  mkdir -p "$d"
  for a in dkbo-worker dkbo-reviewer; do
    t="../../.dkbo/agents/$a.md"
    if [ -e "$d/$a.md" ] || [ -L "$d/$a.md" ]; then   # -L：斷掉的連結 -e 看不到，照樣是使用者的東西
      [ "$(readlink "$d/$a.md" 2>/dev/null || true)" = "$t" ] \
        || echo "dk: $d/$a.md 已存在而且不是 dkbo 的連結，沒有動它。子代理模式會用到它的內容；要用 dkbo 的就移走它，再跑 .dkbo/install.sh" >&2
      continue
    fi
    ln -s "$t" "$d/$a.md"
  done
  [ "$new" = 0 ] || return 3
}
dk_sub_teams_warn() { # CMD — agent teams 開著時，帶 name 的 Agent 呼叫可能變成隊友而不是子代理
  case "${CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS:-}" in ""|0|false) return 0;; esac
  echo "$1: 這個 session 開了 agent teams（CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS）：帶 name 的 Agent 呼叫可能變成隊友，續傳訊息與完成通知都不同，dkbo 沒有支援。請人關掉它、重開 claude 再派工" >&2
}
dk_sub_preflight() { # 開任務時講清楚這台／這個專案少了什麼（只提醒）
  local rc=0 cfg="${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json" r k t
  dk_sub_teams_warn dk-task-new
  dk_agents_link "$DK_PROJECT_ROOT" || rc=$?
  [ "$rc" != 3 ] || echo "dk-task-new: 剛建立 .claude/agents/，已開著的 Claude Code session 讀不到新資料夾裡的定義檔：重開 claude 再 dk-resume <任務> --take，否則 Agent 工具會說找不到 dkbo-worker" >&2
  if command -v jq >/dev/null 2>&1; then
    t=$(jq -r --arg p "$DK_PROJECT_ROOT" '.projects[$p].hasTrustDialogAccepted // false' "$cfg" 2>/dev/null) || t=""
    [ "$t" = true ] || echo "dk-task-new: 看不到這個資料夾的 Claude Code 信任紀錄；沒信任（含 claude -p）時員工 guard 不會動，其餘照常" >&2
  fi
  for r in "$DK_ROOT"/roles/*.md; do
    k=$(sed -n 's/^kind:[[:space:]]*//p' "$r" | head -1 | tr -d '[:space:]')
    if [ -n "$k" ] && [ "$k" != claude ]; then
      echo "dk-task-new: 角色 $(basename "$r" .md) 的 kind 是 $k，子代理模式派不了：派工時明寫 --kind claude，或改角色檔" >&2
    fi
  done
}

# ── 派工 ──────────────────────────────────────────────────────────────────────
dk_sub_callname() { # AGENT [next] → 給 Agent／SendMessage 用的名字。重派要換名字：同一個對話裡名字被新的子代理佔走時，
  # SendMessage 會拒絕。派過幾次照 process.md 的 spawn 行數，不另存。
  local n
  n=$(awk -v a="$1" '$2 == "spawn" && $3 == a && $4 ~ /^\(/ {n++} END{print n+0}' "$DK_TASK_DIR/process.md")
  [ "${2:-}" != next ] || n=$((n + 1))
  if [ "$n" -le 1 ]; then echo "$1"; else echo "$1-r$n"; fi
}
dk_sub_prefix() { # AGENT ROLE ISOLATED → dk-msg 的完整前綴（Bash 的環境不跨呼叫，每次都要帶）
  printf 'DK_ROOT=%q DK_PROJECT_ROOT=%q DK_TASK_DIR=%q DK_ROLE=%q DK_AGENT=%q DK_LEADER=%q DK_ISOLATED=%q %q' \
    "$DK_ROOT" "$DK_PROJECT_ROOT" "$DK_TASK_DIR" "$2" "$1" "$(dk_leader_name)" "$3" "$DK_ROOT/bin/dk-msg"
}
dk_sub_prompt() { # AGENT ROLE ISOLATED CWD 首段提示 → 子代理的首段提示檔內容
  local p tree="不要改主樹裡的程式檔。"; p=$(dk_sub_prefix "$1" "$2" "$3")
  # --no-worktree 的任務，工作資料夾就是主樹：再叫他不要改主樹等於叫他不要做事
  if [ "$4" = "$DK_PROJECT_ROOT" ] && [ "${DK_WORKTREE:-}" = "$DK_PROJECT_ROOT" ]; then
    tree="這個任務沒有切 worktree，這裡就是專案主樹，人可能也在用：只改檔案所有權分給你的檔，其他一律不碰。"
  fi
  cat <<E
# 你是 dkbo 員工 $1（角色 $2）

你是領導用 Agent 工具開的子代理，**不是領導**。CLAUDE.md／AGENTS.md 會叫你讀 ENTRY.md、跑 \`dk-whoami\`：不用跑，你沿用領導的環境變數，它會印 leader，那不是你。以這一份為準。

## 先做這一步（報到）
\`\`\`
$p --here
\`\`\`

## 送訊息
Bash 的環境變數與 \`cd\` 都不會留到下一次呼叫，所以**每一次** dk-msg 都要帶整串前綴，一行照抄：
\`\`\`
$p leader "[DONE] 一句結果"
\`\`\`
少了前綴會變成用領導的名義送。角色檔、PROTOCOL 裡寫的 \`dk-msg …\` 一律換成這串；\`\$DK_ROOT\` 就是 \`$DK_ROOT\`。

## 在哪裡工作
每次 Bash 都從領導的資料夾開始。你的工作資料夾是 \`$4\`：指令寫成 \`cd $4 && …\`，讀寫檔用這底下的絕對路徑。$tree

## 跟多窗格不同的地方（PROTOCOL.md「子代理模式」一節）
- 你不能停著等人。要等答覆、等夥伴時：寫好 state（\`status: blocked\` 與 \`blocked_by\`）、送 dk-msg、然後結束這一輪；領導會用 SendMessage 叫醒你，你的對話都還在。
- 給其他員工的訊息由領導轉送，照樣用 dk-msg 送出即可。
- 收尾時 state 與 report 要先寫好，再送 dk-msg，最後用三句以內回覆領導：結果、報告路徑、dk-msg 要你照抄的那一句（有的話）。不要貼程式碼或報告全文。

## 你的工作
$5
E
}
dk_sub_register() { # AGENT GROUP TAB — 登記進 .panes，並清掉這位上一次留下的標記
  local a="$1" b="$DK_TASK_DIR/.blocked" slot x
  mkdir -p "$b"
  ( flock -w 5 9 || true
    slot=$(awk -v t="$3" 'NF>=6 && $5==t && $6+0>m {m=$6+0} END{print m+1}' "$DK_TASK_DIR/.panes"); [ "$3" != 0 ] || slot=0
    echo "$a subagent $(date +%s) $2 $3 $slot" >> "$DK_TASK_DIR/.panes" ) 9>"$b/panes.lock"
  for x in up redispatch late timeout; do rm -f "${b:?}/${a:?}.$x"; done
  printf '%s\n' "${CLAUDE_CODE_SESSION_ID:-}" > "$b/$a.session"
}
dk_sub_call() { # AGENT ROLE CALLNAME MODEL/EFFORT PROMPT_FILE → Agent 工具的參數（領導照抄）
  local t=dkbo-worker; [ "$2" != reviewer ] || t=dkbo-reviewer
  cat <<E
── $1：現在呼叫 Agent 工具，參數照抄（登記好了，但還沒開；腳本開不了子代理）──
name: $3
subagent_type: $t
model: ${4%%/*}
effort: ${4##*/}
description: $1
run_in_background: true
prompt: 你是 dkbo 員工 $1，不是領導。讀 $5 並照做。
── $1 完 ──
E
}
dk_sub_override_warn() { # 這台的環境變數會蓋過派工要求的模型或 effort
  if [ -n "${CLAUDE_CODE_SUBAGENT_MODEL_FORCE:-}" ] || [ -n "${CLAUDE_CODE_EFFORT_LEVEL:-}" ]; then
    echo "dk-spawn: 這台設了 CLAUDE_CODE_SUBAGENT_MODEL_FORCE 或 CLAUDE_CODE_EFFORT_LEVEL，實際的模型或 effort 會被它蓋掉，process.md 記的是要求值" >&2
  fi
}

# ── 收件 ──────────────────────────────────────────────────────────────────────
dk_sub_lost() { # AGENT — 0＝這位是另一個對話開的，SendMessage 接不回
  local s; s=$(cat "$DK_TASK_DIR/.blocked/$1.session" 2>/dev/null) || s=""
  [ -n "$s" ] && [ -n "${CLAUDE_CODE_SESSION_ID:-}" ] && [ "$s" != "$CLAUDE_CODE_SESSION_ID" ]
}
dk_sub_send() { # AGENT 內文 → SendMessage 的參數（領導照抄）
  cat <<E
── 現在呼叫 SendMessage 工具，參數照抄（已記錄，但還沒送）──
to: $(dk_sub_callname "$1")
message: $2
── 完（to 找不到人就改用當初 Agent 工具回傳的 agentId）──
E
}
dk_sub_gap() { # AGENT → 還沒交件的原因；交了就印空的、回 1。結波、關人、聚合都用這一支，不各判各的
  # 登記（.spawn）與最後一次 [TASK]／[BUG]（.redispatch）各留了當時 state 的 cksum。state 還是那一份，就是登記了沒開、
  # 或 dk-msg 之後沒呼叫 SendMessage。看過覺得不用改的人回 [DONE]／[FIXED]，dk-msg 會撤掉快照（round_answered）。
  local b="$DK_TASK_DIR/.blocked" sf="$DK_TASK_DIR/state/${1#"$DK_SHORT"-}.md" cur
  if [ ! -f "$b/$1.up" ]; then echo "還沒報到，多半沒呼叫 Agent 工具（參數在 $b/$1.call）"; return 0; fi
  if ! grep -q '^status: done' "$sf" 2>/dev/null; then echo "state 還不是 done"; return 0; fi
  cur=$(cksum < "$sf")
  if [ -f "$b/$1.redispatch" ] && [ "$(cat "$b/$1.redispatch")" = "$cur" ]; then
    echo "最後一次指派之後 state 沒有動過、也沒回 [DONE]／[FIXED]，多半沒呼叫 SendMessage（內容在 messages.log）"; return 0; fi
  if [ -f "$b/$1.spawn" ] && [ "$(cat "$b/$1.spawn")" = "$cur" ]; then
    echo "登記之後 state 沒有動過、也沒回 [DONE]，那份 done 是以前留下的"; return 0; fi
  return 1
}
dk_sub_gap_note() { # AGENT 原因 → 閘門印的那一行（含怎麼補）
  echo "未交件: $1 — $2。補：真的呼叫一次工具、等他回報；他真的做完只是沒報到，dk-wave-close --accept $1 \"<憑什麼認定>\"；不等他了，dk-wave-close --agent $1"
}
dk_sub_log_gap() { # AGENT — 關人的當下還沒交件就留一行，之後關卡①、結波、結案都認得；.panes 一清就沒有別的證據了
  local why
  if dk_subagents && why=$(dk_sub_gap "$1"); then
    dk_process "not-delivered $1 ($why)"
    echo "$1 沒有交件就關掉了（$why），已記 not-delivered"
    case "$1" in *-reviewer-*) echo "裁定行裡他要寫 skipped (<理由>)，不能算有審過";; esac
  fi
}
dk_sub_accept() { # AGENT 理由 — 子代理真的做完、只是沒報到或沒回報：領導看過成果後代認，記進 process
  local a="$1" why sf="$DK_TASK_DIR/state/${1#"$DK_SHORT"-}.md"
  grep -q "^$a " "$DK_TASK_DIR/.panes" || dk_die "$a 不在名單上（沒派過或已關掉）：重派他，或在裁定行寫 skipped"
  why=$(dk_sub_gap "$a") || { echo "$a 已經交件，不用代認"; return 0; }
  grep -q '^status: done' "$sf" 2>/dev/null || dk_die "$a 的 state（$sf）不是 done，不能代認：用 SendMessage 叫他做完，或 --resume 重派"
  dk_process "accepted $a ($2)"
  : > "$DK_TASK_DIR/.blocked/$a.up"; rm -f "$DK_TASK_DIR/.blocked/${a:?}.spawn" "$DK_TASK_DIR/.blocked/${a:?}.redispatch"
  echo "代認 $a 已交件（原本判定：$why）。這個任務不會自動合併，結案由人看過"
}
dk_sub_review_gaps() { # LABEL 裁定行… → 裁定當成有結果、實際沒交件就被關掉的 reviewer 別名（一行一個）
  # LABEL 是「review 2」「review task」；計畫審查分輪，走 dk_sub_round_gap。spawned 名單會累加，所以只有重新 spawn 過的人才算新的一次；
  # 同一個別名後來被別的 LABEL 用掉（例如整枝評議之後的修復波），就還原成這個 LABEL 原本的結果
  local label="$1" v="$2" al
  dk_subagents || return 0
  awk -v l="$label" -v p="$DK_SHORT-reviewer-" '
    $2 == "spawn" { was[$3] = bad[$3]; bad[$3] = 0; fresh[$3] = 1; next }
    $2 == "not-delivered" { if (on[$3]) bad[$3] = 1; next }
    $2 == "review" && $4 == "spawned" {
      mine = (index($0, $1 " " l " spawned ") == 1)
      for (i = 1; i <= NF; i++) {
        a = $i; sub(/\(.*/, "", a); if (index(a, p) != 1 || !fresh[a]) continue
        fresh[a] = 0; on[a] = mine; if (!mine) bad[a] = was[a]
      }
    }
    END { for (a in bad) if (bad[a]) print substr(a, length(p) + 1) }' "$DK_TASK_DIR/process.md" | sort | while IFS= read -r al; do
      # 裁定根本沒提到他：交代不全由各閘自己擋；提到而且寫 skipped：領導已經說了沒審
      if grep -qE "(^|[[:space:]/])$al:" <<< "$v" && ! grep -qE "(^|[[:space:]/])$al:[[:space:]]*skipped" <<< "$v"; then echo "$al"; fi
    done
}
dk_sub_round_gap() { # DIR ROUND ALIAS — 0＝這位計畫審查員在那一輪沒交件。同一位會續看好幾輪，所以照 round 行分輪，後一輪交了補不了前一輪
  local s; [ "$(dk_workers_of "$1" 2>/dev/null)" = subagents ] || return 1   # dk-metrics --all 會跨任務叫，只看 DIR
  s=$(basename "$1"); s="${s#????-??-??-}"
  awk -v n="$2" -v a="$s-reviewer-$3" '
    $2 == "brief-review" && $3 == "round" { cur = $4 + 0; next }
    cur == n + 0 && $3 == a { if ($2 == "not-delivered") bad = 1; else if ($2 == "spawn") bad = 0 }
    END { exit !bad }' "$1/process.md"
}
dk_sub_auto_gaps() { # → --auto 要退回的原因：有人沒交件就被關、或由領導代認。計畫審查的人（reviewer-pN）歸關卡①管
  # 只有同一波內重派才補得上（重派的又沒交件，關他時會再記一行）。員工與 reviewer 的名字每波重用，
  # 所以結波、開波都是界線：過了界，前一波的缺口就定下來，後面同名的人清不掉。
  awk 'function seal(  x) { for (x in open) { if (open[x]) kept[x] = 1; delete open[x] } }
    $2 == "wave-open" || ($2 == "wave-close" && /agents closed$/) { seal(); next }
    $3 ~ /-reviewer-p[0-9]+$/ { next }
    $2 == "spawn" { open[$3] = 0 } $2 == "not-delivered" { open[$3] = 1 } $2 == "accepted" { acc[$3] = 1 }
    END { seal(); for (x in kept) print x " 沒交件就關掉"; for (x in acc) print x " 由領導代認交件" }' "$DK_TASK_DIR/process.md" | sort
}

# ── 員工之間的訊息：由領導轉送 ────────────────────────────────────────────────
dk_sub_relay_put() { # 寄件人 收件人 內文 — 一則一行。換行與 tab 換成空白（dk-msg 是 200 字以內的一句話），不然讀回來會斷成好幾則
  local t="${3//$'\n'/ }"; t="${t//$'\r'/ }"; t="${t//$'\t'/ }"
  mkdir -p "$DK_TASK_DIR/.blocked"
  ( flock -w 5 9 || true; printf '%s\t%s\t%s\n' "$1" "$2" "$t" >> "$DK_TASK_DIR/.blocked/relay" ) 9>"$DK_TASK_DIR/.blocked/relay.lock"
}
dk_sub_relay_count() { # → 還沒轉送的則數（含上次轉到一半斷掉、留在 relay.now 的）
  local b="$DK_TASK_DIR/.blocked"
  cat "$b/relay.now" "$b/relay" 2>/dev/null | grep -c . || true
}
dk_sub_relay_take() { # 把等轉送的全部收進 relay.now：上次斷掉留下的在前，順序不變
  local b="$DK_TASK_DIR/.blocked"
  ( flock -w 5 9 || true
    cat "$b/relay.now" "$b/relay" 2>/dev/null | grep . > "$b/relay.tmp" || true
    mv "$b/relay.tmp" "$b/relay.now"; rm -f "${b:?}/relay" ) 9>"$b/relay.lock"
}
dk_sub_relay_drop() { # 理由 — 不轉了；原文在 messages.log 的 [RELAY] 行，不會不見
  local n; n=$(dk_sub_relay_count)
  [ "$n" -gt 0 ] || return 0
  rm -f "${DK_TASK_DIR:?}/.blocked/relay" "${DK_TASK_DIR:?}/.blocked/relay.now"
  dk_process "relay-dropped $n ($1)"
  echo "丟掉 $n 則沒轉送的員工訊息，原文在 messages.log 的 [RELAY] 行"
}
dk_sub_aggregate() ( # 取代 dk-watch 的聚合：本波 dev 都交了就記一次 dev-done 並印那一句；沒齊就什麼都不印、回 1
  # 名單是波次表的 dev（待命的除外）加上 .panes 裡的 dev：還沒派的人也算沒齊
  [ -n "${DK_WAVE:-}" ] && [ -f "$DK_TASK_DIR/.panes" ] || return 1
  # shellcheck disable=SC1091
  . "$DK_ROOT/lib/frontmatter.sh"
  # shellcheck disable=SC1091
  . "$DK_ROOT/lib/brief.sh"
  bdir="$DK_TASK_DIR/.blocked"; mark="$bdir/wave-$DK_WAVE.devdone"; devs=""; sums=""; cnt=0; waiting=""
  sb=" $(dk_brief_wave_standby "$DK_TASK_DIR/brief.md" "$DK_WAVE" 2>/dev/null | tr '\n' ' ') "
  mkdir -p "$bdir"
  exec 9>"$bdir/devdone.lock"; flock -w 5 9 || true
  names=$( { dk_brief_wave_members "$DK_TASK_DIR/brief.md" "$DK_WAVE" 2>/dev/null | sed 's/(.*//' | while IFS= read -r m; do
        if [ "$(dk_member_group "$m" 2>/dev/null)" = dev ]; then echo "$m"; fi; done
      awk -v p="$DK_SHORT-" '$4=="dev"{print substr($1, length(p)+1)}' "$DK_TASK_DIR/.panes"; } | sort -u)
  while IFS= read -r m; do
    [ -n "$m" ] || continue
    case "$sb" in *" $m "*) waiting="${waiting:+$waiting, }$m"; continue;; esac
    if ! grep -q "^$DK_SHORT-$m " "$DK_TASK_DIR/.panes" || dk_sub_gap "$DK_SHORT-$m" >/dev/null; then
      rm -f "${mark:?}"; return 1
    fi
    cnt=$((cnt + 1)); devs="${devs:+$devs, }$m"; sums="${sums}state=$m $(cksum < "$DK_TASK_DIR/state/$m.md")"$'\n'
  done <<< "$names"
  [ "$cnt" -gt 0 ] || return 1
  if [ "$(grep '^state=' "$mark" 2>/dev/null)"$'\n' != "$sums" ]; then
    dk_process "dev-done wave $DK_WAVE ($cnt: $devs)${waiting:+ standby: $waiting}"
    printf 'delivered\nat=%s\n%s' "$(date +%s)" "$sums" > "$mark"
  fi
  echo "wave $DK_WAVE dev 全員完成（$cnt 位：$devs${waiting:+；待命 $waiting 不等}）→ dk-review-pack $DK_WAVE"
)
dk_sub_board() { # HINT_FN — dk-resume 的員工段：誰登記了沒開、誰接不回、誰派了沒動
  local a ep g sn b="$DK_TASK_DIR/.blocked" st note min now n why; now=$(date +%s)
  if [ ! -s "$DK_TASK_DIR/.panes" ]; then echo "（無）"; return 0; fi
  while read -r a _ ep g _; do
    [ -n "$a" ] || continue
    sn="${a#"$DK_SHORT"-}"; st=$(sed -n 's/^status: *//p' "$DK_TASK_DIR/state/$sn.md" 2>/dev/null | head -1 || true); note=""
    min=$(( (now - ep) / 60 ))
    if [ ! -f "$b/$a.up" ]; then
      note="⚠ 登記 $min 分鐘還沒報到：多半是還沒呼叫 Agent 工具，參數在 $b/$a.call"
    elif dk_sub_lost "$a"; then
      note="⚠ 前一個對話開的，SendMessage 接不回；還在跑的完成時會通知你，要再派他：$("$1" "$a")"
    elif [ -s "$b/$a.redispatch" ] && [ "$(cat "$b/$a.redispatch")" = "$(cksum < "$DK_TASK_DIR/state/$sn.md" 2>/dev/null || true)" ]; then
      note="⚠ 指派 $min 分鐘了 state 還沒動：SendMessage 真的送了嗎？"
    elif [ "$st" = "done" ] && why=$(dk_sub_gap "$a"); then
      note="⚠ 還不算交件：$why"
    fi
    echo "$a（$g，${st:-還沒有 state}，$min 分鐘）${note:+ $note}"
  done < "$DK_TASK_DIR/.panes"
  n=$(dk_sub_relay_count)
  if [ "$n" -gt 0 ]; then echo "⚠ 有 $n 則員工之間的訊息等你轉送：dk-msg --relay"; fi
}
