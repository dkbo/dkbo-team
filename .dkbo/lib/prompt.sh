# shellcheck shell=bash
# 送首段提示並確認它開始跑。CLI 剛起來時，第一則偶爾會不見：畫面停在空的輸入框、agent 閒著
# （donelatch 波 1）。這時補送一次；只補一次，還是不行就交給呼叫端照舊報失敗。
# 只有 idle 才補：working 是已經收到、只是確認得慢；blocked 是停在權限或信任確認，再送一次等於
# 替人按下去；done 與讀不到狀態時分不出有沒有收到，都不猜。
# --until working：預設的 --wait 是等「這一輪結束」，第一輪超過逾時就會被誤判成提示沒送到。
dk_prompt_start() { # AGENT TEXT
  local st
  herdr agent prompt "$1" "$2" --wait --until working --timeout 15000 >/dev/null && return 0
  st=$(herdr agent get "$1" 2>/dev/null | dk_json '.result.agent.agent_status // empty' 2>/dev/null || true)
  [ "$st" != working ] || return 0
  [ "$st" = idle ] || return 1
  echo "dk: $1 沒確認收到首段提示而且閒著，補送一次" >&2
  herdr agent prompt "$1" "$2" --wait --until working --timeout 15000 >/dev/null
}
dk__prompt_parts() { # 參數同 dk_first_prompt → 設好呼叫端宣告的 resume、wait_for、tdd
  resume=""; [ "${5:-0}" = 1 ] && resume="你是重新啟動的員工：先讀 $4，從 state 檔續作，不要重做已完成的項目。"
  # 接手與續作是兩件事：續作的人要接著往下做，接手的人要重做，只是不能重走死路。
  [ -z "${9:-}" ] || resume="你是接手的員工（換人原因：${9}）。上一位修過一次沒成功 —— 先讀 $4 與 $7，看它試過什麼、排除了什麼，再讀 \$DK_ROOT/methods/debugging.md，然後自己重新判斷根因。不要照著它的路再走一次。"
  # 上游還沒交差時 worktree 裡是半成品，對它下判定只會產出假結論（見 lib/brief.sh 的
  # dk_brief_wave_upstream）。不擋前置工作，只擋判定。
  wait_for=""; [ -n "${8:-}" ] && wait_for="本波的 dev 成員是：${8}。在它們的 state 檔（$3/state/<成員>.md）出現 status: done、或它們送來 [DONE] 之前，worktree 裡是半成品 —— 這段時間你只做不依賴它們產出的前置（環境、測試帳號、探測腳本骨架），不要下驗收判定、不要發 [BUG]、不要把中途看到的狀態寫進報告。"
  # reviewer 不寫任何碼、qa 只驗不修：TDD 那句跟它們自己的報告格式（規格合規／
  # Important／Minor，或逐條驗收方式）矛盾，只發給 group: dev。
  tdd=""; [ "${10:-dev}" = dev ] && tdd="寫程式的順序是：先寫一條會失敗的測試、跑它確認真的失敗、再寫最小實作讓它過；兩次的指令與輸出分別貼進報告的「### 紅」與「### 綠」（沒有測試的波兩節都寫「不適用: <理由>」）。"
  return 0
}
dk_first_prompt() { # AGENT ROLE TASK_DIR STATE_FILE RESUME BRIEF_FILE REPORT_FILE [UPSTREAM] [HANDOFF] [GROUP] [REPO] [REPO_WT]
  local resume wait_for tdd; dk__prompt_parts "$@"
  # 多 repo 才有這一句：單 repo 模式下 dk-spawn 傳空字串，任何面向人的輸出都不印 repo 前綴。
  local repo=""
  [ -z "${11:-}" ] || repo="你的 pane 在「${11}」的 worktree（${12:-}）；其他 repo 的 worktree 見切片的「## 倉庫」段，你可以直接在那裡工作；touched 與所有權一律以「${11}:」這樣的 <名>: 前綴開頭。"
  printf '%s' "你是 $1，角色 $2。先讀：$DK_ROOT/roles/$2.md、$DK_ROOT/PROTOCOL.md、$DK_ROOT/PROJECT.md、$6。你的 state 檔是 $4（touched 清單以外 ≤20 行，每完成一個子步驟就覆寫）；報告檔是 $7（不限行數，照 $DK_ROOT/templates/report-employee.md，「## 測試」必填）。只能修改 brief 檔案所有權劃給你的檔案。禁止使用 subagent、禁止自行開 pane。所有訊息用 $DK_ROOT/bin/dk-msg。讀完後建立 state 檔並開始做分給你的項目。$repo${tdd}碰到 bug 或測試紅了，先讀 $DK_ROOT/methods/debugging.md 再動手。送 [DONE] 前 state 與報告都要寫好，然後 dk-msg 交接對象與 leader。$wait_for$resume"
}

# ---- 子代理模式（DK_TASK_STAFF=subagent）----
dk_staff_member() { # TASK_DIR NAME → .panes 裡的全名（NAME 可以是短名）；不在就印原名、回 1
  local n
  for n in "$2" "${DK_SHORT:-}-$2"; do
    if awk -v n="$n" '$1==n{f=1} END{exit !f}' "$1/.panes" 2>/dev/null; then echo "$n"; return 0; fi
  done
  echo "$2"; return 1
}
dk_staff_pending() { # TASK_DIR AGENT → 本波領導送他的訊息與同事送他的 [BUG]，他還沒回過的，一行一則
  # 回過＝之後他對領導的 [DONE]，或對任何人的 [FIXED]。領導照原文轉送同事的 [BUG] 只算一則。
  local since=""
  [ -f "$1/messages.log" ] || return 0
  [ -z "${DK_WAVE:-}" ] || since=$(dk_ts_pick "$1/process.md" wave-open "$DK_WAVE")
  awk -v a="$2" -v l="$(dk_leader_name)" -v since="$since" '
    $1 < since { next }
    $2 == a && ($5 == "[FIXED]" || ($4 == l && $5 == "[DONE]")) { out = ""; split("", seen) }
    $4 == a && ($5 == "[BUG]" || ($2 == l && $5 ~ /^\[(TASK|ANSWER|DECISION)\]$/)) {
      s = $0; sub(/^[^ ]+ [^ ]+ -> [^ ]+ /, "", s)
      if (!(s in seen)) { seen[s] = 1; out = out "- " s "\n" }
    }
    END { printf "%s", out }' "$1/messages.log"
}
dk_staff_unanswered() { # TASK_DIR AGENT STATE → 0＝state 還是派工或退回當下的內容，他也沒回過（回過的話 dk-msg 會刪快照）
  local s cur; cur=$(cksum < "$3")
  for s in "$1/.blocked/$2.spawn" "$1/.blocked/$2.redispatch"; do
    if [ -f "$s" ] && [ "$(cat "$s")" = "$cur" ]; then return 0; fi
  done
  return 1
}
dk_staff_ticket() { # 前 12 個參數同 dk_first_prompt（第 12 個是工作目錄），第 13 個 ISOLATED → 派工單全文
  # 子代理的 shell 沒有 DK_*，每次 Bash 的目錄與變數也不留存，所以路徑與前綴全部寫死在這裡。
  local resume wait_for tdd msg wt="${12}" qd qr pending=""; dk__prompt_parts "$@"
  # shellcheck disable=SC2016  # 找的就是字面的 $DK_ROOT
  resume=${resume//'$DK_ROOT'/"$DK_ROOT"}   # 路徑可能有 &：替換值要加引號，外面不加（bash 3.2 會留下引號）
  if [ "${5:-0}" = 1 ]; then pending=$(dk_staff_pending "$3" "$1"); fi
  if [ -n "$pending" ]; then
    [ -n "${9:-}" ] || resume="你是重新啟動的員工：先讀 $4 接著做。"
    resume="$resume「還沒處理的訊息」那一節還沒有人做，state 寫 done 也一樣：先把 state 改成 \`status: working\`，做完再交。"
  fi
  qd=$(printf '%q' "$3"); qr=$(printf '%q' "$DK_ROOT/bin/dk-msg"); msg="DK_TASK_DIR=$qd $qr --as $1"
  cat <<T
# 派工單：$1（角色 $2，波 ${DK_WAVE:--}）
你是 dkbo 員工 $1，不是領導。角色檔、PROTOCOL、切片的寫法跟這份不同時，以這份為準。

## 開始前
- 工作目錄：$wt
  每次 Bash 都先 \`cd $(printf '%q' "$wt")\`（目錄不會留到下一次），讀寫檔案用絕對路徑。
- 依序讀：
  - $DK_ROOT/roles/$2.md
  - $DK_ROOT/PROTOCOL.md
  - $DK_ROOT/PROJECT.md
  - $6（你的切片）
- 任務目錄：$3（訊息裡的相對路徑從這裡算）
- state 檔：$4（touched 清單以外 ≤20 行，每完成一個子步驟就覆寫）
- 報告檔：$7（照 $DK_ROOT/templates/report-employee.md，切片另有格式就照切片；「## 測試」必填）
- 文件裡的 \`\$DK_ROOT\` 都是 $DK_ROOT，你的 shell 沒有這個變數。
T
  [ -z "${11:-}" ] || cat <<T
- 你在「${11}」這個 repo；其他 repo 的 worktree 見切片的「## 倉庫」段。touched 與所有權一律以「${11}:」這樣的 <名>: 前綴開頭。
T
  cat <<T

## 規則
- dkbo 的 \`dk-*\` 只准跑下面的 dk-msg，其他一律不跑（dk-pending、dk-ship、dk-queue、dk-resume、dk-wave-close、dk-task-close…）：那是領導或人用的，腳本認不出你是員工，不會替你擋。
- 不跑 dk-whoami，不照 CLAUDE.md／AGENTS.md 的 dkbo 入口走：你的身分就是上面那一行。
- 不開子代理、不開 pane、不啟動其他 agent。
- 只改切片所有權劃給你的檔案，不改 $DK_ROOT 底下的程式與規則檔。
- 這裡沒有 guard 替你擋危險指令：PROTOCOL 的停止條件自己守。
- 碰到 bug 或測試紅了，先讀 $DK_ROOT/methods/debugging.md 再動手。
T
  [ -z "$tdd" ] || printf -- '- %s\n' "$tdd"
  [ -z "$wait_for" ] || printf -- '- %s\n' "$wait_for"
  [ -z "$resume" ] || printf -- '- %s\n' "$resume"
  [ -z "$pending" ] || printf '\n## 還沒處理的訊息\n領導或同事送給上一位、還沒有人回的，依序做完：\n%s\n' "$pending"
  cat <<T

## 傳訊息
一律用下面的完整指令，取代角色檔、PROTOCOL、切片裡的 \`dk-msg …\`。前綴每次都要帶：

    $msg leader "[DONE] <一句結果>"

T
  if [ "${13:-0}" = 1 ]; then echo '- 你是隔離的，只能傳給 leader。'
  else cat <<T
- 對其他員工把 leader 換成他的名字，例：\`$msg <員工> "[QUESTION] …"\`。只會記錄下來，由領導轉給他。
T
  fi
  cat <<T
- 沒有人會在你做到一半時叫你。要等別人、要決策（[QUESTION]、[ESCALATE]）就寫好 state、送出訊息，在最後回覆說在等什麼，然後結束；領導會再叫你續做。

## 收工
1. 報告寫好，state 寫 \`status: done\`。
2. 跑上面的 [DONE]；是修領導轉來的 [BUG] 就送 "[FIXED] <一句根因>"。
3. 最後回覆三行以內：做了什麼、測試結果、疑慮。細節留在報告。
T
}
dk_staff_card() { # AGENT MODEL/EFFORT TICKET → 領導開人要填的 Agent 參數
  cat <<T
dk-spawn: 用 Agent 工具開 $1，參數照填：
  subagent_type: general-purpose
  description: $1
  model: ${2%%/*}
  effort: ${2##*/}
  prompt: 你是 dkbo 員工 $1，不是領導，不跑 dk-whoami。先讀 $3，全部照它做。
（effort 要 Claude Code 2.1.292 以上才有；沒有這個參數就不帶）
開好後記下它的 id：$DK_ROOT/bin/dk-spawn --started $1 <agentId>
T
}
dk_staff_env_override() { # AGENT MODEL/EFFORT — 環境變數會蓋掉指定的值時，警告並記 process
  local m="${2%%/*}" e="${2##*/}" v
  v="${CLAUDE_CODE_EFFORT_LEVEL:-}"
  if [ -n "$v" ] && [ "$v" != "$e" ]; then
    echo "dk-spawn: 警告：CLAUDE_CODE_EFFORT_LEVEL=$v 會蓋掉 $1 的 effort $e" >&2
    dk_process "env-override $1 effort $e -> $v"
  fi
  v="${CLAUDE_CODE_SUBAGENT_MODEL:-?}"
  if [ "${CLAUDE_CODE_SUBAGENT_MODEL_FORCE:-}" = 1 ] && [ "$v" != "$m" ]; then
    echo "dk-spawn: 警告：CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1 會蓋掉 $1 的 model $m（CLAUDE_CODE_SUBAGENT_MODEL=$v）" >&2
    dk_process "env-override $1 model $m -> $v"
  fi
}
dk_staff_actual() { # TASK_DIR AGENT ID [final] — 從子代理紀錄讀實際的 model／effort，每次派工記一行；final 才記 unknown
  local f got=""
  awk -v a="$2" '$2=="spawn" && $3==a {r=0} $2=="model-actual" && $3==a {r=1} END{exit !r}' "$1/process.md" && return 0
  for f in "${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}"/projects/*/*/subagents/"agent-$3.jsonl"; do
    [ -f "$f" ] || continue
    # 還在寫的檔最後一行可能不完整，jq 會報錯，前面讀到的照用
    got=$(jq -r 'select(.type=="assistant") | (.message.model // empty) as $m | select($m != "<synthetic>") | "\($m)/\(.effort // "unknown")"' "$f" 2>/dev/null | tail -1 || true)
    [ -z "$got" ] || break
  done
  [ -n "$got" ] || [ "${4:-}" != final ] || got=unknown
  [ -z "$got" ] || dk_process "model-actual $2 $got"
}
