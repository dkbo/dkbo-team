# 多任務並跑：重疊檢查與合併佇列 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-parallel/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-parallel/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-queue(L) backend-overlap(M) backend-release(M) backend-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+；不得使用 bash 4 語法（關聯陣列、${x^^}、declare -A、mapfile）；依賴只有 herdr 0.9.0、git ≥ 2.17、jq ≥ 1.5、flock（軟依賴：缺了要退化、不得崩），不得新增必要依賴；`date -d`／`date -r` 不得使用
shellcheck 零警告（`37_shellcheck.bats` 守；新的 `tools/changelog-release` 要加進它的檔案集合）
否定斷言一律用 tests/helpers.bash 的 refute_grep（grep 類）或 refute（其他指令），不得寫 `! cmd`；`35_test_hygiene.bats` 會擋
既有測試語意不變：不刪、不放寬，只允許新增斷言或隨行為改期望值；`04_docs.bats` 的行數上限不得放寬（`skills/run/SKILL.md` ≤60、`skills/plan/SKILL.md` ≤25、`LEADER.md` ≤30）——補規則要改寫既有句子收進去
改任何檔之前先 `grep -l <檔名> tests/unit/*.bats`，並 grep 寫死的計數斷言（`grep -c`、`wc -l`、`-eq <數字>`）：引用它的測試檔不在你的可改欄、而你的改動會讓它紅，就 `[ESCALATE]`，不要自己改
比對 process.md 的行一律錨定行首的時間欄之後（`^[^ ]+ <token>`）；`ruling:`、`更正:` 這類自由文字行裡提到同樣字樣不算
合併相關的行為只用測試內建的假 repo 夾具測（tests/helpers.bash 的 `setup_project`／`fixture_task`），不碰真主樹；測試夾具不得繼承來源 repo HEAD 裡的進行中任務（見 AC1 的夾具一句）；測試裡不寫死未來的絕對日期、不真的 sleep 超過 2 秒
新增檔只有：`tools/changelog-release`、`changes/README.md`、`changes/2026-12-20-parallel.md`、`tests/unit/42_changelog_release.bats`、`tests/unit/25_docs_parallel.bats`；新的 settings 鍵只有 `DK_HOTSPOTS` 一個（`settings.env` 與 `templates/seed/settings.seed.env`）；新的環境變數只有 `DK_MERGE_LOCK_WAIT`；不新增 bin、skill、`.task.env` 鍵
process.md 新的行首 token 只有 `main-sync` 與 `merge-lock`（形狀見共用契約）；既有的行格式一個都不改，`gate1 approved`、`commit <sha> wave <N>`、`task-close …`、`auto-declined: …`、`merge-conflict …` 照舊
本倉是 public：註解、測試、文件、CHANGELOG 小檔不寫下游專案名與其員工名（用「下游專案 A／B」）
面向使用者與員工的文案是繁體中文；不升版：`.dkbo/VERSION` 與 README 的 `VER=` 不動；本任務的變更寫進自己的小檔 `changes/2026-12-20-parallel.md`，**不得改 `CHANGELOG.md` 的 `## Unreleased` 節**（那一節照舊留給已合併與並跑中的任務）
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill 文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`，不得當編輯路徑
取紅一律 cp 到獨立目錄或 `git archive <base>` 解到暫存目錄做，不在 worktree 用 `git stash`／`git checkout -- <檔>`（同波四人共用一個 worktree）
領導跑的是主樹的腳本：本任務的重疊檢查、合併佇列、小檔規則在本任務內一次都不會生效（本任務自己結案時走的是舊版 `dk-task-close`）；report 不得宣稱「本任務已用到」
與 metrics（`.dkbo/tasks/2026-12-20-metrics/`，已過關卡①）並跑：兩邊都改 `.dkbo/skills/run/SKILL.md`、三份 README、`CHANGELOG.md`（metrics 改 `## Unreleased`，本任務只動檔頭說明），合併時預期有機械式衝突，由結案的領導照兩邊原意併起來；本任務不呼叫 metrics 的任何程式，不必等它
backend-queue、backend-overlap、backend-release 送出 `[DONE]` 給 leader 之後，再前景送一則同內容的 `[DONE]` 給 backend-docs；backend-docs 等三則都到了才跑完整測試填條數

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-parallel/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
