# wsrepo-backend-chore 報告（波 2）
## 做了什麼
AC10：程式雜務支援多倉。
- `dk-chore --code --repo <名>`：worktree（`.worktrees/chore-<slug>`）與 `chore/<slug>` 分支開在該 repo，記錄檔多一行 `repo=<名>`，員工提示帶 repo 名。多 repo 沒給 `--repo`、名字不認得、非 `--code` 給 `--repo`、單 repo 給 `--repo`：一律 exit 1，什麼都不開。
- `dk-chore-close`：依記錄的 `repo=` 對那個 repo 做主樹檢查、接主分支、依賴鉤子、測試（`DK_SETUP_CMD_<名>`／`DK_TEST_CMD_<名>`，主 repo 用不帶後綴的）、合併與清理。該 repo 沒設測試指令就照既有行為警告後合併，不借主 repo 的。INDEX／關閉行的結果是 `merged <sha>（repo <名>）`。
- 單 repo、非程式雜務、舊記錄檔（沒有 `repo=`）走原路。

給 backend-docs：指令是 `dk-chore <角色> "<交代>" --code --repo <名>`，與共用契約一致，沒有其他新旗標。

## 測試
### 紅
`tests/run.sh tests/unit/11_chore.bats -f 'wsrepo'`（實作前，11 條）
`not ok 1`～`3`、`not ok 5`～`11`；`ok 4`（「不寫 repo=」是守門斷言，現況本來就過）

自我檢查時補的 symlink 案例：`tests/run.sh tests/unit/11_chore.bats -f 'symlink'`
`not ok 1 … [ "$(git -C "$PROJECT" rev-list --merges --count main)" = 1 ]' failed`
### 綠
`tests/run.sh tests/unit/11_chore.bats -f 'wsrepo'`
`1..12`，12 條全 ok
`shellcheck -x .dkbo/bin/dk-chore .dkbo/bin/dk-chore-close`（0.12.0）零警告

### 審查修復（reviewer-a 波 2）
- Important 1：`11_chore` 本波新增的三處 `… | grep -q` 改成 here-string（原有 5 處早於本任務，沒動）。
- Minor 1：合併被未 commit 改動擋住的訊息改用 `${tree}`，多 repo 會點名 repo 與路徑。
- Minor 2：撞到既有的雜務 worktree 時，找出擁有它的 repo，訊息寫明，清理指令指向它。單 repo 訊息不變。

紅：`tests/run.sh tests/unit/11_chore.bats -f '未 commit 改動 → 訊息點名|撞到同一個'`
`not ok 1 … [[ "$output" == *"repo api"* ]] …' failed`、`not ok 2 … [[ "$output" == *"repo api"* ]]' failed`
綠：`tests/run.sh tests/unit/11_chore.bats` → `1..95`，95 條 ok；shellcheck 零警告

### 完整測試
修復後 `tests/run.sh`：`1..1561`，1561 條 ok、0 not ok、0 skip、exit 0（當時 worktree 含同波夥伴未 commit 的改動）。
審查前那一次完整測試依 leader 指示中途停掉，沒有結果。

## 自我審查
- 記錄的 repo 在 `DK_REPOS` 找不到或不是 git 根：停下、什麼都不動（含 `--abandon`）。退回主樹的話，分支查詢落空會把沒合併的雜務記成 done。
- 多 repo 解析出的主 repo 路徑展開過 symlink，會跟 `DK_ROOT` 對不起來、任務記憶排除失效；已改回用 `DK_PROJECT_ROOT`，有測試。
- 本任務之前的 11_chore 測試沒有改、沒有刪，只在檔尾新增。

## 疑慮
- `.dkbo/bin/dk-task-close` 的 `ms_sync`／`ms_needs` 主 repo 走 `.repos` 的解析路徑，是否有同樣的 symlink 問題我沒查（不在我的所有權）。
- 兩個 repo 開同一個 slug 的雜務仍共用 `.worktrees/chore-<slug>` 這個路徑，第二件 exit 1、不覆蓋；要改路徑規則得另外決定。
- 11_chore 跑起來有 `sh: 0: getcwd() failed` 雜訊，實作前的紅燈那次就有。
