# 子代理模式

員工有兩種開法。預設是 herdr 多窗格，一位員工一個 pane。另一種是子代理：領導用 Claude Code 內建的 Agent 工具開員工與 reviewer，不需要 herdr。流程、關卡、審查、結波的四道閘與任務紀錄都一樣，不同的只有「怎麼開人、怎麼傳話」。

`LEADER.md` 與 `skills/` 各篇是照多窗格寫的。任務是子代理模式時，派工、傳訊、守望、窗格這幾件事改照本篇，其餘照舊。

## 怎麼選

- 整個專案：`settings.env` 的 `DK_WORKERS`，`panes`（預設）或 `subagents`。沒有這個鍵＝`panes`。
- 單一任務：`dk-task-new <短名> "<顯示名>" --workers panes|subagents`，蓋過專案設定。
- 建立任務時就凍結進 `.task.env` 的 `DK_TASK_WORKERS`，process 記一行 `workers <值>`。之後不能改，要換就放棄這個任務、重開一個。改 `settings.env` 只影響之後的新任務；沒有這個鍵的舊任務一律是多窗格。
- `DK_WORKERS` 是專案的規矩，寫在 `settings.local.env` 不算數。

子代理模式要兩件事，缺一項 `dk-task-new` 就停下：

- `DK_LEADER_KIND` 是 `claude`。
- 任務有東西可以綁。在 herdr 裡綁 pane；不在 herdr 裡才需要 `CLAUDE_CODE_SESSION_ID`，Claude Code 的 session 會自己帶。在 herdr 裡沒有它只警告：你可能不在 Claude Code 裡，那就開不了子代理。

## 差別

| | 多窗格 | 子代理 |
|---|---|---|
| herdr | 要在 herdr 裡 | 不需要，在 herdr 裡用也行 |
| 員工的 kind | claude、codex、agy | 只有 claude |
| 派工 | `dk-spawn` 直接開 pane | `dk-spawn` 只寫派工單，你用 Agent 工具照單開 |
| 交棒 | 開新 tab、起執行領導 | 同一個 session 接著跑，只切 worktree |
| 送訊給員工 | `dk-msg` 送到 pane | `dk-msg` 記錄並印出整句，你用 SendMessage 送 |
| 叫醒領導 | dev 全員完成才叫一次 | 每一位做完都叫一次 |
| 員工互傳 | 可以 | 不行，一律由領導轉 |
| 守望、逾時、額度熔斷 | `dk-watch` 自動 | 沒有 |
| 擋危險指令 | claude 員工有 dk-guard | 沒有，靠員工自律 |
| 權限詢問 | 出現在員工的 pane | 出現在領導的 session |
| 結波收人 | 關 pane，人就停了 | 只收紀錄，人要自己用 TaskStop 停 |
| 清對話之後 | 員工還在，照舊傳訊 | 照 `dk-resume` 逐位印的做 |

## 走一遍

所有 `dk-*` 都在 `.dkbo/bin/`。員工的 agent 名是 `<短名>-<成員>`，例如 `login-backend`。

1. **開任務**：`dk-task-new <短名> "<顯示名>" --workers subagents`，寫 `request.md` 與 `brief.md`，跑 `dk-brief-check`。
2. **計畫審查**：`dk-brief-review`。它替每位 reviewer 寫好派工單，照第 6、7 步開人與登記。要複看就 `dk-brief-review --recheck`，它會印出要送的話，照第 9 步送。審查過了再逐位 `dk-wave-close --agent <agent>`。
3. **關卡①**：給人確認，人點頭後 `dk-task-new <短名> --gate1`。
4. **交棒**：人叫 `/dkbo-run` 之後跑 `dk-leader <短名> --run`。它切 worktree、跑依賴鉤子，不開 tab、不起新領導，你就是執行領導：**同一個 session 接著跑，不用結束 turn**。它不收 `--kind`、`--model`、`--effort`。依賴還在安裝時不要再跑一次：它分不出還在跑和中斷了，會停下來要你先確認。
5. **開波**：`dk-wave-open N`。
6. **派工**：對每位 dev 跑 `dk-spawn <角色> [別名]`，參數跟多窗格相同。它寫出派工單 `briefs/<成員>.agent.json`，再用 Agent 工具照單的每個欄位開人。**`prompt` 一字不改整段貼進去**，不摘要、不補充：員工怎麼傳訊、在哪個目錄工作都寫在裡面。Agent 工具沒有 `effort` 參數就略過那一欄，並記 `dk-process "effort-unapplied <agent>: <原因>"`。
7. **登記**：開好馬上登記 agentId：`dk-spawn --agent-id <agent> <agentId>`。沒登記就送不了訊息，本波成員沒登記，結波也會被擋。
8. **收件**：員工先用 `dk-msg` 把 `[DONE]` 寫進 `messages.log`，再把同一句當成最後一則回覆並結束，Claude Code 就會通知你。每一位都會通知一次；本波 dev 全員交件時 process 會多一行 `dev-done wave N`，看到它才往下走。
9. **續傳**：先 `dk-msg <agent> "[TASK] …"`（`[BUG]`、`[DECISION]`、回答員工提問的 `[ANSWER]` 都一樣）。它寫進紀錄，`[TASK]` 與 `[BUG]` 另外算成新的一輪（他要再交一次件），然後印「用 SendMessage 送給 <agentId>：」與整句內文；再用 SendMessage 把那一句送給那個 agentId，員工會帶著先前的對話接著做。跳過 `dk-msg` 直接送，紀錄就少一筆，結波閘也不知道他又有工作。
10. **審查與驗收**：`dk-review-pack N`，再 `dk-review`；qa 用 `dk-spawn qa`。兩者都等 dev 全員完成才派，都照第 6、7 步開人與登記，可以同時進行。qa 早派也沒用：他看到 dev 沒交件，只會做完前置、送 `[QUESTION]` 就結束，等你續傳。
11. **返工**：reviewer 的 Important 與 qa 的 `[BUG]` 都由你照第 9 步轉給 dev。qa 不是直接送給 dev，返工不會自動記，要自己記 `dk-process "rework <波> <成員> qa"`。dev 回 `[FIXED]` 後重跑 `dk-review-pack N`，再請 reviewer、qa 複看。
12. **結波**：記好裁定，`dk-wave-close`。先看下面「結波」那一節。
13. **結案**：`dk-review-pack --task`、`dk-review --task --tier L --effort high`（只有一波的任務不用再評一次），裁定後逐位 `dk-wave-close --agent <agent>` 收掉 reviewer，不收的話結案會被擋。寫好 `report.md`，最後 `dk-task-close`（或 `dk-task-close --auto`、`dk-task-close --abandon "<原因>"`）。沒有任務 tab 要關，`自動合併並關 tab` 等同 `自動合併`；通知改成印在畫面上。

看進度一樣用 `dk-resume`、`dk-timeline`、`dk-metrics`、`dk-status`。`dk-watch` 在這種任務只印 `watch: 子代理模式不用守望` 就結束。

## 結波

`dk-wave-close` 只收紀錄，**停不了子代理**。多窗格關掉 pane 人就停了，這裡不會：沒停的人會繼續改 worktree。

結波比多窗格多擋兩種人：

- **還沒交件**：派出或最後一次指派之後還沒交件，就算 state 檔是上一輪留下的 `done` 也擋。核對後沒有東西要改的人，叫他回一則 `[DONE]` 或 `[FIXED]` 就放行。
- **沒登記 agentId** 的本波成員：先 `dk-spawn --agent-id <agent> <agentId>`。reviewer 沒登記不擋，只在清單裡標出來。

結波時會列出每一位的 agentId，提醒你把還在跑的停掉。但印完清單，同一次執行接著就 commit，那時再停已經晚了。所以：

- **`--force` 之前，先用 TaskStop 把還在跑的人停掉**。不然他改到一半的檔會一起進 commit，之後還會繼續改。
- `dk-wave-close --agent <agent>` 也一樣，只收掉那一位的紀錄；他還在跑就用 TaskStop 停掉。
- 沒停掉的舊子代理會認錯人：下一波有同名的成員時，他送的 `[DONE]` 會算在新的那位頭上，等於冒充；reviewer 的別名每波都從 a 開始，舊的 `reviewer-a` 可能蓋掉下一波同名那位的報告。dkbo 分不出新舊兩位，只能靠你停乾淨。

## 清對話、換 session 之後

任務狀態都在檔案裡，接得回來。跑 `dk-resume <短名>`（帶短名，才會把任務重新綁到現在的 session），它對每位員工印一行怎麼接回。綁回來之前跑別的 `dk-*`，會看到 `not running inside herdr` 或 `no task bound to this pane`。兩句都只是任務還沒綁上：不用裝 herdr，也不用重開任務，一律跑 `dk-resume <短名>`。

**已經交件的人不用重派**（state 是 `done`，而且 `messages.log` 裡最後一次派出或指派之後有他的 `[DONE]` 或 `[FIXED]`），照常審查、裁定、結波。`dk-resume` 不看他交件了沒，一樣會印重派，那一行不要照做：重派等於要他重交一次，reviewer 還會多出一位要裁定。只有工作做到一半，或還要再送訊息給他（返工、複看）的人，才照印的那行接回：

- `同一個 session → SendMessage 給 <agentId>`：直接續傳（照「走一遍」第 9 步）。壓縮對話、重啟後接回同一個 session 都屬於這種。
- `session 不同`或`未登記 agentId`：照它印的重派。員工是 `dk-spawn … --resume`，原本的檔位、模型、effort 都已經帶好；reviewer 是先 `dk-wave-close --agent` 再補派。重派一樣會產生新的派工單，要重新開人與登記。

送了 `[TASK]` 或 `[BUG]` 才發現續不到人，就照上面重派。用 `--resume` 重派的員工，那幾則不用再送一次：提示會叫他先看 `messages.log`，他最後一次 `[DONE]` 或 `[FIXED]` 之後，寄給他的每一則 `[TASK]`、`[BUG]` 都還沒做完，先逐則做完（只問過 `[QUESTION]` 不算回過），不會因為 state 還是 `done` 就直接交件。`[DECISION]` 與 `[ANSWER]` 不在內，登記之後要再送一次。

`/clear` 之後是新的 session。舊的 agentId 還能不能續傳，Claude Code 官方文件沒有保證，我們也沒有實測，所以一律當成不能。重派之前，舊的那位若可能還在跑，先用 TaskStop 停掉，兩個人同時改檔會互相蓋掉。

員工手上有工作時先不要 `/clear`，等這一輪收完再清。

## 限制

- **只支援 Claude**。codex、agy 不能當子代理。設定裡列了只會警告：`dk-task-new` 逐一列出 `DK_REVIEW_KINDS` 與角色檔裡的非 claude，`dk-brief-check` 也會提醒。真的派到就擋下、一位都不派，不會自動換成 claude。要派就自己帶：`dk-spawn <角色> --kind claude`、`dk-review --kinds claude`、`dk-brief-review --kinds claude`（要兩位就 `--kinds "claude claude"`）。brief 審查欄的 `kinds:` 寫了非 claude，`dk-brief-check` 直接 FAIL。
- **沒有守望**。沒有逾時提醒、卡住偵測、額度自動熔斷，也沒有 `[BLOCKED]`、`[LIMIT]`、`[TIMEOUT]`。員工太久沒消息要自己看他的 state 檔。確認額度用完就自己跑 `dk-kind down claude`（知道恢復時間就加 `--until`，沒給就猜 5 小時）。登記之後 reviewer 一位都派不出去，明寫 `--kind claude` 的 `dk-spawn` 也會被拒，過不了審查，這種任務等於停住；不帶 `--kind` 的 `dk-spawn` 只警告、照樣寫派工單，但額度用完開了也跑不動。恢復後跑 `dk-kind up claude` 解除。
- **沒有 dk-guard**。危險指令沒有 hook 擋，員工照 `PROTOCOL.md` 的「停止條件」自律。
- **員工不能互傳**。只能寄給領導，要給別人的話由你轉。
- **每一位做完都會叫醒領導**，不是全員完成才叫一次，所以領導的 token 用得比多窗格多。
- **一個 session 一次只帶一個任務**。綁定只有一個，開新任務或接手別的任務就換過去了，之後的 `dk-process`、`dk-wave-close` 都記到新的那個；換掉時會印一行提醒。要切換先 `dk-resume <短名>`，再跑別的 `dk-*`。
- **員工不能再開子代理**，這是 dkbo 的規則。
- **權限詢問出現在領導的 session**，會註明是哪一位問的，按 Esc 只拒絕那一次。員工沿用領導 session 的權限模式，也沒有問人的工具；要問你就送 `[QUESTION]` 或 `[ESCALATE]` 然後結束。
- **effort 可能沒生效**。Agent 工具的 `effort` 參數要 Claude Code 2.1.292 以上；沒有就記 `effort-unapplied`，那一位用的不是派工單寫的 effort。
- **模型與 effort 可能被環境變數蓋掉**。設了 `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` 或 `CLAUDE_CODE_EFFORT_LEVEL`，員工實際跑的就不是派工單那一組。`dk-spawn` 會警告並記 `model-override`，要準就先拿掉再派。
- **這些仍需 herdr**：雜務（`dk-chore`）、佇列（`dk-queue`）、BOSS（`dk-boss`）、第二位領導（`dk-leader <短名> "<顯示名>"`）、實跑驗收（`dk-verify`）。它們要另開 pane 起新的 CLI，或靠 herdr 看人還在不在。佇列任務（含 BOSS 派的）一律多窗格：專案設成 `subagents` 也照走多窗格並印出原因，明寫 `--workers subagents` 會被擋。
- **叫不醒領導的通知**：有人答覆 `dk-pending` 的待決項，或 `dk-ship` 發現 CI 紅、有審查意見要分流、等複審逾時，都送不到領導的對話，只留紀錄：整句寫進 `messages.log`、process 記 `undelivered`，`dk-resume` 的「未處理訊息」看得到。答覆待決的人要自己到領導的 session 說一聲；等 PR 時領導要自己看 `dk-ship`。
- **`dk-ship` 的桌面通知仍走 herdr**（等 CI、PR、交付的結果，也包括上一條那三種）。例外是 PR 可以合併了：子代理任務這時沒有桌面通知，只進 `dk-pending` 的待決項，要自己去看。沒有 herdr 就安靜略過，結果用 `dk-ship`、`dk-pending`、`dk-resume` 看。
- **`dk-msg` 送不到雜務員工**：session 綁著子代理任務時，`dk-msg chore-…` 會說他不在 `.panes`。要跟他說話就自己到那個 pane 說；他回報領導不受影響。
- **`dk-leader` 開的領導用子代理模式時**，`hooks/dk-session` 仍會呼叫 herdr：`/clear` 之後送一則「接著做」到它自己的 pane，對話太長時發桌面通知。只影響這兩件事，任務紀錄與員工不受影響；送不到就你自己打一句。你自己開的 session 沒有掛這支 hook，`/clear` 之後不會自動補進度，要跑 `dk-resume <短名>`。
- **herdr 裝了但 herdr 沒啟動**，子代理任務照樣能跑。沒裝 herdr 時 `install.sh` 只警告、照裝；裝了但版本太舊照舊拒絕。
