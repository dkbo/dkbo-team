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
# 子代理模式的派工單（首段提示）。子代理沒有 DK_* 環境變數、cwd 是主 session 的：路徑一律絕對、不跑 dk-msg。
dk_first_prompt_sub() { # AGENT ROLE TASK_DIR STATE_FILE RESUME BRIEF_FILE REPORT_FILE UPSTREAM HANDOFF GROUP REPO REPO_WT CWD ISOLATED
  local resume=""
  [ "${5:-0}" = 1 ] && resume="你是重新啟動的員工：先讀 $4，從 state 檔續作，不要重做已完成的項目。"
  [ -z "${9:-}" ] || resume="你是接手的員工（換人原因：${9}）。上一位修過一次沒成功 —— 先讀 $4 與 $7，看它試過什麼、排除了什麼，再讀 $DK_ROOT/methods/debugging.md，然後自己重新判斷根因。不要照著它的路再走一次。"
  local wait_for=""; [ -n "${8:-}" ] && wait_for="本波的 dev 成員是：${8}。在它們的 state 檔（$3/state/<成員>.md）出現 status: done 之前，worktree 裡是半成品 —— 只做不依賴它們產出的前置，不要下驗收判定；前置做完還沒好就用 [ESCALATE] 回覆在等誰。"
  local tdd=""; [ "${10:-dev}" = dev ] && tdd="寫程式的順序是：先寫一條會失敗的測試、跑它確認真的失敗、再寫最小實作讓它過；兩次的指令與輸出分別貼進報告的「### 紅」與「### 綠」（沒有測試的波兩節都寫「不適用: <理由>」）。"
  local repo=""
  [ -z "${11:-}" ] || repo="你主要在「${11}」的 worktree（${12:-}）；其他 repo 的 worktree 見切片的「## 倉庫」段；touched 與所有權一律以「${11}:」這樣的 <名>: 前綴開頭。"
  local ro=""; [ "${14:-0}" != 1 ] || ro="你是隔離的審查員，唯讀：除了自己的 state 與報告檔，不改任何檔、不跑會寫入的指令。"
  printf '%s\n' "你是 $1，角色 $2（Claude Code 子代理）。先讀：$DK_ROOT/roles/$2.md、$DK_ROOT/PROTOCOL.md、$DK_ROOT/PROJECT.md、$6。"
  local main_rule="除了下面兩個檔不要改主樹。"
  [ "${DK_WORKTREE:-}" != "$DK_PROJECT_ROOT" ] || main_rule="這個任務沒有另切 worktree，就地做：只改 brief 檔案所有權劃給你的檔案與下面兩個檔。"
  printf '%s\n' "工作目錄：${13}。你的起始目錄不一定是它：讀寫檔案與指令一律用它底下的絕對路徑（指令先 cd 過去），$main_rule$repo"
  printf '%s\n' "你的 state 檔是 $4（touched 清單以外 ≤20 行，每完成一個子步驟就覆寫）；報告檔是 $7（不限行數，照 $DK_ROOT/templates/report-employee.md，「## 測試」必填）。只能修改 brief 檔案所有權劃給你的檔案。$ro"
  printf '%s\n' "你沒有 DK_* 環境變數，文件裡的 \$DK_ROOT 一律指 $DK_ROOT。不要跑 dk-msg 或其他 dk-* 指令：角色檔、PROTOCOL、切片裡要你傳訊息的地方，一律改成寫進最後回覆。禁止再開子代理（不要用 Agent／Task 工具）、禁止自行開 pane。"
  printf '%s\n' "讀完後建立 state 檔並開始做分給你的項目。${tdd}碰到 bug 或測試紅了，先讀 $DK_ROOT/methods/debugging.md 再動手。$wait_for$resume"
  printf '%s\n' "交件：state 與報告都寫好（完成時 status: done），最後回覆一行「[DONE] …」；修完退回的 BUG 回「[FIXED] <一句根因>」；需要決策或做不下去回「[ESCALATE] …」；要 dev 修的問題回「[BUG] <成員> …」（重現步驟寫在 state）。"
}
