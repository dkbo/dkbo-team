# backend-ship 報告（波 1）
## 做了什麼
- `dk-ship sync`／`deliver`／`auto-deliver`，加上內部入口 `--after-close`（結案腳本叫的）與 `--deliver-auto`（背景跑一次 deliver，做不成就建待決項）。`push`、`pr` 在設了 `DK_PR_BASE` 時 exit 2 指到 `deliver`。
- 兩把鎖：`.sessions/deliver.lock`（deliver 全程、監看的合併那一段）→ `.sessions/merge.lock`（只在動主樹那一段）。git、gh、背景行程都不繼承。
- 私有字：逐 commit 掃新增內容、檔名、訊息（merge commit 用 combined diff，只看對所有父 commit 都新的），最終差異再掃一次加查路徑；放行以完整 sha 存 `.sessions/ship/allow.log`，最終差異與 PR 內文的命中用 blame 對回 commit。
- 監看沿用既有的一 ref 一資料夾，多記 `base`、`auth`；靠長期同意交付的，合併前會再看一次同意還在不在、`DK_PR_BASE` 變了沒。
- `dk-task-close`、`dk-chore-close` 在最後一次紀錄 commit 之後觸發；`dk-leader --run` 切 worktree 前先 sync（鎖最多 30 秒，失敗只警告）。
- 設定：`DK_PR_BASE`（本倉 `"beta"`、seed 空）、`DK_PRIVATE_WORDS`（只認本機檔）；本倉 `DK_TEST_CMD` 改成 `tests/run.sh --changed origin/beta`。
- brief 沒寫、我加的：走 PR 交付的專案，結案清路徑時連專案根也換成 `<專案根>`，程式雜務另外清 `_chores/messages.log` 與 INDEX。原本只清家目錄；專案不在家目錄底下時，每次自動交付都會被自己的路徑檢查擋下（端到端測試抓到的）。`DK_PR_BASE` 空時不變。
## 測試
### 紅
```
$ tests/run.sh tests/unit/56_deliver.bats      # 實作之前，44 條全紅
not ok 6 AC2: 沒有本機 commit → 快轉；有 → 一般合併；已是最新 → 不動
# 要 0，得 2：dk-ship: 用法：dk-ship｜push "<人的原話>"｜ci …（沒有 sync 這個子指令）
not ok 42 AC8: dk-leader --run 先拉再切 worktree …
#   `… [ -f .worktrees/login/o.txt ] …' failed
```
最後兩條（A 被退回 B 照樣交付；放行後 CI 紅再自動交付）是實作之後補的情境測試，一次就過，沒有取紅。
### 綠
```
$ tests/run.sh tests/unit/56_deliver.bats      # 46 條全過（含在下面的整套裡）
ok 6 AC2: 沒有本機 commit → 快轉；有 → 一般合併；已是最新 → 不動
$ tests/run.sh                                 # 整套，交件前跑完一次
1..1774  exit 0，1774 ok、0 not ok；37_shellcheck 沒有 skip（零警告）
# skip 8 條，都是既有的「小檔已在出版時合成」
```
整套另外起過一輪，約 20 秒後我自己停掉（要先補兩條測試），沒有採用它的結果。
## 自我審查
- 用本倉實際改動在暫存 clone 乾跑一次 deliver（假 gh、本機 bare remote）：沒有誤擋，PR 標題與內文正確。
- 私有字、INDEX／BACKLOG 合併、workflow 判斷的 awk 另外用 mawk 跑過 AC2、AC5 的測試，全過。
- 既有測試只改一處：`23_leader_kind` 的設定鍵數 18 → 19（多了 `DK_PR_BASE`，同以往加鍵的做法）。
- `tests/stub/cli/gh` 擴充：合併進 create 時的 base、更新 PR、照 bare repo 現做 PR 狀態。
## 疑慮
- 尚未在真的 GitHub 上實跑。第一次請先看：PR 的 run 有沒有 `event=pull_request`、`mergeable` 多久從 UNKNOWN 變掉、合併後 fetch 看不看得到新 commit（最多重試約 2 秒，之後建待決項，重跑 deliver 會補拉回）。
- 不建 worktree 的任務（in-tree）結案也觸發交付：沒有「合併」這一步，但成果已在工作分支上，照目標「每個任務結案都自動交付」處理。
- 專案完全沒有 workflow 時等不到綠燈，逾時建待決項，不會自己合併。
- 合併紀錄檔衝突的瞬間（毫秒級）若另一個腳本剛好寫 INDEX，那次寫入可能被蓋掉；INDEX 的寫入端本來就不拿 merge.lock，沒動。
- `pull_request` 有 `branches`／`paths` 篩選而沒觸發時，照 AC4 字面會等到逾時。
