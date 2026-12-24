---
name: dkbo-plan
description: 只在使用者明確要求啟動 dkbo 團隊流程（或明確指名本篇）時使用。dkbo 計畫階段。開新任務、寫 brief（目標、驗收標準、檔案所有權、波次表）、過 dk-brief-check 機械閘後派 AI 審計畫，走到關卡①給人確認後停。不派工、不跑波。
---
# dkbo 計畫

先讀 `.dkbo/LEADER.md`，再照本篇。

## 開任務
1. `dk-task-new <short> "<顯示名>" [--from <檔>]`。它**只建任務資料夾**：不切 worktree、不開 tab（`.task.env` 的 `DK_WORKTREE`／`DK_BASE`／`DK_TASK_TAB` 是空的，brief 標頭寫「交棒時建立」），那些延到 `/dkbo-run` 的 `dk-leader <short> --run` 才做 —— 計畫完可能不做，不先付成本。計畫階段你就是領導，reviewer 填在你的 workspace 右側。
2. 寫 `request.md`：把人講的原話**逐字**抄進去，不摘要、不改寫。有外部文件就把相關段落整段貼進來（連結會死）。`--from` 指到真的檔案時它已經幫你複製好了。
3. 寫 `brief.md`：目標 ≤3 行、驗收標準、檔案所有權（成員範圍不得重疊）、共用契約擁有者、波次表。波次表一列一位成員（標難度 S/M/L；**S 只給純機械的工作**：i18n key、改數字或字串、照指定內容貼上，碰到邏輯、閘或規則文件至少 M），審查欄只填在該波第一列，三種寫法：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`（指定 1–3 個 kind 當第二、三意見）。成員欄填 `<角色>[-<別名>]`（即 state 檔名，不含任務短名），可改欄以逗號分隔 glob，`dir/**` 代表整棵子樹。qa 沒有要改的檔就在可改欄寫 `—`（腳本與截圖放 scratchpad），不要劃一個「占位、不得寫入」的 glob：所有權閘只看 glob，擋不住照它寫進 worktree 的人，`dk-brief-check` 會 FAIL。型態欄寫 `待命` 給「只修 qa 回報的 BUG」的成員：它要等 qa 驗完才交得了件，不算進 dev 聚合。**排波看最重的那位**：一波的長度由它決定。同波 dev 的檔位與 AC 數差很多時，檔案切得開、接口能寫進共用契約就拆人（同角色拆出的兩位之間要有契約）；主題這類全站打底、其他工作疊在上面的改成分兩波。有 plan 檔時不重寫內容，只對應驗收、劃所有權、把 task 分組成波。
4. `dk-brief-check`（機械閘，零 token）。FAIL 就修 brief 重跑；WARN（一波 dev 超過 tab 1 格數、同波 dev 工作量不均、同角色拆人卻沒有彼此的契約）照上一步的原則決定拆人、分波，或記 ruling 說明為什麼照舊；`WARN 並跑` 是跟進行中或計畫中的任務撞所有權，就決定排隊（在全域約束寫明等哪個任務合併、並記 ruling）或縮小所有權，`INFO 並跑`（只撞熱點）照常並跑，`讀不到所有權表`（多半是對方 brief 還是範本）等它寫完再跑一次，不等就記 ruling。
5. `dk-brief-review`（AI 閘，收斂迴圈）：派 2–3 個 kind 讀 request 與 brief。它自己會先跑一次 `dk-brief-check`，沒過就不派人。派完結束這個 turn，等 reviewer 的 `[DONE]`。**每一輪等該輪全員**交報告或確定失敗才記 verdict（迴圈裡 `DK_REVIEW_MIN` 不是「達人數就走」，早記省不了時間）；有人沒交就失敗（撞額度、逾時）先在同一輪補派 `dk-brief-review --kinds <k>`（拿下一個別名、名單累加、不關已在的 reviewer），不要先記 skipped 的 verdict。收齊後記一條只交代該輪 reviewer 的 verdict，結論逐字照抄報告：`dk-process "brief-review verdict p1: 可以開工 / p2: 要改 2 處"`（`可以開工`／`要改 N 處`）。晚到的 reviewer 算在它被派的那一輪，它的報告有必改就是那一輪沒收斂，不得只併進 brief 補一行 verdict 就過。
6. 必改不為 0：採納的意見改進 brief（有爭議或意見矛盾時以需求原文為準並記 `ruling:`，格式見 `.dkbo/LEADER.md`），**重跑 `dk-brief-check`**（改所有權很容易改出重疊），**不關 reviewer 的 pane**（收斂前也不要試跑 `--gate1`），跑 `dk-brief-review --recheck` 請同一位整份重讀（pane 不在了它會派同 kind 的人替補），回第 5 步收下一輪。某一輪必改為 0 才逐個關掉 reviewer：`dk-wave-close --agent <任務短名>-reviewer-p1`，走第 7 步；收斂之後只准併 Minor 與寫入結案方式，動到必改等級的內容要再 `--recheck` 一輪（已收斂也放行，新的一輪照樣要收斂）。第 4 輪仍有必改就停下來把每輪必改數的走勢給人看，由人決定：照現狀開工 → 把原話給人看過後關 pane、`--gate1 --over-cap "<原話>"`；再審一輪 → `dk-brief-review --recheck --over-cap "<原話>"`；不做 → `dk-task-close --abandon`。你不得自己判斷「夠了」，`--gate1` 會擋。
7. 關卡①：把 `request.md`、`brief.md` 與裁定摘要三份給人確認。只給 brief 的話，人看不出你有沒有從一開始就聽錯 —— 而那正是 reviewer 結構上抓不到的那一類錯。同時請人決定**結案方式**：`等人`（預設，做完停在關卡③）、`自動合併`、`自動合併並關 tab`；選自動的話，自主裁定是事後複核，且只有乾淨跑完的任務才會自動合併（每波審查全 ok、沒有跳過、測試一次就綠、結波後沒有手動 commit、接主分支後測試一次就綠），其餘一律退回等人。把人的決定寫進 brief 標頭的 `結案方式：` 那一行，人點頭後執行 `dk-task-new <short> --gate1`（它會檢查計畫審查的結果（未結束的一輪、未收斂都擋）、裁定有沒有交代每一位 reviewer、reviewer pane 有沒有關乾淨，然後記 process、INDEX 改 running）。

## 做完就停
計畫完決定不做：`dk-task-close --abandon "<原因>"`。這時什麼都還沒切，它只標 INDEX、commit 記憶、清掉綁定。
關卡①過了、`--gate1` 記完，這個階段就結束。告訴人「brief 已定案，要開始跑波叫 `/dkbo-run`（`.dkbo/skills/run/SKILL.md`）」，然後結束這個 turn。不要自己接著 `dk-wave-open`（唯一例外是下一段的佇列任務：過關直接 `dk-leader <short> --run`）。

## 佇列任務
首段提示叫你照本段做的任務（`dk-queue` 開的；BOSS 派來的題與佇列任務相同）沒有人在旁邊：全程不停下來問人，要人決定的用 `dk-pending add`。結案方式填 `自動合併並關 tab`；審查收斂、reviewer 關掉之後跑 `dk-task-new <short> --gate1 --auto`（到審查上限仍有必改也是關掉 reviewer 跑它，不自己停著等）。exit 0：直接 `dk-leader <short> --run` 交棒。exit 6：它已建好待決項，停在原地等答覆。exit 1：既有的閘沒過，照它印的訊息處理。
答覆記進 process.md 後：`pending-grant` → `dk-task-new <short> --gate1`（因審查上限停下的改 `--gate1 --over-cap "<原話>"`；原話含它拒收的字元〔換行、`"`、`$`、反引號、反斜線〕就 `dk-pending add --auth` 再請人換一句，不得自行改寫）→ `dk-queue resume`（叫回執行器看著它）→ `dk-leader <short> --run`。`pending-drop` → `dk-task-close --abandon "<原因>"` 再 `dk-queue remove <short>`。`pending-answer`（佇列停下的選擇題）由轉達答覆的 session 執行（auto 篇 ⑤），你不用動。
