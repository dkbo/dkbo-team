# parallel-reviewer-p1 報告（計畫審查 第 2 輪）
## 需求覆蓋
從頭重讀了 request 和 brief。request 的每一件事都有對應的 AC 或 ruling：
- 跨任務重疊檢查：AC1
- 熱點：AC2＋ruling
- 合併佇列：AC3／AC4
- ⑧ 放寬：AC4＋ruling，關卡①問人
- CHANGELOG 小檔與出版合成：AC5
- 斷言怎麼遷移：AC5 的 stderr 提醒＋`changes_text`＋AC6
- merge 還是 rebase、誰跑測試、紅了怎麼辦、鎖：名詞段＋AC3＋ruling
- 多 repo 明寫不做：「不做」段＋ruling
- README 與計數測試算不算熱點：ruling＋`DK_HOTSPOTS`

沒有漏接的。

## 驗收標準可驗證性
AC1、AC2、AC5、AC6、AC7 都可判定。AC4 的 `merge-conflict` 那句已經改成可 grep 的形式。

**必改 1（AC3）：exit 7 之後直接重跑 `dk-task-close`（不帶 `--auto`），會把測試紅的組合合進主分支。**
- 依 AC3，接主分支後測試紅時，merge commit 留在任務分支、exit 7。這時主分支已經是任務分支的祖先，所以照名詞段「需要接主分支」的判定式（`rev-list --count <任務分支>..<主分支>`），重跑時結果是 0。
- 於是重跑走進「不需要接 → 行為與現在相同」：直接預檢、兩階段合併，剛剛才測紅的那個合併結果就這樣進了主分支，而且沒有任何 `main-sync` 行留下痕跡。
- 帶 `--auto` 的路徑有 ⑥ 新加的那一條擋著；不帶 `--auto` 的路徑只靠 run SKILL 的一句「開修復波再重跑」，人或領導手動重跑就漏過去了。這正是合併佇列要保證「綠了才合併」的那一刻。
- 可驗證的改寫：AC3 加一條規則——「process 裡最後一條 `commit <sha> wave <N>` 之後，最後一條 `main-sync tests …` 行是 `failed`，而且任務分支 HEAD 仍是該次接入的 `<後>` → 不合併：印『接主分支後測試紅、還沒有修復波』、exit 7（或在 worktree 重跑一次測試，綠了才往下）」。`--no-sync` 不得繞過這條。`12_task_close` 補一條：`DK_TEST_CMD=false` 跑到 exit 7 之後，改 `DK_TEST_CMD=true` 直接重跑 → 仍然 exit 7（或有重測的 `main-sync tests ok` 行），而且主分支沒動。共用契約「合併佇列的對外行為」要同步補上這條行為，或補一個新的 process 行形狀（如果選擇重測）。

## 檔案所有權
- `tests/helpers.bash` 已經劃給 backend-overlap，`fixture_copy_dkbo` 與 `changes_text` 都有擁有者。
- `.dkbo/PROJECT.md` 劃給 backend-docs。
- 四人的可改欄沒有重疊，獨佔資源欄都是 `—`，合理。

沒有必改。

## 波次切法
- 仍是一波四人。backend-docs 要用的 `changes_text`、並跑輸出、佇列行為、合成格式，都在共用契約逐字寫了，不必等實作。
- backend-overlap 改了 helpers.bash 要自跑全套，這一點已經寫在完成條件。
- 每條共用契約都有擁有者。

沒有必改。

## Minor
1. `changes_text 2026-12-20-parallel 'feat(queue)'` 的錨字不是本任務獨有的：`feat(queue)` 是範圍前綴，之後修佇列的任務很可能也用它。到時候 CHANGELOG 裡「第一個含錨字的版本節」會是比較新的那一版，裡面沒有 `feat(parallel)`、`升級（並跑）`，`25_docs_parallel` 就紅了。共用契約自己也說錨字要挑本任務獨有的。建議改用本任務獨有的句子，例如 `升級（並跑）` 條裡的一段固定文字；或者讓 `changes_text` 取「最舊的」那個含錨字的節。
2. AC5 的 stderr 提醒用「含 `## Unreleased` 字樣」來挑檔，會列出誤報：`42_changelog_release.bats` 自己的假 CHANGELOG 字串，以及 `25_docs_parallel.bats` 那條「`## Unreleased` 節不含 `feat(parallel)`」。AC5 裡「目前是 `25_docs_policy` 的三條」因此不準確。建議只比對 `/^## Unreleased/` 形式的 awk 取節，或排除 `42_changelog_release.bats`。
3. `fixture_copy_dkbo` 丟掉進行中任務的資料夾、但 INDEX 列不動。這和現在丟未追蹤資料夾的行為一致，可以接受；在 helpers 的註解裡寫一句「INDEX 可能有沒有資料夾的 planning／running 列」，免得之後有人誤會。

## 結論
要改 1 處

## 測試
不適用：計畫審查。唯讀查了 `bin/dk-task-close` L100–200（⑥⑧⑩ 現行寫法、`DK_TAB_CLOSE_DELAY`），以及 CHANGELOG 裡有沒有 `feat(queue)`（現在沒有）。

## 與第 1 輪必改的核對（寫完前四段之後才讀）
- 必改 1（出版後必紅）→ `changes_text`＋stderr 提醒＋只在小檔存在時驗格式＋合成格式維持 `（\+N；`：已解。殘留的是錨字不獨有（Minor 1）。
- 必改 2（鎖 fd 繼承）→ AC3 新增 `flock -n` 測試，用到的 `DK_TAB_CLOSE_DELAY`、`DK_FINISH=merge-close` 都是既有的：已解。
- 必改 3（夾具繼承進行中任務）→ helpers.bash 劃給 backend-overlap，AC1 補夾具測試，全域約束也寫明了：已解。
- 第 1 輪的 Minor 1–4、6、7 都已經收進 brief；Minor 5 不採納的理由（dk-brief-review 第 29 行會透出非 OK 的輸出）成立。
- 本輪的必改 1 和第 1 輪的修法無關，是 AC3 原本就有的洞，第 1 輪我漏看了。

## 自我審查
必改 1 的推論只用到 brief 自己的定義：「需要接主分支」的判定式，加上「不需要接 → 行為與現在相同」。

## 疑慮
無。
