# submode 波 1 審查（reviewer-a：逐條核對驗收）

## 規格合規
行號指目前工作樹。測試名指 `tests/unit/58_submode.bats`。

- AC1 ✅ 實作：`.dkbo/settings.env:8`、`.dkbo/bin/dk-task-new:12,111,238,249-250,288-291`、`.dkbo/lib/common.sh:123,129`。測試：`58_submode.bats:31,37,48`。
- AC2 ✅ 實作：各腳本改用 `dk_require_herdr_task`。測試：`58_submode.bats:52`（整串與指定順序一致，herdr 樁未被呼叫）。
- AC3 ✅ 實作：`.dkbo/bin/dk-spawn:113-140,218-231`。測試：`58_submode.bats:84,97`（effort 有設、沒設各一例）。
- AC4 ❌ `--kind`、`DK_REVIEW_KINDS`、審查欄 `kinds:`、`DK_LEADER_KIND` 都有擋。角色檔 kind 要派到那一位才擋，不是「在派任何人之前」（Important 3）。測試 `58_submode.bats:107` 只驗「第一個就派非 claude 角色」。
- AC5 ✅ 實作：`.dkbo/bin/dk-task-new:240-247,289-290`。測試：`58_submode.bats:129`。
- AC6 ✅（字面）實作：`.dkbo/bin/dk-msg:108-127`、`.dkbo/bin/dk-sub`。測試：`58_submode.bats:137,149`。兩位 dev 返工時 dev-done 會提早記（Important 2）；「一律用絕對路徑」只補了四個子目錄（Minor）。
- AC7 ✅ 實作：`.dkbo/bin/dk-task-new:253-260`、`.dkbo/lib/common.sh` 的 `dk_task_dir`／`dk_bind`、`.dkbo/bin/dk-watch:70-71`。測試：`58_submode.bats:165`。
- AC8 ✅ 實作：`.dkbo/lib/submode.sh`、`.dkbo/bin/dk-wave-open:89` 起、`.dkbo/bin/dk-wave-close:115` 起。測試：`58_submode.bats:176,182,190`。
- AC9、AC10：不在本波，未核。
- AC11 ✅ 我在 scratchpad 複本分 4 份跑了全套。紅燈是清單內 8 條（依名稱比對），另有 `09_watch.bats`「AC5: HUP 只寫 signal 行」在並行負載下紅一次，單獨重跑 3 次都綠，判為不穩定。shellcheck 本機沒有，未驗。backend 沒跑全套，卻在 state 寫 AC11 完成。
- 共用契約 ✅ `DK_STAFF_MODE`、`--staff`、`DK_STAFF`、`spawn/<agent>.md`、`dk-sub id`／`done` 名稱與形狀一致。
- 全域約束 ✅ panes 全套無新紅燈；改動在範圍內；沒動 VERSION、CHANGELOG、`.claude/`；掃過 diff 與任務目錄沒有 email、session 連結、環境編號。

## Important
1. **`--no-worktree` 的子代理任務，派工單叫員工不要改自己的工作目錄。** `.dkbo/lib/prompt.sh:42` 無條件寫「除了下面兩個檔不要改主樹」。`--no-worktree` 時 `mcwd`（`.dkbo/bin/dk-spawn:93`）就是主樹。實測派工單：`工作目錄：/tmp/tmp.XXXX。…除了下面兩個檔不要改主樹。`，且「下面兩個檔」指 state 與 report。dev 照做就什麼都不能改，或得自己猜哪句算數。修法：`CWD = DK_PROJECT_ROOT` 時換掉這句，並補 bats。
2. **返工時 `dev-done` 會在還有人沒改完時就記下。** `.dkbo/bin/dk-sub:33-49` 只看歷史的 `sub-done` 與 `status: done`，而 `[BUG]`／`[TASK]`（`.dkbo/bin/dk-msg:108-127`）不會讓舊紀錄失效。實測：backend、frontend 都交過，各送一則 `[BUG]`，只跑 `dk-sub done backend` 就再記一次 `dev-done wave 1 (2: backend, frontend)` 並提示跑 `dk-review-pack 1`。領導會照提示打包到改一半的 worktree。panes 模式靠守望的內容比對避免這件事。這做法符合 AC6 的字面，但結果是錯的。修法例：dk-msg 成功送出 `[BUG]`／`[TASK]` 給 dev 時記一行，dk-sub 的 awk 把它當成 `ok = 0`。
3. **AC4：角色檔 kind 非 claude 時，同波前面的成員已經派出去了。** `.dkbo/bin/dk-spawn:35-38` 是逐人檢查，`dk-brief-check` 與 `dk-wave-open` 都不看成員角色的 kind。實測：qa 角色改成 codex 後 `dk-brief-check` 回 OK，`dk-spawn backend` 成功，接著 `dk-spawn qa` 才失敗，`.panes` 已有 backend。backend 在 report 自我審查寫了這個落差，但沒有 ESCALATE。修法：子代理任務在 `dk-brief-check`（或 `dk-wave-open`）檢查波次表所有成員的角色 kind。

## Minor
本任務累積的 Minor：逐波審查不 triage。

1. `.dkbo/bin/dk-msg:127` 之前就 `exit`，子代理模式下領導送 dev `[BUG]` 不會印 `.dkbo/bin/dk-msg:175` 那句「記一行 rework」提示。返工紀錄容易漏，影響首次通過率。
2. `.dkbo/bin/dk-msg:123` 只把 `briefs|state|waves|spawn/` 補成絕對路徑，`brief.md`、`report.md`、`request.md` 仍是相對路徑。結尾那行有附任務目錄。
3. `.dkbo/bin/dk-msg:124-126`：尾註「再回 [FIXED]」沒說是寫在最後回覆裡；下一行的「不要跑 dk-msg」可以補救。
4. `tests/unit/58_submode.bats:45-46`：「之後改 settings 不影響該任務」只 grep `.task.env`，沒有在改設定後跑任何指令驗行為。
5. `.dkbo/bin/dk-spawn:37`：錯誤訊息組出來是「角色檔 … 的 kind:（或帶 --kind claude） 裡有 'codex'」，讀起來不通。
