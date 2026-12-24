# 產品資料夾與多倉自動合併 — 波 task 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-wsrepo/waves/task.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-wsrepo/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+，不得使用 bash 4 語法；不新增必要依賴（`gh`、`rsync`、`flock` 都是選用，缺了要講清楚或有替代做法）；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」；要在 Ubuntu 26（bash 5.3、uutils、mawk）也能跑，不用 `tee`
單 repo 專案（`DK_REPOS` 空）的行為、訊息、process 行、退出碼一字不變；既有測試不刪、不放寬。例外：`12_task_close` 斷言多 repo `--auto` 要退回的那條、`45_ship` 斷言多 repo `push` 要 exit 2 的那條，斷言的正是本任務要改掉的行為，由擁有者改寫成新行為的測試
`dk-ws` 絕不刪除使用者的檔案；目的地已存在就拒絕，不覆蓋；搬移、推送、更新都要人的原話（檢查比照 `dk-pending grant`），`DK_AGENT` 非空一律 exit 2；路徑含空白 → exit 2 說明（`DK_REPOS` 以空白分隔）
迴圈裡跑使用者指令一律 `</dev/null`；brief 與設定的欄位是資料，不做 pathname expansion、不 eval
process.md 的單 repo 行格式不變；多 repo 新增的形狀只有共用契約列的那幾種；已結案任務的資料夾一個字都不改寫
測試全程用暫存目錄當 `ws` 根（`DK_WS`）、本機 bare repo 當 remote、假 herdr、假 `gh`；不碰真的 `~/ws`、`~/repo甲` 或任何家目錄專案，不連網，不真的 sleep 超過 2 秒
新增檔只有：`.dkbo/bin/dk-ws`、`tests/unit/48_ws.bats`、`tests/unit/49_multirepo_close.bats`、`tests/unit/25_docs_wsrepo.bats`、`changes/2026-12-24-wsrepo.md`；不新增 settings 鍵；新的環境變數只有 `DK_WS`（預設 `$HOME/ws`）
行數上限照舊：`skills/run/SKILL.md` ≤60（現 60）、`LEADER.md` ≤30（現 30）、`skills/auto/SKILL.md` ≤40、`skills/brain/SKILL.md` ≤40——改寫既有句子收進去
本倉是 public：不寫下游專案名與這台機器的專案名，例子用 `shop`、`web`、`api`；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-24-wsrepo.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次；同波的實作成員送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收齊才核對文件、跑完整測試、更新小檔的測試條數；別人的新測試檔未完成造成的紅照實列出即可交件

## 本任務累積的 Minor
- minor 1: 接入衝突由修復波解掉後，其他有變更的 repo 不會重測 .dkbo/bin/dk-task-close:389
- minor 1: check-ignore 會認使用者的全域 excludes .dkbo/bin/dk-ws:361
- minor 1: herdr agent 沒有 cwd 時直接略過、不提醒 .dkbo/bin/dk-ws:267
- minor 1: 來源的自訂或改過的角色會被當成發佈內容帶走 .dkbo/bin/dk-ws:160
- minor 1: 新版新增的檔被產品 .gitignore 忽略時沒進 commit 也沒提示 .dkbo/bin/dk-ws:446
- minor 1: hub 缺 DK_TEST_CMD 時 check 不報，README 沒寫 .dkbo/bin/dk-ws:416
- minor 1: reset --keep 還原失敗時 stdout 仍說都已還原 .dkbo/bin/dk-task-close:479
- minor 1: 衝突未解時跑過 --no-sync 留下的 tests ok，會讓解衝突後沒改到的 repo 不重測 .dkbo/bin/dk-task-close:389
- minor 1: 測試條數過時，backend-docs 交件前更新 changes/2026-12-24-wsrepo.md:1
- minor 2: 合併被未 commit 改動擋住時訊息沒點名 repo .dkbo/bin/dk-chore-close:231
- minor 2: 兩個 repo 用同一句交代會撞同一個 worktree 名，清理指令指錯 repo .dkbo/bin/dk-chore:56
- minor 2: 單 repo 沒有 settings.env 時 push 少印一行提醒 .dkbo/bin/dk-ship:60
- minor 2: 多 repo 前置不過時沒明說一個都沒推 .dkbo/bin/dk-ship:184
- minor 2: 測試條數還是波 1 的，backend-docs 交件前更新 changes/2026-12-24-wsrepo.md:15

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-wsrepo/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 task: Important N 條，見 report"`。
