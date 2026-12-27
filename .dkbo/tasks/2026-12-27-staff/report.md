# 員工可選多窗格或子代理 結案
結果：merged（併進本分支，不開 PR）   分支：dk/staff   波數：3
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
@@VERIFY@@
- 實跑（需求 7）：在暫存專案用真的 `claude -p` 當領導，3 個小任務都從開任務跑到本機合併；其中一個中途換兩次全新 session 後照指示重派接手。假 herdr 一次都沒被叫到；每位員工的實際模型都是 opus／medium。
- herdr 模式不變：審查員用同一串指令在舊版與新版各跑一次，輸出與 herdr 呼叫相同，`process.md` 只多 `staff herdr` 一行。
- 審查：計畫 2 輪（必改 6 處）；波 1 兩位共 2 輪（Important 5 條）；波 2 一位 2 輪（1 條）；整枝評議 1 條，開波 3 修；@@W3@@。
## 自主裁定（待你複核）
@@RULINGS@@
## 重要決策
- 手動建紀錄：派工指示不起 herdr，`dk-task-new`、`dk-spawn`、`dk-review`、`dk-wave-close`、`dk-task-close` 沒跑，對應的 process 行與切片手寫；`dk-brief-check`、`dk-wave-open`、`dk-tier`、`dk-review-pack`、`dk-process`、`dk-metrics`、`dk-timeline` 照跑。
- 員工與審查員一律 opus／medium（使用者指定），整枝評議沒拉 high。
- `DK_STAFF` 不開放 `settings.local.env`，照需求只有專案設定與逐任務兩處。
## 給下次的話（≤3 行）
- 只跑「碰到的測試檔」會漏：`common.sh` 多載入一支 lib，讓 41_metrics 整片紅，整套跑了才看到。
- 員工互送改成只落盤時，要一起想「領導漏轉」誰會發現。
