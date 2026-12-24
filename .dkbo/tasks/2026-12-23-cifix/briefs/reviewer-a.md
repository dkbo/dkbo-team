# CI 在 Ubuntu 26 修綠 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-cifix/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-cifix/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+；shellcheck 0.12.0 零警告；不新增依賴、bin、settings 鍵
guard 的擋與放行結果、退出碼、訊息一字不變；既有測試不刪、不放寬
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-23-cifix.md`
例外：本任務的成員**可以**修改 `.dkbo/hooks/dk-guard`（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑 `40_guard` 與 `37_shellcheck`，完整測試只在交件前跑一次；request.md 給的暫存目錄只讀不改
只能宣稱「本機用 Ubuntu 26 的 bash 5.3 是綠的」，結案 report.md 要明寫「CI 是否轉綠尚未確認，要等人 push」

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-cifix/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
