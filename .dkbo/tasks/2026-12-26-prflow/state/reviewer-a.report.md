# prflow-reviewer-a 報告（波 1）
審查對象：`waves/1.diff`（base bc534a1，25 檔）。結論：**Important 0 條**，Minor 9 條，都不擋合併。

## 規格合規
- ✅ AC1 設定：`push`／`pr` 改指 `deliver`、收件分支上拒絕、多 repo、`DK_GH`／`DK_PUSH_MAIN` 都有擋（`.dkbo/bin/dk-ship:833`）；seed 空、本倉 `beta`、夾具清空
- ✅ AC2 拉回：快轉／一般合併、衝突還原、`merge.lock`、INDEX 三方合併都對。另試「遠端刪列、本機改過」→ 保留本機列。已 staged 的紀錄是例外，見 Minor 1
- ✅ AC3 交付：順序與 brief 一致，推的是檢查過的那個 sha，推送失敗不起監看。小檔檢查比 `pr-policy` 少一項，見 Minor 2
- ✅ AC4 監看：要有 `pull_request` run、合併前重查、`--merge --match-head-commit`、確認 MERGED 後才拉回。另試監看途中主樹切到 `main` → 不動 `main`、建待決項
- ✅ AC5 私有字：另試 14 種 git 設定（`diff.noprefix`、`color.ui=always`、`log.diffMerges=off` 等）、含空白／tab／引號的檔名、CRLF、符號連結、已刪的資料夾，全部擋得下；放行只認那個 sha，同一行被別的 commit 再改會重新擋；錯誤訊息裡的 `merge --squash` 做法照做走得通
- ✅ AC6 長期同意：綁 `DK_PR_BASE` 的值，撤掉後監看中的 PR 也不合併
- ✅ AC7 結案後交付：在最後一次紀錄 commit 之後觸發，背景要等 `merge.lock` 放掉才算 sha；待決項同類不重複
- ✅ AC8 開工前先拉：失敗只警告、等鎖最多 30 秒（`fetch` 沒有上限，見 Minor 7）
- ✅ AC9 精簡測試含未 commit 與未追蹤的檔；乾淨 checkout 清單不變
- ✅ AC10 文件、規則檔、小檔齊，行數上限守住；`dk-boss run` 本來就放行 `dk-ship`，boss 篇寫的 `deliver` 走得通
- ✅ AC11 端到端兩條都在、重跑全過
- ⚠️ AC12 整套 1774 條全綠是 backend-ship 的報告，我沒有重跑整套，只重跑相關檔（見「測試」）；`37_shellcheck` 我這邊有真的跑（0.12.0）、沒 skip
- 越界改檔：無。25 檔都在兩位成員的所有權內，新增檔只有約定的 3 個
- 全域約束：沒有 force push、`--no-verify`、`tee`；差異包的新增行掃過家目錄路徑、email、主機名，沒有命中。`grep -q` 一項見 Minor 3

## Important
無。

## Minor
累積的 Minor：切片沒有列任何一條，不需判定。以下是本波新的，都可以留到之後：
1. `.dkbo/bin/dk-ship:949` 主樹有**已 staged** 的紀錄（與遠端無關的檔）而且要真合併時，git 直接拒絕，`sync` exit 3 說「會被覆蓋」，其實不會。實測重現：`git add` 一個新任務資料夾後 `sync`。平常紀錄不會停在 staged，只有 `dk_commit_memory` add 完 commit 失敗才會；建議訊息補一句「或已 staged」
2. `.dkbo/bin/dk-ship:1164` `fragment_check` 沒查 `pr-policy` 的另一條：進 `beta` 的 PR 不得改 `.dkbo/VERSION`、`CHANGELOG.md`。改到時本機會放行，等 CI 才紅。那是本倉特有的規矩，不補也可以，但註解「規矩同 tools/pr-policy」要改準
3. `tests/unit/56_deliver.bats:168,302,326`（298 行尾也有）寫了 `dk-pending list | grep -q`，違反全域約束的字面。bats 沒開 pipefail，不會誤紅；既有測試也有 82 處同樣寫法
4. `.dkbo/bin/dk-ship:877` `merge_index`：兩邊各自加了**一模一樣**的列，合完會變兩列（實測重現）。AC2 字面是「撞鍵兩列都留」，所以不算錯；完全相同時留一列較好，有人在 GitHub 上按 squash 合併後就可能遇到
5. `.dkbo/bin/dk-ship:903` 兩台主機都派過雜務時，`tasks/_chores/messages.log` 兩邊都在檔尾加行，`sync` 會衝突停下（實測重現）。照 AC2「其他衝突才算衝突」是合規的，但這台與雲端並行時會反覆遇到，建議記進 BACKLOG
6. `.dkbo/bin/dk-ship:1383` 交付的 CI 紅，狀態列只寫 `dk-ship ci <sha>`，沒寫「見 dk-pending」，但待決項其實有建（有 PR 號就省略是舊 PR 流程的寫法）
7. `.dkbo/bin/dk-leader` 開工前的 `sync` 只限制等鎖 30 秒，`git fetch` 沒有時限；網路半通時開工會卡到 TCP 逾時
8. `.dkbo/bin/dk-ship:1322` 監看途中人換了工作分支，通知仍寫「本機 <舊分支> 已更新」，實際更新的是目前那條
9. `tests/unit/56_deliver.bats:306` 「鎖最多等 30 秒」只用 `grep -q '30'` 查腳本裡有沒有這個數字，把上限改壞也不會紅

## 測試
只在暫存副本跑，沒動 worktree。
### 紅
不適用: 審查不寫功能。探查測試裡的紅就是 Minor 1、4、5 的重現：
`tests/run.sh tests/unit/99_exp.bats`（只在暫存副本）
`not ok 1 E1 staged unrelated record`、`not ok 2 E2 identical row both sides`、`not ok 4 E4 chores log on two hosts`；另外 14 條探查全過
### 綠
`tests/run.sh tests/unit/{56_deliver,37_shellcheck,24_portability,25_docs_prflow,25_docs_shipci,54_shard,52_settings_local,23_leader_kind,35_test_hygiene}.bats`
`1..106`，106 ok、0 not ok；skip 1 條（shipci 小檔已在出版時合成，既有的）
`11_chore` 97、`13_leader` 40、`12_task_close` 115（拆兩份跑）：全過
`45_ship` 92 條全過：第一次撞到我設的 280 秒時限，只跑完前 69 條；第 70–92 條另外拆檔補跑
沒跑：整套 `tests/run.sh`（1 核約 30 分鐘，backend-ship 已跑過一次）、真的 GitHub、bash 3.2 實機

## 自我審查
每條 Minor 都對過原始碼；1、4、5 有實測重現，2、3、6–9 是讀碼判斷。

## 疑慮
PR 交付沒在真的 GitHub 上跑過（作者也寫明）。第一次交付請人看著：PR 有沒有觸發 `pull_request` 的 run、合併後有沒有拉回。
