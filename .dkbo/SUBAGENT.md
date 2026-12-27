# 子代理模式（領導讀）

任務的員工有兩種開法，**開任務時決定，之後不能換**：

| | `panes`（預設） | `subagent` |
|---|---|---|
| 員工是什麼 | herdr 窗格裡的獨立 CLI | 你這個 Claude Code session 的子代理（Agent 工具） |
| 需要 herdr | 要 | 從 `dk-task-new` 到 `dk-task-close` 都不用 |
| 支援的工具 | claude、codex、agy | 只有 claude |
| 領導 | `dk-leader --run` 開新 tab 換一位執行領導 | 不換人，目前這個 session 一路做到結案 |
| 守望（逾時、卡審批、額度） | dk-watch 主動推 | 沒有，見下面「沒有守望」 |

怎麼選：`settings.env` 的 `DK_WORKERS` 是新任務的預設（只能寫 `panes` 或 `subagent`，不能放進 `settings.local.env`）；單一任務用 `dk-task-new <short> "<名>" --workers subagent` 臨時改。建立時記進 `.task.env` 的 `DK_TASK_WORKERS`，之後改設定不影響已經開的任務。佇列與 BOSS 派的任務一律多窗格；`dk-chore` 雜務不屬於任務，也照舊用 herdr。

brief、計畫審查、關卡、波、裁定、report、整枝評議、process 紀錄與全部閘門都跟多窗格一樣。不一樣的只有下面這些。已用真的 Agent 工具實跑過兩個小任務到自動合併：一個單波；一個兩波，含返工、同一位 reviewer 複看與整枝評議。`/clear` 後接回、走 PR、待命成員、多 repo 都還沒有實跑過，只有單元測試。

## 派人
`dk-spawn`、`dk-review`、`dk-brief-review` 只做驗證與記錄，然後對每一位印一張派工單：一行說明，下一行是 JSON。**印出派工單時人還沒開工**，你要馬上照單呼叫 Agent 工具：

- `name`、`description`、`subagent_type`、`model`、`effort`、`prompt` 逐欄照填，**`model` 與 `effort` 一定要帶**（這是 dkbo 的明確要求），不自己加交代：要補充的寫進 brief 或 `dk-msg`。
- 開完記下 Agent 工具回的 agent ID（`dk-process "agent-id <員工> <ID>"`）：名字之後可能指到別人，ID 不會。
- **每一波都照新的派工單用 Agent 工具重開一位**，名字跟上一波一樣也是，不要送訊息給上一波那位。同一波裡的返工、複看才用 `dk-msg`。
- 多張派工單可以在同一則訊息裡一起開。開完就結束這個 turn；子代理結束時 Claude Code 會自己叫醒你。不輪詢、不讀它的 transcript。
- `Agent` 工具沒有 `effort` 這一欄，或這個 session 比 `claude --version` 舊：重開 session 再派，不要省略 effort。
- 派工單沒用到（例如工具拒絕）：`dk-wave-close --agent <員工>` 收掉那一筆，或原因排除後用同一張單再開一次。
- 先派 dev；qa 等「dev 全員完成」再派，跟 reviewer 一起。dev 在這之前寄給 qa 的 `[DONE]` 會落盤，派 qa 時寫進它的提示檔。這一波沒有 qa，審查裁定完就可以 `dk-wave-close`。子代理不能停著等人，太早派只會空等。待命成員也是需要時才派。
- 整枝評議裁定後，那位 reviewer 還登記在案：先 `dk-wave-close --agent <reviewer>`，再 `dk-task-close`（含 `--auto`），不然會被擋下。

## 送訊息
`dk-msg <員工> "[TASK] …"` 照舊驗格式、寫 messages.log、算成重新指派，然後印一行 `{"to": …, "message": …}`：馬上用 SendMessage 照填送出。跑完的子代理會帶著原本的 context 接著做，模型與 effort 不變。`dk-brief-review --recheck` 請同一位續看也是這樣。

送出被拒、錯誤說這個名字現在指到別的代理（同一個名字後來又派過）：**照錯誤訊息用 agent ID 重送，不要重派**。沒記下 ID，就在 `~/.claude/projects/<專案>/<session ID>/subagents/` 的 `agent-<ID>.meta.json` 裡找那個名字。用 TaskStop 停掉的，停穩之後送訊息會接著做；只有人自己停掉的（在 `/tasks` 按 `x`）才會拒收，那才要重派。

員工送你的訊息只落盤，它結束時你才會醒：醒來先看 messages.log 或 `dk-resume`。員工之間不能直接送，`dk-resume` 會列「等你轉的訊息」，用 `dk-msg` 轉給對方；qa 給 dev 的 `[BUG]` 已經自動記過返工，轉的時候不要再記 `rework`。例外是寄給還沒派的待命成員的 `[BUG]`：不會自動記，你自己記 `dk-process "rework <波> <成員> qa"`。

## 清過對話或重開之後
- **`/clear` 之後**：對話換新、綁定也沒了，但**背景子代理會繼續跑**，不是跟著消失。先 `dk-resume <任務>` 重綁，再看 `/tasks`：還在跑的用 TaskStop 停掉，才照「員工」段印的指令 `dk-spawn … --resume` 換一位從 state 續作（reviewer 是 `dk-wave-close --agent` 後補派）。不先停，會有兩個人改同一份檔。清掉之後能不能從新對話送訊息給舊的那位，未查證，不要靠它。
- **用 session ID 接回來**（`claude --resume <ID>`）：綁定還在，子代理的紀錄也在，直接 SendMessage。最後一次 compact 之前取的名字會失效，改用 agent ID；用 ID 送過一次，名字就恢復。上一個行程結束時還在跑的子代理不會自己續跑，要送訊息叫它接著做。
- **`claude --continue` 或不帶 ID 的 `--resume`**：`CLAUDE_CODE_SESSION_ID` 可能不是原來那一個，腳本會說沒綁任務。先 `dk-resume <任務>` 重綁，其餘同上一條。
- 新開一個 session：叫不到舊的，照 `/clear` 那一條做。

## 沒有守望
子代理任務沒有 dk-watch：不會有 `[TIMEOUT]`、`[LIMIT]`、`[BLOCKED]`，也不會有人推「dev 全員完成」。替代做法：

- **dev 交齊了沒**：每次被叫醒就跑 `dk-resume`，「員工」段列出每位的 state 與派出多久，最後一行是「dev 還沒交齊：等 …」或「dev 全員完成 → dk-review-pack N」。最後一位交件時 process 會照樣記 `dev-done`。
- **卡審批**：背景子代理要權限時，詢問會浮到你這個 session 並寫明是誰，由人按。
- **撞額度**：領導與員工用同一個帳號，撞到就是一起停。子代理會以 API 錯誤結束，它的最後輸出會寫；額度回來後 SendMessage 請它接著做，叫不到就 `--resume`。
- **太久沒消息**：看 `/tasks`。真的卡住就 TaskStop，再 `dk-spawn … --resume`。人不在、又怕沒人叫醒的長任務，用多窗格。
- **派了卻沒開工**：state 檔跨波共用，上一波的 `status: done` 還留著。`dk-resume` 顯示「派了但還沒交」、`dk-wave-close` 與記 verdict 擋下，就是派工單或 SendMessage 沒送，或那位沒回 `[DONE]`。
- **走 PR（`dk-ship pr`）**：監看的結論只會落盤，**叫不醒你**。`dk-ship pr` 與 `dk-ship pr-watch` 會多印一行「等監看結束的指令」（`while … 監看：在跑 … done`），用背景 Bash 照貼去跑，監看一結束它就結束、你才會醒；醒來看它印的那一行、messages.log 與 `dk-pending list`。無人看管的 session（雲端、`-p`）背景指令有時間上限，`timeout` 開到最大；先被停掉就再跑一次同一行。
- 子代理說自己做完、卻沒有 `status: done` 或報告：照樣不算，`dk-msg` 請它補；結波的閘門看檔不看它的回覆。

## 做不到的（跟多窗格比）
- **員工 guard 沒有接上**：`hooks/dk-guard` 靠啟動 CLI 的旗標接線，子代理跟你同一個行程，帶不上。改由提示檔用文字禁止；仍有獨立 worktree，結波也照樣拿真的 diff 比對所有權。你自己 `settings.json` 的 hook 在子代理裡會生效。`dk-ship` 等指令靠 `DK_AGENT` 認出員工才擋，子代理漏帶身分前綴就會被當成領導，連這層也繞過。
- **權限模式不能分開設**：子代理沿用你的模式。你開 bypass，它們也是 bypass。
- **不得再開子代理只是文字規定**：預設最多可以三層。要硬擋就在 `settings.json` 的 `env` 設 `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` 為 `1`。
- **模型記錄是「要求的」**：process 的 `model` 行記派工單上寫的。`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL` 會蓋過它，`dk-spawn` 偵測到就警告並記 `model-override`；模型不可用時 Claude Code 也可能換別的。實際跑哪個看 `/tasks`。
- **模型只能寫別名** `opus`、`sonnet`、`haiku`（dkbo 目前支援這三個）；effort 要 Claude Code 2.1.292 以上，太舊 `dk-spawn` 會擋。
- **隔離審查較弱**：reviewer 有自己的 context，`dk-msg` 也擋它對別人傳訊，但它跟領導在同一個 session 底下，而且沒有別家模型的第二意見。
- **同時在跑的人數有上限**（`CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`），開太多 Agent 工具會拒絕。
- **開著 agent teams 沒有驗過**：帶 `name` 的呼叫會變成 teammate。先關掉 `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS`。
- 沒有任務 tab、tab 標題與桌面通知；結案方式「自動合併並關 tab」等於「自動合併」。畫面關掉、session 結束，員工就跟著停。
- 員工送領導的 `[QUESTION]`、`[ESCALATE]` 要等它那一輪結束你才看得到。

## 被擋下時怎麼改
| 訊息說的來源 | 改哪裡 |
|---|---|
| 角色檔的 kind | `roles/<角色>.md` 的 `kind: claude` 與三檔，或這次 `dk-spawn … --kind claude` |
| `--kind`、`--kinds` | 改成 `claude`；要兩位 reviewer 就 `--kinds "claude claude"` |
| `DK_REVIEW_KINDS` | `settings.env`（或這台的 `settings.local.env`）改成 `claude`，或這次帶 `--kinds claude` |
| brief 的審查欄 | `kinds: claude`；兩位寫 `kinds: claude claude` |

一定要用 codex 或 agy，就開多窗格任務。
