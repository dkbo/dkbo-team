交代：.gitignore 補任務執行期檔 3 行
在 .dkbo/tasks/*/waves/ 那行下面補三行：.dkbo/tasks/*/.blocked/、.dkbo/tasks/*/.panes、.dkbo/tasks/*/.panes.tmp（install.sh 會補的同樣三行，缺了每次安裝都會改到 .gitignore）。補完在暫存的 clone 裡跑 install.sh，確認 .gitignore 不再被改。
附更新說明 changes/2026-12-28-chore-gitignore.md，一行「- fix(repo): …」，格式見 changes/README.md。
repo 是公開的：commit 與檔案不放 email、session 連結、環境編號；commit 署名只留 Co-Authored-By 那行。
成員：chore-backend-1 (claude / sonnet/medium)
輕量：subagents
branch: chore/gitignore-3
workspace: -
pane: subagent
repo: 
status: working
touched:
結果：

進度（chore-backend-1）：已改 .gitignore 與 changes 小檔並 commit；暫存 clone 跑 install.sh 驗證通過（改前 .gitignore 會變，改後 git status 乾淨）。

## 輕量紀錄（機器寫）
- 做：chore-backend-1（claude sonnet/medium）
- 審：chore-backend-1-rv（claude sonnet/medium）
- 換人：沒有
- 必改：第 1 輪 0 條
- 預計改：.gitignore changes/2026-12-28-chore-gitignore.md
- 範圍外：沒有
- 測試：紅（tests/run.sh --changed origin/beta --jobs 4）
- 結果：abandoned

---
關閉：2026-12-28T04:59 abandoned — .gitignore 補 3 行與 changes 小檔已 commit（2b142d1）；暫存 clone 跑 install.sh 後 git status 乾淨

補充：審過的 commit 2b142d1 沒有丟，改用一般 PR 進 beta，整套測試由 CI 跑。輕量路線收尾被 1 條紅測試擋下：`48_ws_b.bats` 的「審查 M2」在這台雲端機的 beta 原版也紅，因為雲端環境用自己的 git 包裝程式跑唯讀指令，`git check-ignore -v` 印出的路徑不再是 `.git/info/exclude`，`dk-ws` 的 `repo_ignored` 認不出來。跟這次改動無關。
