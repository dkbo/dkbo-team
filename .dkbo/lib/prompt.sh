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
# 首段提示（多窗格）與派工檔（子代理）的共同內容：同一組參數算出 P_* 幾段，兩邊各自拼。改措辭改這裡。
# shellcheck disable=SC2034  # P_* 由下面兩支讀
dk__prompt_parts() { # pane|subagent，其餘同 dk_first_prompt
  local mode="$1" or_done="、或它們送來 [DONE] " home="你的 pane 在"; shift
  [ "$mode" = pane ] || { or_done=" "; home="你的工作目錄是"; }
  P_READ="$DK_ROOT/roles/$2.md、$DK_ROOT/PROTOCOL.md、$DK_ROOT/PROJECT.md、$6"
  P_FILES="你的 state 檔是 $4（touched 清單以外 ≤20 行，每完成一個子步驟就覆寫）；報告檔是 $7（不限行數，照 $DK_ROOT/templates/report-employee.md，「## 測試」必填）。只能修改 brief 檔案所有權劃給你的檔案。"
  P_START="讀完後建立 state 檔並開始做分給你的項目。"
  P_DEBUG="碰到 bug 或測試紅了，先讀 $DK_ROOT/methods/debugging.md 再動手。"
  P_RESUME=""; [ "${5:-0}" = 1 ] && P_RESUME="你是重新啟動的員工：先讀 $4，從 state 檔續作，不要重做已完成的項目。"
  # 接手與續作是兩件事：續作的人要接著往下做，接手的人要重做，只是不能重走死路。
  [ -z "${9:-}" ] || P_RESUME="你是接手的員工（換人原因：${9}）。上一位修過一次沒成功 —— 先讀 $4 與 $7，看它試過什麼、排除了什麼，再讀 \$DK_ROOT/methods/debugging.md，然後自己重新判斷根因。不要照著它的路再走一次。"
  # 上游還沒交差時 worktree 裡是半成品，對它下判定只會產出假結論（見 lib/brief.sh 的
  # dk_brief_wave_upstream）。不擋前置工作，只擋判定。
  P_WAIT=""; [ -n "${8:-}" ] && P_WAIT="本波的 dev 成員是：${8}。在它們的 state 檔（$3/state/<成員>.md）出現 status: done${or_done}之前，worktree 裡是半成品 —— 這段時間你只做不依賴它們產出的前置（環境、測試帳號、探測腳本骨架），不要下驗收判定、不要發 [BUG]、不要把中途看到的狀態寫進報告。"
  # reviewer 不寫任何碼、qa 只驗不修：TDD 那句跟它們自己的報告格式（規格合規／
  # Important／Minor，或逐條驗收方式）矛盾，只發給 group: dev。
  P_TDD=""; [ "${10:-dev}" = dev ] && P_TDD="寫程式的順序是：先寫一條會失敗的測試、跑它確認真的失敗、再寫最小實作讓它過；兩次的指令與輸出分別貼進報告的「### 紅」與「### 綠」（沒有測試的波兩節都寫「不適用: <理由>」）。"
  # 多 repo 才有這一句：單 repo 模式下 dk-spawn 傳空字串，任何面向人的輸出都不印 repo 前綴。
  P_REPO=""
  [ -z "${11:-}" ] || P_REPO="$home「${11}」的 worktree（${12:-}）；其他 repo 的 worktree 見切片的「## 倉庫」段，你可以直接在那裡工作；touched 與所有權一律以「${11}:」這樣的 <名>: 前綴開頭。"
}
dk_first_prompt() { # AGENT ROLE TASK_DIR STATE_FILE RESUME BRIEF_FILE REPORT_FILE [UPSTREAM] [HANDOFF] [GROUP] [REPO] [REPO_WT]
  dk__prompt_parts pane "$@"
  printf '%s' "你是 $1，角色 $2。先讀：$P_READ。${P_FILES}禁止使用 subagent、禁止自行開 pane。所有訊息用 $DK_ROOT/bin/dk-msg。$P_START$P_REPO${P_TDD}${P_DEBUG}送 [DONE] 前 state 與報告都要寫好，然後 dk-msg 交接對象與 leader。$P_WAIT$P_RESUME"
}
dk__sq() { local q="'"; printf "'%s'" "${1//$q/$q\\$q$q}"; }   # 單引號包起來，貼進 shell 還是原字串
dk_dispatch_prompt() { # CWD ISOLATED LEADER，其餘同 dk_first_prompt → 派工檔全文（子代理模式）
  local cwd="$1" iso="$2" leader="$3"; shift 3
  dk__prompt_parts subagent "$@"
  cat <<P
# 派工檔：$1

你是 $1，角色 $2，dkbo 的員工，不是領導。身分以這份檔為準：不帶下面那段環境變數跑 dk-whoami 會得到 leader，不算數。
${P_RESUME:+
$P_RESUME
}
## 先讀
$P_READ。
這些檔裡寫的 \$DK_ROOT 是 $DK_ROOT，\$DK_TASK_DIR 是 $3。
角色檔與 PROTOCOL 裡寫直接傳給別的員工、或等別人傳訊來的地方，照下面「傳訊」段改。

## 工作目錄
\`\`\`bash
cd $(dk__sq "$cwd")
\`\`\`
- 每次 Bash 都先跑上面這行：你的起始目錄是領導的目錄，cd 不會留到下一次呼叫。
- 讀寫檔案一律用這個目錄底下的絕對路徑。
- 主樹（$DK_PROJECT_ROOT）的業務檔不得改；你在主樹只寫自己的 state、報告與角色檔要你寫的紀錄。
${P_REPO:+- $P_REPO
}
## 每次跑 dk-* 指令前先帶這段（同一次 Bash 裡；環境變數不會留到下一次）
\`\`\`bash
export DK_ROOT=$(dk__sq "$DK_ROOT") DK_TASK_DIR=$(dk__sq "$3") DK_ROLE=$(dk__sq "$2") DK_AGENT=$(dk__sq "$1") DK_LEADER=$(dk__sq "$leader") DK_ISOLATED=$(dk__sq "$iso")
\`\`\`
指令在 $DK_ROOT/bin/，例：\`"\$DK_ROOT/bin/dk-msg" leader "[ESCALATE] …"\`。跑專案測試時不要帶這段，免得測試讀到真的任務。

## 做什麼
$P_FILES$P_START$P_TDD$P_DEBUG
- 不得再開子代理。

## 傳訊
- 所有訊息用 dk-msg，一律傳給 leader；要給伙伴的話也寫給 leader，請他轉。直接傳給別的員工會被擋下。
- 別人的回覆只會由領導續傳訊給你：要等人回覆時，先寫 state 再結束，不要停著輪詢。
${P_WAIT:+- ${P_WAIT}前置做完、上游還沒交就寫 state 後結束，等領導續傳訊（status 不要寫 done，不要輪詢）。
}
## 結束
做完、卡住或要升報時，照這個順序：先寫好 state 與報告（state 裡的 status 要對），再 dk-msg leader，最後回一句結果就結束。
P
  [ "${10:-dev}" != dev ] || echo "dk-msg 要是印出「續傳訊叫 … 開始」，把那一句原樣放進最後的一句結果，領導靠它叫醒 qa。"
}
