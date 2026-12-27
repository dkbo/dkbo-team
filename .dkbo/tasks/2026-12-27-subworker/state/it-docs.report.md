# it-docs 報告（波 1）
## 做了什麼
- AC15：三份 README 加「窗格或子代理」（英文 Panes or subagents）：怎麼選、差別表、限制、官方連結與查證日期 2026-12-27；快速開始補沒有 herdr 的裝法；設定鍵清單與指令表同步。
- AC16：run 篇加「子代理模式」一節（接手、派工三步、完成通知、送訊與轉達、換人、故障、`/clear`），第 0 步寫明不比 `HERDR_PANE_ID` 與 `DK_ROOT_PANE`；plan、brain、PROTOCOL 各加一節；LEADER、ENTRY、PROJECT 各加一段；init 加第 1b 步，第 1、2a 步寫沒有 herdr 的做法，十四鍵改十五鍵。
- AC17：`changes/2026-12-27-subworker.md`。
- run、plan 篇有行數上限（60、25），拿掉標題前的空行騰位置，既有句子沒刪。

## 測試
### 紅
在暫存目錄用 `git archive 04a619a` 解出 base，放進新測試後跑：
`tests/run.sh tests/unit/25_docs_subworker.bats`
11 條紅 10 條，例：`not ok 5 subworker AC16: run 篇的子代理模式一節可以照抄跑完一輪`。第 10 條（行數上限）本來就綠，是防回歸用。
### 綠
`tests/run.sh tests/unit/25_docs_subworker.bats`
`1..11`，11 條全 ok。
`tests/run.sh` 帶 04_docs、25_docs_*、29_constraints、42_changelog_release、35_test_hygiene，另加 21_version、14_install、11_chore：343 條全過（exit 0）。

## 自我審查
- 對照 backend 當時工作樹裡的 dk-spawn、dk-msg、dk-leader、dk-task-new、dk-resume 改過用詞（`--started`、`--as`、qa 的返工自動記、重派指令照印出的貼）。它之後再改訊息，文件要再對一次。
- 只讀腳本對齊，沒有照文件實跑一輪；那是 AC18。
- 能力事實只用 brief「官方事實」段；`/clear` 時背景子代理會不會停，照寫沒驗到。

## 疑慮
- README 沒寫 effort 的版本門檻 2.1.292：`21_version.bats` 不收這個版號，而那個檔屬 backend。數字寫在 init 篇第 1b 步，README 指到 `/dkbo-init`。要寫進 README，就在該測試的版號例外清單加 292。
- `changes` 的測試行目前是 +11，待補 backend 的數字。
