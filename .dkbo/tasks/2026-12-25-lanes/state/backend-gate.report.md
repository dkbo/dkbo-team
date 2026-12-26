# backend-gate 報告（波 1）
## 做了什麼
- AC4 快照：`dk-brief-review` 開輪前把 brief 存成 `briefs/brief.r<N>.md`；該輪已有 round 行就不動，沒有就覆寫（`snapshot`、`dk_brief_snap`）。
- AC5 窄版複查：新範本 `templates/brief-reviewer-diff.md`；五個條件在 `narrow_ok`，任一不成立照舊用 `brief-reviewer-recheck.md`。diff 放在切片最後一段，`DIFF` 是最後一個傳給 `dk_render` 的鍵。報告格式段與第 1 輪範本逐字相同；沒解決的前輪必改寫進前四段對應的那一段，才會算進必改數。
- AC6 收尾：`dk-task-new` 的 `settle_check` 驗三條並一次列出全部不成立的條件與補法；放行時把 settled 各條印到 stdout。佇列任務、`--auto`、`--over-cap`、沒有 `級別：` 行都不走這條路。`lib/review.sh` 新增 `dk_brief_settled`、`dk_brief_unsettled`，`dk_brief_events` 多一個 `settled` 類型。
- AC7 級別凍結：放行時記 `level <值>`，在 gate1-auto／over-cap／gate1 approved 之前；值不合法在記任何行之前 exit 1。
- AC8 級別句：第 1 輪切片 render 之後由腳本插一句（`add_level_note`，插在「## 報告寫到」之前），範本沒動。危險類別只指向 `lib/tier.sh` 與 `DK_RISK_PATHS`，沒有另列。
- AC9 端到端測試在 `05_task_new.bats`。
- `brief-reviewer-plan.md`、`brief-reviewer-recheck.md` 沒有需要改的地方，未動。

## 測試
新增 37 條：`05_task_new.bats` +20、`28_brief_review.bats` +14、`44_queue.bats` +3。既有測試沒有刪、放寬或改斷言（三個檔的 diff 都只有新增行）。

測試閘（`tests/run.sh --version && ls tests/unit/{04,05,…,47}_*.bats | … xargs -P4 …`）跑了一次：612 條 ok、1 條 not ok，exit 123，**沒有達到 AC15 的 exit 0**。紅的是 `25_docs_lanes.bats` 的「lanes AC14: 本任務條目含 feat(plan) 與一條測試行」，屬於 backend-docs：當時 `changes/2026-12-25-lanes.md` 還沒有測試行，在等兩位交條數。我的條數已用 `dk-msg` 交出，之後沒有重跑，以結波那次為準。

shellcheck 沒有在本機跑（這台沒裝），由 GitHub CI 判；三支腳本只做了 `bash -n`。

### 紅
先寫測試、實作之前在 worktree 跑：
```
$ tests/run.sh tests/unit/05_task_new.bats      → rc=1，1..75，16 條 not ok（56–62、64–67、70–73、75）
$ tests/run.sh tests/unit/28_brief_review.bats  → rc=1，1..65，9 條 not ok（52–55、57、61–64）
$ tests/run.sh tests/unit/44_queue.bats         → rc=1，1..45，2 條 not ok（40、42）
```
其餘 10 條新測試在實作前就綠：它們驗的是「照舊擋／照舊整份重讀／照舊不記」，用來防止新路徑放寬舊行為。

AC9 在 base 上的紅（`git archive defbed5` 解到暫存目錄，只換上新的 05_task_new.bats）：
```
$ tests/run.sh --filter 'lanes AC9' tests/unit/05_task_new.bats
not ok 1 lanes AC9: 級別：中 端到端：第 1 輪必改 2 → verdict → 擋 → 改 brief、記 settled → 過
#   `g1; blocked "p1#1" "p1#2"' failed
# 缺「p1#1」：dk: 關卡①：計畫審查沒收斂。必改數走勢：第1輪 2（最後一個有效輪必改 2 處）。…
```
### 綠
```
$ tests/run.sh tests/unit/05_task_new.bats      → rc=0，1..75，0 條 not ok
$ tests/run.sh tests/unit/28_brief_review.bats  → rc=0，1..65，0 條 not ok
$ tests/run.sh tests/unit/44_queue.bats         → rc=0，1..45，0 條 not ok
```
之後調整過一次 `dk-task-new` 的擋下訊息（只動文字與順序）；上面的測試閘是在那之後跑的，這三檔在閘裡仍全綠。

## 自我審查
- 舊任務：沒有 `級別：` 行時 `hint` 為空、`again` 是「整份重讀」，擋下訊息與改動前同一串字；唯一多出來的是 `briefs/brief.r<N>.md` 快照檔（AC4 沒有限定有級別才存）。
- settled 要在該輪**最後一條** verdict 之後才算：補記 verdict 之後要重寫 settled，取較嚴的一邊。
- 交代內容是空白的（`p1#2:  / …`）不算交代。
- 非佇列任務帶 `--auto` 也不接受收尾，保持原本的 exit 1。
- 收尾時 `dk-brief-check` 若只有 WARN（例如 `中（人指定）` 超過數量條件）會放行，WARN 印到 stderr。

## 疑慮
- 收尾只驗「有逐條交代」，驗不出 brief 是不是真的改了；這由關卡①給人看的清單補（AC12）。
- settled 的錨定沿用 verdict 的規則：`/` 後面緊接 `p1#2:` 就算交代，路徑裡剛好寫成這樣會被誤認，機率很低。
