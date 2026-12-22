# 多任務並跑：重疊檢查與合併佇列 — 計畫審查第 3 輪（複看切片）
這是計畫審查的**第 3 輪**。前幾輪的 reviewer 提了必改，領導已依那些意見改過 brief，
現在請你再審一次。你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（順序是刻意的）
1. **整份 request 與 brief 從頭讀**，不只看改過的段落，也不只核對上一輪的清單（你是替補的話是前一位的）——
   修一處常在別處引出新問題，只看 diff 的人抓不到
   - 需求原文 /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-parallel/request.md
   - brief /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-parallel/brief.md
2. 照下面的格式把前四段寫完，**寫完之後**才讀前幾輪的報告，逐條核對每條必改的修法
   有沒有在別處引出新問題（新問題照樣算進必改）：
   - /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-parallel/state/reviewer-p1.report.md
   - /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-parallel/state/reviewer-p1.r2.report.md

## 全域約束（全文）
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

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-parallel/state/reviewer-p1.r3.report.md，格式固定
（不是第 1 輪那份、也不是首段提示裡的路徑：每一輪各寫一份，不覆寫上一輪的）
## 需求覆蓋
（逐條對照 request：人要的每一件事，brief 有沒有對應的驗收標準？
  漏的列出來，指明 request 的哪一段沒有被接住）
## 驗收標準可驗證性
（逐條 AC：能不能明確判定過或不過？不能的指出來，並給一個可驗證的改寫）
## 檔案所有權
（成員之間有無重疊或遺漏？有沒有哪條 AC 要動的檔沒有任何人擁有？獨佔資源欄有無漏）
## 波次切法
（順序合理嗎？同一波裡有沒有人其實要等另一個人的產出？共用契約有沒有指定擁有者）
## Minor
（其餘建議）
## 結論
一行，只能是 `可以開工` 或 `要改 N 處`（N = 前四段裡你認為**必須**改的條數）

## 開始與完成
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-parallel/state/reviewer-p1.r3.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r3: <可以開工|要改 N 處>，見 report"
