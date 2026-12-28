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
