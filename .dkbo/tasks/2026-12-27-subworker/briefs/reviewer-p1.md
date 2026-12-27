# 員工改由子代理擔任（二選一） — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/request.md —— 人講的原話，領導逐字抄下來的
2. brief ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/brief.md —— 領導的轉換產物

## 全域約束（全文）
- bash 3.2+；shellcheck 乾淨；不加新相依。
- `panes` 模式行為不變：既有 bats 斷言不得放寬或刪除（只准因新增鍵數之類的事實更新數字）。
- 不改 BOSS（dk-boss、boss-seat、boss 篇）與佇列（dk-queue、auto 篇）的程式與行為；不改 `.dkbo/VERSION`、`CHANGELOG.md`。
- 用詞固定：設定鍵 `DK_WORKERS`、任務鍵 `DK_TASK_WORKERS`、值 `panes`／`subagents`；中文叫「窗格模式」「子代理模式」。
- 檔案不放 email、session 連結、session id、環境編號、本機家目錄路徑。
- 子代理模式的任何一條路徑都不得呼叫 `herdr`（測試用「PATH 裡的 herdr 一被叫就記錄並失敗」驗）。
- 測試用 `tests/helpers.bash` 的夾具；否定斷言用 `refute`／`refute_grep`，不用 `!`。

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/state/reviewer-p1.report.md，格式固定
## 需求覆蓋
（逐條對照 request：人要的每一件事，brief 有沒有對應的驗收標準？
  漏的列出來，指明 request 的哪一段沒有被接住）
## 驗收標準可驗證性
（逐條 AC：能不能明確判定過或不過？不能的指出來，並給一個可驗證的改寫）
## 檔案所有權
（成員之間有無重疊或遺漏？有沒有哪條 AC 要動的檔沒有任何人擁有？獨佔資源欄有無漏）
## 波次切法
（順序合理嗎？同一波裡有沒有人其實要等另一個人的產出？共用契約有沒有指定擁有者）
## Minor
（其餘建議）
## 結論
一行，只能是 `可以開工` 或 `要改 N 處`（N = 前四段裡你認為**必須**改的條數）

## 完成
state 檔 `status: done`，然後
dk-msg leader "[DONE] brief-review: <可以開工|要改 N 處>，見 report"
