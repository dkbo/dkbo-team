# 給 backend 的設計提示（領導）
可以有更好的做法，但介面照 brief 的共用契約。
- `lib/subagent.sh` 放子代理模式專屬的函式，被 `common.sh` 或各 bin source。
- `dk_task_workers DIR`：用 sed 從 `.task.env` 讀 `DK_TASK_WORKERS`（不 source、不吃環境繼承值；缺＝panes）。`dk_task_env` 前先 unset 繼承的 `DK_TASK_WORKERS`。專案鍵與任務鍵刻意不同名，因為 `dk_settings` 在 `dk_task_env` 之後跑、會蓋掉同名鍵。
- 把各 bin 頂端的 `dk_require_herdr` 換成「這個任務是 subagents 就放行，否則 dk_require_herdr」；窗格模式的錯誤訊息與順序不變。dk-msg 的雜務路徑照舊要 herdr。
- 綁定鍵 `dk_session_key`：`HERDR_PANE_ID` → `CLAUDE_CODE_SESSION_ID`（檔名加前綴）→ 拒絕。`.sessions/` 不進版控。
- `.panes` 列維持六欄 `<agent> <pane> <epoch> <group> <tab> <slot>`：pane 欄放 `sub:pending`，`--started` 後改 `sub:<agent-id>`；tab 放 1 以上（0 是波外顧問 pm，`worktree: false` 角色照樣放 0）。登記時的 session id 放 `.blocked/<agent>.sub`（記憶 commit 前本來就刪 `.blocked`；確認不會進版控）。`dk_layout_even`、`herdr pane close` 等在子代理模式都不能跑。
- 子代理模式不起守望；原本由 dk-watch 做的「dev 全員完成」改由 dk-msg 收到 dev [DONE] 時判。逾時、blocked、額度都沒有守望，靠完成通知。
- `dk_review_spawn` 用 `$(dk-spawn …)` 收 stdout 並取第一個字當 agent 名，所以 Agent 工具參數要印到 stderr。`dk-brief-review --recheck` 會把 dk-msg 的 stderr 轉出來，SendMessage 的 to／message 在領導送訊時也印 stderr。
- 混合名單要在派任何人、記任何一行之前就擋（`dk_review_kinds` 前）。`review N skipped: all kinds down` 這種提示不要套在被擋的情況。
- `dk-task-close` 的背景關 tab、桌面通知、`agent rename` 在子代理模式跳過。`--auto` 的條件檢查照舊。
- 端到端測試（AC9）用只含必要工具、沒有 herdr 的 PATH，並清掉 `HERDR_*`；另一條用「一被叫就記錄並失敗」的假 herdr。
