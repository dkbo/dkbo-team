# autoq-backend-queue 報告（波 1）
## 做了什麼
- AC4／AC5 `.dkbo/bin/dk-queue`：`list`／`add`／`remove`／`start`／`resume`／`stop`，加內部用的 `--runner`。佇列項放 `.sessions/queue/<短名>/` 一鍵一檔；狀態以任務的 process.md 為準（`reconcile`），`list`、`start`、`resume`、`remove` 與執行器都先對帳。執行器決定退出與刪 pid 檔在同一把鎖內，不會有「start 說在跑、其實正要退出」的空窗。
- AC6 `.dkbo/bin/dk-leader`：`--queue <檔>` 一律開 `plan/<短名>` tab、首段提示指向 plan 篇「佇列任務」段；`--run` 成功後背景延遲關規劃 tab（只關一次）。不帶 `--queue` 的提示逐字不變（13_leader 全過）。
- AC7 `.dkbo/bin/dk-task-new`：`--gate1 --auto` 六條一次列完；exit 6 時記 `gate1-held`、建 `--auth` 待決項。
- `lib/common.sh`：`dk_queue_dir`／`dk_queue_get`／`dk_queue_set`，兩個設定鍵的預設值。`settings.env` 與 seed 各加兩鍵。
- `tests/stub/herdr`：`HERDR_STUB_TAB_SEQ=1` 讓每次 `tab create` 回不同 id（預設行為不變）。
- `23_leader_kind`：`settings.env` 鍵數期望值 13 → 15（隨新增兩鍵改期望值）。
## 測試
### 紅
`tests/run.sh tests/unit/44_queue.bats`（實作前；設定鍵與 common.sh 函式已加，所以「兩個設定鍵的出貨值」那條當時已綠，沒有取到紅）
33 條中 32 條 not ok，例：`not ok 1 AC4: add 複製需求檔…`／`` `run dk-queue; [ "$status" -eq 0 ]; …' failed ``；AC5、AC6、AC7、AC9 各條同時紅
### 綠
`tests/run.sh tests/unit/44_queue.bats -f 'AC5'` 與 `… -f 'AC4|未知|AC6|AC7|AC9'`（分兩份同時跑）
12 條 ok ＋ 21 條 ok，0 條 not ok
### 返工（review I1、M3、M4、M6、M7）
紅：`tests/run.sh tests/unit/44_queue.bats -f 'review'` → 8 條中 7 條 not ok（I1 三條、M3、M4、M6、M7），例：`not ok 1 review I1: 停住（stopped）的佇列項不自動過關卡①`。第 8 條「待決項有建成時不重複建」是護欄，本來就綠。
綠：`… -f 'AC5|review'` 與 `… -f 'AC4|未知|AC6|AC7|AC9'` → 21 ＋ 21 條 ok，0 not ok（44_queue 共 42 條）。
根因與修法：
- I1：條件 (b) 只看佇列資料夾與原話，沒看 `state`；改成 state 不是 `running` 就停下，原因寫明目前狀態。
- M3：執行器在鎖外讀 `queue.run`，會讀到別人清空到一半的檔；移進鎖內。
- M4：原因取輸出最後一行，提示逾時的時候那行只是 pane id；改取 dk-leader 自己的診斷行。
- M6：包了反引號、引號、大括號或夾空白的路徑列入「判不了」。
- M7：待決項編號記進佇列項的 `hpend`；held 而編號是空的，對帳時補建，決定過之後不再補。
- M5 依裁定不修。
- 返工後完整測試（依檔案分兩份同時跑）：654 ＋ 574 = 1228 條全過、0 skip，兩份 exit 0。AC10 成立；下面「其他」那筆 1218/1219 是返工前的結果。
### 其他
- 01、05、13、23、28、37：全過（23 的鍵數那條先紅，改期望值後過）；37 沒有 skip。
- 完整測試（`tests/run.sh` 依檔案分兩份同時跑，合計 1219 條）：1218 條過、1 條紅、0 skip。紅的是 `25_docs_autoq`「小檔還在時格式合規，恰有一條測試行」：`changes/2026-12-23-autoq.md` 還沒有測試條數行，那是 backend-docs 收到兩則 [DONE] 後才填的，由他轉綠。所以 AC10 的「全綠」此刻還沒成立。
- 領導 [TASK] 重讀切片後補一條「resume 收 --interval／--max-hours」（44_queue 共 34 條）。實作在那之前已有這個行為，所以這條沒有取到紅。`remove` 對不在佇列的短名 exit 0 原本就有測試。
## 自我審查
實作後第一次跑抓到兩個真的 bug：
1. 佇列有兩項以上時執行器一起來就死（rc 141）。根因：`covered_queued | head -n 1`，head 先走、迴圈還在印就吃 SIGPIPE，`pipefail` 下整支退出。改成 `awk 'NR == 1'` 收完整輸出。
2. 完全沒有審查輪次時 `--auto` 會把它當成「審過、必改 0」放行。根因：`dk_brief_tally` 把空字串印出的一個空行算成一個有效輪。在 `dk-task-new` 裡明確處理空輪次；`review.sh` 不是我的檔，沒動。
另外兩條紅是測試寫錯：假 herdr 的 `HERDR_STUB_MISSING` 連 `agent prompt` 一起擋，「查不到領導」那條其實走到「開不起領導」；已改成對已在跑的項目測。
## 疑慮
- 自己補的判斷，brief 沒寫：可改範圍含 `./`、`..`、`//`、絕對路徑或結尾 `/` 也停下（可以繞過 HOLD 比對）；`DK_GATE1_HOLD` 裡判不了的樣式（如 `*.lock`）停下而不是當成沒碰到；所有權表空的停下；`task-close in-tree` 算合併；已過關卡①再跑 `--auto` 印一句 exit 0。
- 停住的項目之後又退回一次，而前一條待決項已決定，會再建一條，讓人再看一次。
- 首段提示逾時（dk-leader exit 1 但 pane 活著）依 brief 算「開不起領導」而停住佇列；那個領導可能還在做，合併後對帳會轉成 `merged`。
- 只用假 herdr 測過，沒有實跑。
