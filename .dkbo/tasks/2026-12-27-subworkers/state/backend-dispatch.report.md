# subworkers-backend-dispatch 報告（波 1）
## 做了什麼
- `dk-spawn`：子代理模式不開 pane，寫 `briefs/<state 名>.agent.json`、`.panes` 記 `sub:-`；spawn／model 兩行格式不變。`--agent-id` 登記進 `.panes` 與 `.sessions/sub/<任務>/<agent>`。非 claude 死掉（AC4c）；model／effort 會被環境變數蓋掉時警告並記 `model-override`（AC7）；`--resume`／`--handoff` 換掉舊列與登記，提醒先 TaskStop。
- `dk-msg`：`--as`／`--task`；員工訊息只落盤；領導訊息做既有檢查與 redispatch 後印出 SendMessage 要送的整句；dev 送 [DONE]／[FIXED] 時就地判斷全員交件並記 `dev-done`。
- `lib/prompt.sh`：子代理版首段提示（C5）。
- `lib/review.sh`、`dk-review`、`dk-brief-review`：名單含非 claude 整次死掉（AC4d）。
- `dk-wave-open`、`dk-wave-close`：子代理模式不叫 herdr 與守望；結波與 `--agent` 清登記，`--agent` 提醒 TaskStop。
- `tests/unit/60_workers_dispatch.bats`：27 條（初版 21 條，修復輪加 4 條，複看加 2 條）。
## 測試
### 紅
實作前：`tests/run.sh tests/unit/60_workers_dispatch.bats`
21 條中 20 條 not ok（唯一 ok 的是「多窗格模式不變」那條，本來就該綠），例：
not ok 1 AC6 dk-spawn 不開 pane，產出 agent.json …（`dk-spawn backend --tier M > out 2> err' failed）
修復輪（波 1 審查 3 條必改），改實作前同一指令：25 條中 5 條 not ok
not ok 3（pm 的提示寫任務 worktree，不是主樹）；not ok 16、22（dk-msg 仍印「dk-spawn … --resume 重派」）
not ok 23、24（整波 dk-wave-close 對沒登記、指派後沒再交件的人照樣放行，也沒印清單）
複看 R1，改實作前：`tests/run.sh -f "整波 dk-wave-close" tests/unit/60_workers_dispatch.bats`
not ok 4（--handoff 重派後還沒交件，結波照樣放行）；not ok 5（跨波同名剛派出、state 還是上一波的 done，結波照樣放行）
### 綠
`tests/run.sh tests/unit/60_workers_dispatch.bats`
ok 1..21，0 not ok

測試閘 `tests/run.sh --changed 04a619a`（分 2 份）：1919 條，1910 ok、9 not ok。同 9 條在起點 04a619a 的副本（內容已與 git archive 比對一致）單獨重跑：
- 8 條起點就紅：09_watch 的 AC18、AC5 兩條，45_ship 的 pushurl，26_watch_events 的「兩條都收」，12_task_close 的「沒有 flock」，39_procs 三條。
- 1 條是這一波新的紅，不在我的檔：23_leader_kind.bats:41 寫死 settings.env 有 20 個 `DK_` 鍵，backend-task 照 AC1 加了 `DK_WORKERS` 就變 21。
- 閘跑的時候 backend-task 還在改自己的檔，整套要由領導在兩人都交件後再跑一次。
shellcheck（PROJECT.md 的檔案集合）：零告警。
修復輪：`tests/run.sh tests/unit/60_workers_dispatch.bats` → 25 條全 ok。
相關既有測試 06、07、08、18、20、22、27、28、37、41、49 加 59、60，分兩份跑：226＋231 條全 ok。shellcheck 零告警。整套由領導跑。
複看 R1：59、60、37 共 57 條全 ok（60 是 27 條）；08、22、27、49 共 108 條全 ok；shellcheck 零告警。
## 自我審查
- 複看 R1 根因：派工快照 `.spawn` 與指派快照 `.redispatch` 都代表「還沒交」，結波閘只比了後者。[DONE]／[FIXED] 收訊原本就會兩個一起撤，60 有斷言。
- 修復輪根因：① 整波結波照搬多窗格的「關掉就停了」，但清紀錄停不了子代理；② dk-msg 自己寫了一份重派指令，跟 dk-resume 不一致；③ 子代理分支沒跟上 `worktree: false` 用主樹的規則。
- 修復輪改了 60 既有的四條測試：整波結波前補登記（兩條），訊息斷言改成指向 dk-resume（一條），pm 補提示目錄的斷言（一條）。
- 既有 bats 沒有改動；多窗格路徑只多了 `sub=0` 的判斷。
- 子代理模式的測試都換上「被呼叫就記錄並失敗」的 herdr 替身，派工、訊息、審查、結波的主要路徑各有零次呼叫的斷言（提示文字、環境變數覆寫、待命等幾條沒加這句）；帶 `HERDR_ENV`、`HERDR_PANE_ID` 的情況也測了。
- 重派已交件的 dev：多窗格刻意保留 latch（防守望誤推），子代理模式沒有守望，改成一起清掉，才符合「重派後再交再記」。
## 疑慮
- 契約沒寫、我自己加的：① `dk-spawn` 對已在 `.panes` 又沒帶 `--resume` 的人會死掉，避免重複列；② [FIXED] 也會觸發全員交件判斷，因為 PROTOCOL 規定 [BUG] 要回 [FIXED]；③ 領導送訊給不是這個 session 登記的人時，照印但多一句「可能續不到」。
- 提示內容只驗了文字，沒有用真的子代理跑過（AC13 由領導實跑）。
- 要領導裁定：23_leader_kind.bats:41 的鍵數 20→21。AC1 一定要加鍵，全域約束又說改既有測試要先 ESCALATE；這兩個檔都不歸我，我沒動。
- 紅的那次跑的是測試初稿；實作後改過測試三處：TaskStop 訊息的字序、recheck 失敗訊息的比對字串、夾具 brief 的 `kinds: claude codex` 改成 claude（backend-task 的 dk-brief-check 照 AC4b 會擋）。
- 整波結波只擋波次表上沒登記的成員；沒登記的 reviewer 不擋，只在清單裡標「沒登記 agentId」。
