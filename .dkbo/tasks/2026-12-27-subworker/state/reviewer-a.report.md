## 規格合規
唯讀審查。在複本裡跑了 59、25_docs_subworker、42、23 四個測試檔，82 條全過；另寫 10 條小實驗（第 2 波重派、未讀 ack、換 session 後 --recheck、結案後重跑 --run、--auto 退回、返工後 state 不變再回報等）。沒有跑整套測試，本機沒有 shellcheck，也沒有 bash 3.2。

- ✅ AC1 `lib/common.sh:113,116,204`、`bin/dk-task-new:16-37`、兩份 settings；測試 59 的 AC1 兩條。
- ✅ AC2 `bin/dk-task-new:10-37,268-298`、`templates/task.env:17`；測試 AC2 兩條。
- ✅ AC3 `bin/dk-task-new:20-32`；測試 AC3。
- ✅ AC4 `bin/dk-spawn:150-155,223-243`；測試 AC4 四條。不合法的 model 全名照舊被 kinds 擋下，不會印出 Agent 工具不收的值（實測）。
- ✅ AC5 `lib/subagent.sh` 的 `dk_sub_first_prompt`；測試 AC5 兩條。實測 pm（主樹）的提示也沒有殘留 pane 字樣。
- ✅ AC6 `bin/dk-spawn:12-25`、`bin/dk-msg:296-311`；測試 AC6 三條。實測換 session 後 `dk-brief-review --recheck` 會失敗、不記輪次，照指路關掉再跑就派出替補。
- ✅ AC6b `lib/subagent.sh:35-47`，用在 `dk-spawn:20,136`、`dk-wave-close:13,206`、`dk-task-close:612-615`；測試 AC6b 兩條。照字面符合，留有一個空窗，見 Minor 1。
- ✅ AC7 `bin/dk-msg:83-97,170-181,286-295`、`lib/subagent.sh` 的 `dk_sub_dev_done`；測試 AC7 五條。實測返工後 state 一字不改、回 `[FIXED]` 或 `[DONE]` 也會再記 dev-done。
- ✅ AC8 `lib/subagent.sh:9-13`，用在 `dk-spawn:54`、`dk-review:33`、`dk-brief-review:20-23`、`dk-task-new:276`；測試 AC8 四條，六個來源都有。
- ✅ AC9 端到端那一條走完清單上每一支；額外實測 `--auto` 退回與 `--no-worktree` 也沒有呼叫 herdr。
- ✅ AC10 `lib/common.sh:119-126,136-144`、`bin/dk-resume:10-13`；測試 AC10 兩條與端到端的 commit 掃描。
- ✅ AC11 `bin/dk-leader:10-27,129-133,201-204,228-235`；測試 AC11 兩條。
- ✅ AC12 `bin/dk-resume:43-56,111-114`、`bin/dk-watch:69-70`；測試 AC12 兩條。
- ✅ AC13 `install.sh:7-22,55-61`、`lib/kinds.sh:25-32`；測試 AC13 三條。
- ✅ AC14 新增 59 號共 35 條。既有測試只改 23 號的鍵數（20→21）。`--changed` 的結果採 backend 報告（9 條紅，逐條比對過乾淨版本或歸因於 nohup），我沒有重跑。
- ✅ AC15 三份 README 各有該節：怎麼選、差別表、每一項限制、官方連結與日期都在；內容與腳本行為相符（含 `settings.local.env` 不收 `DK_WORKERS`）。
- ✅ AC16 LEADER、PROTOCOL、plan、run、brain、init、ENTRY 都有；指令與參數名對過腳本，init 的十五鍵數過相符。
- ✅ AC17 格式符合 `changes/README.md`，+46 與實際條數相符（35＋11）。
- AC18 由領導做，未審。
- 共用契約 ✅ 四個介面與實作一致。所有權 ✅ 沒有越界改檔，`VERSION`、`CHANGELOG.md`、BOSS、佇列的程式都沒動。

## Important
（無）

## Minor
沒有累積的 Minor 要判。以下是這一波新看到的，都不擋 merge；建議順手修第 1 條。

1. `.dkbo/lib/subagent.sh:35`：`dk_sub_idle` 只比 `.redispatch` 快照，沒比派工當下存的 `.spawn` 快照。同一位 dev 在第 2 波再派（或做完後被重派）時，state 還留著上一次的 `status: done`；他改寫 state 之前，`--resume` 與 `dk-wave-close --force` 都不印 TaskStop 提醒，舊的那位可能還在改同一個 worktree。實測：state 留 done → spawn、`--started` → `--resume`，沒有任何提醒。照字面不違反 AC6b（state 確實是 done），窗口只到他第一次寫 state。修法：內容等於 `.blocked/<agent>.spawn` 也當成還沒交。
2. `.dkbo/bin/dk-leader:129`：任務結案後（`.panes` 已刪）再跑 `dk-leader <short> --run`，仍回 0、印「你就是執行領導」並重新綁定已結案的任務（以 `--no-worktree` 的任務放棄後實測）。建議看 `.panes` 不在就拒絕。
3. `.dkbo/bin/dk-wave-open:14` 還沒實體化時的錯誤訊息寫「切 worktree、開 tab 並交棒」，`.dkbo/bin/dk-brief-review:154` 與 `.dkbo/lib/review.sh:84` 派不出人時寫「check herdr」：子代理模式沒有 tab 也沒有 herdr，會誤導。只是用字，不影響行為。
