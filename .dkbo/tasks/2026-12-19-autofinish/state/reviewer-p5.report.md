# reviewer-p5 報告：計畫審查第 5 輪（含複看）（AC3 改寫成九個從嚴條件之後的整份 brief）：結案方式在關卡①決定

## 做了什麼
讀了 request.md、目前的 brief.md、process.md（p1–p4 的裁定，以及 10:07 人選「縮小範圍再定案」的 ruling）、p4 的 report。AC3 的九個條件全靠比對 process.md 的行與 git 狀態，所以我拿它們對照寫入端的程式與歷史資料，全程只讀：`bin/dk-wave-close:40-60,110-150,205-245`、`bin/dk-wave-open:83-94`、`bin/dk-review-pack:1-30`、`bin/dk-task-close:37-40,66,109-125`、`bin/dk-leader:103,163`、`skills/run/SKILL.md` 全檔、`templates/brief.md` 的波次表說明，也抽了歷史各任務 process.md 的 `wave-open`、`commit … wave`、`review … skipped` 行和近幾個 memory commit 的檔案清單。沒有改任何檔。

## 需求覆蓋
- ✅ 開工前決定做完後要不要合併、要不要關 tab：AC1、AC2、AC8；關 tab 在 AC6。
- ✅ 自主裁定不擋合併，照舊列在報告讓人事後複核：AC3 末句、AC5。
- ✅ 四種硬條件都有對應：沒修掉的 Important → ③④；未達成 → ⑦；測試沒全綠或審後改過 → ⑤⑥（另見下一段必改 2 的洞）；合併衝突 → ⑨。
- ✅ 退回寫明原因：AC4（第 2 行，已有 ruling）；摘要行：AC5。
- ❌ **必改 1：人最新的決定沒有記進 request.md，brief 跟需求原文字面衝突。** request.md 修正版原文寫「**只有這四種硬條件會退回等人**」，現在的 AC3 是九個條件，另外加了「紅過一次就退回」「純文件波跳過審查就退回」「主分支有雜務 commit 就退回」「沒設 `DK_TEST_CMD` 就退回」。這些都只靠 process.md 10:07 那條 ruling「人選『縮小範圍再定案』」撐著，而 ruling 是領導轉述的。request.md 開頭自己寫了它是「用來比對 brief 有沒有漏掉人要的東西的基準」，要「活到任務歸檔之後」，所以執行階段的 reviewer、整枝評議和日後讀歸檔的人拿 request 對 brief，都會把 AC3 判成越權擴大。
  改法：在 request.md「人的原話」節尾，逐字補上 2026-12-20 人選「縮小範圍再定案」時的原話（或人選的選項全文，以及領導當時給的選項說明）。關卡①給人看時，把 CHANGELOG 升級提醒那幾種「一律退回」的情況直接念給人聽，讓人知道「縮小範圍」實際代表什麼：例如任何一波 wave-close 第一次測試紅了，這個任務就不會自動合併。

## 驗收標準可驗證性
AC1、AC2、AC4–AC10 都可以判定。AC3 的九條逐條對過寫入端：`wave-open N` 後面一定還有 ` base …`（`dk-wave-open:94`），所以 `wave-open <N> ` 帶尾空白比對得到；`wave-close N tests failed (…)` 和 forced 版都含 `failed`（`dk-wave-close:145,128-146`）；`tests skipped (no DK_TEST_CMD)` 跟 `dk-wave-close:127` 一字不差；`DK_BASE` 是交棒那一刻的主分支（`dk-leader:163`）；別的任務的 memory commit 和 BACKLOG 都在 `.dkbo/tasks/` 底下（`30df031`、`e623065`），⑧ 不會被它們誤擋；修好 Important 後重跑 `dk-review-pack N` 會重寫 `N.diff.sums`，正常的修復複看流程不會留下 `review-drift`。這幾點都沒有問題。洞在下面這一處：

- ❌ **必改 2：最後一次 wave-close 之後的 commit，沒審過、沒測過，照樣會自動合併。** ③–⑥ 只看 process.md 裡每一波的紀錄，`review-drift` 也只比對「波內打包到 wave-close」這段時間。最後一次 wave-close commit（`dk-wave-close:238-240` 記 `commit <sha> wave N`）之後，worktree 再多出來的 commit 九條都看不到。這條路是 SKILL 自己教的：
  - `skills/run/SKILL.md:44`：`dk-task-close` 回 `uncommitted changes` 時，「在 worktree 內 `git add -A && git commit` 後重跑」。AC7 又要 SKILL 寫「exit 1（前置不過）照故障段處理後重跑 `--auto`」。所以實際流程是：領導在整枝評議之後自己動手修了個 Minor、或有殘檔 → `--auto` 回 exit 1 → 照故障段 commit → 再跑 `--auto` → 九條全過 → 合併。這次改動沒經過審查，也沒跑 `DK_TEST_CMD`。
  - 整枝評議（`dk-review-pack --task`）之後、結案之前領導直接在 worktree 改檔 commit，結果一樣。
  這正是人列的硬條件「測試沒全綠，或審查後又有人改過邏輯」，而且是誤合併方向。
  可驗證的改寫（AC3 加第 ⑩ 條，或併進 ⑤）：「worktree 的 `HEAD` 等於 process.md 最後一條 `^[^ ]+ commit <sha> wave <N>$` 行的 sha（`git rev-parse <sha>` 與 `git rev-parse HEAD` 相同）；沒有這種行也算不成立 →『最後一波 commit 之後有未經審查與測試的改動』」。AC4 補兩條測試：wave-close commit 之後在 worktree 多一個 commit → 退回；`HEAD` 正好是最後一條 commit 行 → 不因這條退回（既有「會合併的」夾具要補 `commit <sha> wave N` 行）。`--auto` 對外行為契約和 AC9 的 README、CHANGELOG 升級提醒都要補這一句：「wave-close 之後手動 commit 的任務，一律退回等人」。附帶效果：`commit failed` 後手動補 commit 的任務也會退回（`SKILL.md:48`）。內容其實測過，算多退回，跟「寧可太保守」方向一致，寫進升級提醒就好。

## 檔案所有權
- 三位成員可改的檔互不重疊，每條 AC 要動的檔都有擁有者。必改 2 動的是 backend-close 的 `dk-task-close`、`12_task_close.bats`，加上 backend-docs 的 README、CHANGELOG，都在各自的可改欄裡。必改 1 改的是 request.md，由領導自己改，不歸成員。
- 獨佔資源全填 `—`：純 bash 加假 herdr，合理。
- 本段沒有必改。

## 波次切法
- 單波三人並行合理；兩份契約都有擁有者；backend-close 的測試自己寫夾具，不等 backend-brief；backend-docs 等兩則 `[DONE]` 再跑全套，等待點有寫明。
- 本段沒有必改。必改 2 新增的退回原因文字要加進「--auto 的對外行為」契約，這已經算在必改 2 裡。

## Minor
- ④ 只要看到「`單波`」開頭的 skipped 就放行，但沒有核對是不是真的只有一波。常見的情況是：原本單波，wave 1 照整枝評議審過；qa 或人追加後，領導依「跑一波」第 8 步開了 wave 2（波審查是 M 檔）；結案時領導照習慣記「`單波，…`」。結果整份 diff 沒有人用 L 檔看過，任務照樣合併。建議 ④ 補半句：「`單波` 開頭的 skipped 只在 process.md 恰好只有 `wave-open 1 ` 一個波號時才算」，AC4 加一條「兩個波號 + `單波` skipped → 退回」。這個情況要領導寫錯才會發生，所以我沒有算進必改。不過補起來很便宜，方向也是從嚴。
- 九條判得很嚴，再加上必改 2，自動合併實際上只會發生在「每一波一次就綠、沒有純文件波、沒有手動 commit、主分支開工後沒有動過」的任務。這是人選的方向。建議在 README 的「結案方式」段直接列出來，讓人知道選了「自動合併」之後，大多數任務仍會停在關卡③，免得人以為功能壞了。
- AC4「會合併的」兩波夾具寫的是 `review task verdict a: ok — Important 1 已修並複看確認`。照 SKILL 結案第 2 步，整枝評議的 Important 是開修復波來修，記錄會變成 `review task skipped: 修復波 N …`，這條夾具描述的流程在 SKILL 裡不存在（判定本身沒錯）。建議把它的說明改成「整枝評議一次全 ok」，比較貼近真實流程。

## 測試
不適用：這是計畫審查，不跑測試、不改程式。查證只用了唯讀指令：
- `cat -n`、`sed -n`、`grep -n` 讀 `bin/dk-wave-close`、`bin/dk-wave-open`、`bin/dk-review-pack`、`bin/dk-task-close`、`bin/dk-leader`、`skills/run/SKILL.md`、`templates/brief.md`。
- `grep -rhoE` 掃歷史 process.md：`wave-open N` 後面一律帶 ` base`／` repo`；`commit <sha> wave N` 的格式是七碼 sha；task skipped 只有「單波」「修復波」兩種開頭；沒有 `review <N> skipped:`。
- `git show --stat 30df031 e623065`：memory 和 BACKLOG 的 commit 只動 `.dkbo/tasks/` 底下的檔。

## 自我審查
- 必改 2 是誤合併方向，證據是 `SKILL.md:44` 的故障處理加上 AC7 的「exit 1 照故障段處理後重跑 `--auto`」，兩者接起來就是一條完整的路徑。另外核對過 `dk-wave-close` 在本波有變更時一定 commit 並記 sha（`:235-240`），本波沒有變更就不 commit，所以「`HEAD` 等於最後一條 commit 行」在正常流程下都會成立，不會誤擋正常任務。
- 必改 1 不是判定邏輯的問題，是需求基準和 brief 對不上。不改的話，執行階段的審查會被誤導；修起來成本很低。
- p1–p4 的必改都已落地或被這次改寫取代，沒有重提。p4 的兩條（降級 Important、task skipped 白名單）在新版 ③④ 和 AC7 都接住了。

## 疑慮
- 必改 1 有可能是領導覺得 ruling 已經夠用。但 request.md 自己定義了它是比對基準，而這次擴大範圍正是 p1–p4 一路爭的核心，基準應該跟上。
- 這是第 5 輪，必改條數 4→4→3→2→2。必改 2 是新版 AC3 在「判定範圍的時間終點」上的洞（只看到最後一次 wave-close 為止），跟前幾輪的解除條件問題不同，屬於局部補一條。

## 結論
要改 2 處

---

# 複看（領導回報已依必改 1、2 與 Minor 修改 request.md 與 brief.md）

## 做了什麼（複看）
整份重讀 request.md 與 brief.md：request 末段、AC3 ④⑩、AC4、AC7、AC9，以及契約表、波次表、目標、AC8。另外對照 `skills/plan/SKILL.md` 第 7 步（現在 20 行）。沒有改任何檔。

## 需求覆蓋（複看）
- ✅ 原必改 1 已落地：request.md 新增「人後來的決定（2026-12-20）」，逐字記下三個選項、領導的建議和人的回覆「ok」，也寫明這取代了「只有這四種硬條件」，並在關卡①再請人確認。人只回了「ok」，回答的是「你想選哪一個？」，本身有歧義，但 request 已經老實記下，也標了要在關卡①確認，這樣就夠。
- ❌ **必改 1（新）：AC8 還留著舊說法「四種硬條件會退回等人」。** AC8 要求 plan SKILL 第 7 步，在關卡①請人選結案方式時講清楚「自動合併時自主裁定是事後複核、**四種硬條件**會退回等人」。現在的 AC3 是十個從嚴條件。照 AC8 寫出來的 plan SKILL，會在人做決定的那一刻，把自動合併講得比實際寬得多。這跟 AC9 README 那段「選了自動合併之後，大多數任務仍停在關卡③，不是功能壞了」直接矛盾，也跟 request 末段「這取代了…只有這四種硬條件」矛盾。以後每個任務的關卡①都會照這句話講，所以影響比 README 大。
  可驗證的改寫（AC8）：把那半句換成「自動合併時自主裁定是事後複核；只有乾淨跑完的任務才會自動合併（每波審查全 ok、沒有跳過、測試一次就綠、結波後沒有手動 commit、開工後主分支沒動），其餘一律退回等人」。`25_docs_policy` 那一條加斷言：plan SKILL 不含 `四種硬條件`（用 `refute_grep`）。plan SKILL 現在 20 行，改寫第 7 步的句子收得進 ≤25。

## 驗收標準可驗證性（複看）
- ✅ 原必改 2 已落地：AC3 ⑩ 把任務分支 HEAD 拿來比對最後一條 `commit <sha> wave <N>` 的 sha，沒有 commit 行時要求相對 `DK_BASE` 沒有任何 commit；AC4 有對應的退回測試；AC7 寫明手動補 commit 會退回是預期行為；AC9 README 也寫進去了。我核對過 `dk-wave-close:235-240`：本波有變更才 commit 並記七碼 sha。`commit_memory` commit 的是主樹不是任務分支（`dk-task-close:37-38`），所以正常流程下 ⑩ 都會成立。
- ✅ 原 Minor 的 ④「`單波` 只認恰好一個波號」已落地，AC4 也有測試。兩波夾具改成「整枝評議一次全 ok」了。
- 其餘 AC 都可以判定，沒有新的必改。

## 檔案所有權（複看）
沒有變動，沒有重疊或遺漏。必改 1（新）只動 backend-docs 的 `skills/plan/**` 和 `25_docs_policy.bats`，都在它的可改欄裡。本段沒有必改。

## 波次切法（複看）
沒有變動，單波三人並行仍然合理。本段沒有必改。

## Minor（複看）
- CHANGELOG 的「升級」提醒（AC9 後半）列了好幾種「一律退回」的情況，沒有列 ⑩「結波後在 worktree 手動補 commit」。README 有，CHANGELOG 沒有，建議補兩三個字讓兩處一致。
- AC4「會合併的」夾具都要多一條 `commit <sha> wave N` 行，而且 sha 要等於夾具任務分支的 HEAD，⑩ 才會過。AC 沒有明寫，實作者跑紅綠的時候自然會碰到。建議在 AC4 補半句，省得 backend-close 在這裡卡一輪。
- 契約表「--auto 的對外行為」沒有列出退回原因的文字。原因的原文只寫在 AC3，backend-docs 照抄 README 的時候要回去看 AC3。這不影響正確性，只是記下來。

## 測試（複看）
不適用：這是計畫審查，不跑測試。只用了唯讀指令：`sed -n` 讀 request.md、brief.md 第 28-35 行和第 50 行；`grep -n`、`wc -l` 讀 `skills/plan/SKILL.md`（20 行，第 7 步在第 16 行）。

## 結論（複看）
要改 1 處

---

# 第二次複看（領導回報 AC8 已改、兩條 Minor 已收）

## 做了什麼（第二次複看）
整份重讀 brief.md 和 request.md，逐一核對 AC8、AC9 的 CHANGELOG 升級提醒、AC4「會合併的」夾具說明，也用 grep 確認整份 brief 已經沒有「四種硬條件」的舊說法。沒有改任何檔。

## 需求覆蓋（第二次複看）
- ✅ 第一次複看的必改 1 已落地。AC8 改成：關卡①講清楚三個選項，預設是等人；自動合併時自主裁定是事後複核；只有乾淨跑完的任務才會自動合併（每波審查全 ok、沒有跳過、測試一次就綠、結波後沒有手動 commit、開工後主分支沒動），其餘一律退回等人。這跟 AC3 的十條、AC9 的 README 段、request 末段現在說法一致。`25_docs_policy` 也加了反向斷言（不含 `四種硬條件`）。
- request.md 裡的「四種硬條件」都在原話和修正版的引文裡，第 74 行已經寫明被取代，不用動。
- 本段沒有必改。

## 驗收標準可驗證性（第二次複看）
- ✅ AC4「會合併的」夾具，現在寫明每個都要有 `commit <sha> wave N` 行，而且 sha 要等於任務分支 HEAD，跟 ⑩ 對得上。
- ✅ AC9 CHANGELOG 的升級提醒補上了「結波後在 worktree 手動補過 commit」，跟 README 一致。
- AC8 的反向斷言：目前的 plan SKILL 和 run SKILL 本來就沒有這四個字（grep 計數都是 0），所以這條斷言從一開始就會綠，取不到紅。它是防回歸用的，不是用來驗這次的改動。AC10 要求「每位 dev 附自己 AC 的取紅紀錄」，backend-docs 這一條可以在 report 註明「本來就不含，屬防回歸斷言」，不必硬做紅。這只是提醒，不算必改。
- 本段沒有必改。

## 檔案所有權／波次切法（第二次複看）
沒有變動，沒有重疊或遺漏，單波三人並行合理。沒有必改。

## Minor（第二次複看）
- 第一次複看提的「契約表沒有列出退回原因文字」維持原狀。backend-docs 回去看 AC3 就有，不影響正確性。

## 測試（第二次複看）
不適用：這是計畫審查，不跑測試。只用了唯讀指令：`grep -n` 讀 brief.md 的 AC8、AC9 和 AC4 的夾具說明，`grep -n "四種"` 查 brief.md 和 request.md，`grep -c "四種硬條件"` 查 plan SKILL 和 run SKILL（結果都是 0）。

## 結論（第二次複看）
可以開工
