# 完成通知不漏接 結案
結果：merged | abandoned   分支：dk/donelatch   波數：1
摘要：（由 dk-task-close 填入，不要手填）
## 完成
- **返工後會再通知**：「全員完成」推過之後，dev 改回 `working` 再交件，領導會再收到恰好一則。兩輪守望之間改掉又改回 `done` 並重送 `[DONE]` 也算。還沒送達的那一則在返工時作廢。
- **排隊訊息晚到不再漏接**：領導的訊息在員工寫好 `done` 之後才送達時，員工回 `[DONE]`／`[FIXED]` 就算交件，state 不必再改。不再漏推「全員完成」或誤報閒置。
- **已回覆的 reviewer 不再被判逾時、不熔斷 kind**：從他執行 `dk-msg` 那一刻起算，領導還在忙也一樣。
- **晚到又一直沒回覆的 reviewer**：改推一則「未熔斷，請核對最後一則指派有沒有處理」的 `[TIMEOUT]`。畫面真的有額度字樣時仍照 `[LIMIT]` 熔斷。
- run 篇第 3 步補一句：同一波再收到「全員完成」要重跑 `dk-review-pack N`。BACKLOG 刪掉對應的三列。

使用時會注意到的變化：
- 守望是常駐行程，合併後已經在跑的守望仍是舊版，重起後才生效。
## 未完成 / 遺留
- **AC9 還沒驗**：到 `beta` 的 PR 與 GitHub CI（整套測試、shellcheck）要等合回工作分支、開了 PR 才有結果。這台沒裝 shellcheck，也沒跑整套。
- 沒有在 bash 3.2 上實跑，只讀碼確認沒有 bash 4 語法。
- 已知限制（brief 寫明）：同一輪詢間隔內改回一字不差的 `done` 再重送，不會再推；送達後既不回覆也不改 state 的 dev，仍要等閒置提醒。
- 以下 5 條 Minor 不修，合併後補進 BACKLOG：
  - `.dkbo/skills/run/SKILL.md:44`、`.dkbo/README.md:304` 仍寫一般的 `[TIMEOUT]` 就是已熔斷、要關 pane，沒提新的「未熔斷，請核對」（reviewer 讀文件確認）。
  - `dk-metrics` 不認得 `timeout … late (no kind down)`，這種逾時不計入統計（reviewer 實測）。
  - `dk-spawn`、`dk-wave-close` 不清 `<agent>.late`，同名重派的 reviewer 又掛掉時會少熔斷一次；領導仍收得到 `[TIMEOUT]`（reviewer 模擬實測，沒有真的跑 `dk-spawn`）。
  - `.dkbo/bin/dk-msg:131` 回覆時清 `.late` 沒有測試守著（reviewer 拿掉該行後測試仍綠）。
  - `.dkbo/bin/dk-watch:484` 送達標記的競態沒有測試守著（reviewer 改回舊寫法後測試仍綠；現在的程式實測是對的）。
- 沒有未經審查的波；波 1 的 L 檔、high effort 審查即整枝評議。
## 驗證
- 結波時在 worktree 跑測試閘：通過。用的是這台 `settings.local.env` 的 `DK_TEST_CMD`（關卡①同意），不是整套。
- backend 與 reviewer 各跑過同一組測試閘：537 條 ok（含 11 條 skip）、0 條 not ok。
- 新增 20 條測試。reviewer 放到舊程式上重跑，11 條紅、9 條綠；AC1–AC5 每條都有紅，9 條綠的是只守既有行為的反向測試。
- 審查 1 輪：Important 0 條、Minor 4 條（另有 1 條 backend 自報）。審查後程式沒有再改（`review-covered 1`）。
- 與 `origin/beta`（c4127b2）試合併沒有衝突。
## 自主裁定（待你複核）
1. 波 1 審查通過，5 條 Minor 都不修、記 BACKLOG。若錯：領導照舊文件多關一個還活著的 reviewer，或同名重派少熔斷一次。
## 重要決策
- 以「送達之後有沒有回 `[DONE]`／`[FIXED]`」判交件，不採 BACKLOG 原本建議的「用排隊當下的 cksum 當基準」。若錯：送達後既不回覆也不改 state 時，仍要等 20 分鐘的閒置提醒。
- 單波、一位 backend（L），不派 qa。若錯：審查找到的問題要在同一波返工（這次沒有）。
- `dk-brief-check` 的 17 條「引用了可改檔但沒人擁有」不劃給 backend。若錯：真有斷言要改時得先 ESCALATE（這次沒有）。
- 採納計畫審查第 1 輪必改 3 處與 Minor，測試閘加 34_kind_down 與全部 25_docs。若錯：測試閘每次多跑 129 條。
- 併入計畫審查第 2 輪 Minor 1、2，純補字。若錯：無。
- 人在關卡①決定（原話「好，照這四點開工」）：照計畫開工；這台只跑測試閘；結案等人，合回工作分支後由它開 PR 到 beta，不用 `dk-ship pr`；這台關 Remote Control。若錯：無。
- 結波被報告格式閘擋下時，退回 backend 只補報告，程式與測試不動。若錯：多等幾分鐘。
## 給下次的話（≤3 行）
- 報告「### 紅／綠」的證據要頂格寫；`dk-wave-close` 不計縮排的行，用縮排程式碼區塊會被擋。
- `dk-spawn` 回 `prompt-failed` 時先看畫面；輸入框是空的就用同一段首次提示重送。
## 時間
任務 2026-12-25-donelatch
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-25T04:49 | 2026-12-25T05:56 | 67m（進行中） | — | — |
| 計畫 | 2026-12-25T04:49 | 2026-12-25T05:19 | 30m | — | — |
| 波 1 | 2026-12-25T05:20 | 2026-12-25T05:48 | 28m | 25m | 10m |
| 結案 | 2026-12-25T05:48 | — | — | — | — |
