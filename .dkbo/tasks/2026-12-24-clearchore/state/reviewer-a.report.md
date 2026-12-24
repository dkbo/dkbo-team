# reviewer-a 報告（波 1，最終複看）
這份對的是 2026-12-24T19:56 重新打包的 `waves/1.diff`，寫報告時沒有檔案比它新。和上輪比，只有 `.dkbo/README.md`、`skills/run/SKILL.md`、小檔、`25_docs_clearchore.bats` 四個檔變了，各檔都只動到該修的地方。前五輪附在最後。

## 複看結果
- Important 5 ✅ 已修：`tests/unit/25_docs_clearchore.bats:36、61` 改找定稿的字串，斷言沒有變鬆，還多查了「主樹不能合併」。
- Minor 15 ✅ `.dkbo/skills/run/SKILL.md:46` 補了「（測試產物清掉就好）」，仍是 60 行，並多一條測試。
- Minor 16 ✅ `.dkbo/README.md:109` 補了「一開始就有未追蹤檔」，與 `dk-chore-close:195` 的行為相符，有斷言。

## 規格合規
- AC1–AC6 ✅（程式與第四輪相同，沿用當時結論）
- AC7 ✅ 文件與實際行為一致；run 60、LEADER 30、brain 35 行都在上限內；小檔 `+76` 與各檔實際新增條數相符（38＋22＋10＋2＋2＋1＋1）。
- AC8 ⏳ backend-docs 的完整測試還在跑，由它與結波的結果判。另外結案 report.md 要寫明「真的 `/clear`、真的 hook 觸發沒有驗」。

## Important
沒有。

## Minor
沒有新的。1–5、7、8、10–13、15、16 已修；9 由 ruling 接受；6、14 已記 BACKLOG。

## 測試
在 scratchpad 的副本跑，沒動 worktree。
- `25_docs_clearchore` → `1..10` 全 ok，rc=0；`04_docs` → `1..10` 全 ok，rc=0；都沒有 skip。
- 其他測試檔這輪沒重跑：檔案沒變，前幾輪都已通過。`29`、`35`、`37` 我沒有自己跑，backend-docs 回報全綠。
- 沒有跑完整測試；沒有驗真的 `/clear` 與真的 hook 觸發。
### 紅
不適用: reviewer 不寫產品碼
### 綠
不適用: 同上

---
# 附：前五輪報告（已被上面取代）
## reviewer-a 報告（波 1，最後複看：文件）
這份對的是 2026-12-24T19:48 重新打包的 `waves/1.diff`，寫報告時沒有檔案比它新。`dk-chore-close` 與 `11_chore.bats` 和第四輪逐位元組相同，程式結論沿用。前四輪附在最後。

### 結論
文件內容與實際行為一致；AC7 只差 2 條紅的文件斷言（Important 5），改兩個字串就能過。

### 規格合規
- AC1–AC6 ✅（沿用第四輪）
- AC7 ❌ 只因 Important 5。內容逐項核對過：
  - `.dkbo/README.md:94-114` ✅ 清對話恢復、`DK_CTX_WARN`、關卡順序、exit 1／3／7、`--skip-tests`、未追蹤檔清單、log 何時刪，都和程式相符。
  - `.dkbo/skills/brain/SKILL.md:14、18-25` ✅ 何時用雜務、進度寫雜務檔、exit 7／3／1 的處理相符；35 行（上限 40）。
  - `.dkbo/LEADER.md:29-30` ✅ 30 行；codex、agy 的做法有保留。`run` 60 行、`plan` 24 行，都沒有提到清對話的句子。
  - 兩份頂層 README ✅ 設定清單、`dk-chore-close` 列、shellcheck 指令都在；和第一輪審過的相同。
  - `changes/2026-12-24-clearchore.md` ✅ 升級條目完整；`+75` 與各檔實際新增條數相符（38＋22＋9＋2＋2＋1＋1）。
  - `BACKLOG.md` ✅ 指定那列已刪，其他既有列沒動。表尾多兩列（Minor 14、Minor 6）是領導交辦，內容正確。AC 字面是「其他列一字不動」，既有列確實沒動。
- AC8 ⏳ 等完整測試；目前的狀態會因 Important 5 而紅。

### Important
5. `tests/unit/25_docs_clearchore.bats:36、56`：兩條斷言找的是改寫前的字串，現在是紅的，結波的完整測試會卡住。
   - `not ok 3`：`:36` 找「主樹有會被合併覆蓋的未 commit 改動」，但 `.dkbo/README.md:108` 已改成「主樹不能合併：……、有會被合併覆蓋的未 commit 改動、……」。
   - `not ok 5`：`:56` 找「主樹有未 commit 改動」，但 `.dkbo/skills/brain/SKILL.md:22` 已改成「主樹不能合併（detached HEAD、有未 commit 改動、……）」。
   - 直接對 worktree 現況 grep 也是 0 筆，不是副本的問題。文件的寫法是對的，建議改測試：兩處分別改成「有會被合併覆蓋的未 commit 改動」與「有未 commit 改動」，並各加一個「主樹不能合併」。斷言沒有變鬆。
   - 這兩段的其他新增字串我逐一比對過，都找得到。

### Minor
（1–5、7、8、10–13 已修；9 由 ruling 接受；6、14 已記 BACKLOG）
15. `.dkbo/skills/run/SKILL.md:46`：雜務回 `uncommitted changes` 時叫領導「commit 你的變更」，但那可能是測試留下的產物，brain 篇與腳本訊息都說別 commit。這行是既有文字，領導看得到腳本自己印的提醒，可以記遺留；要改就在原句補「（測試產物清掉就好）」，不增加行數。
16. `.dkbo/README.md:109`：雜務這邊的 exit 1 只提「已追蹤檔被改過沒 commit」。一開始就有未追蹤檔也會被擋（`dk-chore-close:195`）。exit 7 那條已說要清產物，影響很小，可以記遺留。

### 測試
都在 scratchpad 的副本跑，沒動 worktree。
- `25_docs_clearchore` 9 條：7 ok、2 not ok（第 3、5 條，見 Important 5）。
- `25_docs_policy` 28 條全 ok；第一次跑到一半被我設的 110 秒上限中斷，剩的 5 條另外補跑，rc=0。
- `04_docs` 10 條全 ok，rc=0。
- 沒有跑完整測試；沒有驗真的 `/clear` 與真的 hook 觸發。
#### 紅
不適用: reviewer 不寫產品碼
#### 綠
不適用: 同上

---
## 附：前四輪報告（已被上面取代）
### reviewer-a 報告（波 1，第四輪複看）
這份對的是 2026-12-24T19:41 重新打包的 `waves/1.diff`，打包後沒有檔案再改過。只看 `dk-chore-close` 與 `11_chore.bats`；README、brain 篇、小檔、`25_docs_clearchore` 有變動但還沒看，等定稿。前三輪附在最後。

#### 複看結果
- Important 3 ✅ 已修：拿掉基準，改成測試前後與合併前已追蹤檔都必須乾淨（`.dkbo/bin/dk-chore-close:129-145`）。鉤子期間改檔、`DK_TEST_CMD` 空、重接後改檔三條路都有測試。上輪的重現步驟現在 exit 1，改動留在 worktree。
- Important 4 ✅ 已修：`main_busy` 先查 detached HEAD（`:110-111`），跑測試前就擋。沒有 commit 的雜務、rebase 做到一半也擋得到（探測過）。
- Minor 10 ✅ 列出檔名，訊息分「員工改的」與「鉤子或測試自己改的」，並說先還原再用 `--skip-tests`。
- Minor 11 ✅ 沒有衝突檔時走 exit 1，並印出 git 的原文。
- Minor 12 ✅ 找不到該分支的 worktree 就 exit 1，INDEX 維持 working。舊式雜務的例外（`:150-154`）與 `process.md:74` 的 ruling 相符，條件夠窄：workspace 有值、git 仍登記、目錄不在、沒有 commit，四項都要成立。
- Minor 13 ✅ 只印前 20 行加總數。
- 順帶修了 worktree 路徑含空白時抓不到的舊問題（`:194`），探測過可正常合併。
- 對應的 ruling（`process.md:61-63、74`）與程式都相符。

#### 規格合規
- AC1–AC6 ✅
- AC7 ⏳ 等文件定稿；AC8 ⏳ 等完整測試。

#### Important
沒有。

#### Minor
（1–5、7、8、10–13 已修；6 記遺留；9 由 ruling 55 接受）
14. `.dkbo/bin/dk-chore-close:214-218`：真合併失敗但沒有衝突檔時，仍報成 `merge conflict` exit 3，叫員工去解衝突。副本重現：主樹的 `commit-msg` 鉤子拒絕 `chore: …` 這個訊息，印的是「merge conflict on chore/fix：Not committing merge…」，鉤子自己的錯誤訊息沒印出來。沒有合併、什麼都留著，只是原因說錯。`sync_main` 這輪已經分出這種情況，比照辦理即可：`files` 是空的就印 `$out`、exit 1。舊版就有，可以記遺留，不擋合併。

#### 測試
都在 scratchpad 的副本跑，沒動 worktree。
- `11_chore` 共 81 條，全部 ok、沒有 skip，分三段跑完：非 clearchore 43 條 rc=0；clearchore 前 31 條 ok 後被我自己設的 280 秒上限中斷（rc=124，當時負載約 8）；沒跑到的 7 條另外補跑，rc=0，每條約 5 秒，不是卡住。
- shellcheck 對 `dk-chore-close` 零警告。
- 臨時探測 8 條：上輪 5 條重跑，行為都已改正；新增 3 條是鉤子拒絕合併（Minor 14）、沒有 commit 的雜務遇上 detached HEAD、路徑含空白。
- 沒有跑完整測試；沒有驗真的 `/clear` 與真的 hook 觸發。
##### 紅
不適用: reviewer 不寫產品碼
##### 綠
不適用: 同上

---
### 附：前三輪報告（已被上面取代）
#### reviewer-a 報告（波 1，第三輪複看）
這份對的是 2026-12-24T19:19 重新打包的 `waves/1.diff`，打包後沒有檔案再改過。只看程式與測試（`dk-chore-close`、`11_chore.bats`，其餘檔與上輪相同），README 與 brain 篇等定稿再看。前兩輪附在最後。

##### 複看結果
- Important 2：主要路徑 ✅ 已修。測試期間 commit、測試期間改已追蹤檔、綠燈後合併前又 commit、等鎖時改檔，四種都 exit 1 且什麼都留著；真合併用測過的 sha。但依賴鉤子那一段還漏，見 Important 3。
- Minor 7 ✅ 拿到鎖就先查主樹，不再白跑測試。
- Minor 8 ✅ merge、cherry-pick、revert、未解檔都 exit 1，主樹半成品原樣留著。
- 4 條 ruling（`process.md:52-55`）：
  - 52（Important 2）：做法相符，有兩處出入，見 Important 3 與 Minor 10。
  - 53（未追蹤檔只列名）✅ 相符，有測試。
  - 54（Minor 7、8）✅ 相符，有測試。
  - 55（legacy 退出碼）✅ 接受，結掉 Minor 9。

##### 規格合規
- AC1–AC4、AC6 ✅；AC7 ⏳ 等文件定稿。
- AC5 ❌ 部分：「綠了才合併」還差 Important 3。
- AC8 ⏳ 等 backend-docs 的完整測試。

##### Important
3. `.dkbo/bin/dk-chore-close:146-152`：基準（`baseline`）在依賴鉤子跑完後才取，鉤子期間出現的已追蹤檔改動會被當成正常。
   - 副本重現：鉤子跑的時候 `x.txt` 多一行沒 commit 的改動，測試靠那一行才會綠 → `status=0 out=merged`，主樹的 `x.txt` 沒有那一行，worktree 已刪，沒有任何提示。等於測的內容和合併的內容不同，改動也不見了。
   - 鉤子可能跑好幾分鐘（例如裝依賴）。鉤子自己改到 lockfile 也一樣：測的是改過的，合併的是沒改的。
   - 同一原因：`DK_TEST_CMD` 是空的那條路（`:150`），以及每次重接後重取基準（`:152`），也會吸收當下的改動（讀碼）。
   - 建議：不要比「和基準一樣」，改成一律要乾淨。`snapshot` 與 `assert_unchanged` 都要求 `wt_state` 是空的，不空就 exit 1 並列出檔名，`baseline` 可以拿掉。代價是鉤子會改已追蹤檔的專案會被擋，和 ruling 52 已接受的代價同類，請領導裁。補一條「鉤子期間改檔」的測試。
4. `.dkbo/bin/dk-chore-close:103-112`：主樹是 detached HEAD 時沒有擋。
   - 副本重現：`status=0 out=merged 7321b7a`，切回 `main` 後沒有 `x.txt`，`chore/fix` 分支與 worktree 都已刪，INDEX 記 done。成果只剩 reflog 找得到。
   - 不是這次造成的：舊版就有，backend-chore 第一輪的「疑慮」也提過，我當時沒有升級成問題。`dk-task-close` 遇到同樣情況是 exit 1。
   - 建議：`main_busy` 加一行 `git symbolic-ref -q HEAD` 檢查，不在分支上就 exit 1。rebase、bisect 做到一半也會一起擋到。`own=0` 那條路在 `merge_branch` 也會經過 `main_busy`，不必另外加。補一條測試。

##### Minor
（1–5、7、8 已修；6 記遺留；9 由 ruling 55 接受）
10. `.dkbo/bin/dk-chore-close:127`：會改到已追蹤檔的測試指令每次都會停在這裡，但訊息只說「等員工做完、commit」，沒列是哪些檔，也沒說可能是測試自己改的。ruling 52 說可改用 `--skip-tests`，但此時 worktree 是髒的，會先被 `:174` 擋下，得先還原（讀碼）。建議印出 `git status` 的檔名，並補一句「若是測試自己改的，先還原，再用 --skip-tests 或修測試」。本倉的 `tests/run.sh` 不受影響：它 chmod 的檔在 git 裡本來就是 755。
11. `.dkbo/bin/dk-chore-close:89-93`：接主分支失敗一律報成衝突 exit 3。副本重現：鉤子改了 `lock`、主分支也改 `lock`，重接時印「接主分支有衝突：Merge with strategy ort failed.」，其實是 worktree 有未 commit 改動。沒有弄丟東西。照 Important 3 改成一律要乾淨後，剩未追蹤檔撞名這一種；可比照 `merge_branch` 分出 exit 1。
12. `.dkbo/bin/dk-chore-close:131-132、173`：員工在雜務 worktree 換到別的分支 commit 時，`chore/<slug>` 沒有 commit，會走「沒東西可測」照常關閉。副本重現：INDEX 記 done、`merged <sha>`，但成果沒合併；commit 與 worktree 都還在，沒有弄丟。舊版就有。建議 `gated` 而且找不到該分支的 worktree 時，不論 `own` 是不是 0 都 exit 1。
13. `.dkbo/bin/dk-chore-close:212-213`：未追蹤檔清單沒有上限，專案沒把依賴目錄 ignore 時會印出上千行。建議只印前 20 行加總數。

「一次找齊」的範圍：這輪把整支腳本從頭讀過，查了鎖、取樣時機、主樹狀態、worktree 狀態、重接、合併、清理、`--skip-tests`、`--abandon`、legacy、沒有 commit 等路徑，找到的都列在上面。剩下的只有查完到合併之間不到一秒的空窗，不建議再加檢查：那時若又有 commit，`branch -d` 會拒刪，commit 還在分支上。

##### 測試
都在 scratchpad 的副本跑，沒動 worktree。
- `11_chore` 分兩份跑：`-f clearchore` → `1..30` rc=0；其餘 → `1..43` rc=0。共 73 條，沒有 skip。
- `47_session_hook`、`25_docs_clearchore` 這輪沒重跑：相關檔與上輪相同，上輪 31 條全過。
- shellcheck 對 `dk-chore-close` 零警告。
- 臨時探測 5 條：Important 3、4，Minor 11、12，主樹 rebase 做到一半（有已 stage 的檔時會 exit 1）。
- 沒有跑完整測試；沒有驗真的 `/clear` 與真的 hook 觸發。
###### 紅
不適用: reviewer 不寫產品碼
###### 綠
不適用: 同上

---
#### 附：前兩輪報告（已被上面取代）
##### reviewer-a 報告（波 1，複看）
這份對的是 2026-12-24T19:01 重新打包的 `waves/1.diff`；寫報告時沒有檔案比它新。第一輪全文附在最後。

###### 複看結果
- Important 1 ✅ 已修：`.dkbo/bin/dk-chore-close:145-176` 改成真合併成功才關 pane；衝突 exit 3、什麼都留著，解完可重跑。README 與 brain 篇已同步，(a)(b) 都有測試。
- Minor 1 ✅ 真合併、`merge --abort`、pane close、記憶 commit 都關了 fd 7，有測試。
- Minor 2 ✅ exit 7 與 uncommitted 兩處訊息、README、brain 篇都提了清產物。
- Minor 3 ✅ `MAX=8999`，含換行剛好 9000，有邊界測試。
- Minor 4 ✅ `kinds/` 列補了 `kind_leader_args`。
- Minor 5 ✅ 小檔補成 `+61`，各檔條數加起來相符。
- Minor 6 領導裁定不修、記遺留，沒有異議。
- 新增的 exit 1：
  - 主樹未 commit 改動 ✅ 已追蹤、未追蹤、只 stage 的不相關檔三種都 exit 1，pane 與改動原樣留著。
  - 未完成 merge ✅ 不會 abort 別人的 merge。
  - 兩者沒有會弄丟東西的漏洞，只剩 Minor 7–9。

###### 規格合規
- AC1–AC4、AC6、AC7 ✅（AC6 有一處小出入，見 Minor 9）
- AC5 ❌ 部分：「綠了才合併」有漏洞，見 Important 2。其餘條文 ✅。
- AC8 ⏳ backend-docs 的完整測試還在跑，由它的結果判。

###### Important
2. （新發現，第一輪就在、我當時漏看，不是這次修法造成的）`.dkbo/bin/dk-chore-close:121-130`：測試跑完只查主分支有沒有前進，沒查雜務分支與 worktree 有沒有變。測試期間員工還活著，完整測試又可能跑幾十分鐘。
   - 測試期間員工又 commit：副本重現 `status=0 out=merged`，那個沒測過的 commit 直接進了主分支。
   - 測試期間員工改了檔還沒 commit：副本重現照樣 `merged`，接著 `:180` 的 `worktree remove --force` 把改動刪掉，沒有任何提示。
   - 容易碰到的時機：exit 7 之後。上一輪的 `[DONE]` 仍算數，領導若在員工還在修時就重跑，腳本不會擋；開頭的 uncommitted 檢查只看那一刻。
   - 建議：每次跑測試前記下 `git -C "$wt" rev-parse HEAD`，綠了之後比對，不同就 exit 1「測試期間分支又有新 commit，沒有合併，重跑」。沒 commit 的部分：測試前後各取一次 `git status --porcelain --untracked-files=no`，變了也 exit 1（不看未追蹤檔，免得被測試產物誤擋；會改到已追蹤檔的測試會被擋，這點請領導裁）。補兩條測試。

###### Minor
（第一輪 1–5 已修、6 記遺留）
7. `.dkbo/bin/dk-chore-close:150`：未完成 merge 要等依賴鉤子與完整測試跑完才檢查（已重現：測試先跑了一次才 exit 1）。完整測試很久，建議 `code_gate` 拿到鎖之後先查一次，合併前那次保留。
8. `.dkbo/bin/dk-chore-close:150-165`：主樹 cherry-pick 做到一半（有未解檔）時沒有 `MERGE_HEAD`，會報成 exit 3「merge conflict」並叫員工去解，但該處理的是主樹。已重現；cherry-pick 狀態與解到一半的內容都還在，只是訊息指錯人。可在合併前多查一次 `git ls-files -u` 與 `CHERRY_PICK_HEAD`／`REVERT_HEAD`，一樣走 exit 1。
9. `.dkbo/bin/dk-chore-close:158-161`：有分支的 legacy 雜務也走 `merge_branch`，主樹改動擋住時從 exit 3 變 exit 1，與 AC6「legacy 行為不變」字面有出入（讀碼）。新行為比較正確，建議記一條 ruling 即可。

###### 測試
都在 scratchpad 的副本跑，沒動 worktree。
- `11_chore` → `1..67` rc=0；`47_session_hook`＋`25_docs_clearchore` → `1..31` rc=0；都沒有 skip。
- shellcheck 對 `dk-chore-close`、`hooks/dk-session` 零警告。
- 臨時探測 5 條：Important 2 的兩種、Minor 7、Minor 8、主樹改動三種。
- 沒有跑完整測試；沒有驗真的 `/clear` 與真的 hook 觸發。
####### 紅
不適用: reviewer 不寫產品碼
####### 綠
不適用: 同上

---
##### 附：第一輪報告（已被上面取代）
###### reviewer-a 報告（波 1）
審的是 `waves/1.diff`（2026-12-24T18:32 打包）。寫報告時 30 個檔都沒有比差異包新，審的就是現況。

####### 規格合規
- AC1 ✅ `dk-resume` 對已結案唯讀：`.dkbo/bin/dk-resume:8-15`；測試 `10_resume` 比對 `git status --ignored` 前後相同、綁定不變。
- AC2 ✅ 恢復 hook：`.dkbo/hooks/dk-session:85-117`、`.dkbo/bin/dk-leader:44`、三個 kind 檔。實測（副本＋真 herdr 只讀查詢，本任務的資料，source=resume，守望關掉）：三次 657–1016 ms、4962 字元、沒走退路。前景、背景工作、`setsid` 三種起法都正常印出，不會被終端機卡住。
- AC3 ✅ `.dkbo/hooks/dk-session:118-136`。
- AC4 ✅ `.dkbo/hooks/dk-session:139-163`。
- AC5 ✅ 條文逐條都有做，但最後真合併失敗的那條路徑與契約、文件不符，見 Important 1。
- AC6 ✅ `.dkbo/bin/dk-chore-close:14-26、114、119、136、150、164`。
- AC7 ✅ 文件與 BACKLOG 刪列都在，其他列未動；行數 run 60、LEADER 30、brain 32。exit 3 的說明受 Important 1 影響；小檔的測試條數還沒補（見 Minor 5）。
- AC8 ⏳ 未完成，不能判過：打包時 backend-chore 的完整測試還在跑（report「完整測試」段仍是 `@@FULL@@`），backend-docs 尚未跑。shellcheck 0.12.0 對改到的腳本零警告（我自己跑的）。
- 所有權 ✅ 30 個檔都在三位成員的「可改」內；新增檔恰為 brief 列的 5 個；新 settings 鍵只有 `DK_CTX_WARN`。
- 既有測試 ✅ 沒有刪或放寬；改到的斷言是領導啟動參數多 `--settings …` 與鍵數 17→18。

####### Important
1. `.dkbo/bin/dk-chore-close:145-148`：最後的真合併失敗時，pane 已經關了才 exit 3，與文件及退出碼契約不符。
   - 契約寫「3 接主分支衝突」，`.dkbo/README.md:106` 寫 exit 3「pane 與 worktree 留著」，`.dkbo/skills/brain/SKILL.md:21` 叫領導「請員工在 worktree 內解掉」。這條路徑上員工已經不在了，訊息也只有 `ask the human`。腳本檔頭第 4 行自己註明了例外，但兩份文件沒寫。
   - 兩種情境都在副本用假 herdr 重現，結果都是 `status=3`、`merge conflict on chore/fix; ask the human`、有 `pane close`；沒有合併，情境 (a) 另外確認 worktree 與記錄檔還在：
     (a) 雜務分支刪了 `BACKLOG.md` 一列，主分支只多一個改到同一段的記憶 commit。`needs_sync` 依規格把 `tasks/` 排除，所以不先接，測試照跑且綠，最後才衝突。修 BACKLOG 項目的小雜務很容易碰到。
     (b) 主樹有會被合併覆蓋的未 commit 改動。這不是衝突，也被報成衝突（`dk-task-close` 會分成 exit 5）。
   - 舊版也有這個行為，所以不是退步；但本任務的目標正是「合併前出事就什麼都留著」。
   - 建議：`--code` 雜務改成真合併成功後才關 pane（順序對調即可），或關 pane 前先照 `dk-task-close` 做一次 `merge --no-commit --no-ff` 預檢再 abort。補 (a) 的測試；(b) 至少讓訊息說得出是本地改動。

####### Minor
（本波沒有累積的 Minor 要 triage）
1. `.dkbo/bin/dk-chore-close:145、148、176`：檔頭說「子行程一律 7>&-」，但最後的 `git merge`、`herdr pane close`、記憶 commit 沒關。實測 post-merge hook 裡看得到 fd 7 指向 `merge.lock`；git 若在合併後起背景 gc，鎖會被它多拿一陣子（gc 這一步是推論，沒實測）。`dk-task-close` 的真合併也一樣，屬既有寫法。
2. `.dkbo/bin/dk-chore-close:141`：測試或依賴鉤子在 worktree 留下沒被 ignore 的檔時，exit 7 之後重跑會先被 `uncommitted changes` 擋下（已重現），訊息叫員工 commit，可能把測試產物 commit 進去。建議 exit 7 的下一步或 brain 篇提一句「先清掉測試產物」。
3. `.dkbo/hooks/dk-session:109-117`：截到上限時 `out` 剛好 9000 字元，`printf` 再加換行是 9001。離 Claude Code 的 10000 還遠，只是與「不超過 9000」差一。
4. `.dkbo/README.md:180`：`kinds/` 那列只寫要實作 `kind_guard_args`，沒提新的 `kind_leader_args`。沒有這支的自訂 kind 會被 `dk-leader` 略過，不會壞。
5. `changes/2026-12-24-clearchore.md:11`：測試行只有 `+8（25_docs_clearchore 8）`，要等完整測試後補上其他檔的條數。
6. `tests/unit/47_session_hook.bats`：看板測試都把上限放寬到 20 秒，只有退路那條用真的 1.5 秒；守望已死、要重新叫回時的耗時沒有測。超過也只是走退路，不會壞。

####### 測試
在 scratchpad 的副本跑，沒動 worktree。
- `tests/run.sh tests/unit/47_session_hook.bats tests/unit/25_docs_clearchore.bats tests/unit/11_chore.bats` → `1..91`，沒有 `not ok`、沒有 skip。
- `shellcheck`（0.12.0）對 `hooks/dk-session`、`dk-chore-close`、`dk-resume`、`dk-leader`、`kinds/*.sh`、`install.sh` → 零警告。
- 另寫 4 條臨時探測（Important 1 的兩種情境、Minor 1、Minor 2），輸出如上，測完已刪。
- 沒有跑完整測試；沒有驗真的 `/clear` 與真的 hook 觸發。
######## 紅
不適用: reviewer 不寫產品碼
######## 綠
不適用: 同上
