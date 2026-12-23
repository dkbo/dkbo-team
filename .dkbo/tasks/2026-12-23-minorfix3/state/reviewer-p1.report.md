# minorfix3-reviewer-p1 報告（計畫審查第 1 輪）
除了 request 與 brief，另外唯讀查了幾處程式碼與範本（只為查證 brief 的前提），下文標「查證」的就是。

## 需求覆蓋
- 「之後不需要看畫面了」「自動處理到結束」→ 標頭「結案方式：自動合併並關 tab」與 process 的 ruling 接住。
- noprompt Minor 4（自解重複記）→ AC2。autofinish Minor 5（兩份解析）→ AC3。minorfix Minor 1（`tests failed` 沒錨緊）→ AC1。都有接住。
- brloop Minor 2（替補的報告路徑）→ AC4，但漏了複看範本裡會變成錯話的那一行。**必改 1**，見「檔案所有權」。
- parallel（還原的 pane）→ AC5 接住「偵測並提示」，但對 reviewer 提示的指令照貼會派錯人。**必改 2**，見「驗收標準可驗證性」。
- BACKLOG 刪列 → AC6。查證：四列都在 BACKLOG，且各只有一列。
- 沒有發現 request 有而 brief 完全沒接的項目，也沒有多做的項目。

## 驗收標準可驗證性
- AC1：可判定。例子對舊樣式會紅，查證 `.dkbo/bin/dk-metrics:44`。
- AC2：可判定，但「多次迴圈」不保證對舊碼會紅，見 Minor 1。
- AC3：可判定，七種輸入與回傳碼都寫明了。
- AC4：可判定。介面有一處沒寫清楚，見 Minor 2。
- AC5：**必改 2**。提示固定是 `dk-spawn <角色> [<別名>] --resume`，AC 又要求「能直接照貼」，但 `.panes` 裡也有 reviewer。查證 `.dkbo/bin/dk-spawn`：`--resume` 不會沿用原本的派工參數，kind 取角色檔預設、檔位取 M、`DK_ISOLATED` 取 0。照貼的後果：
  - reviewer 失去隔離（可以傳訊給 leader 以外的人），codex／agy 的 reviewer 變成 claude，L 檔降成 M 檔。本任務的 p1 就是 `claude L isolated override-kind`，照貼會變成 M 檔且不隔離。
  - 續看到第 N 輪（N≥2）的計畫 reviewer，`briefs/reviewer-<別名>.md` 仍是它當初被派那一輪的切片，`--resume` 又沒帶 `--report`，會拿到舊切片與第 1 輪報告路徑，正是 AC4 要修的那種錯。
  - 用 `--kind`／`--tier`／`--model`／`--effort` 覆寫派出的 dev，同樣會掉回預設。
  - 建議改寫（擇一寫進 AC5）：
    - (a) dev／qa：指令補上 process.md 裡該員工最後一條 `model` 行的 `--kind`、`--tier`（模型或 effort 與該檔位預設不同時再補 `--model`／`--effort`）。reviewer：不印 `--resume`，改印 `dk-wave-close --agent <agent>` 關掉後，用 `dk-brief-review`（計畫審查；該輪已裁定則 `--recheck`）或 `dk-review <N>`（波審查）補派。
    - (b) 最小版：dev／qa 照現在的指令，行尾加「（原本帶過 --kind／--tier 等參數的要一起補）」；reviewer 同 (a)。
  - `10_resume` 加一條：`.panes` 有一位 reviewer 且 pane 沒有 `DK_AGENT`，斷言印出的不是裸的 `dk-spawn reviewer … --resume`。
- AC5 的前提：我在自己的 pane 查過（唯讀 `herdr pane process-info`），`shell_pid` 與前景 claude 的 environ 都有 `DK_AGENT=`，正向前提在這台機器成立。「還原後的 pane 沒有」只有 BACKLOG 的實測紀錄，本輪沒有重現。
- AC6、AC7：可判定。

## 檔案所有權
- **必改 1**：`.dkbo/templates/brief-reviewer-recheck.md` 沒有人擁有，AC4 也沒提到它。它的第 21 行寫「不是第 1 輪那份、**也不是首段提示裡的路徑**」。AC4 做完後，替補的首段提示路徑就等於切片給的 `{{REPORT}}`，這行便叫替補「不要寫到正確的那個路徑」，兩句互相矛盾。
  - 改法：所有權加這個檔；AC4 加一句，把該行改成對續看與替補都成立的說法，例如「（以這裡的路徑為準：每一輪各寫一份，不覆寫上一輪的）」；`28_brief_review` 斷言切片不再含「也不是首段提示裡的路徑」。查證：`tests/` 目前沒有斷言這句，改了不會弄紅既有測試。
- 只有一位成員，沒有重疊。其他 AC 點名要改的檔都在可改欄裡。獨佔資源留空合理（只用假 herdr，外加一次唯讀查詢）。

## 波次切法
- 單波單人合理：五條各自獨立，但共用 `dk-spawn`、`lib/review.sh`、`tests/stub/herdr`，拆開反而會撞檔。沒有人要等別人的產出，契約表留空正確。

## Minor
1. AC2 的紅：這台只有 1 核，兩個行程恰好交錯的機率低，純迴圈可能對舊碼也是綠的。建議明寫用 PATH 裡的替身（例如會 sleep 的 `rm`）把「記行到刪標記」之間的窗口撐開，讓舊碼必紅。
2. AC4：`dk_review_spawn` 一次派多位、每位報告路徑不同，單一個路徑參數不夠用。建議寫明傳的是輪次 N（或與 ALIASES 一一對應的清單），由它逐位呼叫 `dk_brief_report`；空值就不帶 `--report`。
3. AC2 的「原子認領或 `flock`，自選」與「沒有 `flock` 時照舊」並列，選 `flock` 的話缺它時就沒有互斥。建議直接指定用 `mv` 認領，單一做法就能涵蓋兩種環境。
4. AC2 可順帶要求：認領與 `handle_block` 的 `echo notified >> "$m"` 交錯時，不得留下首行是 `notified` 的標記（`since=$(head -1 …)` 之後拿去做算術）。這是既有的競態，不是本批引入的。
5. AC5：`dk-resume` 的 `render` 超過 150 行會重跑最多四次。建議寫明 pane 檢查在 render 之前只做一次（與 `watch`、時間的既有做法相同），免得每位員工重複查 herdr。
6. AC5 靠 `.panes` 記的 pane id 在還原後仍有效；id 若變了，查詢失敗就靜默不印。parallel 的紀錄看得到重開機後照舊 id 去關 pane，但關失敗也會被吞掉，證明不了 id 沿用。建議 report 的疑慮段註明這個限制。
7. AC3：查證 `dk-task-new` 目前沒有直接 source `lib/brief.sh`，實作時要補上；該檔已在可改欄。

## 測試
不適用：計畫審查，只讀不改碼，沒有跑測試。唯讀查證用了 grep／cat 與一次 `herdr pane process-info`。

## 結論
要改 2 處
