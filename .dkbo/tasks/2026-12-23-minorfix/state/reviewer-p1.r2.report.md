# reviewer-p1 報告（計畫審查第 2 輪）

## 需求覆蓋
request 的六列 BACKLOG 加 cigreen Minor 1 全部有對應的 AC，沒有漏：
- metrics 整枝評議 Minor 2／3／5 → AC4 前段、AC2、AC3
- metrics 修復波 2 Minor 1／2 → AC4 後段
- parallel 第 3 輪 Minor 1 → AC6
- tierstats Minor 1 → AC1；Minor 2／3 → AC7；Minor 4 → AC5
- cigreen Minor 1 → AC8

AC7 的「exit 7 不記 rework」是領導的自主裁定（process.md 有 ruling），不是 BACKLOG 原本問的「波號填哪個」；可以接受，結案時列出供人複核。

## 驗收標準可驗證性
AC1–AC10 都能判定過或不過，沒有必改。
- AC1 新增的兩種情形（排在 `skipped (no change)` 之後、指令帶括號）都是 `dk-wave-close` 真的會寫出的形狀。
- AC3 換掉 `$PROJECT/.dkbo/bin/` 的複本可行：`dk-metrics` 依自己所在目錄找 `dk-timeline`。

## 檔案所有權
沒有重疊或遺漏。`.dkbo/README.md` 已加進 backend 可改欄。查過頂層兩份 README、LEADER、PROTOCOL 與各 skill，沒有別處寫 guard.log 的計數定義；`25_docs_policy.bats:273` 只要求 `.dkbo/README.md` 保留 `guard.log` 等字樣，照 AC2 改寫不會紅。

## 波次切法
一波一人合理，沒有跨成員依賴，共用契約留空正確。

## 前輪必改核對
- 第 1 輪必改 1（`.dkbo/README.md` 的 guard 定義沒有人擁有）：已修好，AC2 與所有權表一致，沒有引出新問題。
- 第 1 輪 Minor 1–6：都已寫進 AC1、AC3、AC7、AC10。

## Minor
1. AC10 要求 AC1、AC3 的「新測試」附紅，但其中防退化的情形在舊碼本來就是綠的：AC3 的「失敗且錯誤在 stderr」、AC1 的「指令含 `failed` 字樣但全綠」。建議 AC10 補一句「舊碼本來就綠的防退化斷言註明即可，不要求紅」。不改也不擋開工，dev 在 report 註明就好。

## 測試
不適用：計畫審查，沒有改程式，也沒有跑測試；只做了唯讀的讀檔與 grep。

## 結論
可以開工
