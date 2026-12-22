# backend-docs 報告（波 1）
## 做了什麼
AC6 的文件部分，名稱、行格式、退出碼與原因文字照共用契約逐字抄：
- `.dkbo/skills/run/SKILL.md`（58 行，沒加行）：「結案」第 3 步寫明 `dk-task-close` 先取 `merge.lock`、需要時 merge 接主分支並重跑 `DK_TEST_CMD`；exit 3 改說成「接主分支或預檢有真衝突」；「故障」的 wave-close 測試失敗條併入 exit 7（開修復波、成員至少 M、結波後重跑；沒開修復波就重跑只會再得到 `main-sync blocked`；選了自動合併的任務接入紅過一次會退回是預期行為）；鎖等不到是別的任務正在結案、稍後重跑。
- `.dkbo/skills/plan/SKILL.md`（20 行）：第 4 步加 `WARN 並跑`（排隊並記 ruling，或縮小所有權）與 `INFO 並跑`（照常並跑）；第 7 步括號「開工後主分支沒動」改成「接主分支後測試一次就綠」。
- `.dkbo/README.md`：結案那條補合併佇列（鎖、`DK_MERGE_LOCK_WAIT`、merge 不 rebase、重跑測試、exit 3／7、`--no-sync`、多 repo／in-tree／legacy 不接）；結案方式那條的 ⑥（`main-sync tests failed` 算紅過）、⑧（接上且 `main-sync tests ok`、三種新退回原因）、⑩（順著 `main-sync` 行走）改寫，「開工後主分支沒動過」那句改掉；新增「多個任務並跑」一條講 `dk-brief-check` 並跑檢查、只 WARN 不擋、planning 也算、`DK_HOTSPOTS`；疑難排解表 exit 3 改寫、補 exit 7 與 `merge.lock` 兩列。
- `README.md`／`README.en.md`：指令表 `dk-task-close`、`dk-task-new / dk-brief-check` 各補半句；目錄樹補 `changes/`、`tools/` 與 settings 鍵 `DK_HOTSPOTS`；「開發與測試」補小檔規則與 `tools/changelog-release`、shellcheck 指令加 `tools/changelog-release`。
- `.dkbo/PROJECT.md`（仍 8 行）：shellcheck 檔案集合補 `.dkbo/hooks/dk-guard`、`tools/changelog-release`。
- `CHANGELOG.md`：只在 `# Changelog` 標題下加一段說明（一行），沒碰 `## Unreleased` 節。
- `changes/2026-12-20-parallel.md`：feat(parallel)、feat(queue)、docs(changelog)、test、升級（並跑）各一條與測試行。
- `tests/unit/25_docs_parallel.bats`（8 條）：run／plan SKILL、`.dkbo/README.md`、兩份頂層 README、PROJECT.md、CHANGELOG 檔頭與 Unreleased 不含本任務、條目（走 `changes_text`）、小檔格式。

## 測試
### 紅
先寫 `tests/unit/25_docs_parallel.bats`、文件都還沒改時：
```
$ tests/run.sh tests/unit/25_docs_parallel.bats
1..8
not ok 1 parallel AC6: run SKILL 寫明取鎖、接主分支、exit 7 與 main-sync blocked，且沒超過 60 行   # run SKILL 缺 exit 7
not ok 2 parallel AC6: plan SKILL 區分 WARN 並跑與 INFO 並跑 …                                   # plan SKILL 缺 WARN 並跑
not ok 3 parallel AC6: .dkbo/README.md 寫合併佇列與並跑檢查的鍵、旗標、行首 token                  # .dkbo/README.md 缺 DK_HOTSPOTS
not ok 4 parallel AC6: 兩份頂層 README 提到 changes/ 與 tools/changelog-release                   # README.md 缺 changes/
not ok 5 parallel AC6: PROJECT.md 的 shellcheck 檔案集合含 tools/changelog-release 與 dk-guard …
not ok 6 parallel AC6: CHANGELOG 檔頭說明小檔與 tools/changelog-release …
not ok 7 parallel AC6: 本任務條目 …   # changes_text: command not found（當時小檔與 helper 都還不存在）
ok 8 … # skip 小檔已在出版時合成（當時小檔不存在）
```
### 綠
改完文件、寫好小檔之後同一條指令：
```
$ tests/run.sh tests/unit/25_docs_parallel.bats
1..8
ok 1 … ok 2 … ok 3 … ok 4 … ok 5 … ok 6 …
not ok 7 … # changes_text: command not found（backend-overlap 擁有的 helper 尚未落地）
ok 8 parallel AC6: 小檔還在時格式合規，恰有一條測試行
```
另跑 `tests/run.sh tests/unit/04_docs.bats tests/unit/25_docs_policy.bats tests/unit/14_install.bats`：除上面那條外全過（run SKILL 58 ≤ 60、plan SKILL 20 ≤ 25、PROJECT.md ≤ 40 的行數上限未放寬）。

三位的 `[DONE]` 到齊後（`changes_text` 已落地），同一條指令 8/8 `ok`，原本紅的第 7 條轉綠。

### 完整套件與填值後複驗
- `tests/run.sh`（四人改動都在共用 worktree）→ `1..1076`，1076 ok、0 not ok、0 skip、rc=0。
- 增量按各檔 `@test` 數對 base `8adbf0e` 實算：1001 → 1076＝+75（`12_task_close` 20、`16_brief_check` 17、`22_ownership` 8、`23_leader_kind` 1、`25_docs_parallel` 8、`42_changelog_release` 21），已填進小檔（原佔位 +8）。
- 填值後重跑 `25_docs_parallel`、`04_docs`、`21_version`、`25_docs_policy`、`42_changelog_release` → `1..73`，無 not ok、rc=0（填值只改小檔一行，沒再跑全套）。
- 暫存副本真的出版一次（`VERSION` 改 9.9.9、`changelog-release 9.9.9 --tests 1076`）→ rc=0，彙總行含 `parallel +75：…`；出版後 `25_docs_parallel` 第 1–7 條 ok、第 8 條依設計 skip。
- `dk-` 腳本的行為沒有另外驗；文件對 `git diff` 的 `dk-brief-check`／`dk-task-close` 人工核對過，沒發現不符。

## 自我審查
- 行數上限都在線內；沒動 `04_docs`／`25_docs_policy` 任何斷言。
- 文件裡的行格式、原因文字、旗標抄自共用契約，並對過實作。
- 小檔與文件不含下游專案名；小檔寫明「尚未實跑」，沒宣稱本任務已用到合併佇列或重疊檢查。

## 疑慮
- 出版時要處理（不屬本任務）：`changelog-release` 的 stderr 提醒會列出 `25_docs_policy.bats:197/243/259/287`（別的任務用 `/^## Unreleased/` 取節），出版 commit 要一併改指。`25_docs_parallel.bats:51` 也在清單上，但那條是「Unreleased 不含 feat(parallel)」的否定斷言，出版後照過（已實驗）。
- `.dkbo/README.md` 會隨 `.dkbo/` 發佈，其中並跑那一條末尾寫「本倉的 CHANGELOG…」，下游讀者可能誤讀成自己的 repo；要改的話一句話即可。
- 合併佇列與重疊檢查尚未在真任務實跑。

## 審查修復（reviewer-a Minor 3、4、6；ruling 67、68；2026-12-22）
根因：文件照共用契約寫，契約沒有涵蓋「接入後測試被中斷」「detached HEAD」「測試期間主分支又動」這幾個狀態，也漏寫了退回後重跑的例外。

- Minor 3：`.dkbo/README.md` 結案方式那條，「不帶 `--auto` 重跑照常合併」補例外（接入紅退回的重跑得到 `main-sync blocked`、exit 7）。
- Minor 4：plan SKILL 第 4 步加「讀不到所有權表」的處理（等對方寫完再跑一次，不等就記 ruling）。
- Minor 6：刪掉 `.dkbo/README.md` 並跑那條末尾的「本倉的 CHANGELOG…」（這份檔會發佈到下游）。上面「疑慮」的同一項已解決。
- 中斷後補跑測試、detached HEAD 不結案：寫進 `.dkbo/README.md`、run SKILL（58 行）、小檔。另依 ruling 68 寫了「測試期間主分支又動」與「查不出就停下」。
- 文件對過 queue 修好的 `dk-task-close`（detached HEAD 檢查、`sync_state`、補跑分支、合併前複查）。

### 紅
`tests/run.sh tests/unit/25_docs_parallel.bats`（先加第 9 條、文件未改）
→ `not ok 9 parallel 修復: …`，`.dkbo/README.md 缺 detached HEAD`。
### 綠
`tests/run.sh tests/unit/25_docs_parallel.bats tests/unit/04_docs.bats tests/unit/25_docs_policy.bats tests/unit/14_install.bats` → `1..61`，無 not ok、rc=0。
完整套件 `tests/run.sh`（含 queue 的修復與本次文件修改）→ `1..1087`，1087 ok、0 not ok、0 skip、rc=0。

小檔測試行：+86（`12_task_close` 30、`16_brief_check` 17、`22_ownership` 8、`23_leader_kind` 1、`25_docs_parallel` 9、`42_changelog_release` 21），與 base `8adbf0e` 的 1001 → 1087 相符。

遺留（queue report 已列，文件沒寫）：中斷剛好落在 merge commit 做完、`main-sync` 三 sha 行還沒寫之間時，不帶 `--auto` 重跑仍會合併沒測過的組合。

## 複看修復（AC3 ⑤；2026-12-22）
根因：文件寫的「中斷後補跑」只涵蓋有 `main-sync` 三 sha 行的情況，沒寫手動解衝突（沒有接入記錄的 merge commit）也要測。

- `.dkbo/README.md` 疑難排解 exit 3 那列、小檔 feat(queue) 子條目：補「手動解完重跑會先補跑測試」（沒有接入測試結果的 merge commit 都一樣，`--no-sync` 不能跳過）。
- 對過 queue 修好的 `sync_state`（`rev-list --merges`）。上一節的「遺留：三 sha 行前中斷仍會合併」已由這次修復解決。
- 小細節（queue report 已列）：這種沒有三 sha 行的情況，補跑紅了後原樣重跑是再測一次、再 exit 7，不是 `main-sync blocked`。

### 紅
`tests/run.sh tests/unit/25_docs_parallel.bats`（第 9 條加斷言、文件未改）→ `not ok 9`，「exit 3 那列沒寫手動解完會補跑」。
### 綠
`tests/run.sh` 跑 `25_docs_parallel`、`04_docs`、`25_docs_policy`、`14_install`、`21_version`、`42_changelog_release`、`35_test_hygiene` → `1..93`，無 not ok、rc=0。

小檔測試行：+91（`12_task_close` 35、其餘不變）。依指示沒跑全套；1001 → 1092 是按各檔 `@test` 數算的，不是全套實跑總數。
