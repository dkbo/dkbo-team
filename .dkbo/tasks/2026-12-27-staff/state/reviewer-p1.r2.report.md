# 計畫審查 第 2 輪 reviewer-p1（只複查改過的地方）
第 1 輪 6 條必改的核對：
1. brief-check 的審查名單：已解決（AC6 分成審查欄 FAIL、預設名單只 WARN）。
2. 沒帶 `--as` 與派工單內容：已解決（AC7 擋下並提示；AC5 列明派工單自足的內容）。
3. 測試檔歸屬與波 1 次序：已解決（AC5、AC6、AC7、AC9 改到 60；契約加「波 1 先後」）。
4. `dk_require_host` 判錯任務：已解決（改收模式參數，先決定任務再問模式）。剩訊息問題，見 Minor 1。
5. `dk_staff_dev_done` 算進上一波的 done：已解決（比對 `.spawn` 快照）。邊界見 Minor 2。
6. pm 擋住開波：已解決（`worktree: false` 記 `0 0`）。

## 需求覆蓋
無
## 驗收標準可驗證性
無
## 檔案所有權
無（CLOUD.md 已補進 AC11，與所有權表一致）
## 波次切法
無
## Minor
1. 共用契約「模式與席位函式」：`dk_task_staff` 解析不到時印 herdr，所以 `/clear` 後沒先重新綁定就跑 `dk-wave-open`、`dk-spawn` 等，會看到「not running inside herdr」。建議 `CLAUDECODE=1`、不在 herdr 又沒綁任務時，訊息改成先跑 `dk-resume <任務>`；`--gate1` 與 `--run` 也順手把目前席位綁上指名的任務。
2. 同一列的 `dk_staff_dev_done`：寫明「沒有 `.spawn` 快照檔算不同」。dk-msg 收到內容沒變的 [DONE] 時會刪掉快照（`round_answered`），若把沒有快照當成沒交，這一波就永遠湊不齊。

## 結論
可以開工
