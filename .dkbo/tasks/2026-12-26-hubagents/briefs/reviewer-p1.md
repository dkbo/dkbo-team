# 產品層改用 AGENTS.md — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/brief.md —— 領導的轉換產物

## 全域約束（全文）
- bash 3.2+；不加新依賴（jq、git 既有）。shellcheck 要過（tests/unit/37_shellcheck.bats）。
- 絕不新增、修改、刪除底下任何 repo 的 AGENTS.md／CLAUDE.md／.claude/**。
- 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、使用者真實的產品或 repo 名稱。
- 不升版號、不改 CHANGELOG.md；只附 changes/2026-12-26-hubagents.md（格式見 changes/README.md）。
- 「多 repo」的定義只有一個：該資料夾 .dkbo/settings.env 的 DK_REPOS 去掉空白後非空（hub=. 單獨一項也算）。
- 「只有 @AGENTS.md」：是一般檔（不是 symlink），忽略行尾 CR／空白與空行後恰好一行 `@AGENTS.md`。

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/state/reviewer-p1.report.md，格式固定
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
