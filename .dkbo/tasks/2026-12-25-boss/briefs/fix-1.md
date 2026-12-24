# 波 1 審查後的修復（一輪改完）
依據：state/reviewer-a.report.md。切片已含新的 AC6；切片不含「名詞」段，請另讀 brief.md 的「## 名詞」→「在跑的任務」（新規則的完整定義在那裡）。

## backend-boss
1. Important 1（已裁定）：BOSS 派的題 `stopped`／`dropped` 而領導確定不在 → 不占名額，其他產品照派；領導還活著 → 照占，並在停住原因、`remove` 輸出、`status` 寫明。herdr 查詢失敗當作領導還在。人自己起的任務維持原定義。
   測試要先 `handoff run-leader` 再停住，至少四種：領導不見→blog 照派；逾時但領導活著→不派且有說明；之後領導退出→下一輪就派；herdr 查詢失敗→不派。
2. Important 2：`status` 改用 --slurpfile 或 stdin，不把 `boss.json` 當命令列參數；同檔其他會隨資料變大的 `--arg`／`--argjson` 一併檢查。補一條狀態檔 >128KB 的測試。
3. Minor 1：換來源時舊排程器還沒退出，重跑 `start` 不得把舊的當成「已在跑」。附測試。
4. Minor 2：`unenroll` 的輸出列出已 `granted`、之後仍會轉出的題，並提示用 `drop` 收回。行為不改。
5. Minor 4：改正鎖那段註解，照實寫沒有 `flock` 時不上鎖。
不做：Minor 3、Minor 5。

## backend-docs
- `skills/boss/SKILL.md` ④ 的「題停住」、`.dkbo/README.md` 疑難排解「BOSS 不再派工」照新規則改寫：領導不見就自動放掉名額；領導還活著（逾時）則 `remove` 只解除同產品的排隊，名額要等結案、放棄或領導退出。
- `.dkbo/README.md` 補一句：沒有 `flock` 的機器（例如 macOS 預設）不上鎖，指令與排程器同時改狀態可能互相蓋掉。
- `changes/2026-12-25-boss.md` 的測試條數等 backend-boss `[FIXED]` 後照實更新。

## 兩位都一樣
先取紅再修；只跑相關測試檔（含 `37_shellcheck`），不必跑完整測試，結波時領導會跑一次。report 補紀錄，修好回 `[FIXED]` 給 leader 並附根因；backend-boss 同時前景送 backend-docs。

## 追加（審查補判，06:14）
### backend-seat
Important 3：重用舊 pane 前先查它的 shell 有沒有 `DK_BOSS=1`（作法比照 `dk-resume` 的 `stale_panes`）。確定沒有 → 開新 tab；查不到（例如沒有 /proc）→ 維持現行重用。
claude 還活著、但確定所在 pane 沒有 `DK_BOSS` 時，`boss_seat_start` 照舊 exit 0，另在 stderr 提醒「關掉那個 tab 再跑 dk-boss start」。
測試：沒有環境變數的舊 pane → 開新 tab；有的 → 重用；查不到 → 重用；活著但沒有 → exit 0 且有提醒。先取紅；修好回 `[FIXED]` 給 leader，並前景送 backend-docs。
### backend-docs
- `.dkbo/README.md`（約 90 行）herdr 重啟後的做法改成「關掉那個 tab 再 `dk-boss start`」，說明還原的 pane 沒有環境變數。
- 清對話恢復段補一句：看板來不及時會叫 BOSS 自己跑 `dk-boss status`。
- 測試條數等 backend-boss 與 backend-seat 兩則 `[FIXED]` 都到再更新。
