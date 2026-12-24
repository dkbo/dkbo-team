# 自動取名與遠端控制 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-titlerc/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-titlerc/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-title(L) backend-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+，不得使用 bash 4 語法；不新增必要依賴；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」
名字是資料：含空白、全形字、引號、`$`、反引號、`|` 都不得被拆成多個參數或執行；進 herdr 與 CLI 一律用陣列或加引號傳
取名與 RC 都是錦上添花：herdr 改名失敗、名字過長、CLI 不支援 RC，都不得讓任務停下或指令回非零（在 `.sessions/<任務>.watch.log` 記一行就好，不寫 process.md，同一種失敗不重複記）；已知例外：某台機器第一次開 RC 的確認對話框會擋住啟動，靠失敗訊息與文件指路
herdr 註冊名、分支名、任務資料夾名、`.panes`、`DK_SHORT` 都不變；既有測試不刪、不放寬，只隨行為改期望值
RC 會把對話上傳：設定讀不到 `DK_RC` 時視為 `"0"`（升級的既有專案不會突然開始上傳），文件要寫明上傳這件事與怎麼關
新增檔只有：`.dkbo/bin/dk-title`、`.dkbo/lib/title.sh`、`tests/unit/46_title.bats`、`tests/unit/25_docs_titlerc.bats`、`changes/2026-12-24-titlerc.md`；新 settings 鍵只有 `DK_PRODUCT`、`DK_RC`
執行狀態放 `.dkbo/.sessions/`；已結案任務的資料夾一個字都不改寫；process.md 不新增行首 token
行數上限照舊：`skills/run/SKILL.md` ≤60（現 60）、`LEADER.md` ≤30（現 30）、`skills/init/SKILL.md` 不超過現在的行數加 2——改寫既有句子收進去
測試只用 `tests/stub` 的假 herdr 與假 CLI，不連網、不真的 sleep 超過 2 秒；要在 Ubuntu 26（bash 5.3、uutils、mawk）也能跑，不用 `tee`
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-24-titlerc.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、設定與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次；backend-title 送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收到才核對文件、跑完整測試、把實際條數填進小檔；另一人的新測試檔未完成造成的紅照實列出即可交件

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-titlerc/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
