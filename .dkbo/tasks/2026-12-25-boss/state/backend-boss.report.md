# backend-boss 報告（波 1）
## 做了什麼
- 新增 `.dkbo/bin/dk-boss`：契約裡的 17 個子指令、背景排程器（`--scheduler`）、除錯與測試用的單輪（`--tick`）。
- 新增 `tests/unit/50_boss.bats`；`tests/unit/48_ws.bats` 加一條「`.boss/` 不當成產品」。`dk-ws` 沒有改：現行掃法本來就掃不到點開頭的資料夾，那條測試一開始就是綠的（守現況，沒有紅）。
- 狀態集中在 `<DK_WS>/.boss/state/boss.json`（單、題、入列紀錄、還沒送出的叫醒），用 jq 改、寫旁邊再改名、`boss.lock` 保護；拿不到鎖就 exit 1，不照舊往下走（兩邊一起派會超過名額）。
- 叫醒走 outbox：先落檔，背景等 BOSS 閒下來送一則，送到才拿掉。等 BOSS 的時候排程照走。

要給審查與文件知道的判斷（brief 沒寫死的地方）：
1. 「在跑的任務」沒有現成的產品指令，由 `dk-boss` 讀 `process.md` 與佇列狀態檔（只讀）。有 `wave-open` 而沒有 `handoff` 的任務也算在跑。
2. 「沒有人接手」計算新 process 行時，`undelivered`、`watch`、`events`、`pending-*` 不算：放行訊息送不到時產品自己會寫 `undelivered`，算進去就永遠偵測不到。
3. 同一產品已有 BOSS 的題在跑，就先派別的產品（只在 `BOSS_MAX` >1 時有差）。
4. 產品的佇列執行器死了而題還在跑或還沒取，排程器會叫它 `dk-queue resume`；連續 3 輪叫不起來才標 `stopped`。
5. 題在產品那邊被人移除、放棄或撤回待決 → `dropped`。
6. 派工失敗的題會把剛排進產品佇列的那一項收回；沒送成的題 `remove` 時不動產品的佇列（同名的項目是別人的）。
7. 原話以 `--` 開頭會被 `order` 擋下，因為 `dk-queue start` 會把它當旗標。
8. 旗標：`start`／`resume` 收 `--interval`（預設 30 秒）、`--grant-min`（15 分）、`--queue-interval`（不給就用產品預設）；`resume` 沿用上次的值。
## 測試
### 紅
`tests/run.sh tests/unit/50_boss.bats`（`dk-boss` 還不存在）
`1..36`，`not ok` 36 條；第 1 條：`.../.dkbo/bin/dk-boss: No such file or directory`，`failed with status 127`
`tests/run.sh -f 'dk-queue 壞了' tests/unit/50_boss.bats`（自審發現的重複叫醒，修之前）
`not ok 1 AC7: 派出去之後產品的 dk-queue 壞了 → 只說一次…`，`` `sent; tick; tick; [ "$(outbox)" = '[]' ]' failed ``
AC1、AC8 與 AC7 的背景排程器共 7 條是在 `dk-boss` 寫好之後才加的，第一次跑就綠。事後在獨立複本拿掉 `dk-boss` 補取紅：
`tests/run.sh -f '^(AC1:|AC8|AC7: (一件事|排程器被殺))' tests/unit/50_boss.bats` → `1..7`，7 條全是 `not ok`
只是「檔案不在」證明不了斷言有用，所以同一份複本另做三個突變，對應的測試都紅：
- 已放行的題不占名額 → `AC4: 有空位時 grant…`、`AC8: 一張單三題…` 紅
- 叫醒送到了卻不從 outbox 拿掉 → `AC7: 一件事只叫醒一次…` 紅（第一次是在較後面的斷言才紅，發現輔助 `settle` 太鬆；改等排程器心跳檔 `sched.beat` 三次後，在第一個斷言就紅）
- BOSS 在跑也換來源 → `AC1: 從別份 dkbo 跑 start…` 紅
### 綠
`tests/run.sh tests/unit/50_boss.bats`（44 條，拆批跑）→ 全部 `ok`
`tests/run.sh -f 'dk-queue 壞了' tests/unit/50_boss.bats` → `ok`
`tests/run.sh -f '\.boss/' tests/unit/48_ws.bats` → `ok 1`
`shellcheck .dkbo/bin/dk-boss` → 零警告
完整測試（backend-seat 交件後跑一次；61 個檔拆兩半並行，兩個 `tests/run.sh <檔…>`）→ 810 + 826 = 1636 條全綠、0 紅、0 skip，退出碼都是 0，約 35 分鐘。當時 backend-docs 還沒做最後核對，它之後的改動不在這次結果裡。
## 自我審查
- 自審修掉一個重複叫醒：產品的 `dk-pending` 正常而 `dk-queue` 壞掉時，「讀不到」的記號每輪被清掉又加回。現在兩個指令分開記，附測試。
- 產品印的字與人的原話只經 `jq --arg` 與引號內的參數傳；測試用 `$(touch hacked)` 驗過不會執行。印到畫面前去掉終端機控制碼。
- 派工先記 `phase=sending` 再動手、放行先占名額再送：死在中間不會重派，也不會多派一個。
- 全部只用假 herdr、假 claude 驗過，沒有在真 herdr 上實跑。
## 疑慮
1. `dk-boss status` 慢：三個產品、每個 26 個舊任務、機器忙碌時約 11 秒，多半花在產品自己的 `dk-status --json`。清對話後的看板只等 1.5 秒，多半會走「自己先跑 status」那條。排程器一輪不叫 `dk-status`，同樣條件 0.5 秒。
2. 在 BOSS 的 pane 跑 `dk-boss run <產品> dk-resume <任務>`，產品的 `dk-resume` 會把這個 pane 綁到那個任務（寫產品的 `.sessions/`）。hook 先認 BOSS，不影響恢復；沒有另外擋。
3. （BOSS 派的題已由 fix-1 改掉，這裡只剩人自己起的）人手動起的任務若已交棒、領導卻不見了、也沒結案，會一直占名額，不派新題。brief 的定義如此；`status` 最後一行看得到是哪個任務占著。
4. 放行後 lead 有寫過新的 process 行、之後才不見，不會被 `--grant-min` 抓到（brief 的條件是「沒有新的 process 行」）。
5. 第一次實跑先看：`dk-boss start` 停在信任或 RC 確認時會 exit 1、排程器還沒起，按過要再跑一次；叫醒訊息有沒有真的送進 BOSS 的 pane。

# fix-1（波 1 審查後的修復）
## 做了什麼與根因
1. Important 1：根因是 `busy_tasks` 只看 process（有交棒、沒結案就算在跑），不看 BOSS 已把題標成停住或撤掉。現在這類題每次都查領導：註冊名與 pane 都明確回 `agent_not_found` 才放掉名額；查詢失敗、沒有 pane 可查，都當作還在。領導還活著時，`status`（文字與 `--json` 的 `reason`）、`remove` 的輸出、`sched.log` 都寫明占著名額。這句由看板每次重查後補上，不存進狀態檔，領導退出後就不會留著舊話。`--json` 的 `scheduler` 多一個 `holding` 陣列。
2. Important 2：根因是把整個 `boss.json` 當成一個命令列參數，超過 Linux 單一參數 128KB 上限。改用 `--slurpfile`。同檔檢查時在 `product_json` 找到同一個問題（產品的 `dk-status` 清單隨任務數變大，一樣會炸，測試有重現），改走 stdin；叫醒的 outbox 也改了。
3. Minor 1：根因是 `start_sched` 只看 ws 路徑、不看是哪一份 dkbo，又先刪了停止旗標。現在別份的還沒退出就 exit 1、旗標留著；`resume` 同樣受保護。
4. Minor 2：`unenroll` 列出已放行、之後仍會送出的題，附 `dk-boss drop` 指令。行為沒改。
5. Minor 4：鎖的註解照實寫沒有 `flock` 時不上鎖。
## 測試
### 紅
`tests/run.sh -f '^審查' tests/unit/50_boss.bats`（修之前，拆兩批）→ 6 條中 5 條 `not ok`
I1 兩條：blog 的題停在 `queued`／`status` 沒有說明；I2：`dk-boss: line 484: /usr/bin/jq: Argument list too long`、`line 473` 同樣（exit 126）；M1：第一次重跑就把舊的當成已在跑；M2：輸出沒有「已放行」
「herdr 查詢失敗當作領導還在；人自己起的任務照占」修之前就是綠的，用來守住不要放過頭。
### 綠
同一條指令 → 6 條全 `ok`
`50_boss` 全檔 50 條全綠（拆批跑）；`37_shellcheck`、`51_boss_seat`、`25_docs_boss` 共 40 條全綠、0 skip。照 fix-1 沒有重跑完整測試。
## 自我審查
- 在真 herdr（0.9.5）上只讀查過：不存在的註冊名與 pane 都回 `agent_not_found`、退出碼 1，與判斷條件相符。
- `50_boss` 從 44 條變 50 條（完整測試的總數會多 6 條）。
## 疑慮
- 領導的 claude 退出後，如果同一個 pane 又開了別的 agent，會被當成領導還在（查法同 `dk-queue`）：偏向多占名額，不會多派。
