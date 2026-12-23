# cigreen-reviewer-p1 報告（計畫審查，第 1 輪）

「必須改」的兩條標 **[必改]**，其餘是建議，不擋開工。

## 需求覆蓋
- CI 的 `shellcheck` job 紅 → AC1、AC2、AC6 接住。
- CI 的 `bats` job 紅（只紅 `37_shellcheck` 零警告那條）→ 同樣由 AC1、AC2、AC6 接住。
- BACKLOG：`ci.yml` 清單漏檔 → AC3。brief 多補了 request 沒提的 `tests/run.sh`，`sc_targets` 本來就有它，合理。
- BACKLOG：全形括號斷言在 `LC_ALL=C` 紅 → AC4。兩列的刪除 → AC5。
- 「自動處理到結束」「不需要看畫面」→ brief 第 4 行結案方式與 process.md 的 ruling 接住。
- 沒有漏掉的需求。建議（不擋）：目標寫「回到綠」，但不 push、CI 記錄也看不到，runner 是 0.12.0 仍是推測。任務內只能證明「本機仿 CI 是綠的」，建議結案 report.md 寫明「CI 是否轉綠要等人 push 後確認」，不要寫成已修好 CI。

## 驗收標準可驗證性
- AC1 **[必改]**：全域約束（brief 第 12 行）要求保住「空字串、上游指令失敗、上游沒有輸出」三種情形，AC1（第 21 行）要求 report 舉證的卻是「命中、不命中、空輸入」，漏了「上游指令失敗」。這正是改寫最容易走樣的地方：pipefail 下上游失敗會讓整條不成立，`grep -q … <<< "$(cmd)"` 或 `< <(cmd)` 則吞掉上游的回傳值。另外 here-string 會替空內容補一個換行，樣式能匹配空行時（`dk-watch:136` 的樣式是參數）結果會反轉。
  改寫建議：「report 逐處寫出改前改後在『命中、不命中、上游沒有輸出（含空字串）、上游指令失敗』四種情形的結果；上游只是 `printf`／`echo` 變數的，『上游指令失敗』寫不適用」。
- AC2：可判定。
- AC3 **[必改]**：第 23 行「結果排序後與 `sc_targets` 逐行相同」照字面做不到。`sc_targets` 的輸出沒有排序（順序是 bin、lib、install.sh、kinds、hooks…），只排一邊永遠不等。
  改寫建議：「兩邊各自用 `LC_ALL=C sort` 排序後逐行相同」。固定 locale 也避免與 AC4 同類的問題。
- AC4：可判定。建議（不擋）：「兩種 locale 都綠」與「其他只在 C 紅的斷言列在 report，同類才修」在出現不同類的紅時互相矛盾，可補一句「不同類的紅 ESCALATE」。
- AC5：可判定。兩列在 BACKLOG 第 14、19 行，各只命中一列；小檔三條的格式符合 `changes/README.md`。
- AC6：可判定。

## 檔案所有權
- 只有一位成員，沒有重疊。AC1–AC6 要動的檔都在 backend 的可改欄。
- `.dkbo/lib/**`、`.dkbo/kinds/**`、`.dkbo/hooks/**`、`tools/**` 是只讀，而 AC1 要掃它們。已唯讀核對：SC2337 只有 request 列的 11 處，都在可改的檔裡，所以沒有缺口。
- 獨佔資源填 — 沒有問題。

## 波次切法
- 一波一人，沒有等待關係；沒有共用契約，表留空正確。難度 M 合理。

## Minor
- AC1 的「同一支樣式」沒寫是哪一支。直接用 `管線.*grep -q` 掃會誤中註解與 `||`（如 `dk-wave-close:44`）。建議定為「shellcheck 0.12.0 的 SC2337 為 0，另附 grep 掃描指令與逐條排除理由」。
- 全域約束第 13 行「新舊 shellcheck 都要零警告」：PATH 只有 0.12.0，AC6 也只驗 0.12.0，成員無從驗舊版。建議給出 0.9.0 的路徑，或改成「0.12.0 零警告；舊版以保留 SC2317 為準」。

## 測試
不適用: 計畫審查，沒有改碼，沒跑 `tests/run.sh`。為核對 brief 的事實，跑了以下唯讀指令：
- `shellcheck -x -f gcc <sc_targets 的檔案集合>`（0.12.0）→ 12 條：SC2337 十一條、SC2329 一條，行號與 request.md 全部相符；要補進 CI 的三個檔本身零警告。
- 讀了 `ci.yml`、`37_shellcheck.bats`、`25_docs_policy.bats` 相關段、BACKLOG 相關兩列、`changes/README.md`、process.md。
- 沒有實測的：`LC_ALL=C` 的紅、0.9.0 的零警告、GitHub 上的 CI 狀態，這些沿用 request 的說法。

## 結論
要改 2 處
