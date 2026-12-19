# backend-watch 報告（波 1）
## 做了什麼
AC6 的 `dk-watch` 與測試部分（`.dkbo/bin/dk-watch`、`tests/unit/09_watch.bats`、`tests/unit/26_watch_events.bats`）。
- 新函式 `block_grace KIND`：子殼 source `kinds/<kind>.sh`，取 `${KIND_BLOCK_GRACE_SEC:-0}`；kind 空、檔不存在、不是數字一律 0（`lib/kinds.sh` 沒動，符合契約）。
- `handle_block`：寬限 > 0 時，第一次看到只寫標記就返回（連畫面命中的 immediate 路徑也不通知）；之後要等 `now - since ≥ 寬限` 才通知，herdr 狀態那條路取 `max(DK_BLOCK_SEC, 寬限)`。通知訊息開頭不變，後面補「（已等 N 秒未自解）」。寬限 0 的程式路徑與原本逐行相同。
- `task_block_clear`（取代 tick 裡的 `rm -f` 標記）：標記還在、寬限 > 0、標記裡沒有 `notified` 時，記 process 一行 `block self-cleared <agent> <N>s`；已通知過領導的不叫自解。
- `chore_tick`：kind 取自 `.sessions/chores/<agent>` 的 `kind=` 行（沒有＝0）；寬限內不通知，超過才通知（同 `max(thr, 寬限)`）；寬限內恢復寫 `tasks/_chores/messages.log`：`<dk_now> dk-watch block self-cleared <agent> <N>s`。
- `events_arm`：命中後 `now` 重取（原本是 `events_tick` 開頭取的，最久會舊 30 秒，寬限會少算）；訂閱沒命中時，若標記在、畫面讀得到且不再有審批字樣，才走 `task_block_clear`（讀不到畫面不算證據）。事件命中走的仍是 `assess → handle_block`，所以不可能在寬限內搶先通知。
- 測試：`09_watch` 新增 12 條、`26_watch_events` 新增 5 條。寬限變數由測試自己寫進夾具的 `kinds/claude.sh`、雜務的 `kind=` 行也自己寫，不依賴 backend-wire；時間一律改標記時間戳，沒有 sleep。

## 測試
### 紅
先寫測試、尚未改 `dk-watch`（輸出存在 scratchpad `red.txt`）：
```
$ tests/run.sh tests/unit/09_watch.bats tests/unit/26_watch_events.bats
1..132
not ok 87 AC6: claude 員工寬限內不通知（herdr blocked 那條路，已過 DK_BLOCK_SEC 仍不通知）
not ok 88 AC6: claude 員工寬限內不通知（畫面審批那條路）；第一次看到只記標記
not ok 89 AC6: 寬限內畫面恢復：刪標記、process 記 block self-cleared、不通知
not ok 90 AC6: 超過寬限通知恰好一次，訊息開頭不變並補已等秒數（herdr blocked 那條路）
not ok 95 AC6 --chores: claude 雜務員工寬限內不通知、不寫 messages.log
not ok 97 AC6 --chores: 寬限內恢復寫 messages.log 一行 block self-cleared
not ok 128 AC6 events: claude 員工命中審批，第一次只記標記、不通知
not ok 129 AC6 events: 寬限內再命中仍不通知；超過寬限通知恰好一次
not ok 130 AC6 events: 寬限內畫面已恢復（訂閱沒命中）刪標記並記 block self-cleared
```
代表性失敗訊息：`# refute_grep: 不該命中卻命中了: \[BLOCKED\] …/.herdr-calls.log`（129）、`# grep: …/tasks/_chores/messages.log: No such file or directory`（97）。
第一次取紅時我把雜務測試的標記路徑寫成檔頭的 `cmark`（載入時展開、`DK_ROOT` 還沒設），造成假綠／假紅；改成測試內的 `cm()` 後重取，上面是修正後的結果。
另 8 條在舊碼本來就綠，是護欄，不是取紅對象：91（畫面審批超過寬限只通知一次）、92（通知後才恢復不算自解）、93（codex 照舊當場通知）、94（無 spawn 紀錄視為 0）、96（雜務超過寬限通知一次）、98（雜務無 `kind=` 行照舊）、131（讀不到畫面不誤記自解）、132（agy 員工事件路徑照舊）。

### 綠
實作之後同一條指令：
```
$ tests/run.sh tests/unit/09_watch.bats tests/unit/26_watch_events.bats
1..132
（無 not ok；132 條全 ok）
$ shellcheck -x .dkbo/bin/dk-watch      # 0.9.0，無輸出、rc=0
```
完整測試（送 DONE 前跑一次，工作樹含同波夥伴未 commit 的改動）：`tests/run.sh` → `1..856`，853 ok、2 not ok：
- 624 `settings.env 有整波逾時這個鍵`（`23_leader_kind.bats:41`）：`grep -c '^DK_' settings.env` 斷言 11，現在是 12，因為 backend-guard 依 AC3 在 `settings.env` 新增 `DK_GUARD_DENY_RE`。非我的檔、非我的改動；但 AC4 又要求 `23_leader_kind` 不改且仍綠，兩條 AC 互相衝突，需要領導裁定（見疑慮）。
- 756 `dk_kind_recover_epoch: codex 算術得 exact`（`34_kind_down.bats:38`）：用 `git archive HEAD` 解到暫存目錄跑，基準版同樣紅。原因是測試寫死目標日 `2026-11-11`，今天 2026-12-19 已過，函式照規格改走 guess。與本任務無關的既有問題。

## 自我審查
- 對照 AC6 逐條：claude 寬限內不通知（tick 的畫面路徑與 herdr 狀態路徑、events、chores 都有測試）；寬限內恢復記 `block self-cleared`（任務寫 process、雜務寫 messages.log，格式同契約）；超過寬限恰好一次；codex／agy 與無 spawn 紀錄者行為不變；雜務舊記錄檔無 `kind=` 視為 0。
- 排除：`handle_block` 用的 `now` 在 tick 是 `local`、在 events 是全域，函式靠動態作用域取值，兩條路都成立；`task_block_clear` 與 `block_selfcleared_secs` 自己取 `date +%s`，不依賴它。
- 排除：events 沒命中時直接清標記會在 herdr 出錯／pane 已關時誤記自解——所以多讀一次畫面確認，讀不到就留給輪詢處理（`pane_text` 失敗回空字串）。
- 已知取捨：events 沒命中那一支每次多一次 `herdr agent read`，只在該 agent 有標記時才發生。
- `test 131` 在舊碼也綠（舊碼根本不會清標記），它守的是新分支不要誤判，不是取紅證據。
- 本波的 hook 與寬限在本任務內不會生效（領導與員工跑的是主樹腳本），所以沒有任何「本波已用到」的宣稱，也沒有啟動 agent 實測。

## 疑慮
- 23_leader_kind 的鍵數斷言（見上）：backend-guard 的 `DK_GUARD_DENY_RE` 讓它從 11 變 12，必須有人改那條斷言（不在我的所有權）。建議領導把 `tests/unit/23_leader_kind.bats` 劃給 backend-guard 或 backend-docs，或 ESCALATE 裁定 AC4 的「不改」字面。
- events 路徑的寬限靠「每輪訂閱重新命中」推進：畫面還卡著時，`--source recent` 會立刻命中，所以約每 `interval`（2 秒）一輪檢查一次；畫面恢復後訂閱要等到下一次 wait-output 逾時（預設 30 秒）才會自己清標記，輪詢那條路（30 秒一輪）通常更早清掉。標記不會留超過一個輪詢週期，但自解那一行的 N 秒可能比實際多幾秒。
- 通知訊息後綴「（已等 N 秒未自解）」在送不到重試時 N 會變大（每輪重算），內容不影響開頭比對。
- `agent_kind` 靠 process.md 的 spawn 行，雜務靠 `kind=` 行；任務裡 `--handoff` 換 kind 時以最後一筆 spawn 為準（既有行為）。

## 複看修復（reviewer-a Important 1）
- 根因：`events_arm` 在訂閱逾時後清標記，只確認「畫面讀得到、沒有審批字樣」，沒看 herdr 的 `agent_status`。claude 的審批 herdr 認得（回 blocked）而字樣不一定命中，那種標記是輪詢 `handle_block "$agent" 0` 在計寬限，被每 ≤30 秒清掉一次，計時永遠到不了 150 秒，還多記假的 `block self-cleared`。
- 修法：`dk-watch` 的 `events_arm` 清標記前加條件，`agent_status` 不是 `blocked` 才呼叫 `task_block_clear`（herdr 取不到狀態時視為非 blocked，與 tick 一致）。
### 紅（修復前）
```
$ tests/run.sh tests/unit/26_watch_events.bats
1..36
not ok 35 AC6 events: herdr 仍回 blocked、畫面沒命中字樣：訂閱逾時不清標記、不記 self-cleared
```
### 綠（修復後）
```
$ tests/run.sh tests/unit/09_watch.bats tests/unit/26_watch_events.bats   → 1..134，無 not ok
$ shellcheck -x .dkbo/bin/dk-watch                                        → 零警告
$ tests/run.sh（完整）                                                    → 1..861，861 ok、0 not ok
```
新增 2 條（26 號）：herdr 仍 blocked 時不清標記不記自解；對照條：herdr 非 blocked 時照樣記 `block self-cleared`。先前完整測試的兩條紅（23／34）現在已綠。
