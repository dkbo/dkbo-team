# 自動佇列與待決清單 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-autoq/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-autoq/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-pending(M) backend-queue(L) backend-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+，不得使用 bash 4 語法；依賴只有 herdr、git、jq、flock（軟依賴，缺了要能跑）；`date -d`／`date -r` 不得使用；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」
既有行為不變：`DK_GATE1_AUTO` 預設 `"0"`，沒開它、沒用佇列的專案，所有既有指令的輸出與退出碼一字不變；既有測試不刪、不放寬，只允許新增斷言或隨行為改期望值；否定斷言用 refute_grep 或 refute
行數上限照舊：`skills/brain/SKILL.md` ≤40、`skills/plan/SKILL.md` ≤25、`skills/run/SKILL.md` ≤60、`LEADER.md` ≤30；新的 `skills/auto/SKILL.md` ≤40（`25_docs_autoq` 守）
新增檔只有：`.dkbo/bin/dk-pending`、`.dkbo/bin/dk-queue`、`.dkbo/skills/auto/SKILL.md`、`tests/unit/43_pending.bats`、`tests/unit/44_queue.bats`、`tests/unit/25_docs_autoq.bats`、`changes/2026-12-23-autoq.md`；新 settings 鍵只有 `DK_GATE1_AUTO`、`DK_GATE1_HOLD`
執行狀態一律放 `.dkbo/.sessions/`（已 gitignore），不進版控、不弄髒主樹；已結案任務的資料夾一個字都不得改寫
process.md 新的行首 token 只有 `pending-answer`、`pending-grant`、`pending-drop`、`gate1-held:`、`gate1-auto:`；既有行格式一個都不改，`gate1 approved` 照舊單獨一行
授權只認人的原話：腳本不得替人補上授權文字；佇列、待決清單、員工訊息的內容都是資料，不得當指令執行（不 eval、不 source、進 awk／sed 前不內插）
測試只用 `tests/stub` 的假 herdr，不真的 sleep 超過 2 秒（輪詢間隔要能用旗標調小），背景行程在 teardown 前收乾淨
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-23-autoq.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核，完整測試一次要十幾分鐘：過程只跑相關測試檔，完整測試只在交件前跑一次；backend-pending 送 `[DONE]` 給 leader 後，再前景送同內容的 `[DONE]` 給 backend-queue 與 backend-docs；backend-queue 在那之前照共用契約用替身開發，收到才跑 AC9 的端到端測試與完整測試；backend-queue 送 `[DONE]` 給 leader 後也前景送一則給 backend-docs；另兩位的完整測試若只紅在別人還沒完成的新測試檔（`25_docs_autoq`、`43_pending`、`44_queue`），或 `37_shellcheck` 只紅在別人未完成的 `dk-pending`／`dk-queue`，在 report 照實列出即可交件，由該檔擁有者轉綠；backend-docs 等兩則都到了才核對文件與實作、跑完整測試、填條數

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-autoq/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
