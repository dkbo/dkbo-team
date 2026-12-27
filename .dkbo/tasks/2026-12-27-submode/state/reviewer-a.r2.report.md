# submode 波 1 複看（reviewer-a）

只核我的 3 條 Important 與返工帶來的新問題。`tests/unit/58_submode.bats` 在 scratchpad 副本跑過，22 條全綠。沒跑全套，其他 bats 檔這一輪也沒跑。

## 規格合規
上一輪的 3 條 Important 都已解決。

1. ✅ `--no-worktree` 派工單矛盾：`.dkbo/lib/prompt.sh:44-46` 在 `DK_WORKTREE` 等於專案根時改成「就地做」那句。測試是 `58_submode.bats` 的「返修4」。
2. ✅ 返工時 `dev-done` 提早記：`.dkbo/bin/dk-msg` 子代理分支對 dev 的 `[TASK]`／`[BUG]` 記 `reassign`，`.dkbo/bin/dk-sub` 的 awk 據此作廢舊 `sub-done`，state 沒改過也拒收。測試是「返修1」「返修2」，後者就是我上一輪的重現情境。
3. ✅ AC4 角色檔 kind 檢查太晚：`.dkbo/bin/dk-brief-check` 查波次表每位成員，`.dkbo/bin/dk-wave-open` 在寫任何東西前查本波全員。測試是「返修5」。AC4 改判 ✅。

順帶看過上一輪的 Minor：rework 提示與非 claude 錯誤訊息已修。

## Important
無。

## Minor
本任務累積的 Minor：逐波審查不 triage。

1. `.dkbo/bin/dk-sub`「沒有改過」的拒收也套用在 reviewer 與 qa，但「先改寫 state」的提醒（`.dkbo/bin/dk-msg` 的 `delivered_note`）只給 dev。複看或重驗的人若把 state 寫得一字不差，`dk-sub done` 會拒收，要再請他改一次。這點是讀碼推得，沒實跑。
2. `.dkbo/bin/dk-spawn` 子代理分支讓 pm（`worktree: false`）記 tab 0，與 brief「名詞與做法」的 `.panes` 列 `… 1 0` 不一致。行為與 panes 模式相符，建議領導補一句 brief 或 ruling。
3. 上一輪 Minor 仍在：`dk-msg` 只把 `briefs|state|waves|spawn/` 補成絕對路徑；`58_submode.bats` 的「改 settings 不影響」只 grep `.task.env`。
