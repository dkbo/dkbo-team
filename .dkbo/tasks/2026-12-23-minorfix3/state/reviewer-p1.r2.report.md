# minorfix3-reviewer-p1 報告（計畫審查第 2 輪）
整份 request 與 brief 重讀過。另外唯讀查了 `dk-review`、`dk-wave-close --agent`、各 kind 檔與歷來的 `model` 行，只為查證 AC5 新寫的指令能不能用，下文標「查證」。

## 需求覆蓋
- request 貼的五條各有對應：dk-metrics 錨緊→AC1、自解重複記→AC2、結案方式兩份→AC3、替補的報告路徑→AC4、還原的 pane→AC5；BACKLOG 刪列→AC6。
- 人的「自動處理到結束」「不需要看畫面」由標頭「自動合併並關 tab」與 process 的 ruling 接住。
- AC5 的提示比 BACKLOG 原建議（一律 `--resume`）多分了三種，仍在「偵測並提示」的範圍內；目標段也寫明不自動重派。沒有遺漏。

## 驗收標準可驗證性
- AC1、AC3、AC6、AC7：可判定，與上一輪相同。
- AC2：可判定。做法定為 `mv` 認領，紅改用替身指令撐開窗口，舊碼必紅有具體做法。
- AC4：可判定。傳輪次、逐位取路徑、空值不帶參數都寫明了；範本那句的改法有斷言守著。
- AC5：可判定，三種提示都有確切字樣與測試。查證指令成立：
  - `--kind`、`--tier`、`--model`、`--effort` 都是 `dk-spawn` 既有參數；`model` 行固定有 kind、檔位、`<模型>/<effort>`，三個 kind 的預設檔位都是這個形狀，拆得開。
  - `dk-wave-close --agent <agent>` 沒有開著的波也能跑；`dk-review <波號>` 與 `dk-review --task` 都存在。

## 檔案所有權
- `.dkbo/templates/brief-reviewer-recheck.md` 已加進 backend 的可改欄。
- 各 AC 點名要改的檔都有人擁有；單一成員，沒有重疊；獨佔資源留空合理。

## 波次切法
- 單波單人，沒有人要等別人的產出，契約表留空正確。

## 前一輪必改核對
- 必改 1（複看範本第 21 行）：已修，AC4 與所有權兩邊都改了，沒有引出新問題。
- 必改 2（`--resume` 照貼會派錯人）：已修，選的是完整版。引出的小地方見 Minor 1、2，不擋開工。
- 上一輪 Minor 1–6 都寫進了 brief；Minor 7（`dk-task-new` 要補 source `lib/brief.sh`）沒寫進去，但該檔可改，實作時自然會碰到。

## Minor
1. AC5 的②③：`dk-brief-review`、`dk-review` 不帶 `--kinds` 會照預設清單派，只有一位 reviewer 的 pane 壞掉時可能多派人。建議提示帶上 `--kinds <k>`（取自該 agent 最後一條 `model` 行，沒有就省略）；`--recheck` 的替補本來就沿用原 kind，不用帶。
2. AC5 的①一律全帶 `--kind`，查證 `dk-spawn`：明寫的 kind 若在專案層熔斷中會被拒絕（不帶則只警告照派）。錯誤訊息已有解法，不必改 AC，README 疑難排解那列帶一句即可。
3. AC2「不得留下首行是 `notified` 的標記」要動到 `handle_block`，不只 `task_block_clear`。`dk-watch` 已在可改欄，只是提醒實作者別漏。

## 測試
不適用：計畫審查，只讀不改碼，沒有跑測試。

## 結論
可以開工
