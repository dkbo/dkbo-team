# clearchore-backend-chore 報告（波 1）
## 做了什麼
- `.dkbo/bin/dk-chore-close`（AC5、AC6）：`--code` 雜務在關 pane 之前 取 `merge.lock` → 需要時 `git merge --no-ff --no-edit` 接主分支 → `DK_SETUP_CMD` → `DK_TEST_CMD`（剝掉 DK_*／HERDR_*）→ 綠了才照既有流程關 pane、合併。退出碼 0／1／3／7 照契約。
- 新旗標 `--skip-tests "<原因>"`：只略過鉤子與測試；原因寫進關閉行與 INDEX 結論（INDEX 那份把 `|`、`\` 換成全形）。不認得的參數改為 exit 1（原本靜默忽略）。
- `tests/unit/11_chore.bats`：共新增 24 條（原 43 → 67；其中 5 條是審查修正）。

### 審查修正（reviewer-a Important 1、Minor 1、2；ruling 18:41）
- Important 1，根因：關 pane 寫在真合併之前。現在程式雜務是「真合併成功才關 pane」。衝突 → `merge --abort`、exit 3、pane 與 worktree 留著，訊息叫員工在 worktree 接主分支解衝突；主樹未 commit 改動會被覆蓋 → exit 1，不當成衝突。非 `--code`、`--abandon`、legacy 照舊先關 pane。
- ruling 之外多加一道：主樹有 `MERGE_HEAD`（別人的 merge 做到一半）→ exit 1、不動它。否則 `git merge` 失敗後的 `merge --abort` 會丟掉他解到一半的結果。
- Minor 1：真合併、`merge --abort`、`herdr pane close`、記憶 commit 都補 `7>&-`。
- Minor 2：exit 7 的下一步與 uncommitted 的拒絕訊息都寫明測試產物清掉、別 commit。

實作上的取捨（AC 沒寫明的）：
- 「最多 3 次」讀成**重接重測最多 3 次**（含第一次共測 4 次）。要改成總共 3 次就改 `code_gate` 裡的 `-ge 3`。
- test log 在記錄檔刪掉時（合併成功或 `--abandon`）一起刪：`dk-watch --chores` 與 `dk-chore-tidy` 把 `.sessions/chores/*` 每個檔都當成還在跑的雜務，留著會讓守望不退、tidy 永遠拒絕。
- exit 7 印的下一步用 `herdr agent wait … && herdr agent prompt …`（同 brain 篇），不用 `dk-msg`：沒綁任務的領導跑 `dk-msg` 會失敗。
- `DK_TEST_CMD` 空但 `DK_SETUP_CMD` 非空時，鉤子照 AC5 的順序仍會跑。
- 雜務分支有 commit、但 worktree 不見了 → exit 1 不合併（沒地方接主分支與測試）。
- 分支沒有 commit 時不取鎖、不測。

### 第二輪審查修正（reviewer-a Important 2、Minor 7、8；ruling 19:06）
- Important 2，根因：測試跑完只查主分支有沒有前進，沒查雜務分支與 worktree。現在每次跑測試前記下分支 HEAD 與已追蹤檔的 `git status`，綠燈後、真合併前各比對一次，有變 → exit 1、什麼都留著；真合併只合併測過的那個 sha。
- ruling 之外多一道：拿到 `merge.lock` 後重查已追蹤檔是否乾淨（等鎖最多 30 分鐘，開頭那次檢查會過期；不查的話，等待期間改的檔會進基準、被測到、卻不會被合併）。
- 測試後多出的未追蹤檔不擋，刪 worktree 前列出檔名到 stderr。
- Minor 7、8：拿到鎖後與真合併前都查主樹有沒有 `MERGE_HEAD`／`CHERRY_PICK_HEAD`／`REVERT_HEAD`／未解檔，有就 exit 1。
- `11_chore` 再加 6 條（67 → 73）。
- 文件要跟上的對外行為（backend-docs）：exit 1 多了「關卡期間分支有新 commit 或已追蹤檔被改」與「主樹做到一半的 merge／cherry-pick／revert／未解檔」。

### 第三輪審查修正（換人接手；reviewer-a Important 3、4、Minor 10–13；ruling 19:24）
這一節與上面不同的地方以這一節為準（`baseline` 已拿掉）。
- Important 3，根因：關卡比的是「和開測前一樣」，不是「和要合併的 commit 一樣」，所以開測前就有的未 commit 改動會被測到、卻不會被合併。現在 `snapshot` 與 `assert_unchanged` 都要求已追蹤檔乾淨，不乾淨 → exit 1 並列檔名。依賴鉤子之後、`DK_TEST_CMD` 空、`--skip-tests`、每次重接之後、真合併前都適用。
- `assert_unchanged` 改成先查檔、再查 sha：順序反過來時，兩次查詢之間 commit 掉的改動兩邊都看不到。
- 「分支沒有 commit」改用取樣到的 sha 判斷，判斷與合併之間補進來的 commit 不會沒測就合併。
- Important 4：`main_busy` 用 `git symbolic-ref -q HEAD` 擋 detached HEAD（rebase、bisect 做到一半也算）→ exit 1；拿到鎖後與真合併前各查一次。
- Minor 10：訊息列檔名，並說明若是鉤子或測試自己改的，先還原再修，或用 `--skip-tests`。
- Minor 11：接主分支失敗而沒有衝突檔 → exit 1，附 git 的原訊息；有衝突檔才是 exit 3。
- Minor 12：找不到該分支的 worktree → 不論有沒有 commit 都 exit 1。**與 ruling 有一處出入**：herdr 開的舊式雜務（記錄檔 `workspace=` 有值）、git 仍登記該 worktree、目錄已不在、分支沒有 commit 時照舊關閉。既有測試「legacy chore with a herdr workspace…」守著這個行為，而全域約束不准放寬既有測試（ruling 19:41 已接受）。
- Minor 13：未追蹤檔清單只印前 20 行加總數；未 commit 檔的清單也一樣。
- 順手修：找 worktree 的 awk 遇到路徑有空白會截斷，現在的 exit 1 會因此誤擋，改成取整段路徑（沒有另寫測試）。
- `11_chore` 再加 8 條（73 → 81）。
- 文件要跟上（backend-docs）：exit 1 多了「已追蹤檔不乾淨（含依賴鉤子或測試自己改的）」「主樹 detached HEAD」「找不到雜務分支的 worktree」「接主分支失敗但不是衝突」；`11_chore` 現為 81 條，共新增 38 條。

## 測試
### 紅
`tests/run.sh tests/unit/11_chore.bats`（新測試寫好、`dk-chore-close` 未改）
`not ok 45 clearchore AC5: 測試紅 → exit 7、印最後 20 行與下一步，什麼都不動` —— `[ "$status" -eq 7 ]' failed`，輸出 `merged ca610ff`（紅的測試照樣合併）；62 條中 18 條 not ok。
### 綠
`tests/run.sh tests/unit/11_chore.bats`
exit 0，`ok` 62 條、`not ok` 0 條；`shellcheck .dkbo/bin/dk-chore-close` 無輸出。

### 完整測試
- `tests/run.sh`（審查修正之前開跑）→ exit 0，`1..1421`，`ok` 1421、`not ok` 0、skip 0。它跑的期間我與夥伴仍在改檔，不是固定快照。
- 修正之後：`tests/run.sh tests/unit/{11,12,24,29,35,37}_*.bats` → exit 0，`1..198`，`ok` 198、skip 0。

### 審查修正的紅／綠
- 紅：`tests/run.sh tests/unit/11_chore.bats -f 'clearchore AC5: (真合併|主樹|測試在 worktree)'` → `1..5`，5 條全 not ok（例：主樹本地改動那條印 `merge conflict on chore/fix; ask the human`；鉤子那條 `post-merge`、`post-commit` 都看得到 fd 7）。
- 綠：`tests/run.sh tests/unit/11_chore.bats` → exit 0，`ok` 67 條；`shellcheck .dkbo/bin/dk-chore-close` 無輸出。

### 第二輪審查修正的紅／綠
- 紅：`tests/run.sh tests/unit/11_chore.bats -f 'clearchore AC5: (測試期間分支又有|測試期間已追蹤|綠燈之後|等 merge.lock|測試多出|主樹做到一半)'` → `1..6`，6 條全 not ok（前四條的輸出是 `merged <sha>`：沒測過的內容照樣合併）。
- 綠：`tests/run.sh tests/unit/11_chore.bats` → exit 0，`1..73` 全 ok；`shellcheck .dkbo/bin/dk-chore-close` 無輸出。
- `tests/run.sh tests/unit/{11,12,24,29,35,37}_*.bats` → exit 0，`1..204`，`ok` 204、skip 0。第二輪依領導指示沒有重跑整套（結波會跑）。

### 第三輪審查修正的紅／綠
- 紅：`tests/run.sh tests/unit/11_chore.bats -f '(依賴鉤子期間|DK_TEST_CMD 空、依賴|重接主分支的當下|測試自己改到|detached HEAD|不是衝突（|換到別的分支|只列前 20)'` → `1..8`，8 條全 not ok（例：鉤子期間改檔那條印 `merged be80389`；detached HEAD 那條印 `merged 342f9f4`）。
- 綠：`tests/run.sh tests/unit/11_chore.bats` 分兩份同時跑（`-f '^clearchore'` 與其餘）→ `1..38`、`1..43`，共 81 條全 ok、skip 0；`shellcheck .dkbo/bin/dk-chore-close` 無輸出。
- `tests/run.sh tests/unit/{24,29,35,37}_*.bats` → `1..18` 全 ok、skip 0。
- `tests/run.sh tests/unit/12_task_close.bats`（最終版程式上重跑，分兩份同時跑）→ 39＋74，共 113 條全 ok、skip 0。
- 沒有重跑整套：沿用領導 19:06 的指示（結波會跑）。`04_docs`、`25_docs_clearchore` 這輪也沒跑，等文件更新後由 backend-docs 跑。

## 自我審查
- 第一版「沒有 flock」測試紅：測試把 `dk-chore-close` 本身也連進假 PATH，`../lib` 找不到。改呼叫本體路徑；是測試的錯，產品碼沒動。
- `11_chore` 的 log 裡有 `sh: 0: getcwd() failed`：改動前的紅燈那次就有（45 行），屬既有雜訊。
- 既有 `11_chore` 測試一條沒改、沒刪。

- 第三輪：第一版把 Minor 12 做成一律 exit 1，既有的舊式雜務測試紅（`11_chore.bats` 第 89 行）。是產品碼太嚴，不是測試的錯，改成上述例外後綠。
- 第三輪：排除了「只把基準改到鉤子之前取」。那樣擋得住鉤子期間的改動，但重接之後重取基準仍會吸收改動，是同一個洞。

## 疑慮
- 雜務紅燈期間，`dk-chore-tidy` 的「還在跑」清單會多列一個 `<agent>.test.log`（本來就會拒絕，只是訊息多一項）；要消掉得改 `dk-chore-tidy`、`dk-watch`，不在我的所有權。
- 測試若在雜務 worktree 留下沒被 ignore 的檔，重跑會被既有的 uncommitted 檢查擋下。
- legacy 雜務（沒有記錄檔）照舊先關 pane 再合併。
- 會改到已追蹤檔的依賴鉤子或測試指令，會讓程式雜務關不掉，要先修它們，或還原後用 `--skip-tests`（ruling 已列）。
- 沒 commit 的新檔（未追蹤）仍可能被測到卻沒合併，只在刪 worktree 前列檔名（ruling 19:06 已接受）。
- 測試期間改了檔又改回原樣，前後兩次檢查都看不出來。
