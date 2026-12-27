# 子代理模式（`subagents`）

派員工有兩種方式，二選一：

- **多窗格**（`panes`，預設）：每位員工一個 herdr pane。
- **子代理**（`subagents`）：領導用 Claude Code 的 Agent 工具派員工與審查員。全程不需要 herdr。

任務流程是同一套：brief、關卡①、波、審查、結波四道閘、結案。這一篇只寫不一樣的地方。

查證版本：下面講到 Claude Code 行為的部分，2026-12-26 查官方文件並用 2.1.358 實測。官方文件：<https://code.claude.com/docs/en/sub-agents>、<https://code.claude.com/docs/en/hooks>、<https://code.claude.com/docs/en/permission-modes>。整套流程的端到端實跑：2026-12-26 用 2.1.358 跑成。範圍只有單波、一位 dev、沒有 qa 員工，所以 dev 交齊後續傳訊叫 qa 那一步沒在整套實跑裡走到。

## 選擇
- 專案預設：`settings.env` 的 `DK_WORKERS="panes"` 或 `"subagents"`。沒有這個鍵＝`panes`。
- 單一任務改：`dk-task-new <短名> "<顯示名>" --workers panes|subagents`，蓋過專案預設。
- 開任務就凍結：寫進 `.task.env` 的 `DK_TASK_WORKERS`，process 記 `workers <值>`。之後改 `settings.env` 不影響它。舊任務沒有這個鍵＝`panes`。
- 值不合法：exit 1，不留任務資料夾。
- 佇列任務（`dk-queue`，含 BOSS 派的）固定多窗格。專案預設是 `subagents` 時仍用 `panes`、印一行說明；明寫 `--workers subagents` 則 exit 1。雜務也固定多窗格。

## 需求
- 只支援 Claude：角色的 kind 要是 `claude`。
- 在 Claude Code 裡跑（`CLAUDECODE` 是 1），版本 2.1.292 以上（Agent 工具要到這版才有 `effort`）。
- 有 `.claude/agents/dkbo-worker.md`：跑 `.dkbo/install.sh` 產生。它是 symlink，已列進 `.gitignore`，新 clone 要重跑一次。
- 資料夾要先信任。guard 掛在定義檔的 hook 上，沒信任時 hook 靜靜不跑。
- 前三項有缺，`dk-task-new` 就 exit 1 並說怎麼補。資料夾信任它不查。
- herdr 不用裝。`install.sh` 沒看到 herdr 只警告（多窗格、佇列、BOSS、雜務用不了）。

非 claude 的 kind 一律擋下：
- `dk-spawn`：角色檔的 kind 不是 claude，又沒帶 `--kind claude` → exit 1。兩條出路：明寫 `--kind claude`，或另開 `--workers panes` 的任務。明寫 `--kind codex` 也 exit 1。
- `dk-review`、`dk-brief-review`：kind 名單含非 claude → exit 1、一位都不派。用 `--kinds claude`。
- `dk-brief-check`：波次表的成員與審查欄有非 claude 時印 WARN。

## 流程
1. **計畫**（`/dkbo-plan`）：`dk-task-new <短名> "<顯示名>" --workers subagents`，寫 brief，`dk-brief-review --kinds "claude claude"`（要幾位就寫幾次），關卡①，`--gate1`。
2. **交棒**（`/dkbo-run` 第 0 步）：`dk-leader <短名> --run` 照樣切 worktree、跑依賴鉤子、失敗還原。它不開 tab、不起第二個領導，只把任務綁到目前的 session。同一個 session 接著照 run 篇跑。開著波時它會拒絕，換過 session 要綁回任務用 `dk-resume <短名>`。
   - 重跑：已備妥就只重新綁定；上次沒跑完、worktree 不齊就收掉重切、依賴鉤子重跑。
   - 有未 commit 的變更、分支有新 commit、或簽出的不是 `dk/<短名>`：報錯、不刪。
   - 交棒沒跑完的半成品裡有被 gitignore 的檔（`.env`、裝到一半的 `node_modules`）：整個資料夾改名成 `<worktree>.kept-N` 留著、印出路徑，再重切。用不到就自己刪，結案不會自動刪。
   - 回「還在跑」卻沒有在跑的：多半是依賴鉤子留下的常駐程式拿著鎖，照訊息用 `fuser` 找出來。
3. **派工**：`dk-wave-open N`，再逐位 `dk-spawn`（見下節）。
4. **等回報**：背景子代理做完會叫醒領導。每一位做完都叫一次。
5. **審查、結波、結案**：`dk-review-pack`、`dk-review`、`dk-wave-close`、整枝評議、`dk-task-close`，指令與 process 行格式都一樣。

## 派工
腳本叫不動 Agent 工具，所以分兩步：`dk-spawn` 備好一切並印參數，領導照抄去叫 Agent 工具。

`dk-spawn` 做的事：
- 寫派工檔 `briefs/<state 名>.dispatch.md`。身分、要讀的檔、工作目錄、環境變數都在裡面。
- 在 `.panes` 加一列（pane 欄是 `subagent`），記 `spawn` 與 `model` 行。
- stdout 印 `<agent> subagent`；stderr 印 Agent 工具參數。
- 同一位已在名單上時，要加 `--resume` 或 `--handoff` 才能重派。

領導照抄：`subagent_type`＝`dkbo-worker`、`description`、`model`、`effort`、`run_in_background`＝true、`prompt`＝「讀 <派工檔絕對路徑> 並照做」。

派出後工具回一個 agentId，立刻記：`dk-process "agent-id <agent> <id>"`。同一位以最後一條為準。

`dk-review` 與 `dk-brief-review` 一次派多位時，每位各印一段，各叫一次。

`--tier`、`--kind`、`--model`、`--effort`、`--isolated`、`--resume`、`--handoff`、`--report` 照樣有效。

### 模型與 effort
- Agent 工具的 `model` 只收別名：`opus`、`sonnet`、`haiku`、`fable`。
- 每次指定的 `model` 高於定義檔與 `CLAUDE_CODE_SUBAGENT_MODEL`。
- 例外：`CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` 時忽略指定的 model；`CLAUDE_CODE_EFFORT_LEVEL` 蓋掉 effort。
- 所以 process 的 `model` 行記的是指定值。上面兩個變數有設時，`dk-spawn` 警告並記 `model-override <變數名>`。

### 子代理本身
- 沒有名字參數，靠 agentId 認人。
- 子代理和領導共用 session id 與環境變數，不能給個別子代理設環境變數。所以派工檔要它每次跑 `dk-*` 前帶整段 `DK_*`。
- 起始目錄是領導的目錄，Bash 的 `cd` 不會留到下一次呼叫。所以每次指令先 `cd`，檔案用 worktree 絕對路徑。
- 身分以派工檔為準。不帶環境變數跑 `dk-whoami` 會得到 `leader`，不算數。
- 定義檔寫了 `disallowedTools`（含 `Agent`、`Workflow`、`SendMessage`、`EnterWorktree`、`ExitWorktree`），員工不能再開子代理。
- 同時數預設最多 64（記憶體 4 GB 以下 32）。

## 通訊
`dk-msg` 不叫 herdr。

- **員工 → 領導**：格式、長度、dev 的 state 檢查照舊，寫進 `messages.log` 就 exit 0。
- **員工 → 員工**：不行，exit 2。寫給 `leader`，由領導轉。
- **領導 → 員工**：`dk-msg` 照樣寫 log、重新指派，並印出要貼進 `SendMessage` 的 `to`（最後一條 `agent-id`）與內文。`SendMessage` 多半要先用 `ToolSearch` 載入。沒有 `agent-id` 記錄，或重派後還沒記新的：剛派出就先記再送；找不到那個 id 就照它印的 `dk-spawn … --resume` 重派。不在名單上的人送不出（記 `UNDELIVERED`、exit 1）。
- 做完停下的子代理也能續傳訊，記得之前的內容。
- 沒帶身分跑 `dk-msg leader` 會 exit 2，提示帶上派工檔那段環境變數。

### dev 交齊之後
這一波的 dev（待命除外）都交了，`dk-msg` 就記 `dev-done wave N (…)`。波次表裡有、還沒派的 dev 算沒交。同波有在等上游的 qa 時，它會提醒「續傳訊叫 qa 開始」。這行寫進 `messages.log` 與 `process.md`，沒有另外推給領導。qa 不輪詢、不自己醒：**領導要續傳訊叫它**。
dev 的最後一句結果也會帶這個提醒。

## 波與審查
- `dk-wave-close` 四道閘照舊。`--agent` 只移除名單，腳本停不了子代理：照它印的用 `TaskStop` 自己停掉那位（2026-12-26 用 2.1.358 實測可停：`TaskStop` 收 agentId，執行中的 Bash 也一起停）。
- 起點就紅的測試：員工照常 `status: done` 並在 report 註明，不要停在 blocked；由領導跑 `dk-known-red add` 登記後結波，做法與多窗格一樣（見 `README.md` 的「已知的紅測試」）。
- `dk-wave-open` 會記下主樹的 `git status` 與 HEAD（多 repo 時每個 repo 各一份）。`dk-wave-close` 列出之後多出來或內容變了的檔（記 `main-drift N: …`），以及新 commit 動到的檔（記 `main-commits N: …`），並警告；`.dkbo/tasks/`、`.dkbo/.sessions/` 不算。子代理沒被關在 worktree 裡，看到警告要查是誰改的。
- `dk-brief-review --recheck`：人還在名單上就印續傳訊內容，不在就派替補。
- `dk-watch` 印「子代理模式不用守望」、exit 0，不起背景行程。

## 權限與 guard
- 領導是 `auto`、`acceptEdits`、`bypassPermissions` 時，子代理跟著用。
- 背景子代理的權限詢問出現在領導這個 session，寫明是哪一位問的。
- 用 `claude -p` 當領導時沒有人答權限詢問，會直接拒絕（`acceptEdits` 下員工連 `bash check.sh` 這類跑測試的指令都被拒）。無人值守用 `auto`。
- `dkbo-worker` 定義檔掛 `hooks/dk-guard`（PreToolUse Bash）。資料夾已信任才會跑；沒信任時靜靜不跑。
- 擋下的指令記進任務的 `guard.log`，帶員工名；查不到名字記 `agent_id`。
- 多窗格員工擋的那些（推送、`reset --hard` 等）子代理一樣擋。
- 子代理另外擋只准人或領導做的事。看 hook 輸入有沒有 `agent_id`，帶不帶環境變數都擋：
  - 全擋：`dk-ship`、`dk-queue`、`dk-task-new`、`dk-task-close`、`dk-wave-open`、`dk-wave-close`、`dk-known-red`、`dk-spawn`、`dk-leader`、`dk-review`、`dk-brief-review`、`dk-verify`、`dk-chore`、`dk-chore-close`、`dk-chore-tidy`。
  - `dk-pending` 擋 `answer`／`grant`／`drop`；`dk-kind up`／`down`、`dk-title set`／`auto` 擋，查詢照常。
  - `dk-boss` 只准 `status`、`pending`；`dk-ws` 只准不帶參數、`list`、`check`。
  - `dk-msg` 沒在同一條指令給 `DK_AGENT` 也擋。
  - `dk-resume` 只准不帶名字。帶名字會改掉領導的任務綁定，所以擋；guard 沒跑時，帶著派工檔那段 `DK_*` 跑，腳本自己也只看不綁、stderr 印一句。
  - 其他照常，例如 `dk-process`、`dk-review-pack`。
- **殘留風險**：資料夾沒信任時 hook 不跑，上面這層就不在，子代理下得了這些指令（`dk-resume` 還有腳本自己那一層）。派工前先確認資料夾已信任。
- guard 不是安全邊界。已知擋不到：`$( … )` 與子殼 `( … )`、`. <路徑>`、變數當指令、`bash -o pipefail <路徑>` 等；清單寫在 `hooks/dk-guard` 檔頭。

## 換 session 或 /clear
- 續傳訊只在同一個 session 有效。`claude --resume` 接回同一個 session 後仍能續。
- 換成新的 session 就續不了，回 `No transcript found for agent ID`。
- `/clear` 之後官方文件沒寫，一律當成續不了。
- 做法：先 `dk-resume <短名>` 把任務綁回目前的 session，再 `dk-spawn <角色> <別名> --resume` 重派。它從 state 續作。
- 換了 session 還沒 `dk-resume` 就跑 `dk-wave-close` 這類指令，不在 herdr 裡的話會看到 `not running inside herdr`。這不是要你裝 herdr，先 `dk-resume <短名>`。
- 同一個 session 裡重派（`--resume`、`--handoff`），**先停掉舊的子代理**再派（`dk-spawn` 與 `dk-wave-close --agent`／`--force` 會印要停的 id，用 `TaskStop`；沒記到 id 就只提醒先停），確認停了才派。不停的話，兩位用同一個身分寫同一份 state。
- 領導對話壓縮不影響子代理的紀錄。

## 沒有的東西
- 沒有守望：逾時、卡審批、額度不會自動通知，也不會自動熔斷、不會自動換 kind。額度用完要自己看、自己處理。
- 沒有 herdr 時，沒有「`/clear` 後自動補進度」，也沒有對話太長的提醒。
- 沒有 pane 可看，沒有 tab、版面、桌面通知。
- 員工之間不能直接傳訊。
- 佇列、BOSS、雜務固定多窗格。`/dkbo-verify` 也要 herdr。
