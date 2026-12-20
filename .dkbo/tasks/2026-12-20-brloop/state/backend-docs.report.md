# backend-docs 報告（波 2）
## 做了什麼
- `.dkbo/skills/plan/SKILL.md`（仍 20 行，≤25）：第 6 步「收斂之後只准併 Minor 與寫入結案方式，動到必改等級的內容要再 `--recheck` 一輪」補括註「（已收斂也放行，新的一輪照樣要收斂）」，與 backend-loop 波 2 的新行為（已收斂 `--recheck` 放行）一致；**Minor 6** 第 7 步括註改成「它會檢查計畫審查的結果（未結束的一輪、未收斂都擋）、裁定…」。
- `.dkbo/README.md`「收斂後再開的輪照樣要收斂」改成「收斂後動到必改等級的內容，照樣 `--recheck` 再審一輪（腳本在已收斂時也放行，輸出提示『已收斂，這一輪是收斂後的再審』），新開的那一輪照樣要收斂」。措辭與 plan SKILL 第 6 步一致。兩份頂層 README 沒有講到收斂後再開的輪，不需改。
- `CHANGELOG.md`：**Minor 5** 測試那行括號配對（原本「+162」括號在「結案方式」分項後提早收掉，後面又多一個 `）`；改成整行只在 `…16_brief_check 1；以及計畫審查迴圈的 +57：…）` 收一次）；feat(brief-review) 條補「收斂後仍可 `--recheck` 再審（動到必改等級的內容時，腳本放行）」；測試條數重填成實跑值 **973（+167，相對 0.21.0 的 806）**，本任務分項 +57 ＝ `28_brief_review` 34、`05_task_new` 20、`25_docs_policy` 3（用 `git show 7ffb400:` 與 worktree 的 `@test` 數相減，總數對上全套 `1..973`）。
- `tests/unit/25_docs_policy.bats`：新增「brloop 修復」一條（plan SKILL 含 `動到必改等級的內容要再 `--recheck``、`未結束的一輪`、`未收斂`，`.dkbo/README.md` 含 `收斂後動到必改等級`）；`brloop AC6` 那條補兩個斷言（CHANGELOG feat 條含「收斂後仍可 `--recheck` 再審」；「測試」行的全形 `（` 與 `）` 數量相等）。`04_docs`、`21_version` 不需改。
- 沒有升版；`.dkbo/VERSION` 與 README 的 `VER=` 沒動。
- 引用檢查：`grep -l 'skills/plan' tests/unit/*.bats` → 04、25、28（波 1 已確認 28 的斷言新 SKILL 全滿足）；本波全套含 28 實跑全綠。
## 測試
### 紅
先寫測試、在文件改之前跑：
- 指令：`tests/run.sh tests/unit/25_docs_policy.bats`（在 worktree，文件尚未改）
- 輸出：`1..27`；`not ok 17 brloop 修復: plan SKILL 收斂後動到必改等級內容就 --recheck…`／`# plan SKILL 缺 未結束的一輪`；`not ok 27 brloop AC6: …`／`# CHANGELOG feat 條缺 收斂後仍可 --recheck 再審`
### 綠
- 指令：`tests/run.sh tests/unit/25_docs_policy.bats tests/unit/04_docs.bats tests/unit/21_version.bats`（實作後；CHANGELOG 重填條數後再跑一次）
- 輸出：`1..43`，沒有 `not ok`。
- 全套（backend-loop 的 state 已 `done`、完成訊息已送給領導之後，在 worktree 實跑）：`tests/run.sh` → `1..973`，rc=0、`not ok` 0 條、`# skip` 0 條；`37_shellcheck`（第 923 條「全域約束的檔案集合 shellcheck 零警告」）與 `35_test_hygiene` 都是實跑 ok，不是 skip。全套是在 CHANGELOG 條數數字改成 973 之前跑的，改完只動了那幾個數字，之後重跑 `25_docs_policy`／`04_docs`／`21_version` 仍 `1..43` 全綠。
## 自我審查
- 逐項對切片的波 2 列：第 6 步與 README 措辭一致（兩處都寫「已收斂也放行／腳本在已收斂時也放行」）✅；25 補斷言 ✅；Minor 5 括號 ✅（測試守著）；Minor 6 第 7 步括註 ✅（≤25 行，實為 20）；feat 條補一句 ✅；全套實跑並重填條數 ✅。
- `--recheck` 已收斂時的輸出提示字串「已收斂，這一輪是收斂後的再審」是照 brief AC4(b) 寫進 README；我沒有逐字核對 `dk-brief-review` 實際印的字，只核了契約。
- 本任務的新閘與續看在本任務內沒生效，report 與 CHANGELOG 都沒宣稱已用到。
## 疑慮
- backend-loop 的「前景 `[DONE]` 給 backend-docs」我沒等到（只在 messages.log 看到它送給領導的那一則、它的 state 已 `done`），所以是依 state 與工作樹現況跑的全套；若它之後又改檔，條數要再重填。
- CHANGELOG 分項 +57 與 backend-loop 自報的數字算法可能不同（它的算法可能不計改寫）；總數 973 與全套實跑相符。
