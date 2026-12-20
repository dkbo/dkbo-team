# 計畫審查改成收斂迴圈 結案
結果：merged 2bdf7fc   分支：dk/brloop   波數：2
摘要：merged 2bdf7fc・自主裁定 3 條・遺留 7 條
## 完成
- AC1 輪的計算：`lib/review.sh` 新增 `dk_brief_rounds`（每輪 `<N> <必改數|skip> <別名…>`）與 `dk_brief_trend`（走勢字串），`dk-task-new` 與 `dk-brief-review` 共用；既有 `dk_review_*` 一字未改。
- AC2 關卡①擋未收斂：`dk-task-new --gate1` 的閘順序依序是：既有三道、未結束一輪、收斂、結案方式。逐別名交代改成看「最後一條 verdict 所屬那一輪」。
- AC3 `--gate1 --over-cap "<原話>"`：只在 4 個以上有效輪而且沒收斂時接受。over-cap 行緊接在 `gate1 approved` 之前寫。
- AC4 `dk-brief-review`：第 1 輪與輪內補派會記 `brief-review round <N> <別名…>`。`--recheck` 會請同一位 reviewer 續看（送 `[TASK]`），pane 不在時才派同 kind 的人替補，`--kinds` 只用在替補上。部分送不出時，先記已送出者的 round 行再 die。新增複看範本 `templates/brief-reviewer-recheck.md`。到上限時可用 `--recheck --over-cap` 再審一輪。別名池擴到 p1–p12。
- AC5／AC6：plan SKILL 第 5–7 步改寫成迴圈（20／25 行）。`.dkbo/README.md`、`README.md`、`README.en.md` 已同步。CHANGELOG `## Unreleased` 加了 feat(brief-review) 與升級提醒，測試行填 973。
- 波 2（修復）：已收斂也放行 `--recheck`（見自主裁定 1）；舊制成員推斷的誤判修正；`grep -Eq`；`[TASK]` 內文改相對路徑；複看範本補上替補者的說法；CHANGELOG 括號；plan SKILL 第 7 步補述新閘。

## 未完成 / 遺留
- 沒有未經審查的波：波 1 與波 2 都經 L/high 審查（波 1 即第 1 輪整枝評議，修復波 2 的審查即第 2 輪），兩波都記 `review-covered`，沒有 drift。
- 整枝評議第 1 輪 Minor 2（替補首段提示的報告路徑寫死第 1 輪）：記 BACKLOG，要改 `dk-spawn`，不在本任務的所有權內。
- 整枝評議第 2 輪 Minor 1（舊制推斷的殘餘誤判）：記 BACKLOG。前提經 reviewer 實測重現，但要四個條件同時成立才會發生。根治要在舊制任務第一次 `--recheck` 時補記 `round 1`。
- 整枝評議第 2 輪 Minor 2（`25_docs_policy` 的括號配對斷言在 `LC_ALL=C` 下會紅）：記 BACKLOG。前提實測過，C.UTF-8 下為綠。
- Minor 8、11 是 backend-loop report 的條數筆誤，不影響產物，不處理。
- 新閘與續看都**還沒在真 herdr 上實跑過**：領導跑的是主樹的腳本，本任務自己的計畫審查是照規則手動跑的，新閘在本任務內一次都沒生效。
- `brief-check` 的兩則所有權 WARN（`30_isolation`、`33_repos` 引用 `dk-task-new` 但沒人擁有）照舊沒處理，兩波 wave-close 的全套測試都綠。

## 驗證
- 兩波 wave-close 都在 worktree 跑 `tests/run.sh`，全綠；最終 `1..973`，`35_test_hygiene` 與 `37_shellcheck` 都是實跑，不是 skip。
- reviewer 另外拿本任務真實的 process.md 驗算 `dk_brief_rounds`，得到 `1 3 p5`／`2 2 p5`／`3 0 p5`，與手記走勢一致。
- 兩位 dev 的 report「## 測試」都有各自 AC 的紅綠紀錄。

## 自主裁定（待你複核）
1. 2026-12-20T18:36 整枝評議 Important 1 採 A：`dk-brief-review --recheck` 在已收斂時也放行（上限只對未收斂生效，`--over-cap` 條件不變）。brief 本身矛盾：AC4(b) 寫已收斂即擋，AC5／AC6 卻要收斂後動到必改內容時再 `--recheck`。若錯：領導收斂後可能多開一輪沒必要的審查，可以回退成 B（保留擋下、改文件說收斂後不得動必改內容）。
2. 2026-12-20T18:42 依上一條改 brief 的 AC4(b) 與 28 的測試清單，新增修復波 2 列，並在 `decisions.md` 記一行。若錯：回退那兩句。
3. 2026-12-20T19:15 整枝評議第 2 輪的 Minor 9、10 不修、記 BACKLOG；Minor 8、11 是筆誤，不處理。前提都是實測。依 run SKILL，修復波審查 Important 0 就進關卡③，不開第二個修復波。若錯：極少見的舊制任務可能被誤判為收斂；在 C locale 下跑測試會多一條紅。

## 重要決策
（`grep ' ruling: ' process.md`，全文見 process.md）
- 00:10 本任務成員可以改 `.dkbo/` 底下的腳本、規則檔與 skill 文件（PROTOCOL 停止條件的例外）。
- 00:10 上限 4 輪含第 1 輪；必改數以報告結論為準，verdict 蓋不掉；`--over-cap` 只在第 4 輪仍未收斂時接受。
- 00:10 以 autofinish 合併後的樣子為基準寫 brief；brief-check WARN 照舊；計畫審查只派 claude，照新迴圈規則手動跑。
- 00:14–00:23 採納 p1–p3 各輪的必改（舊設計）；p3 的必改 1 選 A：到上限時人可以要求再審一輪。
- 00:27 人決定改成同一位 reviewer 續看（撤回 00:10 的「每輪派新人」），計畫審查依新設計從第 1 輪重來，p1–p3 作廢。
- 00:32–00:36 採納 p5 各輪的必改；新設計三輪 3 → 2 → 0 收斂，之後併入 Minor。
- 18:36 單波任務的整枝評議挑出 Important，開一個修復波 2 一次修完；Minor 2 記 BACKLOG。
- 19:11 接受 backend-loop 為 Minor 1 多加的條件 (3)：被替補人數不少於新增人數才算替補，只會讓判定更嚴。
- 以及上方三條自主裁定。

## 給下次的話（≤3 行）
- 新閘與 `--recheck` 續看都沒實跑過：下一個任務的計畫審查就是第一次實跑，留意 `[TASK]` 送達、替補首段提示的報告路徑（見 BACKLOG）。
- brief 寫 AC 時，「腳本擋什麼」和「文件叫人做什麼」要交叉核對一次，這次的 Important 就是兩條 AC 各自成立、合起來矛盾。

## 時間
任務 2026-12-20-brloop
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-20T00:07 | 2026-12-20T21:03 | 1256m | — | — |
| 計畫 | 2026-12-20T00:07 | 2026-12-20T10:06 | 599m | — | — |
| 波 1 | 2026-12-20T17:49 | 2026-12-20T18:42 | 53m | 38m | 9m |
| 波 2 | 2026-12-20T18:43 | 2026-12-20T19:21 | 38m | 27m | 4m |
| 結案 | 2026-12-20T19:21 | 2026-12-20T21:03 | 102m | — | — |
