# subworkers-qa 報告（波 2）
結果：AC1–AC12 全過。AC11 第一次不過（BUG 1），backend-docs 修好後複驗通過，見最後的「複驗」。AC13、AC14 由領導驗，這裡沒驗。
## 做了什麼
新增 `tests/unit/61_workers_flow.bats`，9 條。共用一條流程：dk-task-new → 計畫審查兩輪（第一輪要改 1 處，關卡①擋下；--recheck 續看後可以開工）→ 關卡① → `dk-leader --run` → 兩波 → 整枝評議 → 結案。
- 波 1 含：派工與登記、[QUESTION]／[ANSWER]、領導 `/clear` 換 session 後照 `dk-resume` 印的那一行重派、qa 的 [BUG] 由領導轉、[FIXED]、重驗、審查、結波。波 2 用同名成員再走一次。
- 途中另跑 dk-resume、dk-pending add、dk-status --json、dk-metrics、dk-timeline。
- 員工回話是從派工單提示裡取出印好的那一行 dk-msg，在 `/` 底下、沒有 DK_ROOT 的環境跑。領導那側也沒有匯出 DK_ROOT。

| 條 | 驗什麼 | 對應 |
|---|---|---|
| 1 | 合併：herdr 替身零次、session id 不在 `git log --all -p -m` 與任務資料夾、綁定清光（含 /clear 前的） | AC5、AC9 |
| 2 | 兩波後 --abandon：同上；刪分支之前也查一次 | AC5、AC9 |
| 3 | --auto 退回（結案方式是等人）：零次、不外洩、worktree 與綁定留著；人再合併也成功 | AC5、AC9 |
| 4 | 領導人在 herdr 裡：流程自己跑出來的紀錄過得了 --auto，「合併並關 tab」也零次 | AC5 |
| 5 | PATH 上沒有 herdr 走到合併 | AC5 |
| 6 | 不帶 --workers 的同一流程會叫 tab create、agent start、agent prompt、pane close | 預設沒變 |
| 7 | 對照：多窗格任務在同一個替身下會留下呼叫紀錄 | 替身有效 |
| 8、9 | 關卡①後改 DK_WORKERS（兩個方向），已開的任務不受影響 | AC2 |

AC10 的四道閘 60 已逐條驗紅與綠，61 不重複，只驗兩波都過閘並 commit。
## 測試
### 紅
在獨立目錄（`git archive` 解出的副本，不動共用 worktree）跑 `tests/run.sh tests/unit/61_workers_flow.bats`：
起點 04a619a → 9 條紅 8 條（1–6、8、9），例 `not ok 1 …`／`dk: not running inside herdr (HERDR_ENV!=1)`。第 7 條是替身的對照，起點本來就該綠。
在波 1 的程式上各改壞一處，每一處都有測試轉紅：

| 改壞什麼 | 轉紅 |
|---|---|
| 登記時把 session 標記寫進 process | 1 2 3 4 |
| 結案只清目前 session 的綁定 | 1 2 3 5 |
| 結波時叫一次 herdr | 1 2 3 4 |
| 員工方式改讀 settings.env，不讀凍結值 | 1 2 3 4 5 8 9 |
| 結案通知照叫 herdr | 3 4 |
| 開波時叫一次 herdr | 1 2 3 4 |
| 專案預設改成 subagents | 6 7 |

容器中途重啟，這批有六份沒跑完（五份停在第 7 條、「專案預設」停在第 8 條），所以表上只列已跑到的；「讀 settings.env」那份與起點 9 條都跑完。
### 綠
`tests/run.sh tests/unit/61_workers_flow.bats tests/unit/35_test_hygiene.bats`
1..14，全 ok（61 的 9 條、35 的 5 條），共 84 秒。整套沒跑，由領導跑。
## 自我審查
- 只新增 61 這一個檔，沒改程式，也沒改既有測試。
- 寫的過程紅過幾次，都是測試自己的問題：沒算到高風險波會派兩位審查員、結案前就去查還沒 commit 的任務記憶、拿掉 herdr 的 PATH 做法不對。都已改掉。
- 沒有發現新的程式錯誤。
## 疑慮
- 子代理是用寫檔模擬的，真的子代理照不照提示做，要看 AC13 的實跑。
- 輸出裡的 `sh: 0: getcwd() failed` 在 59 單條也有，不影響結果；看起來來自這個環境包在 rm 外面的防護腳本，沒有深查。
- 暫存區是大家共用的：我一度把 04a619a 的檔與 61 解進別人留下的 `base/` 副本。61 已刪，逐檔比對過，內容與 04a619a 完全相同，可以照用。
- `.dkbo/CLOUD.md` 寫「在雲端 session 從頭跑到合併（未驗證）」。AC13 如果就是在雲端 session 跑成的，這句要跟著改。（修復輪已改，見「複驗」）

## 逐條驗收
第二段逐檔重跑，全部 rc 0、沒有 not ok、沒有 skip：59（22 條）、60（27）、61（9）、25_docs_workers（11）、42（24）、41（43）、04（9）。「59#5」是 59 的第 5 條。「探測」是另寫在 scratchpad 的一次性腳本，在暫存專案實際下指令、看輸出與退出碼。

| AC | 怎麼驗、證據 | 結果 |
|---|---|---|
| AC1 | 59#4：預設值、兩份設定檔的鍵與註解、不吃環境變數、settings.local.env 不收。59#6：不合法的值死掉並列出兩個合法值。探測：local 寫 panes、專案是 subagents，印「略過：DK_WORKERS」，任務仍是 subagents | 過 |
| AC2 | 59#5：旗標蓋過設定、凍結、process 有 `workers <值>`、之後改設定與環境變數都不影響。59#1：缺鍵當 panes。59#7 與探測：`--gate1 --workers` rc 1。61#8、#9：任務途中改設定，兩個方向都不影響。搜過 bin、lib：只有 dk-task-new 建立時寫這個鍵 | 過 |
| AC3 | 59#8。探測：專案設定 subagents 時 stderr 印「佇列任務（含 BOSS 派的）一律用多窗格」；明寫 `--workers subagents` rc 1 | 過 |
| AC4 | (a) 59#9、(b) 59#10、(e) 59#11；(c) 60「AC4c」、(d) 60「AC4d」 | 過 |
| AC5 | 61#1 合併、#2 --abandon、#3 --auto 退回、#4 領導人在 herdr 裡，替身都是零次；#5 PATH 上沒有 herdr。五支查看用的指令在 61 的流程裡都跑。install 是 59#22 | 過 |
| AC6 | 60「AC6」兩條：欄位、檔位、三種覆寫、process 兩行、dk-metrics 讀得到。41 全綠，檔案沒改 | 過 |
| AC7 | 60「AC7」：兩個變數各驗警告與 `model-override`；沒設時不記 | 過 |
| AC8 | 60「AC8」五條：只寫 log、四種拒絕且 log 不增加、state 形狀檢查、兩波同成員只記一次、重派後再記、領導送訊重設。61 另用提示裡印的那一行指令實際回話 | 過 |
| AC9 | 59#21：同 session、換 session、未登記、reviewer 各印什麼。60「AC9」兩條：登記與 --resume。61#1–#3：三條路 `git log --all -p -m` 都找不到 session id，前兩條綁定清光（含 /clear 前的） | 過 |
| AC10 | 60「AC10」：裁定、報告、測試、所有權各一紅，之後全過才關；另一條驗 `--agent` 收一位並提醒 TaskStop。61 兩波都過閘並 commit | 過 |
| AC11 | 見「AC11 對照」；BUG 1 修好後見「複驗」 | 過（第一次不過） |
| AC12 | （第一次的數字，修復後見「複驗」）25「workers AC12」與 42 全綠。各檔 `@test` 實數 22、27、9、11，合計 69，與測試行相符。把小檔放進副本跑 `tools/changelog-release 0.24.0 --tests 9999 --dry-run`：rc 0，條目與測試明細都合成進去。有 feat 與升級說明 | 過 |

### AC11 對照
要求的內容都有寫：怎麼選、差別表、各項限制與原因、run 篇派 qa 的時機與 `rework … qa`。25 的 11 條全綠。逐句對照程式的結果：

| 文件說的 | 對照 | 符合 |
|---|---|---|
| `[DECISION]` 只記錄，`[TASK]`、`[BUG]` 另算新的一輪 | 探測：DECISION 後沒有 `.redispatch`，TASK 後有 | 是 |
| 要兩位就 `--kinds "claude claude"` | 探測：dk-review 與 dk-brief-review 都派出兩位 | 是 |
| dk-watch 只印一句就結束；dk-kind down 可手動登記 | 探測：rc 0、字樣相同 | 是 |
| 雜務、佇列、BOSS、第二位領導、verify 仍需 herdr | 探測：dk-chore、dk-leader 印 not running inside herdr。佇列、BOSS、verify 只讀碼，檢查都在 | 是 |
| dk-ship、dk-session 仍會叫 herdr，失敗就安靜略過 | 讀碼：dk-ship 的 notify、dk-session 的「接著做」與「對話太長」兩處 | 是 |
| reviewer 別名每波從 a 開始；--force 會把半成品一起 commit | 讀碼：別名按「review N」各自算；結波是 `git add -A` | 是 |
| 模型、effort、權限、續傳、/clear 的敘述 | 對 brief「查證結果」，沒有多寫 | 是 |
| README、.dkbo/README 說沒裝 herdr 要拿掉哪些檢查 | 對安裝指令區塊，行數與內容都對；init 篇的十五鍵也數過 | 是 |
| 還沒綁回來時，跑別的 `dk-*` 會看到 `not running inside herdr` | 探測，見 BUG 1 | **否**，已修 |

英文 README 與中文逐句對過：開頭說明、兩種選法、四列差別表、仍需 herdr 的四項、前置需求、指令表、設定鍵、目錄都說同一件事。

### BUG 1（給 backend-docs，`.dkbo/SUBAGENTS.md` 第 73 行；已修，複驗通過）
- 文件：「綁回來之前跑別的 `dk-*` 會看到 `not running inside herdr`」。
- 實際：換成沒綁定的 session，在 herdr 外逐支跑，訊息有兩種，都是 rc 1。
  - `dk: not running inside herdr (HERDR_ENV!=1)`：dk-spawn、dk-msg、dk-wave-close、dk-task-close。
  - `dk: no task bound to this pane; run dk-task-new or dk-resume <task>`：不帶短名的 dk-resume，以及 dk-wave-open、dk-review、dk-review-pack、dk-process、dk-brief-review、dk-brief-check、dk-metrics、dk-timeline、dk-watch。
- 影響：小。多數指令印的是後一句，它提到 pane 又叫人跑 dk-task-new，領導可能誤以為要重開任務。
- 建議：兩句都寫，說明都是還沒綁上，一律跑 `dk-resume <短名>`。`.dkbo/README.md` 疑難排解那句本身沒錯，可以順便補上另一句。
- 重現：子代理任務開好後 `export CLAUDE_CODE_SESSION_ID=別的值`，再跑 `dk-wave-open 1`。

## 複驗（修復輪，只看改過的地方）
AC11 過、AC12 過。跑 25_docs_workers、25_docs_cloudchief、42：47 條全 ok，rc 0。探測在暫存專案做，herdr 替身零次（P1、BUG 1 那支有查）。

| 改過的句子 | 怎麼驗、證據 | 符合 |
|---|---|---|
| BUG 1：兩句錯誤訊息，一律跑 `dk-resume <短名>` | 換 session 後跑 14 支：4 支印 `not running inside herdr`，10 支印 `no task bound to this pane`，都是 rc 1。跑 `dk-resume login` 後 dk-process、dk-timeline rc 0。`.dkbo/README.md` 疑難排解也同步了 | 是 |
| 已交件的人不用重派；`dk-resume` 一樣會印重派 | 四位都交件後換 session：四位都印重派；不理它直接結波 rc 0。照印的重派 dev，結波 rc 1「還沒交件」 | 是 |
| 整枝評議後逐位 `--agent` 收 reviewer，不收會擋 | 沒收時 dk-task-close rc 1「live panes remain」，收完 rc 0 | 是 |
| `[ANSWER]` 走同一條路，只有 `[TASK]`、`[BUG]` 算新的一輪 | ANSWER、DECISION 都不產生 backend 的 `.redispatch`，TASK 會 | 是 |
| `dk-kind down claude` 的後果、猜 5 小時、`up` 解除 | dk-review rc 1、一位都沒派；`dk-spawn --kind claude` rc 1；沒給 `--until` 記成 5 小時後；up 之後 rc 0 | 是 |
| 在 herdr 裡綁 pane，不在才需要 `CLAUDE_CODE_SESSION_ID` | 沒有這個變數：herdr 裡 rc 0，herdr 外 rc 1 並說明原因 | 是 |
| CLOUD.md：一波小任務跑到本機合併（已驗證）；接回、push、PR（未驗證） | 我沒有重跑，「已驗證」是領導實跑的結果，要以 AC13 的步驟表為準。與 SUBAGENTS.md 沒有衝突 | 是（依領導實跑） |
| changes 測試行 +70 | `@test` 實數 22、27、9、12，合計 70。副本先把版本升到 0.24.0，再跑 `tools/changelog-release 0.24.0 --tests 9999 --dry-run`：rc 0，條目與 `subworkers +70` 都在 | 是 |

不擋驗收的兩點：
- 「這種任務等於停住」說得重一點：標了 down 之後，不帶 `--kind` 的 `dk-spawn` 只警告、照派（rc 0）。但審查派不出去，波還是過不了。
- 25 那次輸出用 `^ok` 數只有 46 條，是 stderr 的 getcwd 字樣插進第 20 條同一行；另外重跑兩次都是 47 條 ok。
