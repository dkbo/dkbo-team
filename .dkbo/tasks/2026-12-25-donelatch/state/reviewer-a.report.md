# donelatch-reviewer-a 報告（波 1）
結論：Important 0 條，Minor 5 條，都可以留到 merge 之後。

## 規格合規
- ✅ AC1：有非待命 dev 不是已交件就刪本波 `devdone`，`.done` latch 不動（`.dkbo/bin/dk-watch:476`）；還沒送達的那則一併作廢。測試 `tests/unit/09_watch.bats:973`、`:983`、`:992`。
- ✅ AC2：推送時記 `state=<成員> <cksum>`（`.dkbo/bin/dk-watch:471`、`:480`），`dk-msg` 留送出時的 cksum（`.dkbo/bin/dk-msg:136`），守望認領後比對（`.dkbo/bin/dk-watch:465`）。相同內容晚到、只改 state 沒送 `[DONE]` 都不重推。測試 `tests/unit/09_watch.bats:1004`、`:1011`、`:1018`、`:1024`。兩位 dev 同一輪都返工重送，另外實測只多推一則。
- ✅ AC3：送達後回 `[DONE]`／`[FIXED]` 就撤快照，在等領導之前執行（`.dkbo/bin/dk-msg:124`、`:151`、`:157`）；state 不是 `done` 不算。測試 `tests/unit/09_watch.bats:1041`、`:1047`、`:1058`、`:1065`、`:1074`。
- ✅ AC4：逾時與畫面判定共用 `round_done`（`.dkbo/bin/dk-watch:247`、`:265`、`:406`），回覆後兩條路都不再判他。測試 `tests/unit/09_watch.bats:1092`、`:1099`（領導忙、`[DONE]` 還沒送達）；送不到照舊 `[UNDELIVERED]` 並回非零：`tests/unit/06_msg.bats:700`。
- ✅ AC5：`.late` 標記（`.dkbo/bin/dk-msg:241`）與不熔斷分支（`.dkbo/bin/dk-watch:432`）；只推一次、送不到會重試、額度字樣照樣 `[LIMIT]`、排隊當下已是同一份 `done` 照舊熔斷。測試 `tests/unit/09_watch.bats:1112`、`:1121`、`:1128`、`:1134`。
- ✅ AC6：三條端到端都真的走 `dk-msg` 背景排隊。我在 base 上重取紅：20 條新測試 11 紅 9 綠，紅的與 backend 報告列的相同，AC1–AC5 每條都有紅；9 條綠的都是只守既有行為的反向測試，報告有列名。
- ✅ AC7：`.dkbo/skills/run/SKILL.md:23` 補句，仍 60 行；`BACKLOG.md` 只少那三列；`changes/2026-12-25-donelatch.md` 有三條 `fix(watch)` 與一條測試行，條數 +20 相符。
- ✅ AC8：在隔離副本跑測試閘那一條，exit 0。
- — AC9：依 brief 不由波審查判。

全域約束：
- ✅ 改動只有所有權內的 7 個檔；`tests/` 的 diff 沒有任何刪除行；沒動 `VERSION`、`CHANGELOG.md`；process.md 沒有新的行首 token。
- ✅ 沒看到 bash 4 語法（讀碼；手邊只有 bash 5.2，沒在 3.2 上跑）。`"${cur:+$cur$'\n'}"` 這種寫法 `.dkbo/bin/dk-brief-review:57` 已在用。
- 未驗：shellcheck（這台沒裝），等 GitHub CI。

## Important
無。

## Minor
先前累積的 Minor 判定（切片的清單是空的，process.md 有一條）：
- `minor 1`（`dk-metrics` 不認得 `timeout … late (no kind down)`）：可以留。實測「逾時未熔斷」與「大類：逾時」都是 0，只影響統計。樣式在 `.dkbo/bin/dk-metrics:56`，說明在 `.dkbo/README.md:148`、`:149`，都不在本波所有權內，建議記 BACKLOG。

本次新增（都可以留）：
1. `.dkbo/skills/run/SKILL.md:44`、`.dkbo/README.md:304`：文件仍寫「一般的 `[TIMEOUT]` ＝已熔斷，關 pane、補派」，沒提這次新增的「未熔斷，請核對最後一則指派」。訊息本身寫得清楚，但領導照文件做會多關一個還活著的 reviewer。建議 SKILL 那一句補上第三種；README 不在本波所有權內。
2. `.dkbo/bin/dk-spawn:176`、`.dkbo/bin/dk-wave-close:19`：都不清 `<agent>.late`。晚到又沒回覆的 reviewer 被關掉、以同名重派，而新的那位真的掛了、state 又沒動過時，守望仍走「未熔斷」。實測關掉後 `.late` 還在，補回同名的 `.panes` 列之後確實推未熔斷那一則（沒有真的跑 `dk-spawn`）。領導仍收得到 `[TIMEOUT]`，只是少熔斷一次；`dk-review` 補派會用下一個別名，不容易碰到。
3. `.dkbo/bin/dk-msg:131`：回覆時清 `.late` 這一行沒有測試守著，拿掉後 AC4、AC5 的 6 條仍全綠。
4. `.dkbo/bin/dk-watch:484`：把 `marker_add` 改回 `>> "$m"`，AC1、AC2 的 7 條仍全綠，沒有測試守著這個競態。現在的程式是對的：另外實測在通知領導的當下刪掉標記，不會造出 `delivered`。

## 做了什麼
讀差異包、brief、request 與兩支腳本全文，查了標記檔的其他讀寫者（`dk-spawn`、`dk-wave-open`、`dk-wave-close`、`dk-metrics`）。差異包內容與目前工作樹一致。沒有改動 worktree；測試都在 `/tmp` 的副本上跑。

## 測試
- 新測試（`--filter donelatch`，`09_watch.bats` 與 `06_msg.bats`）：20 條全綠；同一組測試放到 base 上 11 紅 9 綠。
- 測試閘原文（少了開頭只負責下載 bats 的 `--version`，副本已帶 bats）：exit 0，537 條 ok（含 11 條 skip），0 條 not ok。
- 突變檢查 2 個、另寫的順序測試 5 條：結果見 Minor 與 AC2。
- 沒跑：整套 `tests/run.sh`、shellcheck。
### 紅
不適用: 審查不寫產品測試；base 上的取紅結果見上
### 綠
不適用: 同上

## 自我審查
Minor 2 的重派是用補 `.panes` 列模擬的，前提「新的那位沒動過 state」是讀碼推得。

## 疑慮
無。
