# cigreen-reviewer-a 報告（波 1）
審的是 `waves/1.diff`（base 9c9f78e）；審查時工作樹的改動與差異包逐行相同。

## 規格合規
- ✅ AC1（SC2337）：11 處都改掉，0.12.0 對 41 個檔零警告；我另外 grep 7 類檔案，沒有殘留的管線接 `grep -q/-m/-L`。我自己把改前、改後的條件式在 `set -euo pipefail` 下對跑（命中、不命中、空、上游失敗），結果全部一致。brief 點名的四處：
  - `.dkbo/bin/dk-spawn:96` 查不到成員、上游失敗都判不成立，不中止；上游有輸出但回非零也照舊不成立。
  - `.dkbo/bin/dk-task-close:321` `report.md` 不存在、空檔、只有指引行都照舊走到印提醒那一支。
  - `.dkbo/bin/dk-watch:19` 行程不存在回非零。
  - `.dkbo/bin/dk-watch:136` 仍是 `-qiE`，樣式與內容原樣；`dk_kind_re` 保證不回空樣式，here-string 補的換行不影響。
- ✅ AC2（SC2329）：`.dkbo/bin/dk-msg:264` 兩個代碼並列、原因保留；diff 內沒有其他新增的 disable，`.shellcheckrc` 沒動。
- ✅ AC3（CI 清單）：`.github/workflows/ci.yml:31` 補齊三項，與 `sc_targets` 同集合。守門測試對舊 ci.yml 紅（缺三項）；從新 ci.yml 拿掉 `tests/run.sh` 也紅。PATH 沒有 shellcheck 時 1–3 skip、4 照跑且綠。
- ✅ AC4（locale）：`tests/unit/25_docs_policy.bats:267` 語意相同；`LC_ALL=C` 與 `C.UTF-8` 都 28/28，舊碼在 `LC_ALL=C` 只有第 27 條紅（42 vs 36）。
- ✅ AC5：BACKLOG 只刪指定的兩列（0 增 2 刪）；`changes/2026-12-23-cigreen.md` 三條格式合規，+1 與實際條數相符（1139 → 1140）。
- ✅ AC6：shellcheck 零警告為我實測。完整測試 1140/1140 是 backend 報告的數字，**我沒有重跑**，由 wave-close 的閘再驗。backend 報告有附紅與綠，也沒有宣稱 CI 已修好。
- ✅ 全域約束與所有權：11 個檔都在 backend 的可改清單內；沒有 bash 4 語法、新依賴、環境變數；既有測試沒刪沒放寬；`CHANGELOG.md`、`VERSION` 沒動。bash 3.2 與舊版 shellcheck 本機沒有，未驗。

## Important
無。

## Minor
（切片沒有累積的 Minor 要判。）
1. `README.md:130`、`README.en.md:130` 的 shellcheck 指令是另一份手寫清單，缺 `.dkbo/hooks/dk-guard` 與 `tests/run.sh`，新的守門測試也不看它。既有問題，不在本波所有權內，不必擋 merge；建議記 BACKLOG，下次動 README 時補。

## 測試
都在 scratchpad 的副本跑（9c9f78e 的 archive 疊上本波改動），沒有寫 worktree；`shellcheck` 直接讀 worktree。
### 紅
`tests/run.sh tests/unit/37_shellcheck.bats`（舊碼＋新測試檔）
`not ok 1`（SC2337 ×11、SC2329 ×1）、`not ok 4`（缺 dk-guard、tests/run.sh、changelog-release）
`LC_ALL=C tests/run.sh tests/unit/25_docs_policy.bats`（舊碼）
`not ok 27`（全形括號不成對: 42 vs 36）
### 綠
`tests/run.sh tests/unit/37_shellcheck.bats`（新碼）
`ok 1`–`ok 4`
`LC_ALL=C`、`LC_ALL=C.UTF-8` 各跑 `tests/run.sh tests/unit/25_docs_policy.bats`（新碼）
各 28 ok、0 not ok
`shellcheck <sc_targets 的 41 個檔>`：rc=0、零輸出

## 自我審查
只讀 worktree，沒有改任何程式。

## 疑慮
沒跑完整測試，也沒跑 dk-watch、dk-spawn 等的既有單元測試檔；行為等價是靠條件式對跑加讀碼判的。
