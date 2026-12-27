# 員工可選多窗格或子代理 結案
結果：merged 4cffc52（併進比較用分支，不開 PR）   分支：dk/staff   波數：3
摘要：領導派員工可選 herdr 多窗格（預設，不變）或 Claude Code 子代理；開任務時定下來、中途不能改；真的跑過 3 個小任務
## 完成
- 選法：`settings.env` 的 `DK_STAFF`（`herdr`｜`subagent`），`dk-task-new --staff` 單次蓋過；凍結在 `.task.env`，佇列任務一律 `herdr`。
- 子代理模式：`dk-spawn` 寫派工單 `dispatch/<成員>.md` 並印 Agent 工具要填的欄位，`dk-spawn --started` 記 id 與實際模型；`dk-msg` 只記錄，領導用 SendMessage 送；換 session 後 `dk-resume <任務>` 重新綁定並印怎麼重派。計畫審查、波審查、結波四道閘、整枝評議、結案都照走，任務本身不叫 herdr。
- 只支援 Claude：角色或審查名單是 codex、agy 就擋下並講兩條出路，計畫檢查時先提醒。
- 沒有 herdr 的機器設 `DK_STAFF="subagent"` 後可以跑 `install.sh`；沒設就照舊擋，但會說原因。
- 文件：README 中英、`.dkbo/README.md`、LEADER、PROTOCOL、CLOUD、brain／plan／run／init 四篇、`changes/2026-12-27-staff.md`。
- 測試 +67；`tests/unit/23_leader_kind.bats` 的設定鍵數 20 改 21。
## 未完成 / 遺留
- 做不到、文件已寫明：沒有守望（卡住、逾時、撞額度不會自動通知）；`dk-guard` 不自動掛；「只准跑 `dk-msg`」「不開子代理」「我是誰」只是文字約束，擋不住不照做的子代理；佇列、BOSS、雜務仍要 herdr。
- 沒實測：領導只靠新文件操作（實跑時操作步驟寫在提示裡）、互動模式的 `/clear`、壓縮後續傳、做到一半的子代理續傳、背景子代理的權限詢問、角色檔預設檔位的真跑、真實子代理下的 `[BUG]` 退回與 `--handoff`。
- bash 3.2 沒有實機跑過，只照相容寫法寫、過 shellcheck。
- 殘留的洞：領導還沒轉 qa 的 `[BUG]`，dev 先為別的事回 `[DONE]`／`[FIXED]`，那則會被當成回過、結波不擋；仍列在「未處理訊息」。
- 另 4 條既有問題記在 `BACKLOG.md`。
- 沒有未經審查的波。
## 驗證
- 整套 bats（6 份並行）2045 條，紅 8 條，與起點 `04a619a` 在同一台容器紅的 8 條完全相同（`flock`、行程清理、UTF-8 截斷、pushurl），本次沒有新增紅的。所以 AC13 的「全綠」在這個容器沒有達到，原因是既有的環境問題。
- CI 的 shellcheck 檔案集合本機零警告；開發分支的 CI 只跑 shellcheck，綠。
- 實跑（需求 7）：在暫存專案用真的 `claude -p` 當領導，3 個小任務都從開任務跑到本機合併；其中一個中途換兩次全新 session 後照指示重派接手。假 herdr 一次都沒被叫到；每位員工的實際模型都是 opus／medium。
- herdr 模式不變：審查員用同一串指令在舊版與新版各跑一次，輸出與 herdr 呼叫相同，`process.md` 只多 `staff herdr` 一行。
- 審查：計畫 2 輪（必改 6 處）；波 1 兩位共 2 輪（Important 5 條）；波 2 一位 2 輪（1 條）；整枝評議 1 條，開波 3 修；波 3 複看 0 條。
## 自主裁定（待你複核）
1. 准 backend-core 把 23_leader_kind.bats 的鍵數 20 改 21 — 這條數設定鍵總數，新增鍵必然要改，不是放寬行為 — 若錯只是退一行
2. herdr 任務的 process.md 多一行 staff herdr — AC1 要求凍結值留紀錄，既有解析器只認行首 token 不受影響 — 若錯拿掉一行
3. .dkbo/hooks/dk-session 補進 backend-core 的所有權 — 審查 a 抓到子代理模式交棒後身分認錯，只在那一行樣式多認一種 — 若錯只是退一行
4. 結波測試先用兩位 dev 跑過的指定檔，整套在背景跑，紅了開修復 — 波 2 只寫文件與實跑，不必等整套 — 若整套紅，波 2 的實跑可能要重來
5. qa 實跑時領導與員工都用 opus/medium（dk-spawn 加 --model opus --effort medium）— 使用者指定子代理一律這樣 — 沒驗到角色檔預設檔位的真跑，那部分只有 bats
6. 補 install.sh：專案設 DK_STAFF=subagent 而機器沒有 herdr 時照裝並說明，其他情況照舊擋 — 需求 4 要單一任務盡量不需要 herdr，裝不起來就用不到 — 若錯退回那幾行
7. seed 設定補 DK_STAFF（qa 抓到新安裝看不到選項）— 只多一個帶預設值的鍵 — 若錯刪一行
## 重要決策
- 手動建紀錄：派工指示不起 herdr，`dk-task-new`、`dk-spawn`、`dk-review`、`dk-wave-close`、`dk-task-close` 沒跑，對應的 process 行與切片手寫；`dk-brief-check`、`dk-wave-open`、`dk-tier`、`dk-review-pack`、`dk-process`、`dk-metrics`、`dk-timeline` 照跑。
- 員工與審查員一律 opus／medium（使用者指定），整枝評議沒拉 high。
- `DK_STAFF` 不開放 `settings.local.env`，照需求只有專案設定與逐任務兩處。
## 給下次的話（≤3 行）
- 只跑「碰到的測試檔」會漏：`common.sh` 多載入一支 lib，讓 41_metrics 整片紅，整套跑了才看到。
- 員工互送改成只落盤時，要一起想「領導漏轉」誰會發現。
## 時間
任務 2026-12-27-staff
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-27T02:02 | 2026-12-27T04:08 | 126m | — | — |
| 計畫 | 2026-12-27T02:02 | 2026-12-27T02:09 | 7m | — | — |
| 波 1 | 2026-12-27T02:09 | 2026-12-27T03:12 | 63m | — | 26m |
| 波 2 | 2026-12-27T03:12 | 2026-12-27T03:44 | 32m | 20m | 11m |
| 波 3 | 2026-12-27T03:47 | 2026-12-27T04:08 | 21m | 6m | 3m |
| 結案 | 2026-12-27T04:08 | 2026-12-27T04:08 | 0m | — | — |
