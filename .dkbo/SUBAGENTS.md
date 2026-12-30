# 子代理模式（`subagents`）

派員工有兩種方式，二選一：

- **多窗格**（`panes`，在 herdr 裡的預設）：每位員工一個 herdr pane。
- **子代理**（`subagents`）：領導用 Claude Code 的 Agent 工具派員工與審查員。全程不需要 herdr。

任務流程是同一套：brief、關卡①、波、審查、結波四道閘、結案。這一篇只寫不一樣的地方。

查證版本：下面講到 Claude Code 行為的部分，2026-12-26 查官方文件並用 2.1.358 實測。官方文件：<https://code.claude.com/docs/en/sub-agents>、<https://code.claude.com/docs/en/hooks>、<https://code.claude.com/docs/en/permission-modes>。整套流程的端到端實跑：2026-12-26 用 2.1.358 跑成。範圍只有單波、一位 dev、沒有 qa 員工，所以 dev 交齊後續傳訊叫 qa 那一步沒在整套實跑裡走到。「停下標記」用到的 hook 欄位另在 2026-12-27 查官方文件（本機 2.1.358），見「已結束的判準」。

## 選擇
- 專案預設：`settings.env` 的 `DK_WORKERS`：`"auto"`（新安裝的預設，在 herdr 裡用 `panes`，不在就用 `subagents`）、`"panes"` 或 `"subagents"`。沒有這個鍵＝`panes`。
- 單一任務改：`dk-task-new <短名> "<顯示名>" --workers panes|subagents|auto`，蓋過專案預設。
- 開任務就凍結：寫進 `.task.env` 的 `DK_TASK_WORKERS`，process 記 `workers <值>`。之後改 `settings.env` 不影響它。舊任務沒有這個鍵＝`panes`。
- 值不合法：exit 1，不留任務資料夾。
- 佇列任務（`dk-queue`）：在 herdr 裡（含 BOSS 派的）固定多窗格，專案預設是 `subagents` 時仍用 `panes`、印一行說明，明寫 `--workers subagents` 則 exit 1；不在 herdr 裡由目前的對話用子代理一題接一題做，見「佇列」。
- 雜務固定多窗格，輕量雜務（`dk-chore … --light`）除外：它照 `DK_WORKERS`，或用 `--workers` 指定，見「輕量雜務」。

## 需求
- 只支援 Claude：角色的 kind 要是 `claude`。
- 在 Claude Code 裡跑（`CLAUDECODE` 是 1），版本 2.1.292 以上（Agent 工具要到這版才有 `effort`）。
- 有 `.claude/agents/dkbo-worker.md`：跑 `.dkbo/install.sh` 產生。它是 symlink，跟 skills 的連結一起提交，別的 clone 與雲端才有（舊版裝的專案會列在 `.gitignore`，要拿掉那一行）。
- 資料夾要先信任。guard 掛在定義檔的 hook 上，沒信任時 hook 靜靜不跑。
- 前三項有缺，`dk-task-new` 就 exit 1 並說怎麼補。資料夾信任它不查。
- herdr 不用裝。`install.sh` 沒看到 herdr 只警告（多窗格、BOSS、一般雜務用不了）。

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

審查也能指定：`dk-review` 與 `dk-brief-review` 都收 `--model M`、`--effort E`（兩種模式都收），process 的 `model` 行記指定值。
- 對名單裡每個 kind 都要合法，有一個不合法就一位都不派。
- 整枝評議沒給 `--model`、`--effort` 也照 `DK_PROFILE`，不另外拉高。
- `dk-brief-review --recheck` 續看同一位時換不了模型：印警告，只用在替補。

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
- `dk-wave-close` 四道閘照舊。`--agent` 只移除名單，腳本停不了子代理：照它印的用 `TaskStop` 自己停掉那位；確定已結束的不印、不用停（判準見下一節）（2026-12-26 用 2.1.358 實測可停：`TaskStop` 收 agentId，執行中的 Bash 也一起停）。
- 起點就紅的測試：員工照常 `status: done` 並在 report 註明，不要停在 blocked；由領導跑 `dk-known-red add` 登記後結波，做法與多窗格一樣（見 `README.md` 的「已知的紅測試」）。
- `dk-wave-open` 會記下主樹的 `git status` 與 HEAD（多 repo 時每個 repo 各一份）。`dk-wave-close` 列出之後多出來或內容變了的檔（記 `main-drift N: …`），以及新 commit 動到的檔（記 `main-commits N: …`），並警告；`.dkbo/tasks/`、`.dkbo/.sessions/` 不算。子代理沒被關在 worktree 裡，看到警告要查是誰改的。
- `dk-brief-review --recheck`：人還在名單上就印續傳訊內容，不在就派替補。
- `dk-watch` 印「子代理模式不用守望」、exit 0，不起背景行程。

## 已結束的判準
腳本看不到子代理還在不在跑，所以要有正面證據。下面兩項都成立才算已結束，`dk-wave-close --agent`／`--force` 與 `dk-spawn --resume`／`--handoff` 就不叫你先 `TaskStop`：

1. **停著**：`.dkbo/.sessions/subagents/<agentId>` 有標記。員工定義檔掛的 `hooks/dk-subagent-mark` 在他停下時寫，之後他再用任何工具就清掉。
2. **這一輪已交件**：state 是這一輪寫的 `status: done`，而且你最後一次用 `dk-msg` 傳話給他之後，他回過 `[DONE]` 或 `[FIXED]`。他還沒交件時你就又傳話（含回答他的問題），之後的 `[DONE]` 分不出是哪一件的，這一位就一直當還在跑，重派才重新算。

任一項查不出就照舊叫你先停：沒記 agent-id、id 是重派前那位的、hook 沒跑（例如資料夾沒信任）、沒有 `jq`、標記壞掉、停下後你又傳話、還有背景工作。

已知還有一個很窄的空窗：他回了 `[DONE]` 但還沒停，你就送下一件，他又補一則 `[DONE]` 才停。這時從你的 `SendMessage` 叫醒他，到他第一次用工具之前，會被當成已結束。所以剛送過下一件就要重派或關掉他時，自己先 `TaskStop`。輕量雜務（`dk-chore`）會記下這種情況，照樣要求先停。

官方文件（2026-12-27 查）寫的與限制：
- 定義檔 frontmatter 的 `Stop` 會轉成 `SubagentStop`；輸入有 `agent_id`、`background_tasks`、`session_crons`。`PreToolUse` 在子代理裡也帶 `agent_id`。
- `background_tasks` 與 `session_crons` 是整個 session 的，分不出是誰開的。所以除了子代理之外，只要有任何背景指令、監看或排程（包括你自己開的），就不留標記，你要照舊先停。這是寧可多停一次。
- 不經 `dk-msg`、直接用 `SendMessage` 續傳時，在他第一次用工具之前看不出又開工了。續傳一律先跑 `dk-msg`。
- 用 `claude -p --agent dkbo-worker` 派的人是主 session，hook 輸入沒有 `agent_id`，不會有標記，一律照舊先停。
- 改過定義檔要開新 session 才確定載入。
- 定義檔要在 session 啟動前就在。2026-12-27 在雲端遇過：`.claude/agents` 是 session 啟動後才由 `install.sh` 建的，Agent 工具一直回 not found，重做連結、換一輪都沒用。把 `install.sh` 放進環境的 setup script，否則開新 session。
- 已用真的 Agent 工具實測（2026-12-27，2.1.358，雲端容器；拋棄式專案，領導是 `claude -p`、auto 權限）：
  - 跑著時，每次 `PreToolUse` 之後都沒有標記。
  - 停下時觸發 `SubagentStop`，有留標記。輸入有 `agent_id`，`session_crons` 是 `[]`，`background_tasks` 只列出他自己（`type` 是 `subagent`、`status` 是 `running`）。
  - `SendMessage` 續傳後，第一次用工具標記就清掉，再停下又留。
  - 子代理收尾會自動呼叫 `SubagentHandback`，它也觸發 `PreToolUse`，不影響結果。
  - 沒實測到：子代理自己開著背景指令就停下。這種情況只有 bats 測過，不留標記。

## 超時提醒
沒有守望，所以改成你跑指令時順便看：你在子代理任務裡跑會載入任務的 `dk-*`（`dk-msg`、`dk-spawn`、`dk-review`、`dk-wave-close`、`dk-resume` 等；`dk-process` 平常不算）時，超過門檻還沒交件的人各印一行到 stderr。
- reviewer 用 `DK_REVIEW_TIMEOUT_MIN`，其他人（含 qa）用 `DK_WAVE_TIMEOUT_MIN`；設 0 就關掉那一種。
- 從最後一次指派（派出，或 `dk-msg` 的 `[TASK]`／`[BUG]`）算起。
- 一次指令只印一次，不影響 stdout 與 exit code。員工自己跑的不印；顧問（如 pm）與沒被指派的待命成員不算。
- 只提醒，不熔斷、不換人。你沒跑指令就不會提醒。

## 輕量雜務
`dk-chore <角色> "<交代>" --light --files "…"` 是「1 位做、1 位審、測試綠才合併」，可以用子代理（`--workers subagents`，或專案的 `DK_WORKERS`），不用 herdr、只收 claude。與任務不同的地方：
- 照印出的參數叫 Agent 工具，派出後記 id：`dk-chore --agent-id <agent 或審查員名> <id>`（不是 `dk-process`）。審查員名是 `<agent>-rv`。
- 送審 `dk-chore --review <agent>`、退修 `dk-chore --fix <agent> "<一句>"`，照印出的 `to` 與內文用 `SendMessage` 送。
- 收尾 `dk-chore-close <agent>`（含 `--abandon`）與 `--handoff` 會動到工作目錄，所以人還沒確定停下就擋：印要 `TaskStop` 的 id、exit 1。停掉後帶 `--stopped` 重跑。
- 你跑 `dk-chore`／`dk-chore-close` 時，超時的人同樣會提醒。

## 權限與 guard
- 領導是 `auto`、`acceptEdits`、`bypassPermissions` 時，子代理跟著用。
- 背景子代理的權限詢問出現在領導這個 session，寫明是哪一位問的。
- 用 `claude -p` 當領導時沒有人答權限詢問，會直接拒絕（`acceptEdits` 下員工連 `bash check.sh` 這類跑測試的指令都被拒）。無人值守用 `auto`。
- `dkbo-worker` 定義檔掛 `hooks/dk-guard`（PreToolUse Bash）。資料夾已信任才會跑；沒信任時靜靜不跑。
- 擋下的指令記進任務的 `guard.log`，帶員工名；查不到名字記 `agent_id`。
- 多窗格員工擋的那些（推送、`reset --hard` 等）子代理一樣擋。
- 子代理另外擋只准人或領導做的事。看 hook 輸入有沒有 `agent_id`，帶不帶環境變數都擋：
  - 全擋：`dk-ship`、`dk-cloud`、`dk-queue`、`dk-task-new`、`dk-task-close`、`dk-wave-open`、`dk-wave-close`、`dk-known-red`、`dk-spawn`、`dk-leader`、`dk-review`、`dk-brief-review`、`dk-verify`、`dk-chore`、`dk-chore-close`、`dk-chore-tidy`。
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
- 同一個 session 裡重派（`--resume`、`--handoff`），**先停掉舊的子代理**再派（`dk-spawn` 與 `dk-wave-close --agent`／`--force` 會印要停的 id，用 `TaskStop`；沒記到 id 就只提醒先停；沒印就是確定已結束，不用停），確認停了才派。不停的話，兩位用同一個身分寫同一份 state。
- 領導對話壓縮不影響子代理的紀錄。

## 佇列
不在 herdr 裡、`DK_WORKERS` 是 `auto` 或 `subagents` 時，`dk-queue` 沒有背景執行器，領導就是說「開始」的那個對話：
1. `dk-queue start "<人的原話>"`，再 `dk-queue next`：它先對帳，再印這一題要怎麼做（還沒開的印 `dk-task-new`，做到一半的印 `dk-resume`）。
2. 在背景跑 `dk-queue watch <短名>`：超過單題時限（預設 6 小時）就結束並叫醒領導；滿 100 分鐘也會結束，請你看一眼再跑一次。
3. 那一題合併、停下或進待決清單後，再跑 `dk-queue next`。退回、逾時就停住整個佇列；停在關卡①等人的只跳過那一題。

- 對話關掉就停。開新的對話跑 `dk-queue resume` 接手，時限從接手重算。同一時間只有一個對話能做，另一個跑 `next` 會被擋。
- `dk-queue` 清單會寫這一題的紀錄幾分鐘沒動、現在有沒有對話在做。
- 對話做到一半的題目，herdr 裡的執行器不能接手，反過來也一樣。
- 雲端的 guard 不擋（資料夾一律當未信任），越界改檔要等結波的所有權檢查才擋得下來。

## 沒有的東西
- 沒有守望：卡審批、額度不會自動通知；逾時只在你跑 `dk-*` 時提醒（見「超時提醒」）。也不會自動熔斷、不會自動換 kind。額度用完要自己看、自己處理。
- 沒有 herdr 時，沒有「`/clear` 後自動補進度」，也沒有對話太長的提醒。
- 沒有 pane 可看，沒有 tab、版面、桌面通知。
- 員工之間不能直接傳訊。
- BOSS、一般雜務固定多窗格；輕量雜務與不在 herdr 裡的佇列可以用子代理。`/dkbo-verify` 也要 herdr。
