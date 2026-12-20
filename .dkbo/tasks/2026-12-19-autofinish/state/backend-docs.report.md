# autofinish-backend-docs 報告（波 1）
## 做了什麼
- `.dkbo/skills/run/SKILL.md`（58 行，沒加行，上限 60）：不停車段的例外改成「關卡③（結案方式是等人，或 `dk-task-close --auto` 退回時）」；「跑一波」第 4 步複看後要再記新的 `review N verdict`；熔斷器改成「在 brief 該條 AC 行尾加上 `【未達成】`」；結案第 2 步加「Important 降級不修的不得自己記新的 `ok` verdict」與 `單波`／`修復波` 兩個開頭不得改字；結案第 3 步改寫成看 `DK_FINISH` 分流（空或 `wait` 停關卡③；`merge`／`merge-close` 跑 `--auto`，exit 0／6／4／5 各自的處理，`merge-close` 的交代要在跑 `--auto` 之前寫進 report.md，領導不得改 `DK_FINISH`）；故障段 `uncommitted changes` 補「重跑 `--auto`、手動補 commit 會退回等人是預期行為」。
- `.dkbo/skills/plan/SKILL.md`（20 行，上限 25）：第 7 步請人決定結案方式（三個選項、預設等人、自動合併時自主裁定是事後複核、乾淨跑完才自動合併的條件），寫進 brief 標頭 `結案方式：` 再跑 `--gate1`。
- `.dkbo/README.md`：「結案」補摘要行；新增「結案方式」一條（三個值、凍結成 `DK_FINISH`、十個條件、從嚴說明、`auto-declined` 與退出碼 6、`git revert -m 1 <sha>`、領導不得改、中途改由人編輯 `.task.env`、`merge-close` 的 `DK_TAB_CLOSE_DELAY`）。
- `README.md`／`README.en.md`：關卡③與 `dk-task-close` 表列各補一句。
- `CHANGELOG.md` Unreleased：新增 feat(finish)、test、升級（結案方式）三條；「測試：」行改成實跑值 916 bats（+110，相對 806；修復輪後更新）。
- `tests/unit/25_docs_policy.bats`：新增 3 條（AC7、AC8、AC9 的文件字串斷言）。
- 名稱、退出碼、行格式照共用契約逐字抄（`auto-declined: <原因>`、exit 6、`摘要：…`、`DK_TAB_CLOSE_DELAY` 預設 5、`【未達成】`、`單波`／`修復波`）。
- 本 report 不宣稱「本波已用到」：領導跑的是主樹腳本，本任務結案方式是等人。
## 測試
### 紅
指令：`tests/run.sh tests/unit/25_docs_policy.bats`（文件還沒改、三條新測試已寫好）
```
not ok 22 autofinish AC7: run SKILL 講 --auto 的結案分支、DK_FINISH、退回原因、未達成標記與前綴，且仍 ≤60 行
# run SKILL 缺 dk-task-close --auto
not ok 23 autofinish AC8: plan SKILL 第 7 步請人決定結案方式、列三個合法值，不留舊說法
# plan SKILL 缺 結案方式
not ok 24 autofinish AC9: .dkbo/README.md 有結案方式一節，頂層 README 與 CHANGELOG Unreleased 同步
# .dkbo/README.md 缺 結案方式
```
（文件改完的中途又各紅過一次：AC7 缺 `不得自己改 \`DK_FINISH\``、AC9 缺 `feat(finish)`，補完才綠。）
### 綠
指令：`tests/run.sh tests/unit/25_docs_policy.bats tests/unit/21_version.bats tests/unit/04_docs.bats`
```
1..40
（無 not ok）
```
完整套件（兩位同伴都 DONE 之後，在 worktree）：`tests/run.sh` → rc=0、`1..913`、913 條 ok、0 條 skip、無 not ok；`37_shellcheck` 的「全域約束的檔案集合 shellcheck 零警告」實跑為 ok（不是 skip）。CHANGELOG 填的條數 913 = 861 + 52（`12_task_close` 43、`05_task_new` 4、`25_docs_policy` 3、`13_leader` 1、`16_brief_check` 1）。
## 自我審查
- run SKILL 行數 58、plan SKILL 20 行，都在 `04_docs` 上限內；沒有新增 x.y.z 形狀的字串進 README，`21_version` 的計數不變。
- 十個條件的敘述是對 AC3 的壓縮，順序與編號同 AC3；細節（正規式、錨定規則）沒抄進 README，只留行為面。
- 沒有改所有權外的檔；`tests/unit/21_version.bats`、`04_docs.bats` 沒動（沒有需要改的斷言）。
## 疑慮
- `--auto` 在真環境尚未實跑，文件裡的 CHANGELOG 已明寫。
- README 的 `merge-close` 描述（幾秒後 tab 自動關）依契約寫，沒有在真 herdr 上驗證。

## 修復輪 1（leader.fix1.md 的 backend-docs 段：Important 1、Minor 6）
- 根因：第一輪只改了熔斷器段，故障段 `:40`、`:55` 兩處仍用舊說法「park 成未達成」，與 AC7 的「在 brief 該條 AC 行尾加上 `【未達成】`」不一致——`--auto` 只認標記，領導照舊說法做就不會留標記。
- 紅：`tests/run.sh tests/unit/25_docs_policy.bats`（AC7 測試加 `refute_grep -F 'park 成未達成'` 之後）→ `not ok 22 autofinish AC7 …`、`refute_grep: 不該命中卻命中了: -F park 成未達成 …/skills/run/SKILL.md`。
- 綠：同一指令改完兩處 SKILL 文字後，連同 `04_docs`、`21_version` 共 `1..40`（無 not ok）；SKILL 仍 58 行。
- Minor 6：CHANGELOG「升級（結案方式）」補「`--auto` 尚未實跑驗證」。
- 全套（backend-close 的 FIXED 之後，worktree）：`tests/run.sh` → rc=0、`1..916`、916 ok、無 not ok、無 skip，`37_shellcheck` 實跑 ok。CHANGELOG 條數更新為 916（+110；結案方式 +55，`12_task_close` 46）。
