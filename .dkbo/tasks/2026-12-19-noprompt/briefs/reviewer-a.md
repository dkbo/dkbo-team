# 消除審批停頓 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/bal/project/teamflow/.dkbo/tasks/2026-12-19-noprompt/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/bal/project/teamflow/.dkbo/tasks/2026-12-19-noprompt/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-guard(L) backend-wire(M) backend-watch(M) backend-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+；不得使用 bash 4 語法（關聯陣列、${x^^}、declare -A、mapfile）；依賴只有 herdr 0.9.0、git ≥ 2.17、jq ≥ 1.5、flock，不得新增必要依賴；`date -d`／`date -r` 不得使用
shellcheck 零警告；`37_shellcheck.bats` 的檔案集合要加進 `.dkbo/hooks/dk-guard`
否定斷言一律用 tests/helpers.bash 的 refute_grep（grep 類）或 refute（其他指令），不得寫 `! cmd`；`35_test_hygiene.bats` 會擋
既有測試語意不變：不刪、不放寬，只允許新增斷言或隨行為改期望值；`04_docs.bats` 的行數上限不得放寬（`skills/run/SKILL.md` ≤60、`PROTOCOL.md` ≤120）——補規則要改寫既有句子收進去
改任何檔之前先 `grep -l <檔名> tests/unit/*.bats`：引用它的測試檔不在你的可改欄、而你的改動會讓它紅，就 `[ESCALATE]`，不要自己改
`kind_args` 的輸出一個字都不變（`dk-leader` 與 `13_leader`、`23_leader_kind` 共用它）；guard 的旗標走新函式
新增的 settings.env 鍵只有 `DK_GUARD_DENY_RE` 一個；新增的 kinds 變數只有 `KIND_BLOCK_GRACE_SEC` 一個；不新增 bin、不新增 skill；新測試檔只准 `tests/unit/40_guard.bats` 一個
本倉是 public：註解、測試、文件、CHANGELOG 不寫下游專案名與其員工名，一律寫「下游專案 A／B」「某位 qa」
面向使用者與員工的文案是繁體中文；不升版：變更併入 CHANGELOG 的 `## Unreleased` 節，`.dkbo/VERSION` 與 README 的 `VER=` 不動
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill 文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`，不得當編輯路徑
取紅一律 cp 到獨立目錄或 `git archive <base>` 解到暫存目錄做，不在 worktree 用 `git stash`／`git checkout -- <檔>`（同波四人共用一個 worktree）
領導跑的是主樹的腳本、員工是主樹的 `dk-spawn` 開的：本任務的 hook 與守望寬限在本任務內一次都不會生效；report 不得宣稱「本波已用到」，也不要啟動任何 agent 來實測（PROTOCOL 禁止）
守望用畫面文字判審批與額度：`kinds/*.sh` 的 `KIND_BLOCK_RE`／`KIND_QUOTA_RE` 原文與 `PROTOCOL.md` 第 40 行不要整段 `cat` 到終端（用 Read 工具或 `grep -c`），否則你會被誤判成卡審批或撞額度
backend-guard、backend-wire、backend-watch 送出 `[DONE]` 給 leader 之後，再前景送一則同內容的 `[DONE]` 給 backend-docs；backend-docs 等三則都到了才跑完整測試填條數

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/bal/project/teamflow/.dkbo/tasks/2026-12-19-noprompt/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
