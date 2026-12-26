# backend-docs 報告（波 1）
## 做了什麼
- AC9：`tests/run.sh --changed <base>` 把 `git diff HEAD`（含 staged）與 `git ls-files --others --exclude-standard` 併進清單；乾淨 checkout 這兩份是空的。`54_shard` +2。`settings.env` 的 `DK_TEST_CMD`（backend-ship 的檔）已由他改成 `--changed origin/beta`，確認過。
- AC10：`.dkbo/README.md` 新增「PR 交付」一節、主機設定段補 `DK_PRIVATE_WORDS`／`deliver`；兩份頂層 README、`PROJECT.md`、`changes/README.md`、`LEADER.md`、`skills/{run,auto,boss}`、`changes/2026-12-26-prflow.md`、新增 `25_docs_prflow`（7 條）。
- backend-ship 交件後對照 `dk-ship` 與結案腳本的 diff 修正：待決項 `交付停下（…）` 的處理、結案清路徑的 `<專案根>`、員工 pane 連 `sync` 也不能跑、沒有 workflow 的倉不會自己合併、BACKLOG「改過列」也算衝突、`off` 之後監看不合併、`DK_GH`／`DK_PUSH_MAIN` 主機限制含 `deliver`；小檔補「測試：+55」。

## 測試
### 紅
指令：`tests/run.sh tests/unit/54_shard.bats`（只加測試、未改 run.sh）
輸出：`not ok 7 --changed：還沒 commit 的改動（含已 staged）與未追蹤的檔也算…`（`grep -qx 'tests/unit/46_title.bats'` 失敗）、`not ok 8 --changed：未追蹤的測試 stub 一樣是整套`
指令：`tests/run.sh tests/unit/25_docs_prflow.bats`（文件未改前）
輸出：`not ok 1,2,3,5,6`（`.dkbo/README.md 缺 DK_PR_BASE`、`沒有「PR 交付」一節`）；`ok 4` 行數上限本來就成立
指令：同上（加第 7 條、對照實作修文件前）
輸出：`not ok 7 …照實作寫`，`該段缺 交付停下（`
### 綠
指令：`tests/run.sh tests/unit/54_shard.bats`
輸出：`ok 1`…`ok 10`
指令：`tests/run.sh tests/unit/25_docs_*.bats tests/unit/{21_version,04_docs,14_install,35_test_hygiene,42_changelog_release,53_release_flow,54_shard}.bats`
輸出：`1..204`，沒有 `not ok`
指令：`tests/run.sh tests/unit/{24_portability,37_shellcheck}.bats …`（交件前較早跑）
輸出：沒有 `not ok`、沒有 skip；`shellcheck tests/run.sh` 零警告

整套依全域約束由 backend-ship 跑（1774 全過），我沒跑；他跑完之後我只再改文件與 `25_docs_prflow`，已用上面那組重驗。

## 自我審查
- AC9：CI 乾淨 checkout 行為不變；忽略的檔不算（有測試）。
- AC10：`25_docs_prflow` 斷言清單齊；行數 run 60／LEADER 30／auto 40／boss 40。
- 文件沒有寫下游專案名、帳號名或主機資訊。

## 疑慮
- 行為面（backend-ship 的 `deliver_pending`）：同類的 `交付停下（…）` 題只要沒收掉，下次同類停下只寫 log、不通知；交付後來成功也不會自動收掉那一題。我在 README 與 auto 篇寫了要 `dk-pending drop`，但仍靠人或領導記得。
- `--changed origin/beta` 靠本機有 `origin/beta`；沒有時 exit 2、結波會紅（本倉有）。`origin/beta` 舊了只會多跑，不會少跑已改的檔。
- 主樹的 `DK_TEST_CMD` 要本任務合併後才生效。
- 給 backend-ship 的那則 `[QUESTION]`（DK_TEST_CMD）記為 UNDELIVERED（他一直在忙），事情本身已完成，不需重送。
