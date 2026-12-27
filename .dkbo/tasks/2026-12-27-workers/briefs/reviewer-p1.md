# 派員工方式二選一：多窗格或子代理 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/brief.md —— 領導的轉換產物

## 全域約束（全文）
- 純 bash（同現有寫法），過 shellcheck；不新增依賴；程式註解與訊息用繁體中文、簡短。
- 多窗格模式：任務沒有 `DK_TASK_WORKERS` 或值是 `panes` 時，輸出、process.md、herdr 呼叫次序都與現在相同；既有測試不得改斷言來遷就（只有 settings／task.env 範本多一鍵造成的逐字比對可以改）。
- 子代理模式一律不呼叫 herdr：PATH 裡沒有 herdr、沒有任何 `HERDR_*` 變數也要能跑完。
- 公開 repo：不寫 email、session 連結、環境編號、本機帳號路徑。
- 不 push、不 commit（結波由 dk-wave-close 提交）、不看遠端分支或 PR；參考只看這個 worktree 與需求原文。
- 不改：dk-boss、dk-queue、dk-verify、dk-chore、dk-chore-close、dk-ship、dk-ws、VERSION、CHANGELOG.md、.github/。
- 文件寫的子代理能力只能來自 request.md 的「官方文件事實」段或本任務實測，沒實測的寫「未驗證」。

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/state/reviewer-p1.report.md，格式固定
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
