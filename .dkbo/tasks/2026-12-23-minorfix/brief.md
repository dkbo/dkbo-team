# BACKLOG 小修第二批
來源：人的口頭需求   需求原文：request.md
分支：dk/minorfix   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併並關 tab   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
修掉 request.md 列的七條已知小問題：`dk-metrics` 三處數字或訊息不準、`dk-msg` 多餘提醒、`dk-task-close` 錯誤訊息缺線索、run SKILL 兩處沒寫清楚、README 的 shellcheck 指令漏檔。
不做：放寬自動合併的條件、改 verdict 的切段規則、改任何 process 行格式、新功能、push、升版。

## 全域約束
bash 3.2+，不得使用 bash 4 語法；awk 要在 mawk、gawk、BSD awk 都能跑；不新增依賴、bin、skill、settings 鍵、環境變數
shellcheck 0.12.0 零警告（`37_shellcheck.bats` 守，本機已裝）；不得寫「管線接 `grep -q`」
既有測試語意不變：不刪、不放寬，只允許新增斷言、收緊斷言或隨行為改期望值；否定斷言用 refute_grep 或 refute，不得寫 `! cmd`；`skills/run/SKILL.md` ≤60 行，改寫既有句子、不加行
process.md、messages.log、guard.log 的行格式一個都不改；`dk-metrics` 仍是唯讀、零 token、不叫 herdr，總表 24 欄與各節標題、表頭不變
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-23-minorfix.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本與 skill 文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核，完整測試一次要十幾分鐘：過程只跑相關測試檔，完整測試只在交件前跑一次

## 驗收標準
- [ ] AC1 （多 repo 結波測試紅）`dk-metrics` 認得多 repo 的 `wave-close <N> tests <repo> ok (…) <repo> failed (<cmd>, forced) <K> agents closed`：任一個 repo 是 `failed` 就算該波測試紅，觸發待歸屬條件 (b)，`## 波審查` 的「測試紅」欄也加 1。形狀以 `dk-wave-close` 實際寫的為準（單 repo 是 `tests failed (…, forced)`，多 repo 第一個 repo 不一定是紅的那個）；測試指令文字裡含 `failed` 字樣而結果是 ok 的不得誤判（例：`tests main ok (run failed-tests.sh) 2 agents closed`）。`41_metrics` 補：紅的 repo 排第一、排第二、排在 `<repo> skipped (no change)` 之後、測試指令本身帶括號（如 `(cd web && ./t.sh)`）、指令含 `failed` 字樣但全綠、補記 `rework N none tests` 後解除
- [ ] AC2 （guard 計數一致）「guard 擋下」總數與逐樣式次數用同一個條件（至少 3 欄的行），總數等於各樣式之和；`41_metrics` 補一條含空行與 2 欄壞行的 guard.log；`.dkbo/README.md` 的「guard 擋下」定義同步改成 guard.log 至少 3 欄的行數
- [ ] AC3 （時間節不混警告）`dk-metrics` 呼叫 `dk-timeline` 成功時只收 stdout，stderr 不進「## 時間」節；失敗時照舊印 `dk-timeline 失敗：<第一行錯誤>`。不寫暫存檔（唯讀）。`41_metrics` 補一條：換掉測試夾具 `$PROJECT/.dkbo/bin/` 裡的 dk-timeline 複本，造出「成功但有 stderr」，斷言時間節沒有那段字；再補一條「失敗且錯誤在 stderr」，斷言印出第一行錯誤。成功時的 stderr 刻意丟掉、不另外提示
- [ ] AC4 （收緊 41 的既有斷言）錨定測試補「逾時熔斷 0」與「大類：額度 0」；`波審查 Important 總數` 那條拿掉 `||` 退路、改成整行比對；flowgap 逐波 Important 的期望值寫死成 1（依 `tests/fixtures/README.md`），不再取自單一任務表的加總
- [ ] AC5 （dk-msg 提醒）領導送 `[BUG]` 給成員名是 `pm` 或 `pm-` 開頭的人時，不印返工提醒；其他 dev 照印。`06_msg` 補一條
- [ ] AC6 （dk-task-close 訊息）`sync_state` 因最後一條結波 `commit <sha> wave <N>` 的 sha（或 `DK_BASE`）在 repo 裡找不到而失敗時，錯誤訊息要印出那個 sha 與它的來源；exit 1、不合併、保留 worktree 與分支都照舊，其他失敗情形的訊息不變。先寫測試重現（BACKLOG 說這條是讀碼推論、未實測）：重現不出來就在 report 寫明，不硬改。`12_task_close` 補一條
- [ ] AC7 （run SKILL）「跑一波」第 4 步寫明換人時先記 `rework` 再 `--handoff`（順序反了，返工會數到接手席）；「故障」段 exit 7 那句寫明接主分支後的測試紅**不要記** `rework`（那不是該波的首次交付；記了會把該席改成沒通過）。各補半句，不加行
- [ ] AC8 （README 指令）`README.md` 與 `README.en.md`「開發與測試」的 shellcheck 指令補上 `.dkbo/hooks/dk-guard` 與 `tests/run.sh`；`37_shellcheck` 的清單一致性測試擴充成也比對這兩份 README 的那一行（取法比照 ci.yml 那條，行尾註解要去掉）
- [ ] AC9 `.dkbo/tasks/BACKLOG.md` 刪掉 request.md 貼的六列（cigreen 那條不在 BACKLOG），其他列一字不動；`changes/2026-12-23-minorfix.md` 照 `changes/README.md` 的格式寫 `fix(…)`、`docs(…)`、`test:` 條目與一條 `- 測試：+<M>（…）` 實際值
- [ ] AC10 `tests/run.sh` 全綠且 `37_shellcheck` 沒有 skip；report「## 測試」附 AC1、AC2、AC3、AC5、AC6、AC8 新測試對舊碼的紅與改後的綠（AC6 重現不出來時改附嘗試過程；AC4 是收緊斷言、AC7 是文件，不要求紅）

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | .dkbo/bin/dk-metrics, .dkbo/bin/dk-msg, .dkbo/bin/dk-task-close, .dkbo/skills/run/SKILL.md, .dkbo/README.md, README.md, README.en.md, tests/unit/41_metrics.bats, tests/unit/06_msg.bats, tests/unit/12_task_close.bats, tests/unit/37_shellcheck.bats, .dkbo/tasks/BACKLOG.md, changes/2026-12-23-minorfix.md | .dkbo/bin/**, .dkbo/lib/**, .github/**, changes/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | 七條小修與對應測試、文件、BACKLOG、小檔（AC1–AC10） | M | AC1–AC10 過 | 預設 |
