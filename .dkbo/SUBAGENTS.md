# 員工怎麼跑：多窗格或子代理

一個任務的員工與審查員有兩種跑法，開任務時選一次，之後不能換。流程（brief、計畫審查、關卡、派工、波審查、整枝評議、結案、紀錄）兩種一樣。

| | 多窗格 `panes`（預設） | 子代理 `subagents` |
|---|---|---|
| 員工在哪裡 | 一人一個 herdr pane，看得到畫面 | 領導的 Claude Code 用 Agent 工具派，在同一個 session 的背景跑 |
| 要不要 herdr | 要 | 單一任務不用 |
| 支援的 AI | claude、codex、agy | 只有 claude |
| 執行領導 | `dk-leader --run` 另開 tab 起一個 | 就是你現在這個 session |
| 訊息 | 腳本直接送進對方的 pane | 腳本只落紀錄；領導用 SendMessage 送，員工用最後回覆通知 |
| 守望 | 背景常駐：卡審批、額度、閒置、逾時都會推 | 沒有背景守望；跑 dk 指令時才查「全員交齊」與逾時 |
| 佇列、BOSS、雜務 | 支援 | 不支援，照舊走多窗格 |

想要不同廠牌的第二意見、多個任務並跑、或要看著員工做事，用多窗格。沒有 herdr、只有 claude，用子代理。

## 怎麼選
- 專案預設：`.dkbo/settings.env` 的 `DK_WORKERS="panes"` 或 `"subagents"`。沒有這個鍵是 `panes`，打錯字會報錯。
- 開任務時臨時換：`dk-task-new <short> "<顯示名>" --workers subagents`（或 `panes`），蓋過設定檔。
- 選了子代理會在 `.task.env` 寫 `DK_TASK_WORKERS="subagents"`。之後只認這一行：改設定檔、環境變數都不影響，`--gate1 --workers …` 會被拒絕。要換就 `dk-task-close --abandon` 重開。
- 第一次安裝就要用子代理、機器上沒有 herdr：`.dkbo/install.sh --workers subagents`。

用到 claude 以外的 AI 會直接停下，不會跳過或改派：角色檔的 `kind`、`--kind`、`DK_REVIEW_KINDS`、`DK_LEADER_KIND`、brief 審查欄的 `kinds:`、`--kinds`。訊息會說要改哪裡。

選了子代理的專案，`.claude/agents/` 會多兩個 symlink（`dkbo-worker.md`、`dkbo-reviewer.md`，第一次開任務、派工或安裝時接上）。它們要自己進版控：`git add .claude/agents && git commit`。`dk-ws` 建立與更新產品時不管這兩個檔，不替你 commit、也不忽略，沒 commit 就會一直以未追蹤的檔出現在 `git status`。

## 領導怎麼做（跟多窗格不同的地方）
1. **派工**：`dk-spawn`、`dk-review`、`dk-brief-review` 照跑。它登記名單、寫派工檔，然後印出 Agent 工具的參數。**馬上逐項照抄呼叫 Agent**，`name` 不可省（之後靠它送訊息）；沒呼叫就等於沒派。名單上已經有同一位時 `dk-spawn` 會停下、什麼都不改。接不回或要換人（`--resume`、`--handoff`）**先用 TaskStop 停掉舊的**再派，不然兩個人會寫同一個 state 與 worktree。
2. **等人**：子代理在背景跑，派完就結束 turn。它的最後回覆會叫醒你；醒來先讀 `messages.log` 未 ack 的訊息（或 `dk-resume`），以檔案為準，不要只信回覆。
3. **送訊息**：`dk-msg <員工> "[TASK] …"` 之後，照它印的 `to`、`message` 呼叫 SendMessage。名字找不到就用派出時拿到的 agentId。
4. **轉達**：員工之間的 `dk-msg` 也只落紀錄（在 `dk-resume` 的「未處理訊息」）。你要自己轉：把原文當 `dk-msg` 的內文送給對方，再 SendMessage。qa 送的 `[BUG]` 已算進返工，轉達時用 `[TASK] 見 messages.log 的 [BUG]`。
5. **先派 dev、交齊再派 qa**：子代理不能互相等，qa 跟 dev 同時起跑只會先結束，再多叫醒一次。
6. **交棒**：`dk-leader <short> --run` 只切 worktree、跑依賴鉤子，不開 tab、不換 session，跑完接著開波。
7. **收工**：`dk-wave-close` 不會停掉還在跑的子代理；還沒停就先用 TaskStop。整枝評議裁定後要 `dk-wave-close --agent <任務>-reviewer-<x>` 收掉那位審查員，`dk-task-close` 才會放行（多窗格也一樣）。
8. **/clear 或重開 claude 之後**：`dk-resume <任務>` 重新綁定，它會列出還沒交差的人與 `dk-spawn … --resume` 指令。一律照指令重派，新的一位從 state 檔續作。
9. **額度**：沒有守望替你熔斷。撞到額度就停下等恢復；沒有別的 kind 可換。

## 限制
- **沒有自己的身分**：子代理跟領導共用環境變數，所以 `dk-spawn` 替每人產生一支身分指令（`.blocked/sub/<員工>.sh`），派工檔會叫他用。忘了用就會被認成領導；寄給 leader 的訊息會被擋下並說明，但直接跑其他 `dk-*` 指令擋不住。
- **工作目錄是領導的**：每個 Bash 指令都從領導的資料夾開始。派工檔要求每次 `cd` 到 worktree 並用絕對路徑；沒照做而改到主樹的檔，不在 worktree 的 diff 裡，結波與整枝評議前看一眼主樹的 `git status`。
- **審查員唯讀不是完全保證**：Write 與 Edit 在專案與 worktree 裡只准寫還在跑的子代理任務的 `state/`（從目標路徑判斷是哪個任務，symlink 指到別處也擋；分不出是哪一位審查員的檔）；用 Bash 改檔擋不住，靠 `dk-wave-close` 拿真實 diff 比對所有權補足。macOS 的檔案系統預設不分大小寫，guard 用字串比對路徑，大小寫寫得不同時擋不擋得住沒驗到。
- **guard 要信任資料夾才有效**：hook 寫在 agent 定義檔裡，Claude Code 只在你信任這個資料夾後才載入；`claude -p` 會略過。`guard.log` 只記得到員工種類，記不到是哪一位；幾個任務同時在跑、指令裡又看不出屬於哪個時，照擋但不記。
- **權限詢問**出現在你的 session，要你自己按；權限模式跟著主對話。
- **model／effort 會被蓋掉**：環境有 `CLAUDE_CODE_EFFORT_LEVEL` 或 `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` 時，實際跑的跟派工寫的可能不同。`dk-spawn` 會警告並在 process 記 `workers-override`。
- **agent teams 要關掉**：`CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` 開著時，互動 session 裡有 `name` 的子代理會變成 teammate。`dk-spawn` 會警告並記 `workers-override`；設成 `0` 再重開 claude。
- **計時**：`dk-timeline`、`dk-metrics` 照算，但起點是跑 `dk-spawn` 的時間；卡審批、額度的次數沒有守望就不會有。
- 佇列（含 BOSS 派的）靠 herdr 判斷領導還在不在，雜務不屬於任務，兩者都沒有子代理版。設定檔選了 `subagents` 的專案，佇列的規劃領導開任務時會被擋下，要加 `--workers panes`。

## 查證
Claude Code 2.1.358，2026-12-27。「實測」用 `claude -p`；其餘是官方文件的說法。

| 能力 | 結果 | 依據 |
|---|---|---|
| Agent 逐次指定 model、effort | 有效（effort 參數要 2.1.292 以上） | 實測；[sub-agents](https://code.claude.com/docs/en/sub-agents)、[tools-reference](https://code.claude.com/docs/en/tools-reference) |
| 子代理的環境與工作目錄 | 跟領導相同，`cd` 不保留 | 實測 |
| `.claude/agents/` 的定義檔用 symlink | 載得到 | 實測 |
| `disallowedTools` 拿掉 Agent | 有效，不能再開子代理 | 實測 |
| hook 在子代理內擋 Bash、Write | 用 `--agents` 載入時擋得住 | 實測；[hooks](https://code.claude.com/docs/en/hooks) |
| hook 從 `.claude/agents/` 載入 | `-p` 下略過；互動、已信任的資料夾沒驗到 | 實測、sub-agents |
| SendMessage 續用做完的子代理 | 派出時有給 `name` 就能用名字，沒給要用 agentId | 實測 |
| 沒有 herdr 跑完整個任務（計畫審查到自動合併） | 跑得完：兩波、一位 dev，計畫審查、波審查、整枝評議都真的派了 claude 審查員 | 實測（`claude -p`） |
| `/clear` 之後續用舊子代理 | 沒驗到，所以一律重派 | — |
| 主對話的權限模式優先 | 文件說法，沒驗到 | [permission-modes](https://code.claude.com/docs/en/permission-modes) |
| agent teams 開啟時的行為 | 沒驗到；文件說帶 `name` 會變成 teammate，建議關掉 | [agent-teams](https://code.claude.com/docs/en/agent-teams)、sub-agents |
| macOS、互動模式跑完整任務 | 沒驗到 | — |
