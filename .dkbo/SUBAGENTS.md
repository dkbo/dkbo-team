# 子代理模式

員工與審查員改由領導用 Claude Code 的 Agent 工具開，不用 herdr。流程（brief、計畫審查、派工、波審查、整枝評議、結案）與紀錄檔都跟多窗格一樣，plan、run 兩篇照讀；**只有本篇寫到的地方不同**。`dk-resume` 有「員工模式：子代理」那一行才適用。

## 怎麼選
- 專案預設：`settings.env` 的 `DK_WORKERS`（`panes`｜`subagents`；某台主機專用就寫 `settings.local.env`）。
- 只改這一個任務：`dk-task-new <short> "<顯示名>" --workers subagents`（或 `panes`）。開任務時凍結，中途不能改；要換就 `dk-task-close --abandon` 重開。
- 只支援 claude，領導也是：shell 裡沒有 `CLAUDE_CODE_SESSION_ID`（codex、agy、一般終端機）就擋下，人在 herdr 裡也一樣。`DK_REVIEW_KINDS` 有別的 kind 就加 `--review-kinds claude`；角色檔是別的 kind，派工時明寫 `--kind claude`。
- 一律多窗格、沒有子代理模式的：`dk-chore` 雜務、佇列（`dk-queue`）與 BOSS 派的任務。沒有 herdr 又判成「小」的事：人同意就自己改，或開一個級別中的任務。

## 開始之前（每個專案一次）
1. 在專案根目錄開 `claude`（不是子資料夾），信任這個資料夾。沒信任或用 `claude -p` 時員工 guard 不會動。
2. `.dkbo/install.sh` 會把 `dkbo-worker`、`dkbo-reviewer` 連進 `.claude/agents/`。這個資料夾是剛剛才建的話，已開著的 session 讀不到：重開 claude。你自己的同名檔或連結不會被換掉，只提示；那樣派出去的員工用的是你的定義。
3. 不要開 agent teams（`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS`）：帶 `name` 的 Agent 呼叫可能變成隊友，續傳與完成通知都不同，沒有支援也沒測過。`dk-task-new`、`dk-spawn` 看到會警告。
4. 權限詢問會跳到你這個 session，並標明是哪位子代理問的。子代理沿用你的權限模式；想少跳詢問，由人決定要不要換模式，你不要自己改設定。

## 派工
`dk-spawn`、`dk-review`、`dk-brief-review` 登記好之後，每位印一段「現在呼叫 Agent 工具，參數照抄」。
1. **每一段都要真的呼叫一次 Agent 工具**，欄位逐字照抄（`name`、`subagent_type`、`model`、`effort`、`description`、`run_in_background`、`prompt`）。同一批可以在同一個回合一起呼叫。工具沒有某個欄位（`effort` 要 2.1.292 以上）就略過它，記一條 `ruling:`。
2. 腳本只能登記、開不了人。漏開的人 `dk-resume` 會標「還沒報到」，參數留在 `.blocked/<員工>.call`。
3. 先派 dev。**qa 等 dev 全員完成再開**：子代理不能停著等人。
4. 工具說找不到 `dkbo-worker`：照「開始之前」第 2 點重開；趕時間可改用 `general-purpose`，代價是 guard、禁止再開子代理、reviewer 不得改檔都沒了，記 `ruling:`。
5. 呼叫完就結束這個回合，子代理完成或失敗時你會收到通知。不要輪詢，也不要讀子代理的對話檔。

## 收件
- 每位完成的通知只看那幾句；細節讀 `state/` 與 report。通知裡有「dev 全員完成」就往下走 `dk-review-pack N`；沒把握就跑 `dk-resume`，全員交齊時它也印這一句。這取代 `dk-watch`。
- 「有訊息要轉送」：跑 `dk-msg --relay`，照它印的呼叫 SendMessage。員工之間（qa 退 `[BUG]` 給 dev）都經你轉，返工照樣自動記。沒轉完不能結波；真的不用轉了就 `dk-msg --relay --drop "<理由>"`。轉到一半斷掉，再跑一次會接著轉。
- 通知說失敗、撞額度，或結束了但 state 不是 `done`：讀 state 決定用 SendMessage 叫他續做，或 `dk-spawn <角色> [別名] --resume` 重派。claude 額度用完就停下，沒有別的 kind 可換；`dk-kind down claude` 會連多窗格一起擋。
- 報告開頭寫換過模型（`⚠ This agent switched to …`）：`dk-process` 記一行實際用的模型，`model` 紀錄行記的是要求值。

## 怎樣才算交件
沒有窗格可看，所以腳本只認證據：員工**報到過**，而且**登記之後、最後一次 `[TASK]`／`[BUG]` 之後**動過 state 或回過 `[DONE]`／`[FIXED]`（看過覺得不用改，回一則就算）。上一波留下的 `done` 不算。
- `dk-wave-close` 逐位檢查，沒交件就擋，寫明是誰、為什麼、怎麼補。多半是漏了一次 Agent 或 SendMessage：補呼叫就好。
- 他真的做完、只是沒報到或沒回報（例如完成通知到了、state 與報告都對）：看過成果後 `dk-wave-close --accept <員工> "<憑什麼認定>"`。state 要是 `done`；會記 `accepted` 一行，這個任務不會自動合併。
- 不等他了：`dk-wave-close --agent <員工>`。沒交件就關掉會記 `not-delivered`；之後裁定行把這位 reviewer 寫成有審過，關卡①（計畫審查）、結波（波審查）、`dk-task-close`（整枝評議，含 `--auto`）都會擋。缺口照波、照審查輪次算：同一波內重派並交件才補得上，過了結波就留著，`--auto` 會退回等人。補派一位真的審完，或寫 `<別名>: skipped (<理由>)`。

## 叫員工續做（返工、複看、答覆）
`dk-msg <員工> "[BUG] …"` 只記錄並印出 SendMessage 的 `to` 與 `message`，**照抄再呼叫一次 SendMessage 才算送出**。已結束的子代理會帶著原本的對話醒來。`dk-brief-review --recheck` 同理。`dk-msg --ack` 照舊。
要停掉一位：TaskStop，再 `dk-wave-close --agent <員工>`。`--resume`、`--handoff` 重派前，舊的還在跑也先 TaskStop。重派的名字會多 `-r2`，照印出來的用。

## 交棒
關卡①過了，`dk-leader <short> --run` 只切 worktree、記 base，**不開新領導**：目前這個 session 直接接著跑波，不用結束回合。計畫後清過上下文，它會說任務綁在另一個 session：確定那邊沒在跑，就照它印的 `dk-leader <short> --run --take`。它提示 worktree 在專案外面時，請人打 `/add-dir <路徑>`。

## 清上下文、換 session
- `/clear` 或開新 session 之後，任務綁定跟著舊 session，不會自動接上：跑 `dk-resume <short> --take`。不帶 `--take` 只看不接手，`dk-leader --run` 不帶 `--take` 也會擋，另一個 session 還在用時不會被搶走。
- `/clear` 前開的子代理，SendMessage 接不回。還在跑的會跑完，通知送到新的對話；要再派工就照 `dk-resume` 給的 `--resume` 指令重派，state 與 report 都在，他會接著做。
- 所以挑兩波之間清最省事。`claude --resume` 回到同一個 session 就不受影響。

## 跟多窗格比少了什麼
- 沒有守望：審批、額度由 Claude Code 自己通知你；整波逾時、reviewer 逾時沒人提醒，`dk-resume` 看得到等了幾分鐘。
- 沒有窗格可看，也沒有桌面通知、任務 tab 標題與自動補回進度的 `/clear` hook。
- 只有 claude 的意見，沒有第二家模型。
- 員工跟你共用同一份額度、MCP 連線與環境變數；`CLAUDE_CODE_EFFORT_LEVEL`、`CLAUDE_CODE_SUBAGENT_MODEL_FORCE` 會蓋過難度分檔。
- 身分靠首段提示裡的前綴，不是環境變數；guard 會擋沒帶前綴的 `dk-msg`（用 `bash`、`env`、`timeout` 包起來也認得；`eval`、`xargs` 認不出來）。

能力是怎麼查證的、文件出處與測過的版本：`.dkbo/README.md`「子代理模式」。
