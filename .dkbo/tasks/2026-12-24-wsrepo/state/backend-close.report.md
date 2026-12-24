# wsrepo-backend-close 報告（波 2）
## 做了什麼
- `.dkbo/bin/dk-task-close` `ms_process`（AC1 邊界）：`conflict` 行之後的第一個結波行也是重測起點（比照 `red`）。衝突未解時 `--no-sync` 留下的 `tests ok` 不再算數，只改到註解與 awk 的一個旗標。
- `tests/unit/49_multirepo_close.bats`：加 3 條（邊界 1 條、AC12 端到端 2 條）。
- AC12：用真的 `dk-ws init`＋`add`（`web` 走 clone、`api` 走 `--move` 搬移），接著 `dk-task-new`→關卡①→`dk-leader --run`→`dk-wave-open`→`dk-spawn`→`dk-wave-close`→`dk-task-close --auto`，全跑產品自己的腳本。兩條都不用改程式就過，沒有發現 `dk-ws` 的問題，沒有發 `[BUG]`。

### 給 backend-docs
- 重測起點多一種：衝突之後的第一個結波行。README 若有列「什麼時候全部重測」要對上。
- 測試條數 `49_multirepo_close` +3。

## 測試
### 紅
$ tests/run.sh -f '審後 --no-sync' tests/unit/49_multirepo_close.bats   # 改 dk-task-close 之前
not ok 1 審後 --no-sync: 衝突未解時 --no-sync 留下的 tests ok 不算數，修復波結波後全部重測（修復波後的 `[ "$status" -eq 7 ]` 那一行失敗）
$ tests/run.sh -f 'AC12' tests/unit/49_multirepo_close.bats   # 獨立目錄的副本，把多 repo 的接入（ms_flow）換成 `:`
not ok 1 AC12: …接入、兩個都重測、--auto 合併（找不到 `main-sync repo api` 行）
not ok 2 AC12: …web 接入後測試紅 → --auto 退回（實際 `merged`，兩個 repo 都被合了）
審查 Important 1（全域約束：不得管線接 `grep -q`），修之前重現：
$ grep -nE '\|[[:space:]]*grep -[a-zA-Z]*q' tests/unit/49_multirepo_close.bats
命中 :56、:257、:258 三行共四處
### 綠
$ grep -nE '\|[[:space:]]*grep -[a-zA-Z]*q' tests/unit/49_multirepo_close.bats
零命中（rc=1）
$ tests/run.sh tests/unit/49_multirepo_close.bats
1..33，33 條 ok
$ tests/run.sh tests/unit/12_task_close.bats tests/unit/33_repos.bats tests/unit/49_multirepo_close.bats
1..171，171 條 ok
$ shellcheck -x .dkbo/bin/dk-task-close .dkbo/lib/repos.sh
零輸出
$ tests/run.sh（交件前一次完整測試）
1..1561，1561 條 ok，0 skip，rc=0（審查修正之後、同波夥伴同時在跑測試）

## 自我審查
- 審查 Important 1 根因：`49_multirepo_close` 的斷言照抄了 `12_task_close` 既有的 `… | grep -q` 寫法，沒對照全域約束；四處改成 here-string，斷言內容不變。`12_task_close` 裡早於本任務的同寫法沒動。
- AC12 是整合測試，寫完就綠，所以用上面的突變副本證明它擋得住「沒接入就合併」。
- AC12 的假的部分：herdr 是 stub，員工的產出、state、report 與審查 verdict 由測試代寫；`dk-ws` 與各 `dk-*` 腳本、git 都是真的。
- 夾具要點：`dk-leader --run` 之後 `HERDR_PANE_ID` 要換成任務 tab 的根 pane，否則 `dk-wave-open` 找不到任務（正常行為，實際的執行領導就在那個 pane）。

## 疑慮
- 沒有在真的多倉產品上實跑過。

---
## 波 1 紀錄（原報告）
#### 做了什麼
- `.dkbo/bin/dk-task-close`：多 repo 另走一組 `ms_*` 函式，單 repo 的流程留在原來的函式裡。
  - AC1：`ms_flow` 是整段流程，`ms_state` 判上次的結果，`ms_sync` 接主分支，`ms_test` 重測。
  - AC2：`ms_check_wave_tests`、`ms_check_cmds`、`ms_check_tip` 逐 repo 判 ⑥ 與 ⑩，退回原因帶 `<名>: `。
  - AC3：`merge_rows` 只列有變更的 repo，子 repo 依序、主 repo 最後；`ms_load` 認出先前已合的 repo，重跑不重合。
- `.dkbo/lib/repos.sh`：新增 `dk_repo_test_key`、`dk_repo_test_cmd`、`dk_repo_merge_sha`（波 2 的推送與雜務可以直接用）。
- 測試：新增 `49_multirepo_close`（30 條，含審查後補的 3 條）、`33_repos` 加 2 條；`12_task_close` 改寫授權的那一條（多 repo `--auto` 不再因多 repo 而退回）。

##### 給 backend-docs 的行為事實
- 有變更的 repo＝任務分支有該 repo 主分支沒有的 commit。沒變更的不接、不測、不合。
- 接入 log 在 `waves/main-sync.<名>.test.log`。
- 任一子 repo 的主工作樹是 detached HEAD → exit 1；要合的 repo 有進行中的 merge → exit 1。
- exit 4 印 `merged: <名> <sha>、…`、`failed:`、`not attempted:`、git 訊息最後一行。排除原因後重跑同一個指令會接著合。README 現有 exit 4 那列寫「不要整個重跑」，對多 repo 已經不對。
- 成功時 stdout 在 `merged <sha>` 下一行、report 在 `摘要：` 下一行印 `合併：api <sha>・shared 沒有變更・main <sha>`。
- 修復波後重跑，會把有變更的 repo 全部重測，不只修復波改的那個。
- `--auto`：主 repo 有變更卻沒有 `DK_TEST_CMD` 一樣退回。

#### 測試
##### 紅
實作前（只有測試檔，`dk-task-close` 未動）：
$ tests/run.sh tests/unit/49_multirepo_close.bats
1..27，25 條 not ok，例如：
not ok 1 AC1: 只有 api 的主分支動了 → 只接 api，有變更的兩個 repo 都重測，沒變更的不測
not ok 17 AC2: 乾淨的多 repo 任務 --auto 直接合併，不接也不測
not ok 25 AC3: 中途失敗 → exit 4，列出已合（含 sha）、失敗、還沒碰的；重跑接著合完、已合的不重合
實作前就綠的 2 條是第 2 條（不該接的不接）與第 27 條（exit 5），它們守的是不變的行為。
`33_repos` 新增的 2 條與 `12_task_close` 改寫的那一條和實作同時寫入，事後在獨立目錄（`git archive c9c73b0` 加新測試檔）補取紅：
$ tests/run.sh -f 'dk_repo_test_key|dk_repo_merge_sha|autofinish ②' tests/unit/12_task_close.bats tests/unit/33_repos.bats
1..3，3 條都是 not ok
審查後補的 3 條（改程式之前）：
$ tests/run.sh -f '審後' tests/unit/49_multirepo_close.bats
1..3，3 條都是 not ok（Minor 1 兩條、Minor 7 一條）
##### 綠
$ tests/run.sh tests/unit/12_task_close.bats tests/unit/33_repos.bats tests/unit/49_multirepo_close.bats
1..165，165 條 ok，rc=0
$ shellcheck -x .dkbo/bin/dk-task-close .dkbo/lib/repos.sh
零輸出
$ tests/run.sh（交件前一次完整測試；夥伴同時在跑測試、也還在改檔）
1..1512，1510 ok、2 not ok、沒有 skip，rc=1
not ok 1005 brloop AC4a: 第 1 輪切片與直接 dk_render 範本的產出逐字相同（could not spawn reviewer p1）
not ok 1020 brloop AC4b: 第 4 輪收斂 → --recheck 不受上限擋，記 round 5；帶 --over-cap 仍擋且沒有新行
$ tests/run.sh tests/unit/28_brief_review.bats（這 2 條所在的檔，單獨重跑 3 次）
3 次都是 51 條全綠；base c9c73b0 重跑 2 次也全綠。完整測試沒有再跑第二次
審查修復後：
$ tests/run.sh tests/unit/12_task_close.bats tests/unit/49_multirepo_close.bats
1..143，143 條 ok；shellcheck 零輸出
$ tests/run.sh（修復後的完整測試）
1..1525，1525 條 ok，沒有 skip，rc=0；先前偶發紅的 28_brief_review 這次也是綠的
#### 自我審查
- 審查 Minor 1 根因：`ms_process` 只把接入行與紅後的結波行當成「之後要重測」的起點，沒有算 `conflict` 行，所以修復波解掉衝突後狀態是 `none`。現在 `conflict` 行也算起點。
- 審查 Minor 7 根因：還原失敗只寫 stderr，stdout 那句「都已還原」是寫死的。現在還原失敗會在 stdout 點名 repo 與要退回的 sha，也不再說都已還原。
- 副作用：衝突之後不修就用 `--no-sync` 重跑，會先跑一次測試，再由預檢擋下。
- 多 repo 接入衝突、不帶 `--auto` 時，除了契約的 `main-sync repo <名> conflict:` 行，還多寫一行既有形狀的 `merge-conflict <分支> repos: …`。原因：既有測試「多 repo 任一個衝突」斷言有這一行，不能放寬；它也讓任務 tab 顯示「等你決定」。
- 還原接入用 `git reset --keep`，不用 `--hard`：有人同時改 worktree 時寧可還原失敗並印警告，也不丟檔。
- 實作後自查改過一處：真合併的輸出原本用 `$(…)` 接，post-merge 鉤子留背景行程時會卡住，改成導到暫存檔；單 repo 照舊丟 `/dev/null`。
- 單 repo 路徑唯一的差別是真合併的 stdin 改成 `/dev/null`（鉤子不會再吃到迴圈的輸入）。
#### 疑慮
- 完整測試那 2 條紅沒有找到根因，只能說是偶發：單獨重跑重現不出來。那條路徑（`dk-brief-review` → `dk-spawn`）會載入 `lib/repos.sh`，但我在裡面只新增函式，沒有改既有的。請 backend-docs 收齊後跑完整測試時留意 `28_brief_review`。
- 只在兩個子 repo 加一個主 repo 的假夾具上驗過，沒有在真的多倉產品上跑過；用 `dk-ws` 建出來的產品要等波 2 的 AC12。
- 先前已合的 repo 不再重測。exit 4 之後另一個 repo 又接了主分支時，重測只涵蓋還沒合的 repo（照 brief 對「有變更的 repo」的定義）。
