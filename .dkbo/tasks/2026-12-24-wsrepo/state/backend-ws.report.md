# wsrepo-backend-ws 報告（波 1）
## 做了什麼
新增 `.dkbo/bin/dk-ws`（AC4–AC8），`install.sh`、`14_install.bats`、假 herdr 都不用改。
- **init**：在 `<DK_WS>/.dk-ws.<pid>/` 做完整個產品（複製發佈內容、`install.sh`、設定、第一個 commit、驗 `git status` 為空）才改名過去；失敗不留半個產品。
- **add**：網址／scp／bare 倉用 clone；本機資料夾要 `--move`。搬之前後各拍一份快照（HEAD、分支、所有 ref 含 stash、`git status --ignored`、每個 linked worktree 的狀態），不同就搬回去、exit 1；主 repo commit 失敗也一樣還原。
- **list／check**：只讀，git 一律 `--no-optional-locks`，不碰 index。list 以 tab 分隔；`hub` 不算進 repo 數，例外形態算 1。check 不報 `hub` 缺 `DK_TEST_CMD`（只放紀錄）；主 repo 不叫 `hub` 或例外形態時會報。
- **upgrade**：照 ruling，只有角色檔改過才留著，其餘照換並列出。每個產品在子 shell 裡做，失敗就照 HEAD 還原自己動過的檔再續跑下一個。
- **remote**：`gh` 建倉後查到 `visibility` 是 PRIVATE 才加 origin、才推；推失敗重跑只補推。
- `tests/stub/cli/gh` 加 `api user`、`config get`、`repo create`、`repo view`。

規格沒寫、我補的行為：
- **「保留：<路徑>」行**：upgrade 留著沒換的檔也會在那次 commit 的樹裡，下一次單比「上次 commit 的同一個檔」會判成沒改過而換掉或刪掉。所以把它們記在 commit 內文，下次一併當成改過。人刪掉的角色也這樣記，不會補回來。
- 來源 `.dkbo/` 自己是 `dk-ws` 建的產品時，它自訂或改過的角色不會帶到別的產品。
- `upgrade` 的原話長得像產品名（全小寫英數與 `-`）就 exit 2：否則打錯產品名會被當成授權。
- `--move` 另外擋：來源是符號連結、是 linked worktree、來源自己的 dkbo 有任務／佇列／雜務在跑（任務紀錄存絕對路徑）、`index.lock`、cherry-pick／revert／bisect 做到一半。
- `init`、`add`（含 clone）也擋 `DK_AGENT`；`list`、`check` 只讀，不擋。

## 測試
### 紅
```
$ tests/run.sh tests/unit/48_ws.bats        # dk-ws 還不存在
not ok 1 AC4: init 建出主 repo：只有發佈內容、設定寫好、做了第一個 commit、git status 是空的
# dk-ws init shop --display 我的 商店 → 127
#   .dkbo/bin/dk-ws: No such file or directory
not ok 4 AC5: add 本機 bare 倉與 file:// → clone …      （同因 127）
not ok 14 AC6: list 一個產品一列 …                      （同因 127）
```
當時輸出只看到前 17 條（截斷），看到的全紅，都是同一個原因。第一版實作後另有一條真的紅：
```
not ok 25 AC7: 原話不合格、忘了帶原話（最後一個是產品名）、產品不存在、員工 → exit 2 不動
# dk-ws upgrade shop nope → 0（要 2）
```
根因：打錯的產品名 `nope` 剛好 4 個字，通過原話檢查。「人刪掉的角色」「來源是產品」兩條是實作之後補的，沒有取紅。
領導加的「沒被 git 追蹤而內容不同就跳過」：實作原本就有，測試後補，在 scratchpad 的副本拿掉該判斷取紅：
```
$ tests/run.sh -f "沒被 git 追蹤" tests/unit/48_ws.bats      # 副本，conflict 只看 dirty
not ok 1 AC7: 內容與新版不同而沒被 git 追蹤的檔（未追蹤、被 ignore）→ 該產品跳過並列出 …
```
### 綠
```
$ PATH=<awk 換成 mawk>:$PATH tests/run.sh tests/unit/48_ws.bats
1..32　沒有 not ok
$ tests/run.sh -f "AC7" tests/unit/48_ws.bats        # 加上領導要的測試與斷言之後
1..10　沒有 not ok
$ shellcheck .dkbo/bin/dk-ws tests/stub/cli/gh
（無輸出）
```
完整測試：`tests/run.sh` 依檔案分成兩份互不重疊的分片（58 個檔）同時跑，781＋734＝1515 條全綠，沒有 skip（含 `37_shellcheck`）。
先前開過一輪單線的，我停掉了：跑到一半我改過檔，其中第 7 條紅是我放在 `.dkbo/bin/` 的暫存檔被夾具複製撞上（`cp: cannot stat .dk-ws.new`），不是程式問題；上面的兩片是之後重跑的。
## 自我審查
- 只動了 `.dkbo/bin/dk-ws`、`tests/unit/48_ws.bats`、`tests/stub/cli/gh`，都在所有權內。
- 沒有 bash 4 語法、沒有管線接 `grep -q`、沒有新環境變數（除 `DK_WS`）；`git`、`gh`、`install.sh` 都接 `</dev/null`。
- 腳本裡每個 `rm` 的變數都用 `${x:?}`，空值會停下；遞迴刪除只用在自己剛建的暫存與剛 clone 的資料夾。
## 疑慮
- `remote` 只用假 `gh` 測過，沒有對真的 GitHub 建過倉；`--move` 只搬過測試夾具，沒搬過真的專案。
- 「不同檔案系統」是用假 `stat` 測的；macOS（BSD `stat`、沒有 `/proc`）那條路沒有實跑過。
- 別的使用者的行程讀不到 cwd，`--move` 看不到它們（不印提醒）。
- `remote`：建倉成功但查能見度失敗時，重跑會因倉已存在而建倉失敗、exit 1，要人先到 GitHub 處理那個空倉或用 `--repo` 換名。刻意不自動沿用既有的倉。

# 審查修復（reviewer-a：Important 1、Minor 2、3、5）
| 項 | 根因 | 修法 |
|---|---|---|
| I1 | 列「改過」的條件多了「有基準」，沒基準時清單永遠空 | 拿掉該條件；沒基準時先印一行「查不到基準（…）」再列出每個換掉的檔 |
| M2 | `git check-ignore` 也認只在這台機器有效的全域 excludes | `add`、`check` 改用同一個 `repo_ignored`，不算全域 excludes；同類的 `.git/info/exclude` 也不算 |
| M3 | jq 只挑有字串 cwd 的 agent，沒有的無聲略過 | 印一行提醒並點名，不擋搬移 |
| M5 | 要 commit 與要還原的清單都只來自 `git status`，看不到被忽略的檔 | 清單併入「換掉或新增的檔」，`git add -f`；還原時也清掉 |

紅（先寫測試，對修之前的 `dk-ws` 跑）：
```
$ tests/run.sh -f "審查" tests/unit/48_ws.bats
not ok 1 審查 I1 …　# 輸出沒有「改過、已換成新版，舊版在 git：.dkbo/lib/title.sh」
not ok 2 審查 M2 …　# grep -qx '/web/' .gitignore 失敗
not ok 3 審查 M3 …　# 輸出沒有「提醒」
not ok 4 審查 M5 …　# 失敗還原後 tree 不同（留下 lib/brandnew.sh）
```
綠：
```
$ tests/run.sh -f "審查" tests/unit/48_ws.bats
1..4　ok 1–4
$ shellcheck .dkbo/bin/dk-ws　（無輸出）
```
修復後完整測試：同樣兩片，788＋737＝1525 條全綠，沒有 skip。
已知沒處理：產品裡本來就有、內容跟新版相同但沒進版控的發佈檔，upgrade 不會替它補 commit，也不提示。

# wsrepo-backend-ws 報告（波 2）
## 做了什麼
待命。切片只要我修 AC12 抓到的 `dk-ws` 問題；到交件時 messages.log 沒有給我的波 2 `[BUG]`，沒改任何檔。
## 測試
### 紅
不適用: 波 2 待命，沒有改碼
### 綠
不適用: 波 2 待命，沒有改碼
## 自我審查
- `touched` 是空的。
## 疑慮
- AC12 這時還在 backend-close 手上，之後送來的 `[BUG]` 照修、回 `[FIXED]`。
