# reviewer-p2：計畫審查（複看修正後的整份 brief）：結案方式在關卡①決定

## 做了什麼
讀了 request.md、修正後的 brief.md、p1 的 report 和 process.md 的 ruling（p1 的 4 處必改領導全部採納）。改寫過的 AC3 判定規則重寫後還沒人驗過，所以另外唯讀查了：歷史各任務 process.md 的 verdict／skipped／wave-close／review-drift 實際寫法；`bin/dk-task-close`（預檢、退出碼、in-tree 分支、set_result_line、finish_note）；`bin/dk-wave-close:110-180`（drift 與 tests 行的寫入點）；`skills/run/SKILL.md`（第 4、5 步與結案段）；`bin/dk-timeline`、`bin/dk-status` 認哪些 process token；`bin/dk-leader` 交棒時怎麼寫 `.task.env`；`lib/common.sh` 的 `dk_env_set`；`templates/report.md`。沒有改任何檔。

## 需求覆蓋
- ✅ 開工前就決定做完後要不要合併、要不要關 tab：AC1、AC2、AC8；關 tab 在 AC6。
- ✅ 自主裁定不擋合併，照舊列進報告讓人複核：AC3 末句；report 範本既有段落不動。
- ✅ 四種硬條件：整枝評議有 Important（②）、驗收項擱置（③）、測試沒全綠（⑧）、審查後又改過（④）、合併衝突（⑦）。另外多加的 ①⑤⑥ 已記 ruling，等關卡①讓人確認。
- ✅ 退回時要寫明原因：AC4 寫在第 2 行，為什麼不是第 1 行已記 ruling。
- ✅ 摘要列出合併的 commit、自主裁定幾條、遺留幾條：AC5。
- 「裁錯了怎麼辦：一次 revert 退回」是領導在提案裡的說明，人沒有提這個要求，不必有 AC；補一句的建議見 Minor。
- 本段沒有必改。

## 驗收標準可驗證性
- AC1、AC2、AC5、AC6、AC8、AC9、AC10：可以明確判定，沒有意見。AC2 的 13_leader 斷言做得到：`dk-leader` 交棒時用 `dk_env_set` 逐鍵改寫（`bin/dk-leader:50-51,162`），不會整檔覆寫，`DK_FINISH` 不會被洗掉。
- ❌ **必改 1：AC3 ② 的「到第一個 `(`／`（` 之前、含 `important <≥1>`」在真實資料上仍會誤退回。** 領導照例會在 verdict 用 `—` 接自由文字。實例：`tasks/2026-09-20-multirepo/process.md:32` 是 `review 1 verdict a: ok — Important 1 已修並複看確認；Important 2 是 brief 契約表文字…`。這一行前面沒有括號，照 ② 判下去會出現「1 還有 Important 未修」，可是這一波已經修好、也複看過了。同一份檔還有 `ok — Important 0；Minor 2 條…` 這種寫法，這次剛好沒中，但同一類句子只要提到已修的 Important 就會中。另外 `review task(2nd) verdict a: important 2 (…) / minor 7 (…)` 用 `/` 切開後，第二段沒有 `<別名>:`，這種段要怎麼處理，AC 沒有交代。
  可驗證的改寫：每段只看 `<別名>:` 之後的**第一個詞**。這個詞是 `important`（大小寫不分）而且後面接 1 以上的數字，才算「還有 Important」；第一個詞是 `ok` 或其他字，一律不算。沒有 `<別名>:` 的段直接略過。歷史上每一條 verdict 行在 `a:` 之後的第一個詞都是 `ok` 或 `important N`，run SKILL 第 4 步的範例（`a: ok / b: important 2`）也是這個形狀。AC4 再補一條測試：`verdict a: ok — Important 1 已修` 不退回。也可以考慮在 AC7 讓 run SKILL 寫明「verdict 每段第一個詞必須是 ok 或 important N」。
- ❌ **必改 2：⑦（合併衝突）的退出碼前後矛盾。** AC4 說 AC3 任一條成立就 exit 6，AC7 卻寫「exit 3／4／5 照既有規則」。既有的衝突路徑是 exit 3，會記 `merge-conflict …`（`bin/dk-task-close:163-165`），run SKILL 結案第 3 步對它的處理是「問人或開 it 的修復波」，這不是停下來等人。實作者無法判斷只有 ⑦ 成立時該 exit 6 還是 3；只要回 3，領導就會照既有規則自己開修復波，跟「合併有衝突就退回等人」正好相反。另外，⑦ 成立時要不要照舊記 `merge-conflict` 行，AC 也沒寫。
  可驗證的改寫：在 AC4 寫明「帶 `--auto` 時，預檢衝突併進退回原因：exit 6、只記 `task-close auto-declined:`（或兩行都記，二選一要寫死）；exit 3 只會出現在不帶 `--auto` 的時候」，同時把 AC7 那句改成「exit 4／5 照既有規則」。exit 5（主樹有本地變更）不是 AC3 的退回原因，維持 5 沒問題，但要寫明：同時有退回原因又有本地變更時，以哪一個優先。
- ❌ **必改 3：AC3 ④ 跟 run SKILL 第 5 步互相打架，選了自動合併的任務，只要中途有 drift 幾乎一定退回。** 第 5 步（`skills/run/SKILL.md:25`）說 drift 動到邏輯才 `dk-review-pack N` 補一次複看，「只是測試或文字就寫進 report 的未完成 / 遺留」，不必再審。可是 ④ 只要 drift 之後沒有新的 verdict 就退回。結果是領導照 SKILL 做，自動合併卻退回，而人要擋的明明是「審查後又有人改過**邏輯**」。
  可驗證的改寫（二選一，要寫進 brief）：(a) AC7 讓 run SKILL 第 5 步加半句：「`DK_FINISH` 是 merge／merge-close 時，任何 drift 都 `dk-review-pack N` 補複看」（要在既有句子裡改寫，SKILL 現在 58 行，上限 60）；或 (b) 在目標或 ruling 寫明：自動合併時 drift 一律當作沒驗過，CHANGELOG 的升級提醒也講這一句。我建議 (a)，(b) 等於讓 ④ 常常白擋。
- ❌ **必改 4：in-tree（`--no-worktree`）任務照 ⑥ 一定會被退回，⑦ 也無從判起，但 AC 沒有寫這種任務應該得到什麼結果。** AC5 把 in-tree 列在範圍內。這種任務的工作直接 commit 在主分支上（`bin/dk-task-close:127-134`，`DK_WORKTREE = DK_PROJECT_ROOT`），所以主分支在 `DK_BASE` 之後一定有非 `.dkbo/tasks/` 的變動；如果沒有 `DK_BASE`，又會照 legacy 規則中 ⑥。在 AC3 的寫法下，in-tree 加 `--auto` 永遠是 exit 6，而 in-tree 根本沒有預檢可以判 ⑦。測試的人不知道該斷言哪個結果。
  可驗證的改寫：AC3 明寫「in-tree 任務不判 ⑥⑦」，或者「in-tree 任務一律退回『in-tree 任務不支援自動合併』」，二選一。AC4 對應補一條測試。

## 檔案所有權
- 三位成員可改的檔互不重疊。每條 AC 要動的檔都有擁有者：退出碼註解和 `templates/report.md` 歸 backend-close，`13_leader` 歸 backend-brief，兩份 SKILL、三份 README、`25_docs_policy`、`21_version` 歸 backend-docs。
- 如果採納必改 3 的 (a)，要改的是 run SKILL 第 5 步，backend-docs 已經擁有 `skills/run/**`，所有權不用動，只要把它加進 AC7 的文字。
- `【未達成】` 已經寫進共用契約「--auto 的對外行為」那一列，p1 的建議已落地。
- 獨佔資源欄全填 `—` 是合理的：純 bash、假 herdr，不碰 port 或 db。
- 本段沒有必改。

## 波次切法
- 單波三人並行是合理的。`DK_FINISH` 的契約有指定擁有者，backend-close 的測試自己在夾具裡寫這個鍵，不用等人；backend-docs 等兩則 `[DONE]` 到了才跑全套測試、填條數，等待點有寫明。
- 必改 2 改完後，AC7 寫在 run SKILL 的退出碼說法要跟契約表一致。建議在共用契約「--auto 的對外行為」那一列也寫明「帶 `--auto` 不會回 3」，backend-docs 照契約表抄就不會抄錯。
- 本段沒有必改。

## Minor
- ② 只管已經有記錄的審查對象。如果整個任務根本沒有任何 `review task …` 行（領導忘了整枝評議，也沒記 skipped），這八條都不會退回。這同樣屬於「沒驗過」，可以考慮加第 ⑨ 條：「process.md 沒有任何 `review task (verdict|skipped:)` 行 →『沒有整枝評議』」，AC4 加一條測試就好。
- 整枝評議的 Important 如果被領導判成「不修、記 BACKLOG」（run SKILL 第 2 步允許這樣做），最後一條 verdict 仍然是 `important N`，② 會退回。這符合人說的「沒修掉的 Important」，但領導可能以為記了 ruling 就算處理完。建議在 CHANGELOG 的升級提醒或 run SKILL 加半句：降級不修的話，要在複看後記一條新的 `ok` verdict，否則自動合併會退回。
- `task-close auto-declined: …` 這一行的第 2 欄是 `task-close`。`dk-timeline` 用 `dk_ts_pick "$p" task-close` 取結案時間（`bin/dk-timeline:18`），所以退回之後、人還沒結案以前，時間表會把退回那一刻當成結案時間。既有的 `task-close local-changes:`、`task-close merge-failed` 也有同樣的問題，算是沿用舊行為；如果要避開，可以把 token 改成 `task-close-auto declined: …` 之類，但這是共用契約的字串，要改就趁現在。
- AC9 可以補一句怎麼退回：「自動合併是一個 merge commit，用 `git revert -m 1 <sha>` 一次退回」。這是人點頭的提案裡講過的保證，寫進 README 才不會只存在對話裡。
- ② 拿到的 `review task(2nd)` 這類對象，brief 已經寫明併進 `task`。另一種寫法 `review task verdict … （第二輪）` 本來就是 `task`，不必處理。

## 測試
這次是計畫審查，不跑測試、不改程式。查證只用了唯讀指令：`grep -rhoE` 從各任務 process.md 抽出 verdict／skipped／drift／wave-close tests 行並統計各種寫法；逐檔 grep 有 `important` verdict 的六個任務；`sed -n` 和 `grep -n` 讀 `bin/dk-task-close`、`bin/dk-wave-close`、`bin/dk-timeline`、`bin/dk-status`、`bin/dk-leader`、`lib/common.sh`、`skills/run/SKILL.md`、`templates/report.md`；`wc -l` 看兩份 SKILL 的行數（run 58、plan 20）。

## 自我審查
- 四條必改都有實際的檔案行號或歷史 process 行當證據：必改 1 是 `multirepo/process.md:32`，必改 2 是 `dk-task-close:163-165` 對照 AC7 原文，必改 3 是 `SKILL.md:25`，必改 4 是 `dk-task-close:127-134`。
- 四條的失敗方向都是「多退回」，不是「誤合併」，所以安全性沒有破洞。我仍然算它們必改：必改 2、4 讓測試的人無從判定預期結果；必改 1、3 會讓照規則跑完的正常任務被退回，人選了自動合併卻拿不到自動合併。
- 對照 p1 的必改：⑧ 已經補上；② 的 skipped 取代和括號處理已經補上，但沒有括號、用 `—` 的寫法還是漏了（本次必改 1）；④ 的解除條件已經改成「其後有複看 verdict」；③ 已經用專用標記。p1 的 Minor（⑤ 擴大範圍、最後的話寫進 report、README 寫明領導不得改 `DK_FINISH`）都已經落地。

## 疑慮
必改 3 如果領導選 (b)（drift 一律退回），也可以接受，但要在 brief 寫明這是刻意的選擇，並且在關卡①讓人知道。

## 結論
要改 4 處
