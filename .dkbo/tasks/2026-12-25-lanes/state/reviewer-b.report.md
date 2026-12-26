# lanes-reviewer-b 報告（波 1，找漏洞；第 2 次，複看修正）
## 規格合規
由另一位（reviewer-a）逐條核對。

## Important
無。上一次的 2 條都已修好，用同一組步驟重跑確認：
1. **佇列任務移出佇列後帶必改過關**：已修（`.dkbo/bin/dk-task-new:171,256`、`.dkbo/lib/review.sh:213-216`）。`stopped` 且 1 輪、`held` 且到 4 輪上限兩種，跑真的 `dk-queue remove` 之後 `--gate1` 都是 exit 1；`.sessions/queue` 整個被清掉也是 exit 1。窄版複查認同一個記號。
2. **審途中 `大` 改 `中` 繞過兩輪**：已修（`.dkbo/bin/dk-task-new:87-97`、`.dkbo/bin/dk-brief-review:90`）。大改中、審完才補級別行，都 exit 1 並講明是哪一份快照；改中之後第 2 輪全員 skipped（第 2 輪快照是中）也擋得住，因為比的是最後一個有效輪的快照。窄版切片已有級別那一句。

上一次的 Minor「照抄 `<怎麼處理>` 也能收尾」也已修，重跑 exit 1。

## Minor
累積的 Minor：切片寫明逐波審查不 triage，本波沒有要判的。

這次新找到的（都已重現，不擋合併）：
- `.dkbo/bin/dk-brief-review:93`：大改中之後，第 2 輪若拿的是整份重讀的切片（替補，或第 1 輪沒交結論的人），切片裡沒有級別那一句，這一輪算有效輪，之後就能收尾，「標中對不對」仍沒有人被要求看。照 AC5 字面沒錯；要補的話，`render_recheck` 在有級別行時也呼叫 `add_level_note`，AC5 要一起改。
- `.dkbo/bin/dk-task-new:256`：記號只在建任務當下佇列目錄還在時才留。項目 `stopped`（例如首段提示逾時）後先被 `dk-queue remove`，規劃領導才跑 `dk-task-new --from <佇列需求檔>`，就沒有記號，會被當成人開的任務。機會很小：需求檔也一起沒了，`request.md` 是空殼，要另外補上原文才審得了。
- `.dkbo/lib/review.sh:221`：交代只寫 `…`（範例的結尾）仍算交代。只擋了 `<怎麼處理>` 這一種占位字。

上一次提過、領導已記 minor 而這輪沒修的，重跑後行為不變：
- `.dkbo/bin/dk-task-new:171`：必改 0 過關時不跑 `dk-brief-check`，之後加到 2 波、難度 L 仍 exit 0 並凍結 `level 中`。
- `.dkbo/lib/brief.sh:33`：半形 `級別:中` 被當成舊 brief，不提醒。
- `.dkbo/bin/dk-brief-check:244`：內文出現「檢查：」就算有檢查方法。
- `.dkbo/bin/dk-brief-review:148-151`：派工後未記 round 就中斷，重跑會覆寫第 1 輪快照。

另外兩點是裁定的已知代價，不是缺陷：領導自己寫 `中（人指定）` 腳本分不出是不是人說的，靠關卡①與 `ruling:`；人把題移出佇列自己接手後也不能收尾，未到上限時也不能用 `--over-cap`，只能再審。

## 測試
都在 `/tmp` 的副本跑，跑完逐檔比對，副本與 worktree 現在的內容相同；worktree 沒有改動。
### 紅
不適用: 審查不寫產品測試。重現用的臨時測試結果寫在上面各條。
### 綠
`tests/run.sh --filter … <檔>` 分片並行，0 條 not ok：
- `05_task_new` 本波新增 23 條、`28_brief_review` 16 條、`44_queue` 4 條、`25_docs_lanes` 12 條，全部 ok。
- `15_brief_lib`、`16_brief_check`、`41_metrics` 的新增測試在上一次跑過都 ok，這輪沒有重跑；三個檔與它們測的腳本這輪沒有改。
- **完整測試閘我沒有跑**，以 backend-docs 的 622 ok、0 紅與結波那次為準。shellcheck 沒跑（這台沒裝）。bash 3.2 只用讀的。

## 自我審查
- 新的重現步驟裡，替補與先移除再建任務兩條用測試替身擺出狀態，不是真的 pane。
## 疑慮
- 暫存目錄 `/tmp/lanes-rb.SJq4`、`/tmp/lanes-rbb.7NrU` 與 `/tmp/lanes-rb.*.out` 留著沒清：上一次清理指令被 guard 擋下。
