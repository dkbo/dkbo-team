# reviewer-a 報告（波 1，整枝評議規格）— 第 3 輪複看（差異包 2026-12-22T22:31）
結論：**Important 0 條**。前兩輪的 Important（共 3 條）都已修好並實測，沒有看到修復帶來的回歸。

## 前兩輪各條
| 輪 | 條目 | 結果 |
|---|---|---|
| 1 | Important：接入後沒有測試結果，重跑就合併 | 已修（第 2 輪驗過） |
| 1 | Important：detached HEAD 沒擋 | 已修（第 2 輪驗過） |
| 1 | Minor 1–4、6 | 已修；Minor 5（`ci.yml`）領導裁定記 BACKLOG |
| 2 | Important：手動解衝突後、或三 sha 行前中斷，不測就合併 | 已修，見下 |
| 2 | Minor 1（中斷是手造現場） | 不必改；我用真的 `timeout` 驗過 |
| 2 | Minor 2（檔頭折行） | 已修 |

第 2 輪 Important 的驗證（`.dkbo/bin/dk-task-close` 的 `sync_state`）：
- 手動解衝突後重跑：紅 → exit 7、主分支沒動，`--no-sync` 也一樣；綠 → 合併（12 的新測試）。
- `post-merge` hook 卡住時真的砍掉再重跑：會補跑，紅 → exit 7。上一輪同一個情境是直接合併。
- 手動解完帶 `--auto`：仍由 ⑩ 退回、exit 6；沒有補寫三 sha 行，⑩ 沒被放寬。

回歸檢查：
- 手動解完後主分支又動：先補跑、再接一次、再測，綠了才合併。
- 接入紅之後只手動補一般 commit、沒有結波行：現在會重測，紅 → exit 7。brief 原本接受這種繞過，現在更嚴，沒有壞處。
- 主分支開工前的歷史就有 merge commit、開工後沒動：不會誤觸發補跑，照常合併。
- 修復波的結波 commit 就是 HEAD：不補跑（12 的新測試）。

## 規格合規
- AC1 ✅ AC2 ✅ AC5 ✅：這兩輪沒有改到，判定不變。
- AC3 ✅ 含「審查後補」①–④ 與「複看後補」⑤。
- AC4 ✅ 含「審查後補」。
- AC6 ✅ README exit 3 那列與小檔都寫了會補跑；小檔 +91＝35＋17＋8＋1＋9＋21，相符。
- AC7 ✅（由 dev 佐證）全套 1092 綠是 queue 的結果；docs 之後只再改文件、小檔與文件斷言，那幾個檔我重跑過。我沒有重跑全套。

## Important
無。

## Minor
累積 Minor：切片寫「逐波審查不 triage」，沒有要判的。
1. `.dkbo/bin/dk-task-close` 的 `sync_state`：process.md 最後一條 `commit <sha> wave` 的 sha 若在 repo 裡找不到，`rev-list` 會失敗，結案停在 exit 1「查不出要不要接主分支」，`--no-sync` 也過不去。這是 brief ④⑤ 要的停下，方向正確，只是訊息沒說是哪個 sha。只有歷史被改寫且舊物件已清掉才會遇到；這是讀碼推論，沒有實測。可以留著。

## 測試
都在 scratchpad 的副本跑，沒有動 worktree。`dk-task-close`、`.dkbo/README.md`、`12_task_close` 目前的新增行都在差異包裡。
- `12_task_close` → 112 ok、0 not ok。
- `25_docs_parallel`、`25_docs_policy`、`04_docs`、`42_changelog_release` → 68 ok、0 not ok。
- `35_test_hygiene`、`37_shellcheck` → 8 ok、0 not ok、無 skip。
- 五個情境用臨時 bats 驗證（hook 空窗、手解後 `--auto`、手解後主分支又動、紅後補一般 commit、舊歷史有 merge commit），沒有寫進 repo。
- 沒有跑：完整 `tests/run.sh`、真 bash 3.2、真的兩個行程同時結案。

## 疑慮
合併佇列與重疊檢查都還沒在真任務實跑，小檔已寫明。
