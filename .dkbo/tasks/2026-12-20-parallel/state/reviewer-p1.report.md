# parallel-reviewer-p1 報告（計畫審查 第 1 輪）
## 做了什麼
讀 request.md、brief.md、process.md 的 ruling，逐段對照。為了確認幾條 AC 做得出來，唯讀查了 `tests/helpers.bash`（fixture_copy_dkbo）、`bin/dk-task-close`（commit_memory 的時機、背景關 tab）、`bin/dk-wave-close`（gate c、wave base）、`tests/unit/16_brief_check.bats`、`21_version.bats`、`25_docs_policy.bats`，以及 commit d153a0c 的檔案清單。沒有改任何檔。

## 需求覆蓋
request 的每一件事都有對應的 AC 或 ruling：跨任務重疊檢查（AC1）、熱點（AC2＋ruling）、合併佇列（AC3）、⑧ 放寬（AC4＋ruling，關卡①問人）、CHANGELOG 小檔（AC5）、merge 還是 rebase／誰跑測試／紅了怎麼辦／鎖（ruling＋AC3）、多 repo 明寫不做（「不做」＋ruling）、README 指令表與計數測試算不算熱點（ruling）、排隊前提（ruling：autofinish、brloop 已合併）。

**必改 1：request「既有 `## Unreleased` 段與 `21_version.bats`、`25_docs_policy.bats` 的斷言怎麼遷移」只接住一半，而且 brief 還會新造一個一出版就紅的測試。**
- ruling 決定不遷移，這可以接受；問題在**第一次真的跑 `tools/changelog-release` 的那一刻**。工具會刪掉 `## Unreleased` 節和已合成的小檔，但：
  - `25_docs_policy.bats` 的 noprompt AC9（L190）、autofinish AC9（L233）、brloop AC6（L247）三條都用 `awk '/^## Unreleased/…'` 取節，節不見了就全紅；
  - AC6 新寫的 `25_docs_parallel.bats` 斷言「小檔存在、恰有一條 `- 測試：+M（` 行…」，出版刪掉 `changes/2026-12-20-parallel.md` 之後也一定紅。往後照「`25_docs_<任務短名>.bats`」慣例寫的每一個任務都會這樣。
- 也就是說，出版工具每用一次，就保證整套測試紅一次。brief 沒寫這件事由誰、在什麼時候、怎麼收。
- 改法（擇一寫進 AC5／AC6）：(a) 對小檔的斷言寫成「小檔存在就驗小檔；不存在就到 CHANGELOG 第一個含 `feat(queue)` 的版本節驗同樣的字樣」，並把這個寫法列進 `changes/README.md` 當作 `25_docs_<短名>` 慣例的一部分；或 (b) 在 `changes/README.md` 寫明「出版時要同一個 commit 把讀 `## Unreleased` 和讀 `changes/<任務>.md` 的斷言改指到新版本節」，並在 AC5 加一條：`42_changelog_release` 驗證工具印出提醒（或 `--dry-run` 時列出會失效的 `changes/` 檔名）。(a) 比較能機械驗證。

## 驗收標準可驗證性
- AC1、AC2、AC5：可判定，各情境都有對應的測試列。
- AC3：除了下面這一條，其他都可判定。
  **必改 2：「背景關 tab 的行程不得繼承鎖的檔案描述子」沒有任何測試能判定。** 這不是紙上風險：`dk-task-close` L189–192 的背景行程會先 `sleep "$delay"` 再 `herdr tab close`。鎖若用 `exec 9>…; flock 9` 拿，子行程繼承 fd 9，結案行程退出後鎖還會再被佔 `$delay` 秒，下一個任務就會白等。可驗證的改寫：在 `12_task_close` 補一條「合併成功、設了 `DK_TASK_TAB` 並觸發背景關 tab（stub 讓它 sleep 1～2 秒）→ `dk-task-close` 返回後，立刻 `flock -n "$DK_ROOT/.sessions/merge.lock" true` 要成功」（沒有 flock 就 skip）。
- AC4：大致可判定。「`merge-conflict` 不重複記」字面上有歧義，建議改寫成「process 沒有 `^[^ ]+ merge-conflict ` 行，恰有一行 `^[^ ]+ main-sync conflict: `」（列在 Minor）。
- AC6：字樣斷言可判定；但小檔那一組斷言有上面必改 1 的出版問題。
- AC7：可判定。

## 檔案所有權
四人的可改欄沒有重疊；共用契約與 AC 要動的檔都有擁有者；獨佔資源欄都填 `—`，合理（只用暫存夾具，不碰共用服務）。

**必改 3：`tests/helpers.bash` 沒有人擁有，可是 AC1 加上 AC3 會讓現有的 `[ "$output" = OK ]` 斷言依「HEAD 長什麼樣」而紅，佇列自己的測試閘在本倉會固定紅。**
- `fixture_copy_dkbo` 只丟掉**未追蹤**的任務資料夾，**已追蹤**的照樣複製，INDEX.md 還原成 HEAD 版。
- 任務資料夾（含 `.task.env`、`brief.md`）是靠記憶 commit 進版控的。`dk-task-close` 在合併之前就先 `commit_memory` 一次（L275–276），那個 commit 裡 INDEX 的本任務列還是 `running`。d153a0c 就是實例：brloop 的 `.task.env`、`brief.md` 都已追蹤，INDEX 那列寫 `running`。
- 依 brief 的「進行中任務」定義（有 `.task.env`、INDEX 狀態是 `planning`／`running`），這種 HEAD 做成的夾具裡會有一個「進行中任務」。夾具裡每一次 `dk-brief-check` 都會多印一行 `並跑：可（…）` 或 `WARN 並跑 …`，`16_brief_check` 至少 10 條 `[ "$output" = OK ]` 就紅了。
- 最要緊的是 AC3：主分支有程式變動時，接主分支會把主分支上「本任務自己的合併前記憶 commit」一起 merge 進任務分支，所以接入後在 worktree 跑的 `DK_TEST_CMD` 夾具裡一定有本任務自己、狀態 `running`，結果固定紅 → exit 7。在本倉，佇列每一次真的接入都會失敗。
- 改法：把 `tests/helpers.bash` 劃給 backend-overlap，`fixture_copy_dkbo` 再多丟一類「已追蹤、但 HEAD 的 INDEX 狀態是 `planning`／`running`」的任務資料夾（或把夾具 INDEX 裡這些列改成 `done`）。AC1 補一條測試：用 git 夾具 commit 一個 `running` 的任務資料夾之後，`dk-brief-check` 的輸出仍是 `OK`。另外在全域約束或名詞段寫明「夾具不得繼承 HEAD 的進行中任務」。
- 次要：`dk-wave-close` gate c 的乾淨環境（L140–142 的 `clean` 陣列）是寫在腳本裡的，不在 lib。backend-queue 只能照抄一份，brief 可以明說「照抄 dk-wave-close 的 `clean` 陣列」，或把抽進 lib 的工作劃給某人（Minor）。

## 波次切法
一波四人並行是合理的：backend-docs 要用的名稱、行格式、退出碼、原因文字都已經在共用契約逐字給了，不必等實作；只有「跑完整測試、填小檔測試行」要等，brief 已經寫了等三則 `[DONE]` 的機制。四條共用契約都有擁有者與消費者。backend-queue 標 L、其餘標 M，合理。沒有必改。

## Minor
1. AC4「`merge-conflict` 不重複記」改寫成可 grep 的形式（見上）。
2. 出版合成格式：沒有小檔測試行時是 `（+<差值>）`，可是 `21_version.bats` L51 的首節正則要求 `（\+[0-9]+；`。出版那一版要嘛手改測試，要嘛工具改成 `（+<差值>；只改註解與文件）` 之類的格式。另外，既有慣例句尾的「；shellcheck 零警告，並由 `37_shellcheck` 守」合成格式裡沒有，可以在契約裡說要不要保留。
3. 合成後只留「各小檔括號內文字」，看不出每個任務各自 +多少、是哪個任務（既有寫法是「含 noprompt 的 +55：…」）。建議改成 `<任務名> +M：<括號內文字>`。
4. AC3 沒寫明「接主分支」在 `commit_memory`（L276）之前還是之後。在之後比較單純：本任務的記憶 commit 已經在主分支上，會被 exclude 掉。exit 3／exit 7 路徑也應比照既有退出路徑先 `commit_memory`，process 行才不會留在主樹未提交。
5. `dk-brief-review` 在 brief-check 成功時吞掉整段輸出（L27–28）。走這條路的 `WARN 並跑` 會被藏起來；plan SKILL 第 4 步若只叫 dk-brief-review，人就看不到。建議寫明第 4 步一定直接跑 `dk-brief-check`，或讓 dk-brief-review 把 `WARN 並跑` 行透出來（這要改所有權）。
6. `PROJECT.md` 寫的 shellcheck 檔案集合沒有加 `tools/changelog-release`，結案時領導記得補。
7. AC1「對方任務的 brief 路徑」沒寫，建議明寫是 `$DK_ROOT/tasks/<資料夾>/brief.md`。

## 結論
要改 3 處

## 測試
不適用：計畫審查，沒有程式也沒有 diff；只唯讀查了上面列的檔與 `git show --stat d153a0c`。

## 自我審查
必改 3 的因果鏈是讀碼推出來的（fixture_copy_dkbo 的兩個迴圈、dk-task-close L275–276、d153a0c 的實際內容），沒有實跑新的夾具。如果 INDEX 列與 `DK_DISPLAY` 的對應方式和我理解的不同，鏈條可能斷，但只要「已追蹤＋running」成立就會中。

## 疑慮
無。
