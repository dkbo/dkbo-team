# 員工可選子代理 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/brief.md —— 領導的轉換產物

## 全域約束（全文）
- 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
- 多窗格路徑的行為、輸出與紀錄格式一字不變：既有測試的斷言不改（唯二例外：AC9 的「沒裝 herdr」、23_leader_kind 之類數設定鍵個數的斷言）。
- 不改 dk-boss、dk-queue、dk-chore、dk-chore-close、dk-ws、lib/boss-seat.sh；佇列（含 BOSS 派的）與雜務固定用多窗格。
- bash 3.2+、不加新依賴（jq、git 既有）；shellcheck 要過（tests/unit/37_shellcheck.bats）。
- 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、本機帳號資訊。
- 不升版號、不改 CHANGELOG.md；只附 changes/2026-12-26-subworker.md（格式見 changes/README.md）。
- 文件只寫下面「子代理的事實」有列的能力與限制，標明查證版本；沒列的不寫成事實。
- 名詞：`panes`＝多窗格、`subagents`＝子代理模式。繁體中文文件照本倉口吻，短句。

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-p1.report.md，格式固定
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
