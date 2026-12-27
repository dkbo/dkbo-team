# 員工可選子代理 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-task(L) backend-dispatch(L)

## 全域約束（全文，逐條當硬要求檢查）
- 多窗格模式的行為、輸出、紀錄格式不變：既有 bats 一個字都不改就要全過；真的非改不可就 ESCALATE。既有測試有文件行數上限（run 篇 60 行、plan 篇 25 行、LEADER 30 行），放不下的細節寫進新檔 `.dkbo/SUBAGENTS.md`、篇裡只指路。
- 新測試自己清掉或設定 `CLAUDE_CODE_SESSION_ID`、`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL`、`HERDR_*`，不靠跑的人的環境。
- 純 bash 3.2 相容、不加依賴；shellcheck 乾淨（指令見 `.dkbo/PROJECT.md`）；註解與訊息用繁體中文，只寫必要的。
- 不改 `.dkbo/bin/dk-queue`、`.dkbo/bin/dk-boss`、`.dkbo/lib/boss-seat.sh`、`.dkbo/bin/dk-chore*`、`.dkbo/VERSION`、`CHANGELOG.md`、`.github/`。
- 任何會被 commit 的檔不得有 email、session id 或連結、環境編號、家目錄絕對路徑。
- 測試一律用 `tests/helpers.bash` 的暫存專案，不碰真的 repo、herdr、claude。
- 子代理能力的敘述只准照「查證結果」一節寫，不照記憶。

## 你的分工：照驗收標準逐條核對
這一波有兩位 reviewer 分開看。你逐條對 brief 的驗收標準與共用契約：每一條找到實作它的那幾行與測到它的測試，找不到就是 ❌。漏洞與異常情況由另一位專看，你順手看到照樣寫。
## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
