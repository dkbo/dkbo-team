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
dk_first_prompt() { # AGENT ROLE TASK_DIR STATE_FILE RESUME BRIEF_FILE REPORT_FILE [UPSTREAM] [HANDOFF] [GROUP] [REPO] [REPO_WT]
  local resume=""; [ "${5:-0}" = 1 ] && resume="你是重新啟動的員工：先讀 $4，從 state 檔續作，不要重做已完成的項目。"
  # 接手與續作是兩件事：續作的人要接著往下做，接手的人要重做，只是不能重走死路。
  [ -z "${9:-}" ] || resume="你是接手的員工（換人原因：${9}）。上一位修過一次沒成功 —— 先讀 $4 與 $7，看它試過什麼、排除了什麼，再讀 \$DK_ROOT/methods/debugging.md，然後自己重新判斷根因。不要照著它的路再走一次。"
  # 上游還沒交差時 worktree 裡是半成品，對它下判定只會產出假結論（見 lib/brief.sh 的
  # dk_brief_wave_upstream）。不擋前置工作，只擋判定。
  local wait_for=""; [ -n "${8:-}" ] && wait_for="本波的 dev 成員是：${8}。在它們的 state 檔（$3/state/<成員>.md）出現 status: done、或它們送來 [DONE] 之前，worktree 裡是半成品 —— 這段時間你只做不依賴它們產出的前置（環境、測試帳號、探測腳本骨架），不要下驗收判定、不要發 [BUG]、不要把中途看到的狀態寫進報告。"
  # reviewer 不寫任何碼、qa 只驗不修：TDD 那句跟它們自己的報告格式（規格合規／
  # Important／Minor，或逐條驗收方式）矛盾，只發給 group: dev。
  local tdd=""; [ "${10:-dev}" = dev ] && tdd="寫程式的順序是：先寫一條會失敗的測試、跑它確認真的失敗、再寫最小實作讓它過；兩次的指令與輸出分別貼進報告的「### 紅」與「### 綠」（沒有測試的波兩節都寫「不適用: <理由>」）。"
  # 多 repo 才有這一句：單 repo 模式下 dk-spawn 傳空字串，任何面向人的輸出都不印 repo 前綴。
  local repo=""
  [ -z "${11:-}" ] || repo="你的 pane 在「${11}」的 worktree（${12:-}）；其他 repo 的 worktree 見切片的「## 倉庫」段，你可以直接在那裡工作；touched 與所有權一律以「${11}:」這樣的 <名>: 前綴開頭。"
  printf '%s' "你是 $1，角色 $2。先讀：$DK_ROOT/roles/$2.md、$DK_ROOT/PROTOCOL.md、$DK_ROOT/PROJECT.md、$6。你的 state 檔是 $4（touched 清單以外 ≤20 行，每完成一個子步驟就覆寫）；報告檔是 $7（不限行數，照 $DK_ROOT/templates/report-employee.md，「## 測試」必填）。只能修改 brief 檔案所有權劃給你的檔案。禁止使用 subagent、禁止自行開 pane。所有訊息用 $DK_ROOT/bin/dk-msg。讀完後建立 state 檔並開始做分給你的項目。$repo${tdd}碰到 bug 或測試紅了，先讀 $DK_ROOT/methods/debugging.md 再動手。送 [DONE] 前 state 與報告都要寫好，然後 dk-msg 交接對象與 leader。$wait_for$resume"
}

# ── 子代理模式（lib/workers.sh）：員工是領導用 Agent 工具派的，dkbo 叫不動它，只能把要領導照抄的
# 工具呼叫印出來。檔案都在 $dir/.workers/（不進版控，結案刪）。
# shellcheck disable=SC2034  # dk-spawn 用
DK_AGENT_MODELS="opus sonnet haiku fable"   # Agent 工具的 model 參數只收這幾個別名
dk_q() { jq -Rrs @json <<< "$1" | sed 's/\\n"$/"/'; }   # 字串 → 帶引號、跳脫好的字面值
dk_sub_prompt() { # PROMPT WRAPPER CWD → 首段提示改成子代理版：pane 的環境變數與固定 cwd 都沒有，要在提示裡說清楚
  local p="$1" w="$2" cwd="$3"
  p=${p//"$DK_ROOT/bin/dk-msg"/"$w dk-msg"}   # 取代字串要加引號：bash 5.2 會展開裡面的 &
  p=${p//"\$DK_ROOT/"/"$DK_ROOT/"}
  p=${p//"你的 pane 在"/"你的工作區在"}
  printf '%s\n' "$p" "" "## 你是子代理（不是 herdr 窗格），多守這幾條" \
    "- 你已經是員工：CLAUDE.md／AGENTS.md 叫你跑的 dk-whoami 不用跑，也不要當領導。" \
    "- 每一次 Bash 都先 \`cd $cwd && …\`：起始資料夾是領導的主樹，cd 不會留到下一次。讀寫專案檔一律用 $cwd/ 開頭的絕對路徑，不要改到主樹（自己的 state 與報告檔除外）。" \
    "- 文件裡的 DK_ROOT 是 $DK_ROOT（你沒有這個環境變數）。文件寫 dk-msg 的地方一律用包裝腳本：\`$w dk-msg <對象> \"[類型] 內文\"\`，它會帶好你的身分。" \
    "- 不得再開子代理（Agent 工具），也不要自己起別的 AI。" \
    "- 訊息不會即時送到：給同事的由領導轉送。要等別人的回覆、等上游做完、或有訊息待轉時，寫好 state 就結束這一輪，最後一則說明在等什麼；領導會叫你回來接著做。" \
    "- 最後一則回覆只寫一兩句結論，細節寫在報告檔。"
}
# shellcheck disable=SC2016  # 單引號裡是寫進包裝腳本的原文，不在這裡展開
dk_sub_wrapper() { # FILE DIR ROLE AGENT ISOLATED — 包裝腳本：帶好這位員工的身分去跑 dk-msg
  {
    echo '#!/usr/bin/env bash'
    echo '# dk-spawn 產生：子代理沒有自己的環境變數，身分由這支帶。用法：<這支> dk-msg <對象> "[類型] 內文"'
    echo '[ "${1:-}" = dk-msg ] || { echo "用法：$0 dk-msg <對象> \"[類型] 內文\"" >&2; exit 2; }'
    echo 'shift; unset DK_CHORE_FILE DK_PROJECT_ROOT DK_MSG_BG'
    printf 'export DK_ROOT=%q DK_TASK_DIR=%q DK_ROLE=%q DK_AGENT=%q DK_LEADER=%q DK_ISOLATED=%q\n' \
      "$DK_ROOT" "$2" "$3" "$4" "$(dk_leader_name)" "$5"
    echo 'exec "$DK_ROOT/bin/dk-msg" "$@"'
  } > "$1"
  chmod +x "$1"
}
dk_sub_type() { # → subagent_type。定義檔不在（或同名但少了防護）就退回 general-purpose 並警告
  local f="$DK_PROJECT_ROOT/.claude/agents/dkbo-worker.md"
  if grep -q '^disallowedTools:.*Agent' "$f" 2>/dev/null && grep -q 'dk-guard' "$f"; then echo dkbo-worker; return 0; fi
  echo "dk-spawn: 警告：沒有 dkbo 的員工定義 $f，改用 general-purpose，少兩層防護：disallowedTools（擋它再開子代理）與 dk-guard（擋危險指令）。跑 .dkbo/install.sh 補上，資料夾剛建立的話要重開 session" >&2
  echo general-purpose
}
dk_sub_agent_call() { # AGENT MODEL EFFORT TYPE PROMPT_FILE
  printf 'Agent(subagent_type="%s", model="%s", effort="%s", description="%s", run_in_background=true, prompt="讀 %s，照它做。")\n' "$4" "$2" "$3" "$1" "$5"
}
dk_sub_stop() { # DIR AGENT [CMD] — 綁過 id 就印要領導照做的 TaskStop；派過卻沒綁就提醒一句
  local id; id=$(dk_worker_id "$1" "$2")
  if [ -z "$id" ]; then
    [ ! -f "$1/.workers/$2.sh" ] || echo "${3:-dk}: $2 沒綁 agent id，印不出 TaskStop：自己確認舊的那位已經停了，免得兩個人同時改一個 worktree"
    return 0
  fi
  printf '%s: 先停掉 %s 的舊子代理：\nTaskStop(task_id="%s")\n' "${3:-dk}" "$2" "$id"
}
dk_sub_send() { # ID TEXT
  printf 'SendMessage(to="%s", message=%s)\n' "$1" "$(dk_q "$2")"
}
# 主樹摘要（AC13）：子代理從主樹起步，忘了 cd 就會改到主樹。第一行是 HEAD，之後每個有變動的檔一行
# `<git 狀態> <cksum><TAB><路徑>`。.dkbo/tasks、decisions.md、.sessions、.worktrees 是 dkbo 自己在寫的，不看。
DK_MAIN_SPEC=(. ':(exclude).dkbo/tasks' ':(exclude).dkbo/decisions.md' ':(exclude).dkbo/.sessions' ':(exclude).worktrees')
dk_main_sums() {
  local e p s t
  t=$(mktemp) || return 1   # 先落暫存檔：<( … ) 裡的失敗看不到，會被當成「沒有變動」
  if ! git -C "$DK_PROJECT_ROOT" rev-parse HEAD 2>/dev/null \
    || ! git -C "$DK_PROJECT_ROOT" --no-optional-locks status --porcelain -z --no-renames --untracked-files=all -- "${DK_MAIN_SPEC[@]}" > "$t" 2>/dev/null; then
    rm -f "$t"; return 1
  fi
  while IFS= read -r -d '' e; do
    p="${e:3}"; s=-
    [ ! -f "$DK_PROJECT_ROOT/$p" ] || s=$(cksum < "$DK_PROJECT_ROOT/$p" 2>/dev/null | tr ' ' :) || s="?"
    printf '%s %s\t%s\n' "${e:0:2}" "$s" "${p//$'\n'/?}"
  done < "$t"
  rm -f "$t"
}
dk_main_changed() { # OLD_SUMS → 跟現在比，變了的檔一行一個（含這段期間 commit 進主樹的）
  local now old moved=""; now=$(dk_main_sums) || return 1
  old=$(head -1 "$1")
  if [ "$old" != "$(head -1 <<< "$now")" ]; then
    moved=$(git -C "$DK_PROJECT_ROOT" -c core.quotePath=false diff --no-renames --name-only "$old" HEAD -- "${DK_MAIN_SPEC[@]}" 2>/dev/null) || return 1
  fi
  {
    diff <(tail -n +2 "$1") <(tail -n +2 <<< "$now") | sed -n 's/^[<>] //p' | cut -f2- || true
    [ -z "$moved" ] || printf '%s\n' "$moved"
  } | LC_ALL=C sort -u
}
