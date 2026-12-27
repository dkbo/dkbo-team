# 員工改由子代理擔任（二選一） — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend(L) it-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
- bash 3.2+；shellcheck 乾淨；不加新相依。
- `panes` 模式行為不變：既有 bats 斷言不得放寬或刪除（只准因新增鍵數之類的事實更新數字）。
- 不改 BOSS（dk-boss、boss-seat、boss 篇）與佇列（dk-queue、auto 篇）的程式與行為；不改 `.dkbo/VERSION`、`CHANGELOG.md`。
- 用詞固定：設定鍵 `DK_WORKERS`、任務鍵 `DK_TASK_WORKERS`、值 `panes`／`subagents`；中文叫「窗格模式」「子代理模式」。
- 檔案不放 email、session 連結、session id、環境編號、本機家目錄路徑。
- 子代理模式不得依賴 `herdr`，也不得呼叫它（測試用「PATH 裡的 herdr 一被叫就記錄並失敗」驗）。唯一例外：`dk-pending`、`dk-ship` 既有的桌面通知（失敗本來就被吞掉），這兩支不改，寫進限制。
- 測試用 `tests/helpers.bash` 的夾具；否定斷言用 `refute`／`refute_grep`，不用 `!`。

## 你的分工：專找漏洞與會壞掉的情況
驗收標準由另一位逐條核對；你的「規格合規」段寫「由另一位核對」即可。假設這份改動會出事，去找怎麼出事：繞過檢查、沒測過就合併或放行、誤刪或覆蓋資料、同時跑、做到一半失敗的殘留、空值被當成通過、窗格模式行為被改到。每條寫觸發步驟與後果。
碰到的危險類別：專案指定路徑、併發與鎖、刪除或覆蓋資料
## 本任務累積的 Minor
（沒有累積的 Minor）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/state/reviewer-b.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
