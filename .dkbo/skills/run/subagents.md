# 子代理模式：領導照這篇派員工

只在這個任務的 `.task.env` 是 `DK_TASK_WORKERS="subagents"` 時用（`dk-resume` 會印「員工（子代理模式）」）。流程、閘、紀錄、裁定都照 plan 篇與 run 篇；這裡只寫不一樣的地方。怎麼選、差別與限制見 `.dkbo/README.md`「派員工的方式：多窗格或子代理」。

腳本不會自己開人、叫人、停人：它把 Claude Code 的工具呼叫印出來，**你照抄執行**。看到下面三種輸出就立刻做，漏做等於沒派、沒送、沒停。

| 印出來的 | 誰會印 | 你做什麼 |
|---|---|---|
| `Agent(subagent_type=…, model=…, effort=…, run_in_background=true, prompt=…)` | `dk-spawn`、`dk-review`、`dk-brief-review` | 逐欄照抄派出，拿到 agent id 就跑 `dk-spawn --bind <agent> <agent id>` |
| `SendMessage(to="<id>", message=…)` | `dk-msg <員工> …`、`dk-msg --relay` | 照抄送出 |
| `TaskStop(task_id="<id>")` | `dk-spawn … --resume`／`--handoff`、`dk-wave-close --agent`、`dk-wave-close --force` | 先停人，再做下一步 |

Agent 工具沒有 `run_in_background` 這一欄就略過它，照樣在背景跑。

## 派工
1. 每派一位就綁一位，沒綁 id 就送不了訊息、也停不了人。不改 model 與 effort：process.md 的 `model` 行記的是印出來的值，改了就對不上。`dk-brief-review` 沒有 `--effort`，要改就改 `roles/reviewer.md` 的檔位，不要手改呼叫。
2. Agent 工具沒有 `effort` 參數就是 Claude Code 太舊（要 2.1.292 以上）：照樣派，另記 `ruling:` 寫明這次沒指定 effort。印出 `CLAUDE_CODE_EFFORT_LEVEL` 的警告也一樣記下來。
3. 印出 `general-purpose` 的警告＝少了 `dkbo-worker` 定義：跑 `.dkbo/install.sh`；`.claude/agents/` 是剛建立的就要重開 session（見「接回」）。沒有警告、但 Agent 工具說沒有 `dkbo-worker`，也是重開 session。
4. 只支援 claude。腳本擋下 codex 或 agy 時照訊息改設定、角色檔或 brief，不要自己換一個 kind 矇混；真的要用就請人另開多窗格任務。
5. 派完就結束這個 turn。員工做完或失敗，Claude Code 會通知你；不要輪詢。

## 員工回來之後
1. 通知裡只有一兩句結論。先看 `messages.log` 與那位的 state，再決定下一步；員工給你的訊息（含 `[ESCALATE]`、`[QUESTION]`）只寫在 `messages.log`，不會另外送到你面前。
2. **每次都跑一次 `dk-msg --relay`**：員工給員工的訊息都在待轉清單，要你轉送才會到。輸出沒看到或被截掉用 `dk-msg --relay --again`。清單裡還有 `[BUG]`、`[FIXED]`、`[QUESTION]`、`[ANSWER]` 時，`dk-wave-close` 會拒絕結波。
3. 本波 dev 全員完成看 process.md 的 `dev-done wave N`（沒有守望推給你的那則聚合訊息）；有這一行就照 run 篇派審查。
4. 員工結束了但 state 還不是 `done`：它在等人、等回覆，或做到一半。看它最後一則說在等什麼，補上之後用 `dk-msg <員工> "[TASK] …"` 叫回來。
5. 通知說失敗（撞額度、API 錯誤）：state 還在。撞額度就等恢復，再 `dk-msg` 叫回或 `dk-spawn … --resume` 重派；不能換 kind。reviewer 失敗就在裁定行寫 `<別名>: skipped (<理由>)`，或再跑一次 `dk-review`。
6. 沒有逾時提醒。覺得太久就跑 `dk-resume` 看每位「派出 N min」與 state。

## 停人與結波
- 關一位用 `dk-wave-close --agent <agent>`，照印出的 `TaskStop` 停掉。還沒轉給他的訊息會印出來並清掉，要處理就在重派之後自己再送一次。
- `dk-wave-close --force` 之前**先停人**：腳本停不了還在跑的員工，它會先 commit，之後寫的檔會留在 worktree。
- 退回 `[BUG]` 之後，舊的 `status: done` 會留到員工改寫它為止，這段時間結波不會擋。等到 `[FIXED]` 再結波。
- 印出「主樹在這一波期間變了」：多半是員工忘了 `cd` 到 worktree。自己看那幾個檔，是誤改就搬進 worktree 或還原；這項只警告、不擋，也看不到被 gitignore 的檔。
- 沒有任務 tab：結案方式選「自動合併並關 tab」等於「自動合併」。

## 接回（/clear、重開 session、當機）
1. 先把沒寫下的裁定存檔，也儘量等員工都停下來再 `/clear`。
2. 清完叫 `/dkbo-run`，跑 `dk-resume <短名>`。**短名一定要帶**：session id 可能變了，要重新綁定；之後就不用帶。不會自動補回進度。
3. 看板列出每位的 id、state、待轉訊息數與重派指令。`/clear` 之後舊 id 續不了（2.1.358 實測：`No transcript found for agent ID`），直接照那一行重派（dev 與 qa 是 `dk-spawn … --resume`），工作從 state 檔接著做。同一個 session 重開（resume）的才先試 `SendMessage`。state 已是 `done` 的不用重派。
4. 重派前確認舊的那位已經停了，免得兩個人同時改一個 worktree。
