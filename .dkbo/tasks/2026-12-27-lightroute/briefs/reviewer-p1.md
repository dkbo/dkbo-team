# 輕量路線與流程調整 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/brief.md —— 領導的轉換產物

## 全域約束（全文）
- bash 3.2＋，awk／sed／date／mktemp 用 GNU 與 BSD 都吃的寫法（`tests/unit/24_portability.bats`）；shellcheck 乾淨（`37_shellcheck.bats`）。
- 不改：`.github/**`、`.dkbo/settings.env`（含 `DK_WORKERS`、`DK_RISK_PATHS`）、`.dkbo/hooks/dk-guard`、`.dkbo/lib/tier.sh`、`.dkbo/kinds/claude.sh`、BOSS（`dk-boss`、`lib/boss-seat.sh`、`skills/boss`）與佇列（`dk-queue`、`skills/auto`）的行為。
- 既有測試不刪、不 skip、不放寬；只准把寫死的舊值換成新值。沒帶新旗標時，既有指令的輸出與行為一字不變（例外：AC10 的超時提醒走 stderr）。
- 訊息與文件用繁體中文、白話、短句；不放 email、session 連結、環境編號、家目錄路徑。
- 員工只跑跟自己改動有關的測試檔（`tests/run.sh tests/unit/<檔>`），不跑整套、不跑 `--changed`。worktree 要用的 bats-core 領導已先放好，不要自己下載。
- 三位共用一個 worktree，不 commit、不 stash；commit 由領導分項做。

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/state/reviewer-p1.report.md，格式固定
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
