# donelatch-reviewer-p1 報告（計畫審查）
標【必改】的才計入結論。request 與 brief 之外，另唯讀查了 `dk-msg`、`dk-watch`、`tests/run.sh`、`lib/common.sh`、`process.md`，用來核對 brief 的前提；沒有跑測試。

## 需求覆蓋
- shipci 波 1（改回 working 再 done，不再推）→ AC1、AC2。已接住。
- clearchore 波 1（排隊訊息晚到，不推且誤報閒置）→ AC3。已接住，但做法與 BACKLOG 建議不同，見 Minor 1。
- wsrepo 波 1（reviewer 同因，誤報 TIMEOUT、誤熔斷）→ AC4（有回覆）、AC5（沒回覆）。已接住。
- 助理補充的環境事實（不跑整套、PR 到 beta、changes 小檔、不改 VERSION／CHANGELOG）→「全域約束」「測試閘」、AC7、AC8。已接住。
- 沒有漏掉的需求，也沒有多做的範圍。

## 驗收標準可驗證性
1. 【必改】AC4「他回了 `[DONE]` 給 leader」沒說從哪一刻算。reviewer 的 `[DONE]` 不像 dev 只落盤，`dk-msg` 會等領導閒置，預設一次最多 5 分鐘、試 3 次。若實作成送達後才算，領導忙的時候，準時回覆的 reviewer 照樣會被報 `[TIMEOUT]` 並熔斷，正是這題要修的事。做法提示寫「送出時」，但提示不是驗收項。
   改寫：AC4 加「從 reviewer 執行 `dk-msg` 那一刻起就算已回覆，不等領導收到；測試：領導一直忙、`[DONE]` 還在等送達時跑 `dk-watch --once`，不報 `[TIMEOUT]`、不熔斷」。
   同時寫明最後 UNDELIVERED 時怎麼辦：此時若已算交件，就不會再有 `[TIMEOUT]` 提醒，與目標「領導一定收得到通知」有落差。要補通知，或明寫沿用現況（只記 log）。
2. 【必改】AC5「任何一層都不熔斷」與既有的額度偵測衝突。未回覆的 reviewer 不符合 `skip_screen_check` 的豁免，畫面有額度字樣時 `assess` 會先走 `[LIMIT]` 並熔斷，不經過逾時段。照字面，真的撞額度也不准熔斷；照做法提示（只改逾時段），則仍會熔斷。兩種做法都能自稱符合。
   改寫：「逾時這條路徑不熔斷任何一層；畫面出現額度字樣時照既有 `[LIMIT]` 行為」（若要的是另一種，也請明寫）。
3. 【必改】AC6「AC1–AC5 的新測試在 base 上取紅」照字面做不到。AC2 的「內容相同重送不重複推」「只改 state 不重推」、AC3 的「還沒回覆之前不推」「不熔斷」都是守住現況的反向斷言，在 base 上本來就會綠。
   改寫：「AC1–AC5 每條至少一條測試在 base 上取紅；只守既有行為的反向測試不必紅，在 report 列名並註明」。
- AC1、AC2、AC3、AC7：能明確判定。
- AC8：能判定，但 CI 那半要等 PR 開了才有結果，見 Minor 2。

## 檔案所有權
- 只有一位成員，無重疊。AC1–AC7 要動的檔都在 backend 名下，無遺漏。
- `.dkbo/settings.local.env` 不在任何人名下是對的：它不進版控，由領導在關卡①後寫。
- 獨佔資源留空合理：測試用假 herdr 與臨時專案。

## 波次切法
- 單波單人合理：`dk-msg` 與 `dk-watch` 共用同一組標記檔，拆開反而要先凍結契約。沒有同波互等。
- 共用契約表是空的，單人波可以接受。

## Minor
1. brief 沒寫明「不採 BACKLOG 建議的排隊當下 cksum 基準」。理由已在 process.md 的 ruling，我也認為合理，但人在關卡①看的是 brief。建議在「目標」或 AC3 補一句，連同代價：員工送達後不回覆也不改 state，仍要等到閒置提醒。
2. AC8 的 PR 與 CI 不是 backend 能完成的（員工不得 push）。波次表「做什麼」寫 AC1–AC8，「完成條件」只寫 AC1–AC7 加測試閘。建議把 AC8 拆成「測試閘（backend）」與「PR、CI（領導，結波後）」，免得波審查時判不了。
3. AC2 的殘留缺口：dev 在同一個輪詢間隔內改回 `working` 再改回 `done`，最後內容與推送當時一字不差，重送 `[DONE]` 仍不會再推。這與「第一則 `[DONE]` 晚到」分不開，取捨合理，但和目標「再交一次就再通知一次」有出入，建議明寫為已知限制。
4. AC3 只涵蓋領導送的訊息與回給 leader 的回覆。qa 送的 `[BUG]` 也會重設快照；dev 若只回 `[FIXED]` 給 qa、又沒改 state，仍不算交件。不在 request 三條之內，建議明寫不做，或記進 BACKLOG。
5. 測試閘沒有 `34_kind_down`（AC4、AC5 動到熔斷），也沒有其他會讀 `skills/run` 或 BACKLOG 的 `25_docs_*`。ruling 已決定留給 CI；若這些檔在這台是綠的，加進來能早點發現問題。我沒有跑，不知道它們在這台的紅綠。
6. 測試閘在全新 worktree 的第一次執行：`tests/lib/` 不進版控，四個並行的 `tests/run.sh` 會同時 clone bats 到同一個目錄而可能失敗。backend 先跑過任一單檔就不會遇到；建議在測試閘段註明先單跑一次。
7. 測試閘指令不含雙引號，符合 `settings.local.env` 的格式限制。寫入時要是單獨一行 `DK_TEST_CMD="…"`。
8. brief 第 2 行的「來源」是 `/tmp` 暫存路徑，會進公開倉且日後失效。留 `request.md` 即可。

## 測試
### 紅
不適用: 計畫審查，沒有程式碼或測試產出
### 綠
不適用: 計畫審查，沒有執行任何測試

## 結論
要改 3 處
