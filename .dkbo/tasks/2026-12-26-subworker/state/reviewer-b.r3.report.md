Important 1 條

# reviewer-b 第 3 輪複看（波 1 增量 r2→r3）
## 規格合規
由另一位核對。第 2 輪的意見逐條重跑：
- Important（guard 名單漏 `dk-boss` 等）✅ 修好。`dk-boss answer`／`grant`、`dk-ws remote`、`dk-verify`、`dk-chore`、`dk-kind up`、`dk-title set` 都擋；`status`、`pending`、`list`、`check` 與不帶參數的查詢放行。分類表看過，沒有分錯類。
- Minor 1（ignored 檔無聲刪掉）✅ 改名成 `.kept-1` 留著並印出路徑，重切成功。帶進一個新問題，見 Important。
- Minor 2（收掉人自己的 worktree）✅ 報錯、exit 1，那個 worktree、分支與 `.env` 都還在。
- Minor 3（鎖）✅ 訊息有 `fuser <鎖檔>`；常駐程式停掉後重跑成功。
- Minor 4（`nice`、`setsid`、`2>&1` 開頭）✅ 都擋。
- 沒有 `agent_id` 時與基底比對：17 種前綴 × 23 條指令 × 8 種後綴，抽 420 條（基底擋 127 條），exit code 與訊息 0 條不同。基底會擋的，子代理也全部擋。

## Important
1. **專案路徑經過 symlink 時，改名留存後會卡住，重跑也不會好** — `.dkbo/bin/dk-leader:165`、`:169`
   - 觸發：三件事同時成立。`--run` 中途被砍；半成品裡有 ignored 檔（有 `node_modules` 就算）；`DK_PROJECT_ROOT` 是 symlink 路徑（例：家目錄是連結）。
   - 原因：改名後 `$rwt` 已不在，只剩拿 `$rwt` 跟 `git worktree list` 比字串。git 印的是真實路徑，比不中，就沒收登記；接著 `git branch -D` 說分支還被那個 worktree 用著。
   - 後果：exit 1，每次重跑都一樣，違反 AC8「重跑要真的備好」。訊息沒說怎麼解。檔案沒丟，都在 `.kept-1`；人工跑 `git worktree prune` 之後重跑就成功（已驗）。
   - 已重現。同樣是 symlink 路徑、但沒有 ignored 檔時重跑成功，所以是這輪改名帶進來的。
   - 建議：改名之前就先取真實路徑（`cd "$rwt" && pwd -P`），登記用它來比、來收。不建議直接跑 `git worktree prune`：會連人自己暫時不在的 worktree 登記一起清。補一條 symlink 專案的測試。

## Minor
1. `.dkbo/hooks/dk-guard:498`：here-string（`<<<`）被當成 heredoc，後面幾行都不檢查。`grep a <<< "x"` 換行接 `git push` 或 `dk-ship push x`，都 exit 0。基底就有，不是這次改壞的，多窗格員工也一樣。可以進 BACKLOG，或先補進檔頭的已知限制。

## 測試
沒有跑專案的測試檔。重現與比對都在 mktemp 夾具裡跑（腳本在 `/tmp/rvb`），沒有改 worktree、主樹或它們的 git 狀態。沒有起真的子代理。
