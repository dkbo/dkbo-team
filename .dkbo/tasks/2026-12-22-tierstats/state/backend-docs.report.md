# tierstats-backend-docs 報告（波 1）
## 做了什麼
- AC8 文件：`skills/run/SKILL.md` 刪掉整段 `trial:`、換成一句看 `dk-metrics --all` 首次通過率；第 4 步寫返工行、「故障」wave-close 測試失敗記 `tests`、結案寫 report 前跑 `dk-metrics` 補待歸屬（仍 58 行）。`PROTOCOL.md` BUG 列補自動記返工。`kinds/claude.sh` 三處註解改指首次通過率，`KIND_*` 值沒動。`.dkbo/README.md` 六節與席次／首次通過率定義、兩個已知限制；兩份頂層 README 的 dk-metrics 列補半句。
- `status-schema.md` 沒改：它沒有逐一列舉 `events[].kind`（只舉閘門相關的）。新的 `model`、`rework` 兩個值照既有規則自動出現在 `events[]`。
- `changes/2026-12-22-tierstats.md`：五類條目加測試行 `+47`。
- AC9：`tests/unit/25_docs_tierstats.bats` 加三條端到端（主情境、`--resume`、`--handoff`），真的跑 `dk-wave-open`／`dk-spawn`／`dk-process`／qa 身分 `dk-msg`／`dk-metrics`，沒有手寫 `model`／`rework` 行。結波行用 `dk-process` 補（沒跑 `dk-wave-close`）。記錄端與統計端對得上，沒有要發 `[BUG]` 的。

## 測試
### 紅
AC8：`tests/run.sh tests/unit/25_docs_tierstats.bats`（文件與小檔還沒改時）
`not ok 1 … run SKILL 缺 待歸屬`；第 1–8 條全 not ok，第 9 條 skip（小檔不存在）。
AC9：`git archive a478669` 解到 scratchpad、只放進新測試檔，跑同一支
`not ok 10 tierstats AC9: 派工、領導記返工、qa 直送 BUG…`（缺席次表表頭）、`not ok 11 … --resume`（process 沒有 model 行）、`not ok 12 … --handoff`（缺原席列）。
### 綠
AC8、AC9：`tests/run.sh tests/unit/25_docs_tierstats.bats`
`ok 1`–`ok 8`、`ok 10`–`ok 12`；第 9 條在填上小檔測試行後由完整測試轉綠。
完整測試 `tests/run.sh`（全部改動完成後）：exit 0，`1..1139`，沒有 `not ok`；`37_shellcheck` 三條 skip（本機沒裝 shellcheck），**shellcheck 零警告未在本機驗過**。

## 自我審查
- 只改所有權內的檔：SKILL.md、PROTOCOL.md、.dkbo/README.md、kinds/claude.sh、兩份頂層 README、小檔、25_docs_tierstats.bats。
- 既有行數上限沒放寬（run SKILL 58、PROTOCOL 76）；否定斷言用 `refute_grep`。
- README 的定義已對照 `dk-metrics` 的 `seat_awk`／`rate_table` 實作。

## 疑慮
- 領導跑的是主樹舊腳本，本任務不會出現 `model`／`rework` 行；目前只有測試夾具裡的資料，沒有實跑。
- 轉述 backend-metrics 的兩點（見其 report）：接手者又 `--resume` 時原席模型的判讀、`--force` 關的 `tests failed` 波也會觸發待歸屬。文件寫的「wave-close 測試紅過」涵蓋後者；前者只影響升級到一半的任務，文件未寫。
