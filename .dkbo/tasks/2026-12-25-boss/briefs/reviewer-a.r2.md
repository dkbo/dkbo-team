# 第 2 輪複看
差異包已重打：waves/1.diff（第 1 輪的留在 waves/1.r1.diff，可比對）。
1. Important 1–3 是否真的修好：照你原本的重現步驟再跑一次。
2. 修復有沒有帶出新問題：名額判斷（stopped／dropped、領導還在、查詢失敗）、換來源、pane 環境變數判斷、128KB 的其他路徑、文件是否與實作一致。
3. 裁定見 process.md 的 ruling 行與 briefs/fix-1.md；brief 的「名詞：在跑的任務」、AC1、AC2、AC6 已更新，以新版為準。Minor 3、5、6、7 裁定不修，不必重報。
只跑相關測試檔（1 核；完整測試結波時會跑）。報告寫到 state/reviewer-a.report.md：把第 2 輪結論放在最前面，寫明還剩幾條 Important。
