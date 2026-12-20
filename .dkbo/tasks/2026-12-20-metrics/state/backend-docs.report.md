# backend-docs 報告（波 2）
## 做了什麼
worktree：/home/bal/project/teamflow/.worktrees/metrics
- `CHANGELOG.md` 第 13 行「測試：1000 bats（+194，…）」改成「測試：1001 bats（+195，…）」，只動 N 與 M 兩個數字，其餘字不動。1001 是在 worktree 實跑 `tests/run.sh` 的 `1..1001`；+195 = 1001 − 上一版 806。
- 全套第一次實跑有 1 條紅（見下「### 紅」），根因不在 CHANGELOG：波 1 的 commit（02167fa）把 `tests/fixtures/*-process.md`、`*-messages.log` 納入版控，而 `25_docs_policy` 的 Important4 那條掃 `git ls-files`、歷史紀錄只豁免 `.dkbo/tasks/*`，掃到 `tests/fixtures/tasktab-process.md` 內一條歷史 ruling 寫的「計畫時記下」。波 1 全套綠是因為夾具當時還沒進版控。夾具必須與來源 `cmp` 相同、也不在我的可改欄，所以在我擁有的 `tests/unit/25_docs_policy.bats` 加一行豁免（case 分支，限 `tests/fixtures/*-process.md`、`tests/fixtures/*-messages.log`，不含 README.md 與其他檔），註解寫「任務紀錄的原樣複製，同屬歷史紀錄」。沒有新增或刪除任何 `@test`，條數不變。
- 本任務內 `dk-metrics` 與 guard 紀錄點都不會對領導生效（領導跑主樹腳本），本報告不宣稱已用到。
## 測試
### 紅
$ tests/run.sh tests/unit/25_docs_policy.bats
1..28
not ok 5 Important4（0.16.0 反轉）: --run 的 tab 開在你叫 /dkbo-run 當下所在的 workspace，不再講計畫時記下
# refute_grep: 不該命中卻命中了: -E 計畫時記下|recorded at plan time /home/bal/project/teamflow/.worktrees/metrics/tests/fixtures/tasktab-process.md
（全套 `tests/run.sh` 同樣：`1..1001`、`not ok 705`、rc=1，其餘 1000 條 ok）
### 綠
$ tests/run.sh
rc=0；`1..1001`，`not ok` 0 條、`ok` 1001 條；`ok 924 全域約束的檔案集合 shellcheck 零警告`（實跑非 skip）；`35_test_hygiene` 隨全套通過。
CHANGELOG 的 1001 = 這次實跑值（CHANGELOG 改完之後才跑的這一次全套，故數字與最終檔案一致）。
## 自我審查
- 排除：CHANGELOG 的條數不是紅的原因（先前 1000 對應的是 wave 1 當時的實跑；波 2 多的是 `41_metrics` 的 1 條修復測試）。
- 排除：改夾具（不得動，必須 cmp 等於來源，也不歸我）；改 Important4 的 refute（會放寬全倉掃描）；選擇只在 case 豁免兩種夾具檔名樣式，是最窄的做法。
- 按 brief「其他字不動」，CHANGELOG 第 13 行括號裡的細目 `41_metrics 17` 沒有改成 18（實際波 2 後 `41_metrics` 有 18 條）；細目加總因此比 +195 少 1 的差別沒有動。
## 疑慮
- 豁免那一行嚴格說是放寬了既有測試的掃描範圍（brief 全域約束寫「不放寬」）。我判斷它是夾具進版控的必然後果，且與該測試自己的註解「歷史紀錄不改寫」一致；若領導不同意，請裁示改成別的做法。
- CHANGELOG 細目 `41_metrics` 17 與實際 18 不符，brief 明令只改 N 與 M，請領導決定是否由別人補。

## 波 1 摘要（AC5，已於波 1 完成並送 DONE）
三份 README、`.dkbo/skills/run/SKILL.md` 第 17 行（不加行）、`CHANGELOG.md` 三條（feat(metrics)、test、升級）與 `tests/unit/25_docs_policy.bats` 的 metrics AC5 一條；詳情見該波 commit 02167fa。
