# 完成通知不漏接 — 給 backend 的切片（波 1）
由 dk-wave-open 產生，只讀。完整 brief 在 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-donelatch/brief.md。

## 目標
員工（dev、reviewer）真的交件後，領導一定收得到通知；已通知過又返工的，再交一次就再通知一次。
同時不製造新的誤報：剛收到新指派、還沒回覆的人不算交件；已經回覆的 reviewer 不被判逾時、不熔斷 kind。
不做：qa 送 `[BUG]` 後 dev 只回 `[FIXED]` 給 qa、又沒改 state 的情況（不在需求三條之內）、改守望輪詢間隔、改員工的回報寫法、修這台機器上原本就紅的測試。

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；不新增依賴；比對內容一律用 `cksum`，不用 mtime；shellcheck 零警告（這台沒裝，由 GitHub CI 判，report 要寫明沒在本機跑）
既有測試不刪、不放寬、不改斷言；新測試只加在 `tests/unit/06_msg.bats`（dk-msg 這一側）與 `tests/unit/09_watch.bats`（守望與端到端），用 `tests/stub` 的假 herdr，不真的 sleep 超過 2 秒
本機原本就紅、不是本任務造成也不准去改的：`26_watch_events.bats`「dk-task-close 兩條都收，訂閱器不會變成沒人管的常駐行程」（容器不回收殭屍行程）；`09_watch.bats`「AC18: 中文命中行（>160 bytes）…」與「AC5: 三個上限…」在沒有 UTF-8 locale 時紅，加 `LC_ALL=C.UTF-8` 就綠
process.md 不新增行首 token；`.blocked/` 裡新增的標記或欄位，舊任務沒有它時行為照舊、不得報錯
`skills/run/SKILL.md` 維持 ≤60 行（現 60），改寫既有句子收進去；文案是繁體中文；本倉是 public，不寫下游專案名
不改 `.dkbo/VERSION` 與 `CHANGELOG.md`，條目寫進 `changes/2026-12-25-donelatch.md`（格式見 `changes/README.md`）；PR 開到 `beta`
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用）
測試：過程只跑相關檔；交件前跑「測試閘」那一條指令，不在這台跑整套（原因見 request.md 的環境事實），整套由 GitHub CI 跑
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`

## 你的波次
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | 守望與訊息兩側的交件判定、回歸測試、文件（AC1–AC8） | L | AC1–AC8 過 | 預設 |

## 倉庫
/home/user/dkbo-team/.worktrees/donelatch
編輯一律用上面的 worktree 路徑；$DK_ROOT 指向主樹的 .dkbo/，只拿來跑 dk-msg 等 bin，不得當編輯路徑

## 你的檔案所有權
| 成員 | 可改 | 只讀 |
|---|---|---|
| backend | .dkbo/bin/dk-watch, .dkbo/bin/dk-msg, .dkbo/skills/run/SKILL.md, .dkbo/tasks/BACKLOG.md, tests/unit/06_msg.bats, tests/unit/09_watch.bats, changes/2026-12-25-donelatch.md | .dkbo/**, tests/**, changes/** |

## 共用契約（全文）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 驗收標準（全文）
- [ ] AC1 （返工後再通知；shipci 波 1）「全員完成」推過之後，某位 dev 自己把 state 改回 `working`，守望至少跑過一輪，他再改成 `done` → 再推恰好一則「全員完成」。改回 `working` 期間不推；其他 dev 的完成認定不受影響；聚合已建立但還沒送達時改回 `working`，那一則作廢、不再補送
- [ ] AC2 （兩輪守望之間來回改）推過之後，dev 在同一個輪詢間隔內把 state 改掉又改回 `done`（內容與推送當時不同）並重送 `[DONE]` 給 leader → 下一輪再推恰好一則。state 內容與推送當時相同時重送 `[DONE]`（例如第一則 `[DONE]` 比聚合晚到）→ 不重複推；只改 state 而沒有送 `[DONE]` → 不重推。已知限制：同一間隔內改回 `working` 又改回一字不差的 `done` 再重送，與「第一則晚到」分不開，不再推
- [ ] AC3 （排隊訊息晚到，dev；clearchore 波 1）領導的 `[TASK]`／`[BUG]` 排隊期間 dev 寫好 `done`，之後才送達：dev 在送達**之後**回 `[DONE]` 或 `[FIXED]` 給 leader，即使 state 一字未改，也算這一輪交件（同 AC4，從執行 `dk-msg` 那一刻起算，不等領導收到）→ 全員到齊就推恰好一則、不報閒置。還沒回覆之前不算交件、不推（他可能正要開始做那件事），逾時照既有的閒置提醒，不熔斷。state 不是 `done` 時送 `[FIXED]` 不算交件。這裡刻意不採 BACKLOG 建議的「用排隊當下的 cksum 當基準」（那會在他還沒動手時就推全員完成）；代價是送達後既不回覆也不改 state 的，仍要等到閒置提醒
- [ ] AC4 （排隊訊息晚到，reviewer；wsrepo 波 1）同樣情況換成 reviewer：送達之後他回了 `[DONE]` 給 leader、state 一字未改 → 不報 `[TIMEOUT]`、任務層與專案層都不熔斷；畫面殘留的額度或審批字樣也不再判他（與 `skip_screen_check` 同一判準）。從 reviewer 執行 `dk-msg` 那一刻起就算已回覆，不等領導收到：領導一直忙、`[DONE]` 還在等送達時跑 `dk-watch --once`，同樣不報、不熔斷（要有這條測試）。那則 `[DONE]` 最後送不到時沿用現況：記 `[UNDELIVERED]`、`dk-msg` 回非零，本任務不另加通知
- [ ] AC5 （避免誤熔斷）`done` 是在訊息排隊之後、送達之前寫的，而 reviewer 送達後一直沒回覆、過了 `DK_REVIEW_TIMEOUT_MIN` → 推一則 `[TIMEOUT]`，內文寫明「未熔斷，請核對最後一則指派有沒有處理」，只推一次、送不到下一輪重試，逾時這條路徑不熔斷任何一層；畫面出現額度字樣時照既有 `[LIMIT]` 行為（真的撞額度仍要熔斷）。排隊當下就已經是 `done`、送達時內容相同而後沒動靜的，照既有行為逾時並熔斷（既有測試守著）
- [ ] AC6 （端到端）AC1、AC3、AC4 各有一條測試照事故的先後順序重演：真的走 `dk-msg` 背景排隊（用 `06_msg.bats` 的 `gate_herdr` 做法擋住送達），再跑 `dk-watch --once`；AC1–AC5 每條至少一條測試在 base 上取紅，紀錄附在 report「## 測試」；只守既有行為的反向測試不必紅，在 report 列名並註明
- [ ] AC7 （文件與紀錄）`skills/run/SKILL.md`「跑一波」第 3 步補一句：同一波再收到一次「全員完成」＝有人返工後又交件，要重跑 `dk-review-pack N`；`BACKLOG.md` 刪掉 request.md 引的那三列，其他列不動；`changes/2026-12-25-donelatch.md` 有 `- fix(watch): …` 條目與一條測試行
- [ ] AC8 （測試閘，backend）「測試閘」那一條指令 exit 0
- [ ] AC9 （結波後，領導與人，不由 backend 或波審查判）到 `beta` 的 PR，GitHub CI（整套與 shellcheck）全綠

## 同波成員
backend(L)
