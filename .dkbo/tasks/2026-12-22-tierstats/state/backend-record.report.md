# backend-record 報告（波 1）
## 做了什麼
- AC1 `.dkbo/bin/dk-spawn`：`spawn …` 行之後緊接記 `model <波|-> <agent> <group> <kind> <檔位> <model>/<effort>[ resume| handoff]`，成功與 `prompt-failed` 兩條路都記；`agent start` 失敗或更早 die 不記。`spawn` 行與 stdout 不變。
- AC2 `.dkbo/bin/dk-process`：`rework` 行驗形狀、`none` 只配 `important`／`tests`、成員須在 brief 波次表該波（帶任務前綴另提示去掉）；不合一律 exit 2、不寫 process.md。
- AC2 `.dkbo/bin/dk-msg`：group=review → group=dev 的 `[BUG]` 在有開著的波且送達後自動記 `rework <波> <成員> qa`（`pm`、`pm-*` 不記）；領導送 `[BUG]` 給 dev 時前景多印一句提醒。
- AC7：逐支複核如下，沒有誤認，未改任何讀取端；`07_spawn` 補一條實測（真的跑 `dk-spawn`／`dk-process` 產生兩種新行，跟濾掉它們的版本比 `agent_kind` 與 `dk_ts_pick`）。

### AC7 複核表
| 腳本 | 讀 process.md 的比對式 | 結論 |
|---|---|---|
| dk-resume | awk `$2=="task-new"`、`dk_ts_pick … wave-open N`、awk `$2=="wave-open"`／`$2=="ruling:"`、`tail -n` 原樣印 | 不誤認；`tail` 區段會多出新行、同樣行數裡舊行變少（只是顯示，不解析） |
| dk-timeline | awk `$2=="task-new"`／`"wave-open"`、`dk_ts_pick` 的 task-close、gate1、wave-close、wave-open、dev-done、review | 第 2 欄相等比對，`model`／`rework` 不符 |
| dk-status | jq `.f[0]` 相等（wave-open、dev-done、review、ruling:）、`^wave-close…`、`^task-close …` | 不誤認；`events[].kind` 會多出 `model`、`rework` 兩個值（照實列出，不是誤認） |
| dk-watch | `agent_kind`：`^[^ ]* spawn <agent> (` | `model` 行時間欄後是 `model`，不符 |
| dk-wave-close | `^[^ ]+ review N (verdict\|skipped:)`、`^[^ ]+ review N spawned `、`dk_wave_base`（`^[^ ]* wave-open N …`）、`dk_ts_pick` | 全部錨定行首 token |
| dk-task-close | `^[^ ]+ <token>`（wave-open、review、review-drift、wave-close、main-sync）、awk `$2=="commit"`／`"main-sync"`、`grep -cF ' ruling: [自主]'`（未錨定） | 新行只含固定 token，不可能含 `ruling: [自主]` |
| dk-review-pack | `dk_wave_base`（`^[^ ]* wave-open N …`） | 不誤認 |
| lib/review.sh | `^[^ ]* <label> spawned `、awk `$2 == "brief-review"` | 不誤認 |
| 另查：dk-wave-open、dk-task-new、dk-leader、dk-review | `" wave-open N "`（未錨定）、`^[^ ]+ brief-review …`、`^[^ ]+ gate1 approved$`、`DK_MINOR_RE` | 不誤認（`rework 1 x minor` 的第 2 欄是 `rework`，不合 `DK_MINOR_RE`） |

## 測試
### 紅
指令：`tests/run.sh tests/unit/07_spawn.bats tests/unit/36_process.bats tests/unit/06_msg.bats`（實作前，三支 bin 是 base 的舊碼）
```
not ok 46 tierstats AC1: 預設檔位記 model 行，緊接在 spawn 行之後；stdout 不變、沒開波寫 -
#   `[ "$(model_lines)" = "model - login-backend dev claude M sonnet/high" ]' failed
not ok 57 tierstats AC7: model／rework 行不改變 agent_kind 與 dk_ts_pick 的結果
not ok 63 tierstats AC2: 形狀不合 → exit 2、印正確寫法、process.md 不多一行
#   `[ "$status" -eq 2 ]' failed
not ok 130 tierstats AC2: qa 送兩次 BUG 記兩行（短名收件者也解析得到）
not ok 134 tierstats AC2: 領導送 [BUG] 給 dev 前景印一句提醒、不自動記、照送
```
紅的共 46–54、56、57、63–66、130、134。其餘新增條是否定斷言（不記／照收），舊碼本來就綠。
### 綠
同一條指令（實作後）：`1..135`，沒有任何 `not ok`。之後只把 `dk-process` 的區域變數 `source` 改名 `src`，重跑 `36_process.bats` 通過。

完整測試 `tests/run.sh`（改名前跑的一次）：`1..1136`，1135 ok、1 not ok：
- `not ok 825 tierstats AC8: 小檔還在時格式合規，恰有一條測試行`（`25_docs_tierstats.bats`，backend-docs 的檔，測試條數還沒填，AC10 允許）。
- `37_shellcheck` 三條 skip：本機沒裝 shellcheck，**shellcheck 零警告未在本機驗過**。

本波我新增 24 條：07_spawn 12、36_process 6、06_msg 6。

## 自我審查
- 只改所有權內六個檔；bash 3.2 相容（未用 bash 4 語法），無新依賴。
- `spawn`／`resume`／`ruling: 換` 行一字未動；既有測試未刪改，只新增。
- 領導跑主樹舊腳本，本任務不會出現 `model`／`rework` 行；目前只有測試夾具裡的資料。

## 疑慮
- 自動記的 `rework … qa` 不檢查收件者是否在該波波次表（AC2 沒要求）；qa 對上一波留著的 dev 送 BUG 會記到現在這一波，`dk-metrics` 應歸為「對不上席次」。
- `dk-process` 只攔以 `rework` 加空白或 `rework:` 開頭的行；`Rework …` 之類仍當自由文字收下（契約只規定這兩種開頭）。
- 給 backend-docs：`dk-status` 的 `events[].kind` 會出現 `model`、`rework`，`status-schema.md` 若逐一列舉要補。
