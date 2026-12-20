# 計畫審查改成收斂迴圈 — 波 2 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-brloop/waves/2.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-brloop/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-loop(L) backend-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+；不得使用 bash 4 語法（關聯陣列、${x^^}、declare -A、mapfile）；依賴只有 herdr 0.9.0、git ≥ 2.17、jq ≥ 1.5、flock，不得新增必要依賴；`date -d`／`date -r` 不得使用
shellcheck 零警告（`37_shellcheck.bats` 守）
否定斷言一律用 tests/helpers.bash 的 refute_grep（grep 類）或 refute（其他指令），不得寫 `! cmd`；`35_test_hygiene.bats` 會擋
既有測試語意不變：不刪、不放寬，只允許新增斷言或隨行為改期望值（唯一例外：`25_docs_policy` 的「計畫審查達法定人數就送關卡①，不等晚到的 reviewer」那條由 backend-docs 依 AC5 改寫成新語意，ruling 見 process.md）；`04_docs.bats` 的行數上限不得放寬（`skills/plan/SKILL.md` ≤25、`skills/run/SKILL.md` ≤60、`LEADER.md` ≤30）——補規則要改寫既有句子收進去
改任何檔之前先 `grep -l <檔名> tests/unit/*.bats`，並 grep 寫死的計數斷言（`grep -c`、`wc -l`、`-eq <數字>`）：引用它的測試檔不在你的可改欄、而你的改動會讓它紅，就 `[ESCALATE]`，不要自己改
process.md 的 `gate1 approved` 那一行**一個字都不變**（`dk-leader` 用 `^[^ ]+ gate1 approved$` 整行比對，`dk-timeline` 也認它）；autofinish 在它之後加的 `finish <值>` 行與 `DK_FINISH` 寫入也不動
既有的 process 行格式不改：`brief-review spawned …`（`dk_review_prev` 解析它、名單只增不減）、`brief-review verdict …`、`brief-review skipped: …`；本任務只新增兩種行：`brief-review round <N> <別名…>`（`dk-brief-review` 寫）與 `brief-review over-cap: <人的原話>`（`--gate1` 與 `dk-brief-review` 都寫這一種）
不新增 settings.env 鍵、`.task.env` 鍵、bin、skill、測試檔（新增範本檔 `templates/brief-reviewer-recheck.md` 是本任務唯一的新檔）；測試裡不寫死未來的絕對日期
本倉是 public：註解、測試、文件、CHANGELOG 不寫下游專案名與其員工名
面向使用者與員工的文案是繁體中文；不升版：變更併入 CHANGELOG 的 `## Unreleased` 節，`.dkbo/VERSION` 與 README 的 `VER=` 不動
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill 文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`，不得當編輯路徑
取紅一律 cp 到獨立目錄或 `git archive <base>` 解到暫存目錄做，不在 worktree 用 `git stash`／`git checkout -- <檔>`（同波兩人共用一個 worktree）
領導跑的是主樹的腳本：本任務的新閘在本任務內一次都不會生效（本任務自己的計畫審查是領導照規則手動跑的：複看由領導手動送 `[TASK]`）；report 不得宣稱「本任務已用到」
本任務要等 autofinish（`.dkbo/tasks/2026-12-19-autofinish/`）合併進 master 之後才切 worktree：`dk-task-new --gate1` 已多了讀 `結案方式`、寫 `DK_FINISH`、記 `finish` 行；`skills/plan/SKILL.md` 第 7 步已改寫；`05_task_new`、`13_leader`、`28_brief_review` 已多了 autofinish 的測試——在那個基礎上改，不得改動或移走 autofinish 加的行為與斷言
backend-loop 送出 `[DONE]` 給 leader 之後，再前景送一則同內容的 `[DONE]` 給 backend-docs；backend-docs 等它到了才跑完整測試填條數

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-brloop/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 2: Important N 條，見 report"`。
