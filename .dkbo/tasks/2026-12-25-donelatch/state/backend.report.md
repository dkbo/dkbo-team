# donelatch-backend 報告（波 1）
## 做了什麼
- AC1（`dk-watch` tick）：有非待命的 dev 不是已交件，就刪本波 `devdone`；各人的 `.done` latch 不動。還沒送達的那一則因此作廢。
- AC2：`devdone` 多記每位 dev 推送當時的 cksum（`state=<成員> <cksum>`）；dev 送 `[DONE]` 給 leader 時，`dk-msg` 留一份送出當時的 cksum（`wave-N.<成員>.sent`），守望下一輪認領後比對，不同才重推。
- AC3、AC4（`dk-msg` round_answered）：員工回 leader `[DONE]`／`[FIXED]` 的當下，state 是 `done` 且等於指派快照，就撤掉 `.redispatch` 與 `.spawn`，不等領導收到。
- AC5：排隊當下的 cksum 由前景交給背景；送達時 state 是 `done` 且與它不同，就記 `<agent>.late`。reviewer 逾時時 state 仍是那一份，只推「這次逾時未熔斷，請核對最後一則指派有沒有處理」，不熔斷。還沒送到他就回覆了，便不再補送。
- AC7：`skills/run/SKILL.md` 第 3 步補一句（仍 60 行）、`BACKLOG.md` 刪三列、新增 `changes/2026-12-25-donelatch.md`。
- 與做法提示不同：AC2 不由 `dk-msg` 直接刪 `devdone`，改留 `.sent` 給守望判。守望送訊息的幾秒內標記若被刪，原本的 `>> delivered` 會憑空造出一個「已送達」的標記，之後永遠不推；同一處也改用既有的 `marker_add`。
- 順手整理：畫面判定、reviewer 逾時、qa 閒置三處重複的「這一輪交了嗎」收成一個 `round_done`，判準不變。

## 測試
測試閘（AC8）：`settings.local.env` 的 `DK_TEST_CMD` 原文，在 worktree 跑 → exit 0，537 條 ok（含 11 條 skip），0 條 not ok。
整套與 shellcheck 沒有在本機跑（這台沒裝 shellcheck），由 GitHub CI 判；兩支腳本 `bash -n` 通過。

### 紅
最先在未改動的 worktree 上取過一次紅。之後修了夾具（見自我審查），所以下面是用最終的測試，在獨立目錄（`git archive HEAD` 解出的 base，再蓋上現在的 `tests/`）重取的：

```
LC_ALL=C.UTF-8 tests/run.sh --filter '^donelatch' tests/unit/09_watch.bats
LC_ALL=C.UTF-8 tests/run.sh --filter '^donelatch' tests/unit/06_msg.bats
not ok 1 donelatch: 送達後回 [DONE]／[FIXED] 給 leader 且 state 是同一份 done → 指派快照撤掉；其他情況不動
#   `DK_AGENT=login-backend dk-msg leader "[FIXED] 好了"; [ ! -f "$snap" ]' failed
not ok 1 donelatch AC1: 推過之後 dev 改回 working（守望跑過一輪）再 done → 再推恰好一則
#   `[ "$(pushes)" -eq 2 ]' failed
not ok 2 donelatch AC1: 聚合還沒送達時改回 working，那一則作廢不補送；再交才推一則
#   `[ "$(pushes)" -eq 0 ]; [ ! -f "$d/.blocked/wave-1.devdone" ]' failed
not ok 3 donelatch AC1 端到端（shipci 波 1）：領導的訊息排隊中 dev 自己返工，送達後再交 → 再推一則
#   `[ "$(pushes)" -eq 2 ]' failed
not ok 4 donelatch AC2: 兩輪守望之間改掉又改回 done 並重送 [DONE] → 再推恰好一則
#   `[ "$(pushes)" -eq 2 ]' failed
not ok 8 donelatch AC3 端到端（clearchore 波 1）：排隊的 [BUG] 晚到，送達後回 [DONE]、state 一字未改 → 推恰好一則、不報閒置
#   `[ "$(pushes)" -eq 1 ]; refute_grep '閒置' "$HERDR_STUB_LOG"' failed
not ok 9 donelatch AC3: 回的是 [FIXED] 也算，而且領導還在忙、還沒收到就算
#   `[ -f "$d/.blocked/wave-1.devdone" ]; refute_grep ' idle login-backend' "$d/process.md"' failed
not ok 13 donelatch AC4 端到端（wsrepo 波 1）：排隊的 [TASK] 晚到，reviewer 回了 [DONE] → 不報逾時、兩層都不熔斷
#   `refute_grep 'TIMEOUT\|LIMIT' "$HERDR_STUB_LOG"' failed
not ok 14 donelatch AC4: 領導一直忙、[DONE] 還在等送達時就算已回覆，不報逾時、不熔斷
#   `refute_grep ' timeout ' "$d/process.md"; [ ! -f "$d/.blocked/login-reviewer-b.timeout" ]; no_kind_down' failed
not ok 15 donelatch AC5: done 寫在排隊之後、送達之前而一直沒回覆 → 推一則「未熔斷」的 [TIMEOUT]，送不到下一輪重試
#   `[ "$(grep -c "$late_msg" "$HERDR_STUB_LOG")" -eq 1 ]' failed
not ok 16 donelatch AC5: 那一則還沒送到、他先回覆了 → 不再補送
#   `refute_grep 'TIMEOUT' "$HERDR_STUB_LOG"' failed
```

AC1–AC5 每條都有紅；AC6 的三條端到端（AC1、AC3、AC4）也都紅。

只守既有行為、在 base 上本來就綠的：
- 09_watch：名稱帶「反向」的 8 條（AC2 三條、AC3 三條、AC5 兩條）
- 06_msg：「reviewer 的 [DONE] 最後送不到，照舊記 [UNDELIVERED] 並回非零」

### 綠
同樣的測試，實作之後。指令是測試閘那一條（在 worktree 用 `bash -c` 跑，exit 0），下面的 ok 行是從它的輸出篩出 donelatch 的 20 條：

```
tests/run.sh --version && ls tests/unit/{04,06,07,08,09,10,24,25,26,29,34,35,37}_*.bats | LC_ALL=C.UTF-8 xargs -P4 -I{} tests/run.sh --negative-filter '^dk-task-close 兩條都收' {}
ok 70 donelatch: 送達後回 [DONE]／[FIXED] 給 leader 且 state 是同一份 done → 指派快照撤掉；其他情況不動
ok 71 donelatch: reviewer 的 [DONE] 最後送不到，照舊記 [UNDELIVERED] 並回非零
ok 99 donelatch AC1: 推過之後 dev 改回 working（守望跑過一輪）再 done → 再推恰好一則
ok 100 donelatch AC1: 聚合還沒送達時改回 working，那一則作廢不補送；再交才推一則
ok 101 donelatch AC1 端到端（shipci 波 1）：領導的訊息排隊中 dev 自己返工，送達後再交 → 再推一則
ok 102 donelatch AC2: 兩輪守望之間改掉又改回 done 並重送 [DONE] → 再推恰好一則
ok 103 donelatch AC2 反向: 內容與推送當時相同的 [DONE] 晚到不重推；只改 state 沒送 [DONE] 也不重推
ok 104 donelatch AC2 反向: 送了 [DONE] 之後、聚合之前又改 state，不會每輪重推
ok 105 donelatch AC2 反向: 舊版留下的 devdone（沒有 state= 行）照舊不重推、不報錯
ok 106 donelatch AC3 端到端（clearchore 波 1）：排隊的 [BUG] 晚到，送達後回 [DONE]、state 一字未改 → 推恰好一則、不報閒置
ok 107 donelatch AC3: 回的是 [FIXED] 也算，而且領導還在忙、還沒收到就算
ok 108 donelatch AC3 反向: 送達後還沒回覆 → 不推，逾時照既有閒置提醒、不熔斷
ok 109 donelatch AC3 反向: 送達之前回的 [DONE] 不算這一輪的回覆
ok 110 donelatch AC3 反向: state 不是 done 時送 [FIXED] 不算交件
ok 111 donelatch AC4 端到端（wsrepo 波 1）：排隊的 [TASK] 晚到，reviewer 回了 [DONE] → 不報逾時、兩層都不熔斷
ok 112 donelatch AC4: 領導一直忙、[DONE] 還在等送達時就算已回覆，不報逾時、不熔斷
ok 113 donelatch AC5: done 寫在排隊之後、送達之前而一直沒回覆 → 推一則「未熔斷」的 [TIMEOUT]，送不到下一輪重試
ok 114 donelatch AC5: 那一則還沒送到、他先回覆了 → 不再補送
ok 115 donelatch AC5 反向: 同樣情況但畫面真的有額度字樣，[LIMIT] 照樣熔斷
ok 116 donelatch AC5 反向: 排隊當下就已經是同一份 done，送達後沒動靜 → 照舊逾時並熔斷
```

## 自我審查
- 實作後第一次跑，AC4 端到端那條仍紅。原因在測試：夾具的 `.panes` 還有 frontend 與 qa，額度畫面判到他們身上，不是 reviewer。改成只留 reviewer 後通過，並重新取紅。
- 舊任務沒有 `state=` 行、`.sent`、`.late` 時都走原本的路，有一條測試守著。
- 既有測試沒有刪改。

## 疑慮
- AC5 在 process.md 記的是 `timeout <agent> late (no kind down)`，行首 token 沒有新增，但 `dk-metrics` 的樣式不認得它，不會計入逾時次數。`dk-metrics` 不在我的所有權內，沒有動。
- 晚到、沒回覆、畫面又真的有額度字樣時，領導會收到 `[LIMIT]`（已熔斷）與這則 `[TIMEOUT]`（帶 `(quota?)`）兩則；「未熔斷」指的是逾時這條路徑，所以寫成「這次逾時未熔斷」。
- AC2 的已知限制照 brief：同一間隔內改回一字不差的 `done` 再重送，不會再推。
- 本波沒有 qa，交接只送 leader。
