# reviewer-a 報告（整枝評議，逐條核對驗收）
審的是 `waves/task.diff` 與 worktree 的 21d8b1b，行號以它為準。標「實測」的在暫存副本用 `tests/helpers.bash` 的假專案做。單跑 23、25、42、59、60、61 共 106 條全綠，PROJECT.md 那組 shellcheck 零告警。整套沒跑。

## 規格合規
需求原文 1–6：
- ✅ 1 預設加單次蓋過、途中不混用：見 AC1、AC2
- ✅ 2 照走流程與紀錄、做不到的明說：見 AC5、AC6、AC10、AC11
- ✅ 3 只支援 Claude：見 AC4。有一個沒擋到的入口，見 Minor 1
- ❌ 4 不靠 herdr，做不到就說明：主流程零次呼叫；但有兩個「通知領導」的訊息在子代理任務會丟掉，也沒寫進限制，見 Important 1
- ✅ 5 能力先查證：SUBAGENTS.md 的敘述都在 brief「查證結果」範圍內，沒查過的標了沒實測
- ✅ 6 文件、`changes/`、測試：見 AC11、AC12
- 7（實跑）：見 AC13

驗收標準：
- ✅ AC1：`.dkbo/lib/common.sh:183`、兩份設定檔第 8 行、`.dkbo/bin/dk-task-new:26`；59 `:70`、`:98`
- ✅ AC2：`dk-task-new:20`、`lib/workers.sh:4`；59 `:27`、`:81`、`:109`；61 `:283`、`:289`（途中改設定，兩個方向）
- ✅ AC3：`dk-task-new:27`；59 `:117`
- ✅ AC4：(a) `dk-task-new:35`，59 `:131`；(b) `dk-brief-check:134`、`:142`，59 `:145`；(c) `dk-spawn:51`，60 `:74`；(d) `lib/review.sh` 的 `dk_review_sub_only`，60 `:84`；(e) `dk-leader:27`，59 `:169`
- ✅ AC5：61 `:220`、`:231`、`:239`、`:250`、`:260`，59 `:268`、`:280`、`:337`
- ✅ AC6：`dk-spawn:155`；60 `:39`、`:54`
- ✅ AC7：`dk-spawn:237`；60 `:107`
- ✅ AC8：`dk-msg:106`、`:160`、`:201`、`:325`；60 `:151`、`:167`、`:177`、`:200`、`:205`
- ✅ AC9：`dk-resume` 的 `sub_members`、`dk-task-close:618`；59 `:310`，60 `:130`、`:143`、`:264`，61 前三條
- ✅ AC10：`dk-wave-close:25`、`:55`、`:58`；60 `:234`、`:253`、`:298`、`:305`
- ✅ AC11：該列的限制都在，指路句都在；25 前 11 條。漏掉的那一條限制算在 Important 1
- ✅ AC12：四個測試檔 22＋27＋9＋12＝70，與 `changes/` 寫的相符
- 未完成 AC13：process 記了領導已實跑到合併，但任務目錄還沒有 `report.md`，步驟表看不到。結案前要補
- 不判 AC14：整套比對由領導跑；shellcheck 我跑過，零告警

共用契約 C1、C2、C3、C5、C6 ✅。C4 ❌：員工與領導兩側都對，但漏了程式裡另外兩個寄給 leader 的呼叫端，見 Important 1。

全域約束 ✅：禁改的檔沒動；既有測試只動 23 的鍵數（已裁定）；行數上限沒超過；新增內容沒有 email、session id、環境編號、家目錄路徑。

預設多窗格是否真的不變：✅。
- 首段提示、`.panes`、送訊、結波的新分支都要子代理模式才走到。
- `dk-leader --run` 改成先寫 `DK_WORKTREE`／`DK_BASE` 再開 tab。開 tab 失敗照樣還原，由既有的 13 `:158` 守著。
- 多窗格看得到的差別只有約定過的三個：process 多一行 `workers panes`、`.task.env` 多一個鍵、`install.sh` 缺 herdr 只警告。

另外實測多 repo 的子代理任務（三個 repo，改其中一個）：交棒、派工、結波、合併都對，herdr 零次。59–61 沒有這種測試。

## Important
1. `.dkbo/bin/dk-msg:106` 對上 `.dkbo/bin/dk-pending:111`、`.dkbo/bin/dk-ship:793` — 領導人在 herdr 裡用子代理模式時，待決的答覆與 PR 的 CI 紅燈會無聲丟掉。
   - 原因：這兩支都在背景跑 `dk-msg leader "[DECISION] …"`，不帶 `--as`，輸出丟到 `/dev/null`。子代理模式一律 exit 2，而且在寫 log 之前就退出，所以連 UNDELIVERED 都沒有。
   - 實測一，`dk-pending answer 1A`：
     - 多窗格：領導的 pane 收到「待決 1A 已回答」。
     - 子代理：只印「已記下 1A」、rc 0，`messages.log` 是空的，process 沒有 `undelivered`。在別的 session 回答的人會以為領導知道了。
   - 實測二，`dk-ship pr` 監看到 CI 紅：
     - 多窗格：領導收到「PR #7 的 CI 紅了：dk-ship ci …」。
     - 子代理：沒有訊息、沒有待決項、沒有桌面通知，process 也沒有紀錄。「有審查意見要分流」與「等複審逾時」走同一支函式（讀碼）。
   - 不在 herdr 裡時兩支都會記 `undelivered`，至少有痕跡，但同樣沒人被通知。
   - 文件也會誤導：`.dkbo/SUBAGENTS.md:96` 說 `dk-ship` 等 CI、PR 的結果會發桌面通知，上面三種情況不會。
   - 建議：
     - `dk-pending`：子代理任務不送 `dk-msg`，改記 `undelivered`，並印一句「子代理任務的領導收不到，請到領導的 session 說一聲」。
     - `dk-ship` 的 `tell_leader`：子代理任務改發既有的桌面通知，並記 `undelivered`。`dk-ship` 不在禁改清單，也不在所有權表，要領導指派。
     - SUBAGENTS.md 限制補一條；60 對兩支各補一條測試。

## Minor
累積的 Minor 逐條判。沒有一條合併前必修：
- 可留 — dk-resume 沒登記的成員 stderr 漏 No such file（`dk-resume:65`）：結果正確，只是難看
- 可留 — 沒派成時訊息仍叫人 check herdr（`lib/review.sh:91`、`dk-brief-review:152`）：真正的原因前面已印
- 可留 — hooks/dk-session 仍呼叫 herdr：已寫進 `SUBAGENTS.md:97`
- 可留 — 忘了 --as 寄給別的員工被當成領導送的：首段提示與 PROTOCOL 都蓋過角色檔的寫法
- 可留 — 忘了 --as 跑 --ack 記成領導的：沒有任何文件叫員工跑 `--ack`
- 可留 — [FIXED] 時 state 還是 working 沒提示：只影響耗時統計，結波閘照擋
- 可留 — dk-leader --run 安裝中再跑一次會誤報：`SUBAGENTS.md:43` 已警告；那時 worktree 裡還沒有成果，損失是重裝一次。下次動這支時改訊息
- 可留 — 先寫 DK_WORKTREE 後寫 DK_BASE：要剛好斷在兩行之間
- 可留 — 沒登記的審查員不擋結波：已寫進 `SUBAGENTS.md:63`、`:69`
- 可留，建議順手改 — 「已交件」判準認不出剛指派的人（`SUBAGENTS.md:75`）：結波閘會擋，不會放過半成品；Important 1 本來就要改這個檔
- 可留，建議順手改 — 「等於停住」說重了（`SUBAGENTS.md:87`）：同上，改幾個字

新的：
1. `.dkbo/bin/dk-task-new:35-36` — 只看設定的 `DK_LEADER_KIND`，不看現在這個 session 是不是 Claude。實測：專案設 `subagents`、人在 herdr 裡、沒有 `CLAUDE_CODE_SESSION_ID`，任務照樣建立。所以 `dk-leader <短名> "<顯示名>" --kind codex` 開的領導會建出子代理任務，之後拿著派工單卻開不了人（後半讀碼）。不會默默換成別的 AI，所以不列 Important。建議沒有 `CLAUDE_CODE_SESSION_ID` 時至少警告，或寫進限制。
2. `tests/unit/60_workers_dispatch.bats` — 沒有多 repo 的子代理測試，而首段提示與所有權前綴在多 repo 有自己的分支。我實測是對的，補一條防以後改壞即可。

## 波 3

結論：可以結波。Important 0 條，Minor 1 條（可留）。

看的是 worktree 現況，含 06:23 之後補改的那幾句（b 的 Minor 1、2、4）。審到一半檔案換過版本，下面註明每項是在哪一版跑的。

### 逐條核對
- **T1（我的 Important 1）已修好**：`dk-pending` 的答覆與 `dk-ship` 的三種通知，都把整句寫進 `messages.log`、process 記 `undelivered`。`dk-pending` 另外請人去領導的 session 說一聲，`dk-ship` 另外發桌面通知。
  - 60 有兩條測試，herdr 內外都跑，也驗 `dk-resume` 的「未處理訊息」看得到。把兩處判斷分別改壞，對應的測試都會紅。
  - 「有審查意見要分流」與「等複審逾時」走同一支 `tell_leader`，我只讀碼。
- **T2 已修好**：`--resume` 與 `--handoff` 的提示改成「最後一次 `[DONE]` 或 `[FIXED]` 之後的每一則 `[TASK]`、`[BUG]` 都還沒做完」，`SUBAGENTS.md` 同一句一致。拿掉這句，60 的測試會紅（改壞是在補改前的版本做的）。真的子代理會不會照做沒有驗。
- **T3 已修好**：`dk-task-new`、`dk-resume`、`dk-leader --run` 換綁都會提醒。拿掉 `dk-resume` 或 `dk-leader` 的呼叫、拿掉「已結案不提醒」、讓兩邊都多窗格也提醒，59 的測試都會紅。照裁定只提醒、不擋。
- **選定的 Minor 都改了**：
  - 有程式測試：`dk-resume` 的 stderr、`DK_BASE` 先寫、`--run` 中斷訊息、check herdr 訊息、沒有 session id 的警告、多 repo 派工。
  - 有文件測試：「已交件」判準、「等於停住」、送不到雜務員工。
- **文件與程式一致**：三條新限制與 `dk-ship` 桌面通知的例外都對得上程式。`changes/` 的 +83（27、33、9、14）與實際條數相符。

### 不變與範圍
- 多窗格：新增的分支都先判 `dk_sub_mode`。`check herdr` 那句的內容沒變，待決答覆照舊由 `dk-msg` 送（60 有測試）。兩種模式共用的改動只有 `DK_BASE` 與 `DK_WORKTREE` 的寫入順序、`dk-resume` 的重導順序，結果不變。
- 既有 bats：相對起點只動 23 的鍵數一行（已裁定）。波 3 只動本任務新增的 25_docs_workers、59、60。
- 波 3 改的 14 檔都在 backend-fix 的可改欄內，差異包與 worktree 內容相同。新增的行沒有 email、session 連結、環境編號或個人路徑。

### 跑過的
- 現在這版：25_docs_workers、35、42、59、60、61 共 112 條全過；`.dkbo/bin`、`.dkbo/lib` 的 shellcheck 零告警。
- 補改前的版本：上面六檔加 10、13 共 175 條全過；20、28、43、45 共 200 條，紅 1 條。之後程式只改了 `dk-leader` 與 `prompt.sh` 的文字，這幾檔沒有重跑。
- 紅的那條是 45 的「pushurl 是同一個倉的另一種寫法」：它會真的連 GitHub，被這裡的代理擋下（403）。在 `21d8b1b` 的副本單獨跑一樣紅，不是波 3 造成的。
- 整套沒跑。

### Important
無。

### Minor
1. 可留 — `.dkbo/bin/dk-leader:254`：交棒多窗格任務時會刪掉呼叫者 pane 的綁定，即使綁的是別的子代理任務。與 b 的 Minor 3 是同一件，已裁定不修；我只讀碼，同意，之後的 `dk-*` 會明白報錯。
