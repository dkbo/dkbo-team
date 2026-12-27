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
dk_first_prompt() { # AGENT ROLE TASK_DIR STATE_FILE RESUME BRIEF_FILE REPORT_FILE [UPSTREAM] [HANDOFF] [GROUP] [REPO] [REPO_WT] [CWD]
  if dk_sub_mode "$3"; then dk__first_prompt_sub "$@"; return 0; fi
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
# 子代理版：員工沒有自己的 pane 與 DK_* 環境變數，只能寄給領導，叫醒領導的是它結束這一輪。
# 角色檔、PROTOCOL 與切片是兩種模式共用的，寫的是多窗格的講法，所以在這裡一次講清楚怎麼換算。
dk__first_prompt_sub() { # 參數同 dk_first_prompt
  local msg="$DK_ROOT/bin/dk-msg --as $1 --task $3 leader" cwd="${13:-${12:-$DK_PROJECT_ROOT}}" again="" work="" wait_for="" repo=""
  if [ -n "${9:-}" ]; then again="你是接手的員工（換人原因：${9}）。上一位修過一次沒成功：先讀 $4 與 $7，看它試過什麼、排除了什麼，再讀 $DK_ROOT/methods/debugging.md，然後自己重新判斷根因，不要照著它的路再走一次。"
  elif [ "${5:-0}" = 1 ]; then again="你是重新啟動的員工：先讀 $4，從 state 檔續作，不要重做已完成的項目。"; fi
  # 退回或補派送出之後才發現續不到而重派的：那幾則只在 messages.log，state 還是上一輪的 done
  [ -z "$again" ] || again="${again}再看 $3/messages.log：你（$1）最後一次 [DONE] 或 [FIXED] 之後，寄給你（-> $1）的每一則 [TASK]、[BUG] 都還沒做完，先逐則做完（只問過 [QUESTION] 不算回過），不要因為 state 是 done 就直接交件。"
  if [ "$2" = reviewer ]; then work="你只讀：除了自己的 state 檔與報告檔，不改任何檔、不跑會寫入的指令。"
  else
    work="只能修改 brief 檔案所有權劃給你的檔案。"
    [ "${10:-dev}" != dev ] || work="${work}寫程式的順序是：先寫一條會失敗的測試、跑它確認真的失敗、再寫最小實作讓它過；兩次的指令與輸出分別貼進報告的「### 紅」與「### 綠」（沒有測試的波兩節都寫「不適用: <理由>」）。"
  fi
  [ -z "${8:-}" ] || wait_for="
- 本波的 dev 成員是：${8}。先看它們的 state 檔（$3/state/<成員>.md）：還有人不是 status: done，worktree 裡就是半成品。這時只做不依賴它們產出的前置，不下驗收判定、不發 [BUG]、不把中途看到的狀態寫進報告；前置做完就送 [QUESTION] 說明在等誰，結束這一輪，領導等他們交了會續傳給你。"
  [ -z "${11:-}" ] || repo="這是「${11}」的 worktree，其他 repo 的見切片的「## 倉庫」段；touched 與所有權一律以「${11}:」這樣的 <名>: 前綴開頭。"
  printf '%s' "你是 $1，角色 $2，由領導用 Claude Code 子代理開的員工。先讀：$DK_ROOT/roles/$2.md、$DK_ROOT/PROTOCOL.md、$DK_ROOT/PROJECT.md、$6。${again}
讀完後建立 state 檔 $4（touched 清單以外 ≤20 行，每完成一個子步驟就覆寫），開始做分給你的項目。報告檔是 $7（不限行數；切片有指定格式就照切片，否則照 $DK_ROOT/templates/report-employee.md，「## 測試」必填）。${work}碰到 bug 或測試紅了，先讀 $DK_ROOT/methods/debugging.md 再動手。

上面那些檔是照多窗格寫的，跟下面不同時以下面為準：
- 工作目錄是 ${cwd}。${repo}你的起始目錄不是它，cd 也不會留到下一個指令：一律用絕對路徑、git -C ${cwd}，或同一行 cd ${cwd} && …。
- 你沒有自己的 DK_* 環境變數；檔裡寫的 DK_ROOT 就是 ${DK_ROOT}。不要跑 dk-whoami、dk-process 或其他領導指令，只用 dk-msg。
- 訊息只有一種寫法，只能寄給 leader：
  $msg \"[DONE] <一到三句結果>\"
  類型照 PROTOCOL 換。檔裡叫你用 dk-msg 寄給 qa、dev、夥伴的，一律改寄 leader，內文寫明要轉給誰。
- 訊息只會落盤，叫醒領導的是你結束這一輪。所以要停下來時：先跑上面那一行，再把同一句「[類型] 內文」當成最後一則回覆，然後結束。
- 要問人、要別人改檔、碰到停止條件：送 [QUESTION] 或 [ESCALATE] 給 leader，然後結束這一輪，不要自己決定、也不要空等。領導會續傳給你，收到後先把 state 改回 working 再做。
- 送 [DONE] 前 state（status: done、touched 完整）與報告都要寫好，沒寫好 dk-msg 會退回。${wait_for}
- 不准再開子代理，也不要開 herdr 窗格。
- 這裡沒有 dk-guard 幫你擋危險指令：照 PROTOCOL 的「停止條件」自律，碰到就停手 [ESCALATE]。"
}
