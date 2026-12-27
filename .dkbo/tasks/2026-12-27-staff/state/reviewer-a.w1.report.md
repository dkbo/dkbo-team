# 波 1 審查 reviewer-a（逐條核對驗收、herdr 模式有沒有變）
結論：Important 2 條，都是小修；其餘驗收項有實作也有測試。
我在暫存複本跑過：59（23 條）與 60（18 條）全綠、CI 那組 shellcheck 過、舊版與新版 herdr 流程逐字比對、另寫 6 條探測。整套 bats 沒跑（領導在跑）。

## 規格合規
- AC1 ✅ 實作 .dkbo/bin/dk-task-new:9-31、.dkbo/lib/staff.sh:32；測試 59_staff.bats:30-71
- AC2 ✅ .dkbo/bin/dk-task-new:25-29；59:74（三種情況都有）
- AC3 ✅ 59:326 整條流程、59:355 手動合併與放棄，假 herdr 的記檔是空的。測試沒蓋到 `--auto` 被退回（exit 6），我另外跑過：一次 herdr 都沒叫
- AC4 ✅ .dkbo/lib/staff.sh:5-31、.dkbo/lib/common.sh:112-124；59:89-136
- AC5 ✅ .dkbo/bin/dk-spawn、.dkbo/lib/prompt.sh:36-115；60:29-101。多 repo 沒有測試，我跑了一次，工作目錄與 repo 前綴正確
- AC6 ✅ 派工三支 60:102-128；brief-check 59:163-182
- AC7 ✅ .dkbo/bin/dk-msg；60:163-211
- AC8 ✅ .dkbo/bin/dk-leader:102-106、133-145、213-219；59:185-231
- AC9 ✅ .dkbo/lib/prompt.sh:116-140；60:140-162。測試本身有 Important 1 的問題；真的子代理紀錄檔我看過，`.message.model` 與 `.effort` 兩欄都在
- AC10 ✅ 程式部分（沒有守望、沒有 pid）59:234、60:212；文件是波 2
- AC11 波 2。AC12 波 2
- AC13 未判：shellcheck 過；整套 bats 等領導的結果。Important 1 會讓它在某些機器上紅
- herdr 模式不變 ✅ 同一串指令（開任務、計畫審查、交棒、開波、派工、續作、換人、訊息、審查、結波、合併，加幾種擋下）在舊版與新版各跑一次：輸出與 herdr 呼叫相同，process.md 只多 `staff herdr` 一行（AC1 要求）。[BUG] 那則末尾的「你已交付過」有一次有、一次沒有：那句在背景送達時才算，跟我的腳本同時改 state 檔搶先後，不是這次改動造成
- 全域約束：錯誤訊息有一處不同，只在 Claude Code 裡又不在 herdr 時，`not running inside herdr` 後面多一句怎麼走子代理（.dkbo/lib/staff.sh:27-29），我認為可接受。既有 bats 只改了 23_leader_kind.bats 的鍵數 20→21，嚴格說是改斷言，但屬於新增鍵的必然結果，領導已同意
- 所有權 ✅ 21 個檔都在兩位 dev 的可改範圍；不該改的檔沒動

## Important
1. tests/unit/60_staff_dispatch.bats:8、tests/helpers.bash:12：測試會受跑的地方影響。.dkbo/lib/prompt.sh 的 `dk_staff_actual` 先看 `CLAUDE_CONFIG_DIR`，但測試只改 `HOME`，helpers 也只清 `CLAUDECODE` 與 `CLAUDE_CODE_*`。設了 `CLAUDE_CONFIG_DIR` 的機器上，60 的「AC9：讀得到紀錄…」會紅（實測：`CLAUDE_CONFIG_DIR=/nonexistent` 就紅在 153 行）。修法：helpers 的清除清單加 `CLAUDE_CONFIG_DIR`。
2. .dkbo/hooks/dk-session:136：在 herdr 裡用子代理模式時，交棒後清對話或壓縮，領導會被告知錯的身分。它只認 `handoff run-leader pane `，子代理模式記的是 `handoff run-leader subagent`（.dkbo/bin/dk-leader:103）。實測結果是「你是…規劃領導」並叫他讀 plan 篇，其實該是執行領導、讀 run 篇。只發生在有這支 hook 的 pane（dk-leader 開的）；沒有 herdr 的人不會碰到。修法：樣式改成 `handoff run-leader (pane |subagent$)`，補一條測試。這個檔不在任何人的可改範圍，要領導先指定誰改。

## Minor
（本任務沒有先前累積的 Minor）
1. .dkbo/bin/dk-spawn（`--resume` 那段）：重派時沒有先補讀舊那位的實際模型。`--started` 當下讀不到、之後又重派的，第一次派工就永遠沒有 `model-actual`，連 `unknown` 都沒有（實測）。AC9 只要求結波時補讀，所以不算違反；在換掉舊列之前呼叫一次 `dk_staff_actual … final` 就好。
2. .dkbo/bin/dk-leader:133：子代理任務的 `--run` 帶 `--kind`、`--model`、`--effort` 會被默默忽略，建議印一句。
3. tests/unit/59_staff.bats：補一條 `--auto` 被退回時不叫 herdr；60 補一條多 repo 的派工單。兩者目前行為都對，只是沒有測試守著。

## 第 2 輪
結論：Important 0 條。我第 1 輪的 2 條都修好了，backend-core 這輪沒有帶進會出錯的新問題。
- 第 1 輪 Important 1 ✅ 已修：tests/helpers.bash:12 清掉 `CLAUDE_CONFIG_DIR`。外面設 `CLAUDE_CONFIG_DIR=/nonexistent` 重跑，59（29 條）與 60（22 條）全綠。
- 第 1 輪 Important 2 ✅ 已修：.dkbo/hooks/dk-session:136 兩種交棒行都認，59 有測試；既有的 47_session_hook.bats（28 條）全綠。
- backend-core 其他改動看過：`--run`、`--gate1` 不再搶已結案任務的席位；結案只清綁著這個任務的席位；`dk-resume` 對已交件的人不叫重派，上一波留下的 done 不會誤認。沒找到會出錯的地方。
- herdr 模式 ✅ 仍不變：同一串指令舊版與這一版比對，process.md 只多 `staff herdr`。[BUG] 尾句「你已交付過」的差異這次實際驗證過：state 固定時兩版送出的字相同；舊版自己重跑也時有時無，是背景送達的時序。
- CI 那組 shellcheck 過。整套 bats 沒跑。
- 注意：我審的是 02:57 打包的版本。03:01 backend-core 又改了 dk-resume、lib/common.sh、lib/staff.sh 與 59（staff.sh 的載入路徑、有沒回的訊息就算沒交），不在現在的 1.diff 裡，他的 state 當時還是 working。我把當下的樣子也看過：59 全綠、herdr 比對仍不變、沒看到問題；之後再改的不算在內，結波前要重打包。
### Important
無
### Minor
無
