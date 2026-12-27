# 派員工方式二選一：多窗格或子代理 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-core(L) backend-disp(L)

## 全域約束（全文，逐條當硬要求檢查）
- 純 bash（同現有寫法），過 shellcheck；不新增依賴；程式註解與訊息用繁體中文、簡短。
- 多窗格模式：任務沒有 `DK_TASK_WORKERS` 或值是 `panes` 時，輸出、process.md、herdr 呼叫次序都與現在相同；既有測試不得改斷言來遷就（只有 settings／task.env 範本多一鍵造成的逐字比對可以改）。
- 子代理模式一律不呼叫 herdr：PATH 裡沒有 herdr、沒有任何 `HERDR_*` 變數也要能跑完。
- 公開 repo：不寫 email、session 連結、環境編號、本機帳號路徑。
- 不 push、不 commit（結波由 dk-wave-close 提交）、不看遠端分支或 PR；參考只看這個 worktree 與需求原文。
- 不改：dk-boss、dk-queue、dk-verify、dk-chore、dk-chore-close、dk-ship、dk-ws、VERSION、CHANGELOG.md、.github/。
- 文件寫的子代理能力只能來自 request.md 的「官方文件事實」段或本任務實測，沒實測的寫「未驗證」。

## 你的分工：專找漏洞與會壞掉的情況
這一波有兩位 reviewer 分開看，驗收標準由另一位逐條核對；你的「規格合規」段寫「由另一位核對」即可。假設這份改動會出事，去找怎麼出事：繞過授權或檢查、沒測過就合併或放行、誤刪或覆蓋資料、兩個行程同時跑、做到一半失敗後的殘留、空值與查詢失敗時被當成通過。每一條寫出觸發步驟與後果。
碰到的危險類別：專案指定路徑（.dkbo/bin/dk-task-close 等 4 個檔）、登入與權限（.dkbo/hooks/dk-guard）、併發與鎖（.dkbo/bin/dk-msg 等 2 個檔）、刪除或覆蓋資料（.dkbo/bin/dk-task-close 等 2 個檔）
## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/state/reviewer-b.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
