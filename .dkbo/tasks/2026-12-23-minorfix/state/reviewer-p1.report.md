# reviewer-p1 報告（計畫審查）

為了確認 brief 的事實前提，除了指定的兩份文件，也唯讀查了相關腳本、測試與說明文件。下面標「查證」的是讀碼結果，沒有跑測試。

## 需求覆蓋
request 的六列 BACKLOG 加 cigreen Minor 1 共七條，全部有對應的 AC：

| request | AC | 判定 |
|---|---|---|
| metrics 整枝評議 Minor 2／3／5 | AC4 前段、AC2、AC3 | ✅ |
| metrics 修復波 2 Minor 1／2 | AC4 後段 | ✅ |
| parallel 第 3 輪 Minor 1 | AC6 | ✅ |
| tierstats Minor 1 | AC1 | ✅ 另加「測試紅」欄與紅的 repo 不在第一個的情形，都是同一個洞，不算超出範圍 |
| tierstats Minor 2／3 | AC7 | ✅ 見下 |
| tierstats Minor 4 | AC5 | ✅ |
| cigreen Minor 1 | AC8 | ✅ |

- AC7 後半：request 問的是 exit 7 時 `rework … tests` 的波號填哪個，brief 改成「不記」。process.md 已有 `ruling: [自主]` 說明理由，可以接受；這是領導的選擇，不是 BACKLOG 原本的做法，結案 report 的自主裁定要列出來給人複核。
- 人的原話「自動處理到結束」「不需要看畫面」由 brief 標頭的「自動合併並關 tab」接住。

## 驗收標準可驗證性
AC1–AC10 都能判定過或不過，沒有必改。查證過的前提：
- AC1：`dk-wave-close:155-215` 寫的形狀與 brief 一致；`dk-metrics:75`、`:203` 現在確實只認第 4 欄是 `failed`。
- AC4：flowgap 只有波 1 首條 verdict 是 `important 1`，波 2–4 都是 0，加總期望值 1 正確。錨定測試的夾具沒有熔斷行也沒有額度行，兩個 0 都成立。
- AC5：`dk-msg:159-162` 沒有排除 pm，`:168` 有。
- AC6：`dk-task-close:260` 的 `rev-list` 失敗會走到 `sync_query_failed` 的 exit 1，讀碼看應該重現得出來。
- AC9：六列都在 BACKLOG（14、16、18、19、20、21 行）；cigreen 那條確實不在。

## 檔案所有權
- **必改 1（「## 檔案所有權」backend 列、AC2）**：`.dkbo/README.md:75` 寫「guard 擋下……後者讀 guard.log 的行數」。AC2 把口徑改成「至少 3 欄的行」之後這句就不對了，而 `.dkbo/README.md` 不在 backend 的可改清單，dev 發現也只能 ESCALATE。實際數字影響很小（guard 寫不出壞行），但開工前補最便宜。
  改法：可改欄加 `.dkbo/README.md`；AC2 補一句「`.dkbo/README.md` 的『guard 擋下』定義改成『guard.log 至少 3 欄的行數』」。
- 其餘 AC 要動的檔都有人擁有；只有一位成員，沒有重疊。獨佔資源填 `—` 正確。

## 波次切法
一波一人合理：`dk-metrics` 與 `41_metrics.bats` 被 AC1–AC4 共用，拆人會撞檔。沒有跨成員的產出依賴，共用契約留空正確。

## Minor
1. AC3 的測試做法：「PATH」這條路走不通，`dk-metrics:319` 用 `"$here/dk-timeline"` 絕對路徑呼叫。建議改成「換掉測試夾具 `$PROJECT/.dkbo/bin/` 裡的複本」。
2. AC3 的失敗分支：改掉 `2>&1` 後最容易壞的是 `dk-timeline 失敗：<第一行錯誤>` 變成空的。現有測試（`41_metrics.bats:291`）只斷言時間節至少一行，抓不到。建議補一條「失敗且錯誤在 stderr → 印出第一行錯誤」的斷言。
3. AC3 沒說明：成功時的 stderr 會整個丟掉，不另外提示。BACKLOG 的「另印錯誤摘要」可以讀成連警告也要印；建議在 AC3 註明是刻意只在失敗時印。
4. AC1 的測試情形可加 `<repo> skipped (no change)` 排在紅的 repo 前面，以及測試指令本身帶括號（如 `(cd web && ./t.sh)`）；兩者都是 `dk-wave-close` 會寫出的形狀，切段最容易在這裡錯。
5. AC10 無條件要求 AC6 附紅，AC6 卻允許重現不出來。建議 AC10 寫「AC6 重現不出來時改附嘗試過程」。
6. AC7 的理由「席次在結波時已定」是定義上的說法；`dk-metrics` 並不會忽略結波後才記的 `rework`，照記仍會把該席改成「沒通過」。SKILL 的半句請寫成明確的「不要記」，不要讓人以為記了也沒影響。

## 測試
不適用：計畫審查，沒有改程式，也沒有跑測試；只做了唯讀的讀檔與 grep。

## 結論
要改 1 處
