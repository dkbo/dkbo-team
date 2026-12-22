# backend-queue 報告（波 1）
## 做了什麼
AC3–AC4：`.dkbo/bin/dk-task-close` 改成合併佇列，`tests/unit/12_task_close.bats` 補測試。

- **佇列鎖**（`take_lock`）：前置檢查（report、沒有活著的 pane、尚未實體化、worktree 乾淨）都過了之後、`fill_timeline` 之前取 `$DK_ROOT/.sessions/merge.lock`（`flock -w`，`DK_MERGE_LOCK_WAIT` 秒，預設 1800，非整數就退回 1800），fd 7 持有到行程結束。等不到：記 `merge-lock timeout`、印 `dk-task-close: 另一個任務正在結案（merge.lock），稍後重跑`、exit 1。沒有 flock：stderr 警告、記 `merge-lock unavailable`、不加鎖照舊往下走。`--abandon` 在取鎖之前就結束，所以不取鎖。背景關 tab 的 `setsid`／`nohup` 與測試指令都以 `7>&-` 起，不會繼承這把鎖。
- **接主分支**（`sync_eligible`／`needs_sync`／`main_sync`）：只對單 repo、有 worktree、非 legacy（有 `DK_BASE`）的任務做，而且放在合併前那一次 `fill_timeline`／`commit_memory` **之後**。「需要接」的判定是 `git rev-list --count <分支>..HEAD -- . ':(exclude)<rel>/tasks' ':(exclude)<rel>/decisions.md'` 不為 0；主分支只動任務記憶就不接、不記 `main-sync`。接法是在 worktree 裡 `git merge --no-ff --no-edit <主分支完整 sha>`（不 rebase）：
  - 衝突：用 `diff --diff-filter=U` 列出衝突檔、`merge --abort`、記 `main-sync conflict: <檔…>`，接著 `commit_memory`、印衝突檔與「一個 repo 都沒有合併；worktree 與分支保留」、exit 3。
  - 接上了：記 `main-sync <前> <主> <後>`（都是短 sha），測試環境照 `dk-wave-close` 的 gate c（剝掉 `DK_*`／`HERDR_*`），log 寫到 `waves/main-sync.test.log`。綠：記 `tests ok (<cmd>)`，往下走預檢與合併。紅：記 `tests failed (<cmd>)`，merge commit 留在分支上，`commit_memory`、印 log 最後 20 行、exit 7。`DK_TEST_CMD` 空：stderr 印「接主分支後沒有測試」、記 `tests skipped (no DK_TEST_CMD)`、照常合併。
- **blocked**（`sync_state` 印 `failed`；審查修復後取代原本的 `sync_blocked`）：最後一條 `commit <sha> wave <N>` 之後，最後一條 `main-sync tests` 行是 `failed`，而且分支 HEAD 仍是那次接入的 `<後>` → 記 `main-sync blocked: 接主分支後測試紅、還沒有修復波`、印同一句、exit 7。`--no-sync` 繞不過這一關；帶 `--auto` 時由 ⑥ 先退回。
- **`--no-sync`**：跳過接主分支、記 `main-sync skipped: --no-sync`，其餘照舊（預檢衝突照舊是 `merge-conflict`、exit 3）。與 `--auto` 或 `--abandon` 同時給 → `dk_die`。`--abandon` 的原因參數也不再把 `--no-sync` 吃成原因。
- **`--auto` 新順序**：前置 → 取鎖 → ①② → ③–⑦、⑩ → 需要接就接 → ⑧ → ⑨ 預檢 → 合併。
  - ⑥ 多一條：process.md 有任何 `main-sync tests failed` 行 →「接主分支後測試紅過」。
  - ⑧ 從 `auto_check_rest` 搬出來，在接入那一步判：衝突 →「接主分支有衝突」、紅 →「接主分支後測試紅」、沒有測試指令 →「接主分支後沒有測試」。三者都直接 `auto_decline`（exit 6、不跑預檢）。legacy 照舊用原本的原因文字，而且照舊會跑預檢。
  - ⑩（`check_tip`）：從最後一條 commit 行的 sha 開始走 `main-sync` 鏈，`<前>` 與目前 sha 用前綴比對、兩個方向都比，對不上就停；走到的 sha 要是分支 HEAD 的前綴。接入成功後再驗一次。
- 檔頭的退出碼註解：補上 7、改寫 3 的說法、加了合併佇列的說明。

改了期望值的既有測試（行為改了，照 AC 改）：
- `conflict aborts with exit 3`：衝突改在接主分支那一步抓到，grep 的字樣從 `merge-conflict` 換成 `main-sync conflict: f.txt`，exit 3 與「保留綁定、主樹乾淨」兩個斷言照舊。
- `autofinish 退回⑧: 主分支在開工後有新 commit`：照 AC4 改成接入、測試綠、自動合併成功。另外補了一條 legacy 版，守住舊的原因文字。
- `autofinish 退回⑨`：非 legacy 任務走不到預檢衝突了，所以這條改用 legacy 任務（刪掉 `DK_BASE`）來守 ⑨ 那條路徑。斷言一條都沒動。

### 審查修復（reviewer-a Important 1、2、Minor 1、2；2026-12-22）
- **Important 1，根因**：`main-sync <前> <主> <後>` 在測試之前就記下，重跑時主分支已是任務分支的祖先，`needs_sync` 為否，就沒有任何地方檢查那次接入有沒有測試結果。修法：`sync_state` 讀最後一條 commit 行之後、最後一次接入（`<後>` 仍是 HEAD）的 tests 結果，新的接入行會清掉舊結果。
  - 沒有 tests 行 → 先補跑（測試段抽成 `sync_test` 共用），紅綠照原規則，`--no-sync` 也繞不過。補跑綠了而主分支又有新變動，會再照常接一次、再測一次。
  - `skipped` 且帶 `--auto` → 每次都退回「接主分支後沒有測試」；補上 `DK_TEST_CMD` 就補跑。不帶 `--auto` 照常合併。
- **Important 2，根因**：前置檢查沒有確認主樹簽在分支上。修法：取鎖之前查 `git symbolic-ref`，detached HEAD 就印原因、exit 1。`--abandon` 不受影響；in-tree 與多 repo 任務也擋（多 repo 只查主樹 `DK_PROJECT_ROOT`）。
- **Minor 1**：`needs_sync` 改成 0 需要／1 不需要／2 查詢失敗；失敗就印原因、`commit_memory`、exit 1，不合併，帶 `--auto` 也一樣。
- **Minor 2**：這次有跑過接入或補跑，合併前再查一次。主分支又動了：`--auto` 用既有原因退回，不帶 `--auto` 只在 stderr 警告後合併。`--no-sync` 不做這次複查。
- 沒有新增 process 行格式或退回原因。
- 改了自己上一輪的一條測試：「⑩ commit A、main-sync A M B」的夾具補一行 `main-sync tests ok (x)`，因為少了它就是「被中斷」的現場，會補跑。斷言沒動。

### 複看修復（第 2 輪 Important 1、Minor 2；AC3 ⑤）
- **根因**：`sync_state` 只認 process.md 的三 sha 行。手動 `git merge` 解衝突、或 merge 完還沒記行就被中斷時沒有這一行，而主分支已是任務分支的祖先，`needs_sync` 也說不需要，所以沒測就合併。
- **修法**：找不到適用的三 sha 行時，再查 `git rev-list --merges <最後結波 sha，沒有就 DK_BASE>..<任務分支>`；有 merge commit 就當成沒有測試結果，走現有的補跑（`--no-sync` 也繞不過）。不補寫三 sha 行。查詢失敗就 exit 1、不合併。
- 補跑紅了之後原封不動重跑，會再測一次、再得到 exit 7，不是 `main-sync blocked`（沒有三 sha 行可認）。同理，補跑綠了卻停在 exit 5 時，下次重跑會再測一次。
- Minor 2：檔頭退出碼註解重新折行，內容沒變。

## 測試
### 紅
**複看修復**（先加 5 條測試，`dk-task-close` 還沒改）
`tests/run.sh -f '複看: ' tests/unit/12_task_close.bats` → 1 ok／4 not ok（輸出 /tmp/claude-1000/s/346587210147/scratchpad/red3.txt），節錄：
```
not ok 1 queue 複看: 衝突 exit 3 後手動解完重跑，測試紅 → exit 7、主分支沒動（--no-sync 也一樣）
#   `run dk-task-close; [ "$status" -eq 7 ]; not_merged' failed
```
本來就綠的是「修復波的結波 commit 就是 HEAD → 不補跑」，它守的是新判斷不誤觸發，不是取紅用的。
**審查修復**（先加 10 條測試，`dk-task-close` 還沒改，在共用 worktree 就地跑）
`tests/run.sh tests/unit/12_task_close.bats` → 97 ok／10 not ok（98–107，新加的 10 條全紅；輸出 /tmp/claude-1000/s/346587210147/scratchpad/red2.txt），節錄：
```
not ok 98 queue 審後: 主樹是 detached HEAD → exit 1、不合併、分支與 worktree 還在、INDEX 不變；--abandon 不受影響
#   `run dk-task-close; [ "$status" -eq 1 ]; [[ "$output" == *"detached HEAD"* ]]' failed
not ok 99 queue 審後: 接入後測試被中斷（沒有 tests 行）→ 重跑補跑測試，紅 → exit 7、主分支沒動
#   `run dk-task-close; [ "$status" -eq 7 ]; not_merged' failed
```
**第一輪**
（實作之前只改了測試檔、dk-task-close 原封不動，在共用 worktree 裡就地跑，沒有用 stash 或 checkout）
`tests/run.sh tests/unit/12_task_close.bats`
→ 81 ok／16 not ok（輸出存在 /tmp/claude-1000/s/691517801857/scratchpad/red.txt），節錄：
```
not ok 82 queue AC3: 接入後測試紅 → exit 7、merge commit 留著；不修就重跑仍 7（blocked，--no-sync 也一樣）；補修復波才合併
#   `run dk-task-close; [ "$status" -eq 7 ]' failed
not ok 91 queue AC4 退回⑧: 接主分支衝突 → exit 6、恰一行 main-sync conflict、沒有 merge-conflict（預檢沒跑）
#   `run dk-task-close --auto; auto_declined '接主分支有衝突'' failed
```
紅的 16 條：3（既有，改了期望值）、55（⑧ 改期望值）、79、81–84、86、88–94、96。

在實作之前就綠的新測試，各有原因：
- 「③ 不成立時主分支也動了」與「⑩ X≠A」：舊碼本來就退回。
- 「--no-sync 與 --auto／--abandon 同時給」：舊碼把它當未知參數 die。
- 「背景關 tab 沒拿著鎖」：舊碼根本沒有鎖。

這幾條是迴歸守門，不是取紅用的。

### 綠
**複看修復**
`tests/run.sh -f '複看: ' tests/unit/12_task_close.bats` → 5 ok、0 not ok。
完整套件：45 個檔逐檔 `tests/run.sh <檔>`、同時跑 5 個 → 1092 ok、0 not ok、0 skip，45 個 rc 都是 0，與 `@test` 總數相符（輸出 /tmp/claude-1000/s/346587210147/scratchpad/full3/）。其中 `12_task_close` 112 條。`shellcheck .dkbo/bin/dk-task-close` 零警告。
`12_task_close` 這一輪 +5，比 HEAD 共多 35 條（77 → 112），取代下面的 30。
**審查修復**
`tests/run.sh tests/unit/12_task_close.bats` → `1..107`，107 ok、0 not ok（輸出 /tmp/claude-1000/s/346587210147/scratchpad/sh_1.txt）。
實作後第一次跑是 106 ok／1 not ok，紅的就是上面說的 ⑩ 夾具，補一行後全綠。
完整套件：45 個檔拆成 4 組、各自 `tests/run.sh <檔…>` 並跑，107＋172＋300＋508＝1087 ok、0 not ok、0 skip，四組 rc=0（同目錄 sh_1.txt～sh_4.txt）；1087 與 `@test` 總數相符。`shellcheck .dkbo/bin/dk-task-close` 零警告。
`12_task_close` 現在比 HEAD 多 30 條（77 → 107），給 docs 更新小檔測試數用。
**第一輪**（下面的條數是當時的數字）
`tests/run.sh tests/unit/12_task_close.bats` → `1..97`，97 ok、0 not ok（輸出存在 /tmp/claude-1000/s/691517801857/scratchpad/g2.txt），節錄：
```
ok 82 queue AC3: 接入後測試紅 → exit 7、merge commit 留著；不修就重跑仍 7（blocked，--no-sync 也一樣）；補修復波才合併
ok 91 queue AC4 退回⑧: 接主分支衝突 → exit 6、恰一行 main-sync conflict、沒有 merge-conflict（預檢沒跑）
```
`shellcheck .dkbo/bin/dk-task-close` → 零警告。
`tests/run.sh tests/unit/26_watch_events.bats tests/unit/39_procs.bats tests/unit/35_test_hygiene.bats tests/unit/37_shellcheck.bats` → 50/50 ok（37 是實跑，不是 skip）。
完整套件 `tests/run.sh`（含同波夥伴當下未 commit 的改動）→ `1..1076`，1076 ok、0 not ok、rc=0（輸出 /tmp/claude-1000/s/691517801857/scratchpad/full.txt；有兩行 ok 被 getcwd 的 stderr 插在行中，計數已含）

## 自我審查
- 第一版是「③–⑦、⑩ 一不成立就馬上 `auto_decline`」，結果既有的「exit 5 優先於所有退回原因」那條紅了。改成這些條件不成立時不接主分支，但照舊跑預檢再退回：預檢只動主樹、做完就 abort，不碰任務分支，符合「不接、不動任務分支」，也保住 exit 5 的優先順序，還能一併列出 ⑨ 的衝突（跟舊行為一樣）。至於接主分支那一步造成的退回（衝突、紅、沒有測試），照 AC4 直接退回、不跑預檢。
- 「沒有 flock」那條測試第一次紅是測試自己的問題：PATH 替身目錄裡的 dk-task-close 是符號連結，`dirname` 解到替身目錄、找不到 `../lib`。改用絕對路徑呼叫就好了，實作沒動。
- fd 選 7：dk-watch 自己的 `--ensure` 鎖用 fd 8，避開它。
- `<前>` 與 `<主>` 用 `rev-parse --short`（至少 7 碼），⑩ 的鏈與 blocked 都用前綴比對，不怕長度不一。
- `needs_sync` 用的 pathspec 排除與舊 ⑧ 一致（`<rel>/tasks`、`<rel>/decisions.md`）。比的範圍改成 `<分支>..HEAD`（舊 ⑧ 是 `DK_BASE..HEAD`），所以接過一次之後就是 0，不會重複接。

## 疑慮
- 鎖等不到（exit 1）時記的 `merge-lock timeout` 行**沒有** `commit_memory`，會留在主樹未提交。理由：這時另一個任務正拿著鎖在動主樹，再去 commit 會搶 `.git/index.lock`。AC 的「process 行不留在主樹未提交」寫的是 exit 3／7 的路徑，所以這裡判斷不違規；領導若要求，可以在 timeout 路徑也 commit。
- ⑩ 在 process.md 完全沒有 `commit … wave` 行時照舊走 `DK_BASE..<分支>` 的計數，不走接入鏈。所以帶 `--auto`、沒有任何結波 commit 行的任務一旦接過主分支，第二次驗 ⑩ 會退回。實務上 `--auto` 的任務一定有結波 commit 行，所以沒有改。
- `DK_TEST_CMD` 空、又帶 `--auto`：照 AC 的順序先接、再由 ⑧ 退回，所以任務分支上會留一個沒測過的 merge commit。之後人不帶 `--auto` 重跑就不會再接（已含主分支），會照常合併。
- 「兩個任務先後結案」那條是序列執行，真的同時結案（鎖互斥）只用「鎖被別的行程拿著」那條間接驗證。合併佇列**尚未在真任務實跑**，本任務自己結案走的是主樹的舊版 `dk-task-close`。
- 「測試被中斷」是用手造的現場測的（真的 merge 一次、只寫三 sha 行），沒有真的砍掉測試行程。
