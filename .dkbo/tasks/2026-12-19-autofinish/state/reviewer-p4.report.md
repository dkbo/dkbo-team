# reviewer-p4 報告：計畫審查第 4 輪（採納 p3 之後的整份 brief）：結案方式在關卡①決定

## 做了什麼
讀了 request.md、目前的 brief.md、process.md（p1–p3 的裁定與 ruling）和 p3 的 report，p2 的 report 只看了相關段落，避免重提已經採納的意見。AC3 的判定規則全靠比對 process.md 的行，所以我拿它們對照寫入端的程式與歷史資料，全程只讀：`bin/dk-task-close` 全檔、`bin/dk-wave-close:48-56,113-127,145,177,215`、`lib/review.sh:17-82`、`bin/dk-review:25-45`、`skills/run/SKILL.md` 全檔、`skills/plan/SKILL.md` 第 7 步、`templates/report.md`，也抽了歷史各任務 process.md 的 `review … verdict|skipped:` 行。沒有改任何檔。

## 需求覆蓋
- ✅ 開工前決定做完後要不要合併、要不要關 tab：AC1、AC2、AC8；關 tab 在 AC6。
- ✅ 自主裁定不擋合併，照舊列在報告讓人事後複核：AC3 末句、AC5。
- ✅ 退回時寫明原因：AC4。寫在第 2 行而不是第 1 行，已記 ruling。報告最上面的摘要行：AC5。
- ❌ **必改 1：「整枝評議還有沒修掉的 Important」這條硬條件，被 AC7 加的半句繞過了。** AC7 要 run SKILL 寫：「Important 降級不修的，複看後要記一條新的 `ok` verdict，否則 `--auto` 會退回」。這一句沒說新的 verdict 由誰判。照 SKILL 現行的流程，降級是領導自己的裁定（結案第 2 步「不修、記 BACKLOG」、熔斷器「reviewer 判錯或有爭議 → park」），不會再找 reviewer 複看。所以這半句實際上等於教領導自己補一條 `ok`，② 就看不到那條沒修的 Important，任務照常自動合併。人的修正版把這條明列成四種硬條件之一，理由是「東西確定沒做完或沒驗過，不是判斷題」；降級是判斷題，Important 也確實沒修。p2 report 第 40 行自己也說「② 會退回，這符合人說的『沒修掉的 Important』」，只是接著建議了這個繞路。結果是誤合併，跟人的要求方向相反。
  可驗證的改寫（AC7）：把那半句換成「Important 降級不修的，不得自己記新的 `ok` verdict。`review <對象> verdict` 只能抄 reviewer 複看報告的結果；降級的 Important 會讓 `--auto` 退回等人，這是預期行為」。AC9 的 README 和 CHANGELOG 的升級提醒各補一句：「整枝評議的 Important 被判不修時，自動合併會退回等人」。如果領導認為降級也該放行，這是改人講過的硬條件，要在關卡①問人，不是自己決定。

## 驗收標準可驗證性
AC1、AC2、AC4–AC6、AC8–AC10 都可以判定，沒有意見。AC7 見上一段的必改 1。AC3 有一處誤合併的洞：

- ❌ **必改 2：整枝評議根本沒有跑，任務照樣會自動合併。** ⑨ 只要看到任何一行 `review task skipped:` 就算「有整枝評議」，② 遇到 skipped 也不算，⑤ 又明寫「不含 `task`」。問題在於，工具自己就會叫領導寫出不是「被取代」的 task skipped：
  - `lib/review.sh:28`：`dk-review --task` 找不到可用的 kind 時，會印出「record: dk-process "review task skipped: all kinds down"」（label 取自 `bin/dk-review:29` 的 `"review $n"`）。
  - `lib/review.sh:54` 別名用完、`:82` 一個 reviewer 都沒派成，也都叫領導記 `review task skipped: <理由>`。
  - `review task verdict a: skipped (逾時)`：reviewer 全部逾時、每一段的第一個詞都是 `skipped`。p3 補的「全 skipped」規則只寫進了 ⑤，而 ⑤ 排除了 `task`。

  這幾種情況下，多波任務一次整枝評議都沒有，②⑤⑨ 卻全部放行。歷史上的 task skipped 只有兩種正當寫法，都出自 SKILL 結案第 2 步：`單波，波 1 審查即整枝評議`，以及 `修復波 N 的 L 檔審查即第 K 輪整枝評議`。這兩種情況下，接手審查的波另有 ②⑤ 把關。
  可驗證的改寫（AC3 ⑨）：「取最後一條 `^[^ ]+ review task(\([^)]*\))? (verdict|skipped:)` 行：沒有這種行；或是 skipped，但理由不以 `單波` 或 `修復波` 開頭；或是 verdict，但每個有 `<別名>:` 的段，第一個詞都是 `skipped` →『沒有整枝評議』」。AC4 補三條測試：`review task skipped: all kinds down` 退回；task verdict 全 skipped 退回；`review task skipped: 單波，…` 不退回（既有的「修復波取代」那條已經涵蓋另一種）。AC7 補半句：「這兩種 skipped 的寫法開頭不得改字」。「--auto 的對外行為」契約那一列也要加上這兩個前綴，backend-docs 才會逐字照抄。

## 檔案所有權
- 三位成員可改的檔互不重疊，每條 AC 要動的檔都有擁有者。必改 1 只動 backend-docs 的檔（run SKILL、README、CHANGELOG）。必改 2 動 backend-close 的 `dk-task-close`、`12_task_close.bats`，加上 backend-docs 的 run SKILL，都已在各自的可改欄裡。
- 獨佔資源全填 `—`：純 bash 加假 herdr，合理。
- 本段沒有必改。

## 波次切法
- 單波三人並行合理。`DK_FINISH` 契約有擁有者；backend-close 的測試自己寫夾具；backend-docs 等兩則 `[DONE]` 再跑全套，等待點有寫明。
- 必改 2 加的 skipped 前綴是 backend-close（判定）和 backend-docs（SKILL 文案）共用的字串，要放進契約表，不要只寫在 AC 裡。這條我已經算進必改 2，不重複計數。
- 本段沒有其他必改。

## Minor
- ⑧ 對沒有設定 `DK_TEST_CMD` 的專案一律放行：wave-close 這時記的是 `tests skipped (no DK_TEST_CMD)`（`dk-wave-close:127`），裡面沒有 `failed`。人說的是「測試沒全綠」，沒有測試算不算綠，可以在 README 的「結案方式」段寫明。另一個做法是把這一條也當成退回原因，方向比較安全。
- AC7 只交代了 exit 0、6、4、5。`--auto` 遇到前置不過時會回 exit 1（live panes、worktree 不乾淨、沒有 report.md），SKILL 沒寫這時該怎麼做。既有「故障」段有 `uncommitted changes` 那一條可以沿用，建議半句帶過：「exit 1 照故障段處理後重跑 `--auto`」。
- ⑥ 在有大腦雜務（`dk-chore`）合進主分支的專案會常常退回。CHANGELOG 升級提醒已經寫了「開工後主分支有別的任務合併進來就會退回」，建議把「雜務」兩個字也寫進去，免得人以為只有任務會觸發。
- AC6 的 merge-close：`cleanup()` 已經在合併成功的路徑上收掉守望和事件行程（`dk-task-close:69-70`）；背景關 tab 的行程不在這兩個 pid 裡，不會被誤殺。這點已經確認，不用改，只是記下來給實作者。

## 測試
不適用：這是計畫審查，不跑測試、不改程式。查證只用了唯讀指令：
- `cat -n`、`sed -n`、`grep -n` 讀 `bin/dk-task-close`、`bin/dk-wave-close`、`bin/dk-review`、`lib/review.sh`、`skills/run/SKILL.md`、`skills/plan/SKILL.md`、`templates/report.md`。
- `grep -rhoE '^[^ ]+ review [^ ]+ (verdict|skipped:).*' tasks/*/process.md`：歷史上的 task skipped 只有「單波」「修復波」兩種開頭。verdict 第一個詞的寫法（`important 1（…`、`important 2 — …`、`ok (複看 Important 0，Important 1 已修)`）照 ② 現在的規則都判得對。
- `grep -n` 查 `all kinds down` 和 `skipped:` 的出處：`lib/review.sh:28,54,82` 是 task 也會走到的路徑。
- `wc -l`：run SKILL 58 行、plan SKILL 20 行、LEADER 27 行，必改 1、2 用改寫句子的方式都塞得下。

## 自我審查
- 兩條必改都會造成**誤合併**，不是多退回。必改 1 的證據是 request 的修正版原文和 p2 report 第 40 行；必改 2 的證據是 `lib/review.sh:28,54,82` 和 ⑤ 的「不含 task」。
- p1–p3 的必改都已落地，沒有重提。我另外確認了這幾點，結果都沒有問題：② 的「第一個詞」規則對歷史上所有 verdict 寫法都判得對；report 第 2 行插入 `⚠` 不會破壞既有讀取端，因為 `set_result_line` 用 grep 找 `^結果：`，dk-status、dk-resume 也不讀任務 report；背景關 tab 不會被 cleanup 誤殺。

## 疑慮
- 必改 1 有可能是領導刻意的取捨，也就是認為降級是自主裁定、不該擋。但這跟人列的硬條件正面衝突，應該在關卡①讓人選，不該由計畫自己決定。
- 這是第 4 輪。必改條數 4→4→3→2，兩條都是局部改寫（一個是 AC7 的半句，一個是 ⑨ 的判定加三條測試），不牽動波次和所有權。

## 結論
要改 2 處
