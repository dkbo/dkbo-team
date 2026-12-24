# clearchore-reviewer-p1 報告（計畫審查）
四條「必須改」標 **[必改 n]**。除了 request 與 brief，另唯讀查了現有腳本來核對可行性；沒有執行任何 dkbo 腳本或測試。

## 需求覆蓋
- request 第 4 點「SessionStart 自動跑 dk-resume，人只要打 /clear」→ AC1–AC3，有接住。
- **[必改 1] request 第 4 點「在 context 偏高時提醒**先存狀態**」只接住一半（AC4）。** AC4 的訊息是「可以打 /clear，會自動接著做」，沒有提到先存狀態。process.md 的 ruling 自己寫了「清對話會丟掉沒寫下的東西」，這句提醒卻等於告訴人現在清是安全的。`systemMessage` 是給人看的，領導也不會因此去存。
  另外 AC4 沒限定 pane 要綁著未結案任務；沒綁或已結案時 AC2／AC3 什麼都不做，「會自動接著做」就是錯的。
  建議改寫：有未結案任務 → `對話已約 <N>k token。先叫我把還沒寫下的裁定與進度存檔，再打 /clear，之後會自動接著做`；沒有 → 只報長度，不承諾接著做。測試各斷言一次。
- request 第 7 點「補上測試就好」→ AC5、AC6，有接住；「≤3 且同一模組」→ AC7 的 brain 適用條件，有接住。
- request 第 7 點「仍寫進度檔以便接手」沒有對應 AC，「不做」也沒列。人已同意「補上測試就好」，所以只列 Minor 1。

## 驗收標準可驗證性
- AC1：可驗證。`.panes` 由 dk-task-new 建、dk-task-close 刪，拿它判斷結案成立（dk-pending、dk-ship 同樣用法）。
- **[必改 2] AC2 的截斷方向會切掉進度本身。** `dk-resume` 先印整份 brief，之後才是倉庫、本波、裁定、process、未處理訊息、state 摘要、在線員工。「超過 9000 就截掉看板尾端」留下的是 brief，丟掉的正是恢復要用的東西。
  實測最近 14 份 brief 的字元數（`wc -m`），8 份單獨就超過 9000（10092–18817）；titlerc 8121、本任務 6658，也只剩一兩千字元給其餘各段。照字面做完、測試全綠，中大型任務 `/clear` 後仍看不到做到哪，而 AC3 又叫它「照剛才補上的進度接著做」。
  建議改寫：超過上限時先縮 brief 段（換成路徑加「先讀這份」），本波、裁定、未處理訊息、state 摘要優先保留；仍超過才截其餘並寫明用 `dk-resume` 看全文。驗收：brief 12000 字元的任務，輸出 ≤9000，且仍含本波、最後一條裁定、未處理訊息與每份 state 的 status 行。
- AC3：可驗證（stub 可數送出次數）。
- AC4：除必改 1 外可驗證。
- **[必改 3] AC5 沒處理雜務 worktree 的依賴。** `dk-chore --code` 只做 `git worktree add`，不跑 `DK_SETUP_CMD`（`.dkbo/bin/dk-chore:40`）；任務那側是 `dk-leader --run` 才跑。需要安裝依賴的下游專案（settings.env 自己舉 pnpm 為例），員工又被禁止裝依賴，測試會因缺依賴而紅，得到 exit 7，AC5 還叫領導「把失敗轉給員工修」，員工修不了。本倉沒有依賴，測試照不出來。
  建議：dk-chore-close 跑測試前，`DK_SETUP_CMD` 非空就在雜務 worktree 以同一套乾淨環境先跑一次（留在 backend-chore 現有所有權內）；失敗時印出是依賴鉤子失敗，不要混成測試紅。補一條測試。若改在 `dk-chore` 開 worktree 時跑，要把 `.dkbo/bin/dk-chore` 加進所有權表。
- **[必改 4] AC5「主分支有雜務分支沒有的 commit」沒排除任務記憶。** `dk-task-close` 的 `needs_sync` 排除 `.dkbo/tasks/` 與 `decisions.md`（`.dkbo/bin/dk-task-close` 的 needs_sync）。記憶 commit 很頻繁，而且 `dk_commit_memory` 不受 merge.lock 擋；照 AC5 字面，測試期間別的任務寫一筆記憶就要重接、重跑完整測試，連三次就 exit 1，程式碼其實沒變。這台機器只有 1 核，代價很高。
  建議改寫：「前進」的判定同 `needs_sync`（只有動到任務記憶以外的檔才算），git 查詢失敗 → exit 1 不合併；補一條「測試期間主分支只多了記憶 commit → 不重測、直接合併」。
- AC6：可驗證；兩個未定義處見 Minor 4。
- AC7：關鍵字與行數可驗證；其餘文案靠審查判讀，可接受。
- AC8：可驗證；「真的 /clear 沒驗」要求寫進結案報告，誠實。

## 檔案所有權
- 成員之間沒有重疊；各 AC 指名要動的檔都有人擁有。獨佔資源無漏。
- 必改 3 若選擇改 `dk-chore`，才需要增列（上面已述）。
- `DK_CTX_WARN` 的預設值見 Minor 3。

## 波次切法
- 單波三人可行。backend-docs 的收尾要等兩位 dev 的 `[DONE]`，全域約束已寫明順序；兩份共用契約都有擁有者，文件可先照契約寫。沒有必改。

## Minor
1. 「仍寫進度檔以便接手」：`templates/chore.md` 只有 status／touched／結果，PROTOCOL 又說格式隨員工。建議 AC7 的 brain 篇加半句「交代裡叫員工把進度寫進雜務檔」，或列入「不做」。
2. 「hook 2 秒內返回」與「同步印 `dk-resume` 輸出」可能衝突：它要叫守望、逐 pane 問 herdr，最多重排四次。我沒有量實際耗時。建議寫明逾時怎麼辦（例如只印身分與兩份規範，請它自己跑 `dk-resume`）。
3. `lib/common.sh` 的 `dk_settings` 列了各鍵預設值，但沒有人擁有它。`DK_CTX_WARN` 若由 hook 自己處理，要寫明先清掉繼承的環境值再讀設定，否則「讀不到就當 0」會吃到繼承值；或把該檔給 backend-session。
4. AC6：`--skip-tests` 時還要不要先接主分支、檢查衝突？給非 `--code` 雜務時是忽略還是 exit 1？各補一句。
5. 門檻 200000：本專案最近 40 份對話（領導與員工混在一起，只取 token 數）只有 1 份超過（約 650k），次高約 198k，所以提醒很少會出現。想更早提醒可降到 150000 左右，由領導裁定。
6. 波次表三列都寫「AC8 過」，但全域約束允許 dev 帶著別人未完成的紅交件；AC8 全綠建議只掛 backend-docs 與 wave-close。
7. `.dkbo/PROJECT.md` 寫著 shellcheck 檔案集合，加了 `hooks/dk-session` 後要同步；backend-docs 擁有該檔，但 AC7 沒提。
8. 只對 `dk-leader` 起的領導有效：人自己開 session 叫 `/dkbo-plan` 時 `/clear` 不會恢復。AC7 已要求寫進 README，建議結案時也對人明講。

## 測試
不適用: 計畫審查，沒有程式碼可測。唯讀核對：對 `.dkbo/tasks/*/brief.md` 跑 `wc -m`，讀 dk-resume、dk-chore、dk-chore-close、dk-task-close、dk-leader、lib/common.sh。

## 結論
要改 4 處
