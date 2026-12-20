# 波 1 審查後修復（leader 指示）
來源：state/reviewer-a.report.md

## backend-close：Minor 1、2、4、7（Minor 3、5 不修）
- Minor 1：同一段裡 `ok` 之後又出現 `<別名>:` 就判不是 ok。測：`a: ok, b: important 2`、`a: ok；b: important 2` 都要 FAIL。
- Minor 2：未知參數 `dk_die`。測：`--atuo`。
- Minor 4：在 `dk_task_env` 之前 `unset DK_FINISH`。測：舊任務 `.task.env` 沒有這鍵、環境帶 `DK_FINISH=merge`，仍退回「結案方式是等人」。
- Minor 7：`12_task_close.bats:531` 改比對完整字樣（如 `6 --auto 退回`）；`:582` 改成不受機器負載影響、但仍能證明背景關 tab 不會阻塞的寫法（例如把 `DK_TAB_CLOSE_DELAY` 加大，門檻遠小於它）。
- 先紅後綠寫進 report 的 `## 測試`。完成後回 `[FIXED]` 給 leader，並前景送一則同內容的 `[FIXED]` 給 autofinish-backend-docs。

## backend-docs：Important 1、Minor 6
- Important 1：run SKILL 故障段 `:40` 與 `:55` 兩處「park 成未達成」就地改寫成「在 brief 該條 AC 行尾加上 `【未達成】`」（不加行，全檔仍 ≤60）。`25_docs_policy` 的 AC7 測試加 `refute_grep -F 'park 成未達成'`。
- Minor 6：CHANGELOG「升級（結案方式）」那條補一句「`--auto` 尚未實跑驗證」。
- backend-close 也在修、會新增測試：等它的 `[FIXED]` 到了再跑完整 `tests/run.sh`，把 CHANGELOG 的測試條數更新成實跑值，再回 `[FIXED]` 給 leader。
