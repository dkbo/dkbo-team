# reviewer-a 報告（波 1，單波任務，等同整枝評議）
結論：Important 0 條、Minor 5 條。沒有必須在 merge 前修的項目。

## 規格合規
- ✅ AC1 模型行：`dk-spawn` 在 `spawn` 行後緊接記 `model`，取傳給 `dk_kind_args` 的最終 `$spec`；成功與 `prompt-failed` 都記，`agent start` 失敗在更早就 die、不記。`spawn` 行與 stdout 沒動（`.dkbo/bin/dk-spawn:180-196`）。測試涵蓋每一種。
- ✅ AC2 返工行：形狀、`none` 只配 `important`／`tests`、成員須在該波、前綴提示都擋在寫入之前（`.dkbo/bin/dk-process:17-36`）。`dk-msg` 只在送達後、review→dev、`BUG`、有開著的波時記，pm 排除；提醒只在前景印。
- ✅ AC3 席次表：11 欄、排序、結果判定先後、handoff 前後分返工行、待命／pm／波號 `-` 不成席、沒有 brief 不出錯，都與契約一致。
- ✅ AC4 通過率表：10 欄、四捨五入、列序、`RATE_MIN_SEATS=20`、兩行固定附註都對；接在 `## 彙總` 全部內容之後。
- ✅ AC5 舊任務：取最後一條 `spawn`、用開波與 refresh 名單的聯集過濾、`--all` 只數已結波。我對主樹重跑 `dk-metrics --all`，得到 S 9、M 45、L 15，與 backend-metrics 報告相同。
- ✅ AC6 四份夾具的人數寫死在測試裡，`tests/fixtures/README.md` 已補；既有斷言只改了「五節→六節」的期望值。
- ✅ AC7 我另外 grep 了所有讀 `process.md` 的地方，沒有找到會誤認 `model`／`rework` 的比對，同意 backend-record 的結論。
- ✅ AC8 文件：`trial:` 在 run SKILL 與 `claude.sh` 已清掉，`KIND_*` 的值沒動；SKILL 58 行、PROTOCOL 76 行。小檔的 +47 與實際新增條數（12+6+6+11+12）相符。
- ✅ AC9 三條端到端測試真的跑 `dk-spawn`／`dk-process`／`dk-msg`，沒有手寫 `model`／`rework` 行。
- ⚠️ AC10：`tests/run.sh` 全綠是 backend-docs 的紀錄（1139 條），我沒有重跑整套。**shellcheck 零警告沒有任何人驗過**（本機沒裝，三條 skip），要看 CI。
- ✅ 全域約束與所有權：17 個變更檔都在所有權表內；`VERSION`、`CHANGELOG.md` 沒動；沒有新增 bin、skill、settings 鍵或環境變數；新增測試沒有 `! cmd`；沒看到 bash 4 語法或 `date -d`／`-r`。

## Important
無。

## Minor
累積 Minor 的 triage：切片沒有列出先前各波的 Minor，無可判。下面 5 條都可以留著，不擋 merge。
1. `.dkbo/bin/dk-metrics:203` 多 repo 專案第一次結波就用 `--force`、而測試是紅的，`dk-wave-close` 寫的是 `wave-close 1 tests api failed (…, forced) … agents closed`，第 4 欄是 repo 名，不觸發待歸屬，該席印「通過」（實測過）。brief 的 (b) 只寫 `tests failed` 開頭，所以不算違約；先不帶 `--force` 跑過一次就會留下 `tests failed` 行，不受影響。建議記 BACKLOG。
2. `.dkbo/skills/run/SKILL.md:24` 沒寫「先記 `rework` 再 `--handoff`」。順序反過來時，原席那次返工會數到接手席的來源欄。原席仍是「沒通過」，通過率不受影響；README 已把寫入順序列為已知限制。
3. `.dkbo/skills/run/SKILL.md:45` 同一條裡的 `dk-task-close` exit 7 寫「照同樣處理」，現在會連 `rework … tests` 一起套用，但那時沒有開著的波，沒說波號填哪一個。照字面記到已結的波，會把該波的席次改成「沒通過」。
4. `.dkbo/bin/dk-msg:159-162` 領導送 `[BUG]` 給 pm 也會印提醒，但 pm 不成席，照做只會多一條「對不上席次的返工行」。AC2 字面是 group=dev，不算違約。
5. `.dkbo/bin/dk-process:32`、`.dkbo/bin/dk-metrics:468` 的 `$hint；`、`$g_timp（` 是變數名直接接全形字。我記得 macOS 的 bash 3.2 在某些 locale 會把後面的位元組併進變數名，沒有 bash 3.2 可驗。倉內既有腳本已有很多同樣寫法，不是這波帶進來的風險；要改就寫成 `${hint}`。

## 我怎麼驗的
- 差異包對照目前工作樹的已追蹤檔：打包後沒有新的變動。
- 在 scratchpad 的副本跑五支相關測試檔，沒有 `not ok`：`25_docs_tierstats`＋`36_process`＋`41_metrics` 共 51 條、`06_msg` 68 條、`07_spawn` 57 條。
- 另造三個臨時任務測邊界（多 repo `--force`、`prompt-failed`、只有 minor、修復波只有接手席）；其中兩個再用 mawk 與 busybox awk 跑，席次節輸出與預設 awk 相同。
- 沒驗：shellcheck、真的 BSD awk、bash 3.2、整套測試。
