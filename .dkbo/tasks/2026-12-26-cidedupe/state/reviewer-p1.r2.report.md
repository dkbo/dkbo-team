# cidedupe-reviewer-p1 報告（計畫審查，第 2 輪，只複查改過的地方）
## 需求覆蓋
- 第 1 輪必改 1（缺「master 合回 beta 照常」）：✅ 已解決。新增的 AC13 涵蓋 beta 的 push 與 workflow_dispatch、publish 照常、兩個 workflow 零差異，且都有檢查方法。
- 全域約束的例外句（PR 可因分支那次正在跑而跳過）與 request 提案 3、AC4 一致；master 仍一定要有效證據。
- 交付說明（由 `claude/ci-dedupe` 開 PR 到 beta）與 request 的「分支」一致。

## 驗收標準可驗證性
- 第 1 輪必改 2（AC8 沒有分界）：✅ 已解決。`timeout-minutes: 2`、`continue-on-error: true`、次數上限 × 秒數 ≤ 100 都能機械檢查，且 100 秒小於步驟的 2 分鐘，腳本會先自己收尾。
- AC2、AC4、AC11 的改寫都能判定，與名詞段的「最近 100 筆」不衝突。

## 檔案所有權
無。AC13 要動的測試（54、57）已屬 it；兩個 workflow 在只讀欄，與零差異一致。

## 波次切法
無。波次表已同步成 AC1–AC13。

## Minor
1. AC2 把「run 進行中」列為一律照跑，AC4 卻允許 PR 因進行中而跳過。約束已寫明例外，不會做錯；可在 AC2 那一項補「（master）」，讀起來更清楚。
2. 名詞段的「查 `status=success` 的最近 100 筆」只適用找有效證據。AC4 找進行中的 run 要另外查（例如用 head sha），可補一句，並把這次查詢算進 AC8 的次數上限。

## 結論
可以開工

## 測試
不適用: 計畫審查，沒有程式改動，未跑測試。
