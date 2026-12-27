## 規格合規
由另一位核對。

## Important
I1–I3 已在 scratchpad 副本用暫時 bats 重現（原樹未動）；既有 tests/unit/58 15 條全綠。

1. `.dkbo/bin/dk-sub:24` 舊的 `status: done` 直接被當成本次交件。
   - 觸發：state 檔跨波、跨 `--resume`／`--handoff`、跨返工沿用。先有 done 的 state/backend.md，再 `dk-spawn backend`，子代理還沒寫任何東西（掛掉、回 [ESCALATE]、或領導跑太早）就 `dk-sub done backend`。
   - 實測：exit 0，記 `sub-done` 與 `dev-done wave 1`。
   - 後果：沒做的工作被當成完成。`dk-wave-close` 的 gate 0 只看 `status: done`，gate b 也吃舊 report，整波可關；reviewer-a 第二波沿用同名 state 檔同樣中。
   - panes 模式由守望比對 `.blocked/<agent>.spawn`／`.assign` 的 cksum 擋掉；子代理模式 dk-spawn 有寫 `.spawn` 卻沒人讀，`dk-msg` 的 [TASK]／[BUG]（`.dkbo/bin/dk-msg:108`）也不存快照。
   - 修法：dk-sub done 比對 `.spawn`／指派快照，內容沒變就拒絕；dk-msg 子代理分支對 [TASK]／[BUG] 存指派快照。

2. `.dkbo/bin/dk-leader:115` `--run` 做到一半中斷後永遠卡住。
   - 觸發：`.repos` 在切 worktree 與跑依賴鉤子之前就寫好（`:177`），`DK_WORKTREE`／`DK_BASE` 最後才寫（`:218`）。子代理模式下 `--run` 是領導用 Bash 工具跑的，`DK_SETUP_CMD` 太久被逾時砍掉（或 Ctrl-C、session 中斷）就停在中間。
   - 實測（`DK_SETUP_CMD="sleep 20"`，`timeout 4 dk-leader login --run`）：`.repos` 在、`DK_WORKTREE=""`。重跑印「已實體化」exit 0；`dk-wave-open 1` 回「任務尚未實體化…先 dk-leader login --run」，兩邊互指。
   - 後果：只能手改 `.task.env` 或刪 `.repos`／worktree／分支；違反「重跑是幂等的」。
   - 修法：提早返回的條件加上 `DK_WORKTREE` 非空；空的就從 `.repos` 補寫或收掉重切。

3. `.dkbo/lib/prompt.sh:42` `--no-worktree` 的子代理任務，派工單自相矛盾。
   - 觸發：`dk-task-new … --staff subagent --no-worktree` → `--run` → `dk-wave-open` → `dk-spawn backend`。
   - 實測：派工單寫「工作目錄：<主樹>…除了下面兩個檔不要改主樹」。
   - 後果：dev 照字面就不能改任何程式（回 ESCALATE 或只寫 state 就交件，後者再配上 I1 會放行）。
   - 修法：cwd 等於專案根時拿掉這半句，改成「只改切片所有權內的檔」。

## Minor
本任務累積的 Minor：切片這一段沒有列出任何條目（逐波審查不 triage），無可判定。

- `.dkbo/bin/dk-task-new:255` 「同時只一個子代理任務」是先查後建、沒有鎖：兩個 `dk-task-new --staff subagent` 並跑，實測兩個都 exit 0；`.sessions/subagent` 由後寫者覆蓋。單一領導很少碰到；可用 `flock` 或 `mkdir` 鎖。
- `.dkbo/bin/dk-spawn:141` 顧問角色（`worktree: false`，pm）在子代理模式記 `tab_no=1`，實測 `dk-wave-open 1` 以「live panes remain (1)」拒絕；panes 模式記 0、不算在場（`.dkbo/bin/dk-wave-open:19`）。brief 寫的是 `1 0`，要改得先問；可用 `dk-wave-close --agent` 解。
- `.dkbo/bin/dk-msg:108` 子代理分支提早 exit，領導轉 `[BUG]` 給 dev 時看不到「記一行 dk-process rework」提醒（`:169`），首次通過率容易漏記。
- `.dkbo/lib/submode.sh:15` 主樹快照只看主 repo；多 repo 任務寫到其他 repo 的主樹不會被 gate 抓到。AC8 只寫「主樹」，建議在限制文件註明（`.gitignore` 掉的檔同樣看不到）。
- `.dkbo/bin/dk-ship:45` 有設 `DK_PR_BASE` 時，子代理任務結案後的交付仍可能呼叫 `herdr notification`（失敗吞掉，不影響結果）；AC2 的端到端測試把 `DK_PR_BASE` 清空，沒涵蓋。
- `tests/unit/58_submode.bats` 沒有 I1（舊 done）、I2（中斷重跑）、I3（--no-worktree 派工單）的案例。
