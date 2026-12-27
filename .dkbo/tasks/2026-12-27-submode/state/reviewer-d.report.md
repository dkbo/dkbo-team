# submode 整枝評議（reviewer-d）

讀 request、brief、task 全量改動（對 04a619a 的工作樹）與前幾輪報告。scratchpad 副本跑 58_submode、59_submode_docs、23_leader_kind 共 43 條全綠；沒跑全套，shellcheck 本機沒裝。

## 規格合規
- AC1 ✅ 模式凍結、`--staff`、舊任務視為 panes。
- AC2 ✅ 由 58 的端到端測試涵蓋。
- AC3 ✅ 派工單、model／effort、process 行、續作與 TaskStop。
- AC4 ✅ `--kind`、角色檔、審查名單、`DK_LEADER_KIND` 都在派人前擋。
- AC5 ✅ 佇列一律 panes。
- AC6 ✅ 字面合規；絕對路徑只補 briefs／state／waves／spawn（前輪 Minor，可留）。
- AC7 ✅ 只一個子代理任務、重綁、不起守望。
- AC8 ✅ 主樹快照閘。
- AC9 ✅ 六類文件與 changes 都在（README.en.md:48 句子壞掉，見 Minor）。
- AC10 ❌ 尚未做（brief 排在波 2 之後由領導親做）；merge 前要在 report.md 交代跑了什麼、沒跑什麼。
- AC11 ❌ 尚未證實：process.md 在波 2 返修後沒有全套比對紀錄（ruling 寫「整枝前會再跑全套」）；merge 前要跑並對 baseline-red.txt。
- request 1–7：1–6 有接住；第 7 條等同 AC10。第 4 條：安裝仍需 herdr 已寫明原因與範圍。
- 全域約束 ✅ panes 行為：讀碼只看到非 herdr 環境下參數錯誤會比 herdr 檢查先報（可忽略）；沒動 VERSION、CHANGELOG、.claude/；改動在範圍內；檔案內沒看到 email、session 連結、環境編號。

## Important
無。

## Minor
累積 Minor triage（merge 前必修：無）：
- 主樹快照只看主 repo、看不到 gitignore 檔（.dkbo/lib/submode.sh:4）：可留，README.md:96 與 .dkbo/README.md:30 已寫進限制。
- 改 settings 後不影響既有任務只用 grep 驗（tests/unit/58_submode.bats:46）：可留，模式判斷只讀 .task.env。

本輪（都可留；前兩條是公開文字、各改一行，建議 merge 前順手修）：
1. README.en.md:48：插入句把原句切開，成了「subagent tasks; — older refuses to run」，標點壞掉、older 沒有主詞。把插入句移到整個版本說明之後。
2. changes/2026-12-27-submode.md:1：「單一任務不需 herdr」會進 CHANGELOG，沒提安裝仍要 herdr。改成「跑任務不需 herdr（安裝仍要）」。
3. .dkbo/lib/common.sh:155：kind 被擋的訊息沒提 `--kinds claude`。`DK_REVIEW_KINDS` 含 codex 的專案跑子代理任務時，照訊息做會去改共用的 settings.env，連 panes 任務一起改到。
4. .dkbo/bin/dk-sub:31 與 .dkbo/bin/dk-msg:102：qa／reviewer 重驗後 state 一字不差會被 `dk-sub done` 拒收，而「先改寫 state」的提醒只給 dev（前輪已提）。
5. .dkbo/lib/prompt.sh:46：派工單說不要跑任何 dk-*，但子代理會載入專案的 CLAUDE.md／AGENTS.md → .dkbo/ENTRY.md，那裡叫它跑 `dk-whoami`。該指令唯讀、印 leader，推論影響很小（沒實跑子代理）；AC10 實跑時可順便看。
