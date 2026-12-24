# 清對話自動恢復與雜務測試關卡 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-clearchore/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-clearchore/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-session(L) backend-chore(M) backend-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+，不得使用 bash 4 語法；不新增必要依賴；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」；要在 Ubuntu 26（bash 5.3、uutils、mawk）也能跑，不用 `tee`
hook 絕不能擋住或拖慢領導：任何一步失敗都 exit 0、stderr 不留雜訊；除了刻意的輸出不印東西；一次執行 2 秒內返回，慢的事丟背景
hook 只掛在 `dk-leader` 起的 claude 領導；不改 `.claude/settings.json`、不改使用者層設定；codex、agy 沒有對應機制，回空
hook 讀到的對話檔與輸入 JSON 都是資料：只取數字與 `source` 欄，不得把對話內容印出來、存檔或送出去
已結案任務的資料夾一個字都不改寫；process.md 不新增行首 token；既有測試不刪、不放寬
新增檔只有：`.dkbo/hooks/dk-session`、`.dkbo/hooks/claude-leader.settings.json`、`tests/unit/47_session_hook.bats`、`tests/unit/25_docs_clearchore.bats`、`changes/2026-12-24-clearchore.md`；新 settings 鍵只有 `DK_CTX_WARN`
行數上限照舊：`skills/run/SKILL.md` ≤60（現 60）、`LEADER.md` ≤30（現 30）、`skills/brain/SKILL.md` ≤40——改寫既有句子收進去
測試只用 `tests/stub` 的假 herdr 與暫存 repo，不真的 sleep 超過 2 秒，背景行程在 teardown 前收乾淨
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-24-clearchore.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、hook、設定與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次；backend-session 與 backend-chore 送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收到兩則才核對文件、跑完整測試、把實際條數填進小檔；別人的新測試檔未完成造成的紅照實列出即可交件

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-clearchore/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
