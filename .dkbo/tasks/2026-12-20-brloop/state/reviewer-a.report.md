# brloop-reviewer-a 報告（波 2）
審查對象：waves/2.diff（base e94a211，8 檔，全部是未 commit 的工作樹），對照 brief.md 全文與波次表第 2 波兩列。波 1 的報告已備份在 scratchpad，本檔只講波 2。

## 做了什麼
逐行讀了 8 檔的 diff。對照 AC4(b) 新條文與波 2 兩列修復項逐條核對。跑了相關測試檔。在 scratchpad 手寫 process.md 驗證 Minor 1 修法的邊界，也在 `LC_ALL=C` 下重跑了 25。

## 規格合規
- ✅ **Important 1（AC4(b) 新條文）**
  - `dk-brief-review:119-127` 拿掉了「已收斂 → die」，改成三段：
    - 已收斂：放行，stderr 印「已收斂，這一輪是收斂後的再審（走勢）」。
    - 未收斂且到上限：維持原本的上限訊息。
    - 未到上限：維持原本的處理。
  - 已收斂時帶 `--over-cap` 仍會 die。die 發生在 `dk_process` 之前，原話也在解析參數時就檢查過，所以不會寫任何行，`--over-cap` 的條件沒變。
  - 28 的測試：
    - 原本「已收斂 → 擋」那條，期望值照 ruling 改寫。
    - 新增「第 2 輪收斂後 `--recheck` → round 3」。
    - 新增「第 4 輪收斂 → 不受上限擋、記 round 5；帶 `--over-cap` 仍擋且行數不變」。
- ✅ **Minor 1**（`lib/review.sh:113-136`）
  - 新增 `replaced()`，條件是 brief 列的 (1)(2) 再加 dev 自己補的 (3)：被替補者的人數 ≥ 新增的人數。
  - (3) 不會漏判真正的替補。每位替補都對應一位 pane 不在的人，而那個人不會出現在 round 行，所以真替補一定滿足 add ≤ gone。
  - reviewer 的重現情境現在印 `1 5 p1 p2`（28 新增第 20 條）。
  - 舊制 `--recheck` 真替補的情境也有回歸測試守著。
  - 還有一個殘餘的誤判情境，見 Minor 1。
- ✅ **Minor 3**：`dk-brief-review:116` 已改成 `grep -Eq '^(verdict|skipped)'`。
- ✅ **Minor 4**：`[TASK]` 內文改用 `${slice#"$dir"/}`，即任務目錄內的相對路徑。切片檔本身沒動。28 用行尾錨定比對相對路徑，並用 refute_grep 確認 messages.log 不含絕對路徑。
- ✅ **Minor 7**：範本第 7 行改成「也不只核對上一輪的清單（你是替補的話是前一位的）」。報告格式段沒動，`diff` 測試照過。
- ✅ **Minor 5**：CHANGELOG 測試那行的全形括號是 2 對 2。
- ✅ **Minor 6**：plan SKILL 第 7 步括註補了「（未結束的一輪、未收斂都擋）」。全檔 20 行，上限 25。
- ✅ **文件措辭一致**
  - plan SKILL 第 6 步補了「（已收斂也放行，新的一輪照樣要收斂）」。
  - `.dkbo/README.md:62` 改成「收斂後動到必改等級的內容，照樣 `--recheck` 再審一輪（腳本在已收斂時也放行，輸出提示……），新開的那一輪照樣要收斂」，和腳本行為一致。
  - CHANGELOG feat 條補了「收斂後仍可 `--recheck` 再審」。
  - 25 新增一條斷言：SKILL 與 README 的措辭、第 7 步括註。另外在 AC6 那條補了 CHANGELOG 新句與括號配對的檢查。
  - 頂層 README 兩份沒有講收斂細節的句子，不用改。全倉（不含 tasks/）已經沒有殘留「不用複看」。
- ✅ **CHANGELOG 測試條數**
  - 973（+167）。分項是 noprompt 55、結案方式 55、本任務 57（28 34、05 20、25 3），806 + 167 = 973。
  - 我用 `grep -c '^@test'` 全部加總，也是 973。
  - 28：45→49，25：26→27，05 沒變，都對得上 CHANGELOG。
- ✅ **全域約束**
  - 沒用 bash 4 語法，也沒用 `date -d`／`-r`。
  - 測試裡沒有 `! cmd`。
  - 沒有新鍵、新 bin、新檔。
  - `gate1 approved`、`finish` 兩行與既有的 process 行格式都沒動。
  - VERSION、`VER=`、`dk-msg`、`dk-task-new`、`brief-reviewer-plan.md`、頂層 README 這一波都沒動。
  - 8 檔都在所有權內，兩人的 `touched` 合起來就是這 8 檔。
- ✅ **AC7**：相關測試全綠，見「## 測試」。全套 973 綠是 dev 的實跑值，我沒有重跑全套。

## Important
（無）

## Minor
本任務累積的 Minor：切片列表是空的（逐波審查不 triage），沒有要判的。下面兩條建議都可以留到 merge 後，或記 BACKLOG。

1. **舊制成員推斷還剩一個誤判情境**（`.dkbo/lib/review.sh:136`）
   - 觸發條件：verdict 之後補派 p2，還沒裁定就 `--recheck`，而 p1 的 dk-msg 送不出（pane 列在 `.panes` 但 agent 已死）。這時沒有替補，可是 p1 沒出現在 round 行，被 (3) 算成「被替補者」，結果 p2 被當成替補踢出第 1 輪。
   - 我在 scratchpad 重現過：`spawned p1` → `verdict p1: 要改 2 處` → `spawned p1 p2`（p2 報告寫要改 3）→ `round 2 p2`。印出 `1 2 p1`／`2 skip p2`，原本應該是 `1 5 p1 p2`。
   - 最壞的情況：p1 是 0、p2 有必改，而第 2 輪最後整輪記 skipped。這時會被誤判成收斂，過得了 `--gate1`。
   - 要同時滿足四件事才會發生：升級過渡期、verdict 後補派、送不出、整輪 skipped，機率極低。
   - 根治的辦法：舊制任務第一次 `--recheck` 時，先補記一條 `round 1 <舊成員>`，就不用再推斷了。但這和 brief 的「舊制 `--recheck` 寫 round 2」字面有出入，建議記 BACKLOG。
2. **新增的括號配對斷言只在 UTF-8 locale 下成立**（`tests/unit/25_docs_policy.bats:264`）
   - 原因：`${line//[^（]/}` 在 `LC_ALL=C` 下是逐位元組比對。
   - 實測：`LC_ALL=C tests/run.sh tests/unit/25_docs_policy.bats` 第 27 條紅，訊息「38 vs 32」。預設的 C.UTF-8 下是 2 對 2、綠。
   - CI 的 ubuntu runner 預設是 C.UTF-8，所以目前不會紅。但本倉別處（06、09）特意守 `LC_ALL=C`。
   - 建議改成 `grep -o '（' <<< "$line" | wc -l`，因為兩個全形括號的位元組序列不同，逐位元組比對也正確。或者在這條測試裡設 `LC_ALL=C.UTF-8`。
3. （筆誤，不影響產物）backend-loop 的波 2 report 第 42 行寫「28 由 45 條變成 50 條（+5）」，實際是 45→49（+4）。新增 4 條、改寫 2 條，它自己的紅測試輸出也是 `1..49`。CHANGELOG 填的 34 是對的。

## 測試
- 相關測試：
  - 指令：`tests/run.sh tests/unit/04_docs.bats tests/unit/05_task_new.bats tests/unit/20_review.bats tests/unit/21_version.bats tests/unit/25_docs_policy.bats tests/unit/28_brief_review.bats tests/unit/35_test_hygiene.bats tests/unit/37_shellcheck.bats`
  - 結果：`1..171`，0 條 `not ok`，0 條 skip，rc=0。
  - `37_shellcheck` 是實跑：ok 169「全域約束的檔案集合 shellcheck 零警告」。
- `LC_ALL=C tests/run.sh tests/unit/25_docs_policy.bats`：第 27 條紅，即 Minor 2。預設 locale 下這一檔 0 紅。
- Minor 1 的邊界驗證：在 scratchpad 手寫 process.md，source `lib/common.sh` 與 `lib/review.sh` 跑 `dk_brief_members`／`dk_brief_rounds`／`dk_brief_trend`，輸出見 Minor 1。真替補（多人替補、替補加送不出）的情境我逐一推演過，`replaced()` 都判對。
- 條數核對：`grep -c '^@test' tests/unit/*.bats` 加總是 973，逐檔和 e94a211 比對：05 55→55、25 26→27、28 45→49。
- 沒有重跑全套 `tests/run.sh`：只讀審查，wave-close 會再跑一次當閘。

## 自我審查
- 只讀：沒改任何受審的檔，暫存檔都在 scratchpad。
- 「已收斂 `--recheck`」我實際讀了程式碼的分支順序：overcap 的 die 在任何 `dk_process` 之前，所以「沒有新行」不只是測試碰巧成立。
- 我沒有實跑 herdr 確認多人替補時 spawned 行的寫法。這部分是從 `spawn_new` 只呼叫一次 `dk_review_spawn`，推論每次替補只寫一條 spawned 行。

## 疑慮
- 本任務的新閘在本任務內不生效（領導跑的是主樹腳本），以上都是測試與程式碼層的驗證，沒有實跑過。
