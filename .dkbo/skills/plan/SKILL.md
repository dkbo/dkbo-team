---
name: dkbo-plan
description: 只在使用者明確要求啟動 dkbo 團隊流程（或明確指名本篇）時使用。dkbo 計畫階段。開新任務、寫 brief（目標、驗收標準、檔案所有權、波次表）、過 dk-brief-check 機械閘後派 AI 審計畫，走到關卡①給人確認後停。不派工（判成小時照 brain 篇派雜務除外）、不跑波。
---
# dkbo 計畫

先讀 `.dkbo/LEADER.md`，再照本篇。
## 開任務
先判流程級別（LEADER.md「流程級別」），一句話告訴人級別與原因。判成小就不開任務，改照 `.dkbo/skills/brain/SKILL.md` 派雜務（首段提示已指定跑 `dk-task-new` 的至少是中）。人改級別時標頭寫「（人指定）」，並記一條帶人原話的 `ruling:`。中走簡短計畫：不 grill、1 波、審 1 輪、驗收標準以 8 條為度；只有一位成員時共用契約只留表頭；不寫名詞與做法段。
1. `dk-task-new <short> "<顯示名>" [--from <檔>]`。它**只建任務資料夾**；worktree 與 tab 延到 `/dkbo-run` 的 `dk-leader <short> --run` 才做。計畫階段你就是領導，reviewer 填在你的 workspace 右側。
2. 寫 `request.md`：把人講的原話**逐字**抄進去。外部文件把相關段落整段貼進來。`--from` 指到檔案時已複製好。grill（只有大、寫 brief 之前做）：查程式碼就知道的不問；一次一題並附建議答案；最多 5 題；需求清楚就不問；人說「照建議」就停問、其餘照建議；一定要弄清楚怎樣算做好、怎麼檢查；問題與人的回答逐字寫進 `request.md` 的 `## 追問` 段，標明哪句是領導問的；佇列與 BOSS 派的題不問。
3. 寫 `brief.md`：標頭 `級別：` 填判出的值、目標 ≤3 行、驗收標準（每條同一行寫 `（檢查：<方法>）`）、檔案所有權（成員範圍不得重疊）、共用契約擁有者、波次表。波次表一列一位成員（標難度 S/M/L；**S 只給純機械的工作**：i18n key、改數字或字串、照指定內容貼上，碰到邏輯、閘或規則文件至少 M），審查欄只填在該波第一列，三種寫法：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`（1–3 個）。成員欄填 `<角色>[-<別名>]`（即 state 檔名，不含任務短名），可改欄以逗號分隔 glob，`dir/**` 代表整棵子樹。qa 沒有要改的檔就在可改欄寫 `—`（腳本與截圖放 scratchpad），不要劃占位 glob（`dk-brief-check` 會 FAIL）。型態欄寫 `待命` 給「只修 qa 回報的 BUG」的成員：它要等 qa 驗完才交得了件，不算進 dev 聚合。**排波看最重的那位**：一波的長度由它決定。同波 dev 工作量差很多、檔案切得開就拆人（同角色兩位之間要有契約）；全站打底的工作（如主題）分兩波。有 plan 檔時不重寫內容，只對應驗收、劃所有權、分波。
4. `dk-brief-check`（機械閘，零 token）。FAIL 就修 brief 重跑；WARN（超過 tab 1 格數、工作量不均、拆人沒契約）照上一步拆人、分波，或記 ruling；`WARN 並跑` 是跟進行中或計畫中的任務撞所有權，就決定排隊（在全域約束寫明等哪個任務合併、並記 ruling）或縮小所有權，`INFO 並跑`（只撞熱點）照常並跑，`讀不到所有權表`（多半是對方 brief 還是範本）等它寫完再跑一次，不等就記 ruling。
5. `dk-brief-review`（AI 閘，收斂迴圈）：派 2–3 個 kind 讀 request 與 brief。它會先跑 `dk-brief-check`，沒過不派人。派完結束這個 turn，等 reviewer 的 `[DONE]`。**每一輪等該輪全員**交報告或確定失敗才記 verdict（不看 `DK_REVIEW_MIN`）；有人沒交就失敗（撞額度、逾時）先在同一輪補派 `dk-brief-review --kinds <k>`（名單累加、不關已在的），不要先記 skipped 的 verdict。收齊後記一條只交代該輪 reviewer 的 verdict，結論逐字照抄報告：`dk-process "brief-review verdict p1: 可以開工 / p2: 要改 2 處"`（`可以開工`／`要改 N 處`）。晚到的 reviewer 算在它被派的那一輪，它的報告有必改就是那一輪沒收斂，不得只併進 brief 補一行 verdict 就過。
6. 第 1 輪必改為 0 就過。有必改時：中改完可收尾、大至少審 2 輪。採納的改進 brief；不採納的必改、意見矛盾的以需求原文為準，另記 `ruling:`。改完**重跑 `dk-brief-check`**。要下一輪就 `dk-brief-review --recheck` 請同一位續看（第 2 輪只複查改過的地方；pane 不在了派同 kind 替補），回第 5 步；審查沒過時**不關 reviewer 的 pane**、不試跑 `--gate1`。第 3 輪預設不做；計畫改動很大（改了目標、級別、成員、波次表或共用契約，或驗收標準大幅增刪）時自己再開一輪，不由腳本判。收尾：在該輪 verdict 之後記 `dk-process "brief-review settled <N>: <別名>#<i>: <怎麼處理> / <別名>#<j>: …"`，每位的必改從 `#1` 起逐條交代（可分多行）。過了（任一輪必改 0，或收尾）就逐個 `dk-wave-close --agent <任務短名>-reviewer-p1`，走第 7 步；之後只准併 Minor 與寫入結案方式，動到必改等級的內容要再 `--recheck` 一輪（已收斂也放行，新的一輪照同一套規則）。第 4 輪仍有必改又不能收尾，把每輪必改數走勢給人看，由人決定：照現狀開工（原話給人看過後關 pane、`--gate1 --over-cap "<原話>"`）、再審（`dk-brief-review --recheck --over-cap "<原話>"`）或不做（`dk-task-close --abandon`）。
7. 關卡①：把 `request.md`、`brief.md`、裁定摘要、級別（審查途中改過就寫明從哪級改成哪級）與「修好了但沒有再複審」的必改清單給人確認，由人決定要不要再審。同時請人決定**結案方式**：`等人`（預設，做完停在關卡③）、`自動合併`、`自動合併並關 tab`；選自動則自主裁定事後複核，只有乾淨跑完的才自動合併（每波審查全 ok、沒有跳過、測試一次就綠、結波後沒有手動 commit、接主分支後測試一次就綠），其餘退回等人。人的決定寫進 brief 標頭的 `結案方式：` 行，人點頭後執行 `dk-task-new <short> --gate1`（它檢查計畫審查（未結束的一輪、未收斂又不能收尾都擋）、裁定有沒有交代每一位 reviewer、pane 有沒有關乾淨，然後記 process、INDEX 改 running）。
## 做完就停
計畫完決定不做：`dk-task-close --abandon "<原因>"`。
關卡①過了、`--gate1` 記完，這個階段就結束。告訴人「brief 已定案，要開始跑波叫 `/dkbo-run`（`.dkbo/skills/run/SKILL.md`）」，然後結束這個 turn。不要自己接著 `dk-wave-open`（唯一例外是下一段的佇列任務：過關直接 `dk-leader <short> --run`）。
## 佇列任務
首段提示叫你照本段做的任務（`dk-queue` 開的；BOSS 派來的題與佇列任務相同）沒有人在旁邊：全程不停下來問人，要人決定的用 `dk-pending add`。計畫審查仍審到必改為 0（不收尾）。結案方式填 `自動合併並關 tab`；審查收斂、reviewer 關掉之後跑 `dk-task-new <short> --gate1 --auto`（到審查上限仍有必改也是關掉 reviewer 跑它，不自己停著等）。exit 0：直接 `dk-leader <short> --run` 交棒。exit 6：它已建好待決項，停在原地等答覆。exit 1：既有的閘沒過，照它印的訊息處理。
答覆記進 process.md 後：`pending-grant` → `dk-task-new <short> --gate1`（因審查上限停下的改 `--gate1 --over-cap "<原話>"`；原話含它拒收的字元〔換行、`"`、`$`、反引號、反斜線〕就 `dk-pending add --auth` 再請人換一句，不得自行改寫）→ `dk-queue resume`（叫回執行器看著它）→ `dk-leader <short> --run`。`pending-drop` → `dk-task-close --abandon "<原因>"` 再 `dk-queue remove <short>`。`pending-answer`（佇列停下的選擇題）由轉達答覆的 session 執行（auto 篇 ⑤），你不用動。
## 子代理模式
員工模式在開任務時定死，不能中途改：預設看 `settings.env` 的 `DK_WORKERS`，人要這個任務用另一種就 `dk-task-new <short> "<顯示名>" --workers subagents`（或 `panes`）；開錯了只能 `dk-task-close --abandon` 重開。佇列任務一律窗格模式。子代理模式跟上面不同的只有：員工與審查員都要是 claude，波次表審查欄寫 `預設` 或 `kinds: claude`，`dk-brief-review` 帶 `--kinds claude`（`DK_REVIEW_KINDS` 本來就只有 claude 可省略）；它不開 pane，每位 reviewer 用 Agent 工具照它印的參數叫起來，再 `dk-spawn --started <agent> <agent-id>`，做完會有完成通知；`--recheck` 印出的 `to`、`message` 要逐一用 `SendMessage` 送出，說叫不到（例如 `/clear` 過）就關掉那位再補派；結案方式的 `自動合併並關 tab` 沒有 tab 可關，等於 `自動合併`。過了關卡①照樣停，人叫 `/dkbo-run` 時由這個 session 接著當執行領導。細節同 run 篇「子代理模式」。
