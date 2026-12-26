# CI 去重複 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/brief.md —— 領導的轉換產物

## 全域約束（全文）
保守優先：錯殺（多跑一次）可以，誤放（沒跑過卻跳過）不行。判斷腳本自己壞掉、逾時、沒輸出、輸出看不懂，結果都是照跑整套，不會讓 job 紅，也不會讓 publish 被 skip
不減少測試內容、不改 `tests/run.sh`、`tests/helpers.bash`、`tests/stub/`、`publish.yml`、`prepare-release.yml`、`.dkbo/VERSION`、`CHANGELOG.md`；不改分片方式
既有測試不刪、不放寬；只有斷言的正是 ci.yml 本次改掉的結構時可改（37 的步驟抽取輔助函式、54 的「if 只有一個」），改完要守得一樣嚴，report 逐條列新舊
bash 3.2+ 語法、只用 runner 內建的 gh、jq、git；shellcheck 零警告（執行檔 `/tmp/claude-0/s/228657440337/scratchpad/sc/bin/shellcheck`，把它的目錄放進 PATH，37 才不會跳過）
workflow 裡不把可由外人控制的字串（分支名等）直接插進 `run:`，一律走 env
GitHub 上真的跳過要等下次發正式版，標「未驗證」，不要寫成已驗證；本倉 public，不寫 email、session 連結
文案是繁體中文、簡短白話。例外：本任務的成員可以修改 `.dkbo/` 以外劃給自己的檔；不推任何東西、不呼叫會寫入 GitHub 的 API

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/state/reviewer-p1.report.md，格式固定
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
