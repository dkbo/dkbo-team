# 完成通知不漏接
來源：request.md   需求原文：request.md
分支：dk/donelatch   worktree：（/dkbo-run 交棒時建立）
結案方式：等人   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
員工（dev、reviewer）真的交件後，領導一定收得到通知；已通知過又返工的，再交一次就再通知一次。
同時不製造新的誤報：剛收到新指派、還沒回覆的人不算交件；已經回覆的 reviewer 不被判逾時、不熔斷 kind。
不做：qa 送 `[BUG]` 後 dev 只回 `[FIXED]` 給 qa、又沒改 state 的情況（不在需求三條之內）、改守望輪詢間隔、改員工的回報寫法、修這台機器上原本就紅的測試。

## 全域約束
bash 3.2+，不得使用 bash 4 語法；不新增依賴；比對內容一律用 `cksum`，不用 mtime；shellcheck 零警告（這台沒裝，由 GitHub CI 判，report 要寫明沒在本機跑）
既有測試不刪、不放寬、不改斷言；新測試只加在 `tests/unit/06_msg.bats`（dk-msg 這一側）與 `tests/unit/09_watch.bats`（守望與端到端），用 `tests/stub` 的假 herdr，不真的 sleep 超過 2 秒
本機原本就紅、不是本任務造成也不准去改的：`26_watch_events.bats`「dk-task-close 兩條都收，訂閱器不會變成沒人管的常駐行程」（容器不回收殭屍行程）；`09_watch.bats`「AC18: 中文命中行（>160 bytes）…」與「AC5: 三個上限…」在沒有 UTF-8 locale 時紅，加 `LC_ALL=C.UTF-8` 就綠
process.md 不新增行首 token；`.blocked/` 裡新增的標記或欄位，舊任務沒有它時行為照舊、不得報錯
`skills/run/SKILL.md` 維持 ≤60 行（現 60），改寫既有句子收進去；文案是繁體中文；本倉是 public，不寫下游專案名
不改 `.dkbo/VERSION` 與 `CHANGELOG.md`，條目寫進 `changes/2026-12-25-donelatch.md`（格式見 `changes/README.md`）；PR 開到 `beta`
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用）
測試：過程只跑相關檔；交件前跑「測試閘」那一條指令，不在這台跑整套（原因見 request.md 的環境事實），整套由 GitHub CI 跑
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`

## 測試閘（提案，關卡①由人決定）
`dk-wave-close` 在這台跑下面這一條，寫進不進版控的 `.dkbo/settings.local.env`（`DK_TEST_CMD`），`settings.env` 不動。守望、訊息、派工、結波四組的測試檔全跑，再加熔斷、文件與規範檔；開頭的 `--version` 是讓新 worktree 先單獨下載一次 bats，免得四個並行的同時下載；只排除上面那條殭屍行程的紅。2026-12-25 在未改動的程式上整條跑過：exit 0、516 條沒有紅（含 11 條 skip）。
```
tests/run.sh --version && ls tests/unit/{04,06,07,08,09,10,24,25,26,29,34,35,37}_*.bats | LC_ALL=C.UTF-8 xargs -P4 -I{} tests/run.sh --negative-filter '^dk-task-close 兩條都收' {}
```

## 驗收標準
- [ ] AC1 （返工後再通知；shipci 波 1）「全員完成」推過之後，某位 dev 自己把 state 改回 `working`，守望至少跑過一輪，他再改成 `done` → 再推恰好一則「全員完成」。改回 `working` 期間不推；其他 dev 的完成認定不受影響；聚合已建立但還沒送達時改回 `working`，那一則作廢、不再補送
- [ ] AC2 （兩輪守望之間來回改）推過之後，dev 在同一個輪詢間隔內把 state 改掉又改回 `done`（內容與推送當時不同）並重送 `[DONE]` 給 leader → 下一輪再推恰好一則。state 內容與推送當時相同時重送 `[DONE]`（例如第一則 `[DONE]` 比聚合晚到）→ 不重複推；只改 state 而沒有送 `[DONE]` → 不重推。已知限制：同一間隔內改回 `working` 又改回一字不差的 `done` 再重送，與「第一則晚到」分不開，不再推
- [ ] AC3 （排隊訊息晚到，dev；clearchore 波 1）領導的 `[TASK]`／`[BUG]` 排隊期間 dev 寫好 `done`，之後才送達：dev 在送達**之後**回 `[DONE]` 或 `[FIXED]` 給 leader，即使 state 一字未改，也算這一輪交件（同 AC4，從執行 `dk-msg` 那一刻起算，不等領導收到）→ 全員到齊就推恰好一則、不報閒置。還沒回覆之前不算交件、不推（他可能正要開始做那件事），逾時照既有的閒置提醒，不熔斷。state 不是 `done` 時送 `[FIXED]` 不算交件。這裡刻意不採 BACKLOG 建議的「用排隊當下的 cksum 當基準」（那會在他還沒動手時就推全員完成）；代價是送達後既不回覆也不改 state 的，仍要等到閒置提醒
- [ ] AC4 （排隊訊息晚到，reviewer；wsrepo 波 1）同樣情況換成 reviewer：送達之後他回了 `[DONE]` 給 leader、state 一字未改 → 不報 `[TIMEOUT]`、任務層與專案層都不熔斷；畫面殘留的額度或審批字樣也不再判他（與 `skip_screen_check` 同一判準）。從 reviewer 執行 `dk-msg` 那一刻起就算已回覆，不等領導收到：領導一直忙、`[DONE]` 還在等送達時跑 `dk-watch --once`，同樣不報、不熔斷（要有這條測試）。那則 `[DONE]` 最後送不到時沿用現況：記 `[UNDELIVERED]`、`dk-msg` 回非零，本任務不另加通知
- [ ] AC5 （避免誤熔斷）`done` 是在訊息排隊之後、送達之前寫的，而 reviewer 送達後一直沒回覆、過了 `DK_REVIEW_TIMEOUT_MIN` → 推一則 `[TIMEOUT]`，內文寫明「未熔斷，請核對最後一則指派有沒有處理」，只推一次、送不到下一輪重試，逾時這條路徑不熔斷任何一層；畫面出現額度字樣時照既有 `[LIMIT]` 行為（真的撞額度仍要熔斷）。排隊當下就已經是 `done`、送達時內容相同而後沒動靜的，照既有行為逾時並熔斷（既有測試守著）
- [ ] AC6 （端到端）AC1、AC3、AC4 各有一條測試照事故的先後順序重演：真的走 `dk-msg` 背景排隊（用 `06_msg.bats` 的 `gate_herdr` 做法擋住送達），再跑 `dk-watch --once`；AC1–AC5 每條至少一條測試在 base 上取紅，紀錄附在 report「## 測試」；只守既有行為的反向測試不必紅，在 report 列名並註明
- [ ] AC7 （文件與紀錄）`skills/run/SKILL.md`「跑一波」第 3 步補一句：同一波再收到一次「全員完成」＝有人返工後又交件，要重跑 `dk-review-pack N`；`BACKLOG.md` 刪掉 request.md 引的那三列，其他列不動；`changes/2026-12-25-donelatch.md` 有 `- fix(watch): …` 條目與一條測試行
- [ ] AC8 （測試閘，backend）「測試閘」那一條指令 exit 0
- [ ] AC9 （結波後，領導與人，不由 backend 或波審查判）到 `beta` 的 PR，GitHub CI（整套與 shellcheck）全綠

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | .dkbo/bin/dk-watch, .dkbo/bin/dk-msg, .dkbo/skills/run/SKILL.md, .dkbo/tasks/BACKLOG.md, tests/unit/06_msg.bats, tests/unit/09_watch.bats, changes/2026-12-25-donelatch.md | .dkbo/**, tests/**, changes/** | — |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 做法提示（不是驗收項；有更簡單又守得住 AC 的做法可以換，寫進 report）
- 兩支腳本之間只靠 `.blocked/` 的檔溝通。`wave-N.devdone` 是「推過了」的標記；`<agent>.spawn` 與 `<agent>.redispatch` 是「內容等於它就不算這一輪交件」的快照，檔不在就只看 `status: done`。
- AC1：`tick()` 判到有非待命的 dev 不是已交件時，刪掉本波的 `devdone`；成員的 `.done` latch 不必刪。
- AC2：建立 `devdone` 時順便記每位 dev 當時 state 的 cksum；`dk-msg` 收到 dev 給 leader 的 `[DONE]` 時，該員 cksum 與記錄不同才刪 `devdone`。
- AC3、AC4：員工給 leader 的 `[DONE]`／`[FIXED]` 送出時，若 state 是 `done` 且 cksum 等於快照，刪掉那份快照。快照是送達後才寫的，所以送達前寄出的回覆不會誤刪之後的快照。
- AC5：排隊當下的 cksum 由前景算好、交給背景那一份；送達時 state 是 `done` 且與它不同，就另記一個標記給守望的逾時段看。下一次重新指派或員工回覆時清掉。

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | 守望與訊息兩側的交件判定、回歸測試、文件（AC1–AC8） | L | AC1–AC8 過 | 預設 |
