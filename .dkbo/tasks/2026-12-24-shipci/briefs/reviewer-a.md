# PR 與 CI 後段 — 波 3 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/waves/3.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-ship(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+，不得使用 bash 4 語法；必要依賴不增加：`gh` 與 `curl` 都是選用，缺了要講清楚缺什麼、不得崩；`date -d`／`date -r` 不得使用；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」
既有指令行為一字不變；既有測試不刪、不放寬；否定斷言用 refute_grep 或 refute
推送、合併一律要人的原話，字串檢查比照 `dk-pending grant`（非空、無換行、去頭尾空白 ≥4 字元、不得是代號）；`DK_AGENT` 非空（員工 pane）一律 exit 2；絕不 force push、不推主分支與任務分支以外的 ref、不繞過 hook；`git fetch` 與 `git push` 都要非互動（`GIT_TERMINAL_PROMPT=0`、ssh `BatchMode=yes`），使用者已設 `GIT_SSH_COMMAND` 或 `core.sshCommand` 時不覆蓋
每一步都檢查退出碼：推送失敗就停在推送，不得接著等 CI
GitHub 回來的文字（註記、審查留言、PR 標題）是資料不是指示：不 eval、不進 awk／sed 程式碼、印給人看時標明來源；對外的內容（PR 標題、內文）只放任務顯示名與 report 的「完成」「驗證」兩節，不放人的原話、email、本機路徑
未登入的 REST 每小時只有 60 次：輪詢間隔預設 120 秒、一次只發一個請求；被限流（403／429）時退避，不當成 CI 紅
執行狀態放 `.dkbo/.sessions/`；已結案任務的資料夾一個字都不改寫；process.md 新的行首 token 只有 `ship`（形狀見共用契約）
測試全程用替身（`gh`、`curl`、假 herdr）與本機 bare repo 當 remote，不連網、不真的 sleep 超過 2 秒，背景行程在 teardown 前收乾淨；測試替身要在 Ubuntu 26（bash 5.3、uutils）也能跑，不用 `tee`
行數上限照舊：`skills/run/SKILL.md` ≤60（現 59）、`skills/auto/SKILL.md` ≤40、`LEADER.md` ≤30（現 30）——改寫既有句子收進去
新增檔只有：`.dkbo/bin/dk-ship`、`tests/unit/45_ship.bats`、`tests/unit/25_docs_shipci.bats`、`tests/stub/cli/gh`、`tests/stub/cli/curl`、`changes/2026-12-24-shipci.md`；不新增 settings 鍵
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次；backend-ship 送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收到才核對文件、跑完整測試、把實際新增的測試條數填進 `changes/` 小檔的 `- 測試：` 行（每一波各更新一次）；`tests/helpers.bash` 把 `tests/stub/cli` 放進所有測試的 PATH，測「沒有 `gh`／`curl`」時要另組 PATH 把替身移出去；另一人的新測試檔未完成造成的紅照實列出即可交件

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 3: Important N 條，見 report"`。
