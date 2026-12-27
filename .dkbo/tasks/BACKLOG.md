| 日期 | 來源 | 一句描述 | 建議處理 |
|---|---|---|---|
| 2026-09-19 | highfix 波 1 疑慮 | `kinds/agy.sh` 的 `KIND_BLOCK_RE` 沒有資料夾信任詢問的畫面字樣（agy 的 `trustedWorkspaces` 逐路徑精確比對、不繼承上層，新 worktree 第一次跑必問），守望認不出這種卡住 | 下次實跑 agy 員工時把信任詢問的原文抄進 `KIND_BLOCK_RE`，順便決定要不要由 dkbo 代寫全域信任設定（decisions.md 2026-09-19 那條尾巴）；多 repo 任務是 N 個 worktree 各問一次（原 multirepo 結案那條併進來） |
| 2026-09-20 | multirepo 結案（2026-09-24 改寫） | 單 repo 的 `dk-leader --run` 交棒已在真 herdr 實跑三次：2026-09-22 tasktab（主樹仍是 0.10.0，走 `workspace create`）、2026-09-23 ops（0.11.0 起開 tab，`materialize … tab wB:tJ`）與 2026-09-24 testtrust（`materialize … tab wB:tK`）；**多 repo** 的交棒路徑（逐 repo 切 worktree、逐 repo 跑 `DK_SETUP_CMD_<名>`）仍沒在真 herdr 上走過 | 第一個設了 `DK_REPOS` 的專案就是第一次實跑；跑之前先 `dk-resume` 看 `.repos`，交棒失敗時 pane 會留著，`herdr pane read` 看它 |
| 2026-09-20 | multirepo 結案 | `setup.<名>.log`（`DK_SETUP_CMD` 的輸出）落在 `tasks/<t>/` 進任務記憶，一次 `pnpm install` 的輸出就進版控 | 觀察體積；太大就改寫到 `.sessions/` 並加 gitignore，一行的事 |
| 2026-09-23 | ops 整枝評議第三輪 Minor | codex 在重置時間是同一天時可能只印 `try again at 3:15 PM`（不帶日期），目前會落 guess＝現在＋5h；未實測 | 下次 codex 撞額度時收一份真樣本；若屬實，`dk_kind_parse_codex_reset` 補「只有時分」的分支（今天，已過則明天） |

已修好的條目在修掉它的同一個 commit 裡整列刪掉，不留「已修」標記；表頭固定佔前兩行（`dk-resume` 讀 `head -n 2`），說明只能寫在表格之後。
| 2026-12-20 | autofinish 整枝評議 Minor 3 | `dk-task-close --auto` 依 `/` 切 verdict 段，附註含 `/`（如 `a: ok (複看：全套 772/772)`）的乾淨任務會被退回（實測）；修 Minor 1 後附註含 ASCII 冒號（`README.md:109`、`10:21`）也會被當成第二個別名而退回（Minor 8，實測） | 依實跑數據放寬時一起看：改成只在 ` / ` 切段、別名限制成 `^[a-z][0-9]*:`，或 run SKILL 規定 verdict 附註不寫 `/` 與 `file:line` |
| 2026-12-20 | brloop 整枝評議第 2 輪 Minor 1 | 舊制任務（無 round 行）verdict 後補派、未裁定就 `--recheck` 且原成員 dk-msg 送不出時，`dk_brief_members` 的條件 (3) 把補派者當成替補踢出第 1 輪（實測重現：應 `1 5 p1 p2` 印成 `1 2 p1`）；四條件同時成立才會發生 | 舊制任務第一次 `--recheck` 時先補記 `round 1 <舊成員>`，就不必再推斷 |
| 2026-12-20 | metrics 整枝評議 Minor 4／6 | `dk-metrics` 設 `DK_KIND_LOADED=1` 依賴 `lib/review.sh` 的內部守門變數名（改名不壞功能，只會多 source 一次 kinds.sh）；錯誤訊息是英文（與 dk-timeline 一致） | 改 review.sh 守門變數時一起改；錯誤訊息中英統一另案處理 |
| 2026-12-23 | tierstats 整枝評議 Minor 5 | `dk-process`、`dk-metrics` 有變數名直接接全形字（`$hint；`、`$g_timp（`），bash 3.2 某些 locale 可能併進變數名（推測，未驗；倉內既有同樣寫法） | 有 bash 3.2 環境時實測，成立就全倉改 `${var}` |
| 2026-12-23 | minorfix 整枝評議 Minor 2 與疑慮 | `dk-metrics` 在 `dk-timeline` 失敗時會跑它兩次，`--all` 用不到錯誤訊息也多付一次（唯讀，不影響結果）；`testred` 靠字樣判斷，測試指令文字同時含 ` failed (` 與 `, forced)` 而全綠時會誤判成紅 | 下次動 dk-metrics 時順手改 |
| 2026-12-23 | minorfix3 整枝評議 Minor 1 | `dk-watch` 輪詢與訂閱都在對方記 `notified` 之前讀過標記時，會各通知一次審批、各記一行 `blocked`（讀碼推論，未實測） | 比照 `task_block_clear` 用 `mv` 認領通知權 |
| 2026-12-23 | minorfix3 整枝評議 Minor 2 | `dk-spawn` 的 `--report`、`--tier`、`--kind` 放最後又漏了值時 exit 1 而沒有訊息（讀碼推論） | 比照 `--model` 補「要帶值」的錯誤訊息 |
| 2026-12-23 | minorfix3 計畫審查 r2 Minor 1 | `dk-resume` 提示補派 reviewer 時若沒帶 `--kinds <k>`，會照預設清單派，只壞一位時可能多派人 | 先確認現行提示有沒有帶；沒有就取該 agent 最後一條 `model` 行的 kind 補上 |
| 2026-12-24 | autoq 整枝評議 Minor（累積） | `dk-wave-open:31` 比對「 wave-open N 」沒錨定行首，待決題目或原話剛好含這串字時會誤判該波已開過（讀碼） | 比對改成錨定時間戳後的第一個 token |
| 2026-12-24 | autoq 整枝評議 M5 | `dk-queue` 停住的項目後來合併了，舊待決項還留在清單上，多問一題（reviewer 實測，回答無損害） | 對帳轉 `merged` 時一併收掉該項未決的待決項 |
| 2026-12-24 | autoq 複看 N2 | 停住的佇列項被 `grant` 放行後狀態仍是 `stopped`，`dk-queue resume` 不派執行器看著它；再退回或失聯沒人建待決項（reviewer 實測；合併後對帳會轉 `merged`） | 對帳看到停住之後的 `pending-grant` 就轉回 `running`，逾時從放行起算 |
| 2026-12-24 | autoq backend-queue 自我審查 | `lib/review.sh` 的 `dk_brief_tally` 把空行算成一個有效輪；`dk-task-new --auto` 已自己擋掉，共用函式沒修 | awk 加 `NF` 條件並補一條空輸入測試 |
| 2026-12-24 | autoq backend-pending 疑慮 | 沒有 `flock` 的機器上並行 `dk-pending add` 可能撞號（推測，未測） | 先實測；成立就比照沒有 flock 時的其他做法用 `mkdir` 當鎖 |
| 2026-12-24 | shipci Minor 7 | `dk-ship` 監看期間有人直接在 GitHub 合併 PR，領導與人都沒收到通知，任務停在未結案（reviewer 用替身重現） | 監看看到 `MERGED` 時通知領導跑 `dk-ship pr-merge` 補本機這一側 |
| 2026-12-24 | shipci Minor 9 | 佇列任務走 PR 時，合併前佇列可能等到單項逾時而停下；合併後要不要 `dk-queue resume` 沒寫（推測，未實測） | 先實測；成立就讓佇列認得「等 PR」的狀態，並補 run 篇 |
| 2026-12-24 | shipci Minor 11 | 匯出很小的 `COLUMNS` 時 `ps` 截斷命令列，背景監看認不出自己；`dk-queue`、`dk-watch` 同樣寫法（reviewer 用 `COLUMNS=40` 重現） | 三支一起改成 `ps -ww` |
| 2026-12-24 | shipci Minor 12 | `dk-ship` 查 PR 審查只取最後 100 則，更早的要求修改會漏看，`pr-merge` 擋不到（讀碼，未實測） | 翻頁，或超過 100 則時明說看不全並 exit 3 |
| 2026-12-24 | shipci backend-ship 完整測試 | `28_brief_review` 的「brloop AC4b」並跑負載下紅過一次，停在準備步驟的 `dk-brief-check`，重跑 13 次都綠；根因未確認（推測是管線在 pipefail 下偶發 SIGPIPE） | 先讓測試失敗時印出 `dk-brief-check` 的輸出，再到負載下重現 |
| 2026-12-24 | titlerc Minor 4 | `.sessions/title/` 的記錄、自訂名與鎖檔結案後沒有人清，會一直累積（reviewer 讀碼確認，檔案很小） | `dk-task-close` 結案成功後刪該任務的三個檔 |
| 2026-12-24 | clearchore reviewer-a Minor 14 | `dk-chore-close` 最後的真合併失敗但沒有衝突檔時（主樹的 `commit-msg` 鉤子拒絕 `chore: …`）仍報成 `merge conflict`、exit 3、叫員工解衝突，鉤子的錯誤訊息沒印出來；沒有合併、什麼都留著（實測，舊版就有） | 比照 `sync_main`：衝突檔清單是空的就印 git 原訊息、exit 1 |
| 2026-12-24 | clearchore reviewer-a Minor 6 | 恢復 hook 的看板測試都把上限放寬到 20 秒，守望已死、`dk-resume` 要重新叫回守望時的耗時沒有測；超過 1.5 秒只是走退路（只印身分與規範） | 補一條守望已死時的耗時測試；常超時就讓看板先印、守望丟背景叫回 |
| 2026-12-25 | wsrepo 整枝評議 Minor 1 | `.dkbo/README.md` 的 `dk-task-close` exit 3 那一列寫「一個 repo 都還沒合併」；多 repo 上次 exit 4 已合一部分、重跑又撞衝突時不成立（讀碼確認，程式訊息是對的） | 補半句「先前已合的會另外列出」 |
| 2026-12-25 | boss 第 2 輪 Minor 1 | dkbo 就地更新後 `dk-boss stop` 還在收尾（印「做完手上這一輪就退出」）就馬上 `resume`，停止旗標被刪、舊版排程器繼續跑（reviewer 實測） | `resume` 遇到停止旗標還在就等它退出；至少 README 補「等 `status` 顯示沒在跑再 `resume`」 |
| 2026-12-25 | boss 波 1 Minor 3 | 題停在關卡①而產品當下沒建成待決項時，先以題號叫醒 BOSS 一次，補建後又以待決編號叫醒一次（reviewer 實測） | 記下題與待決編號的對應，補建後不再叫醒 |
| 2026-12-25 | boss 波 1 Minor 5 | `dk-boss run <產品> dk-resume <任務>` 會寫產品的 `.sessions/<pane>`；守望死了還會重起並寫 `.task.env`、`process.md`（reviewer 實測），目前只靠文件提醒改用 `dk-status --json` | 帶任務名的 `dk-resume` 從 `run` 的白名單拿掉，或給 `dk-resume` 一個唯讀旗標 |
| 2026-12-25 | boss 波 1 Minor 6 | 產品舊任務多時 `/clear` 後的 BOSS 看板來不及（reviewer 實測單一產品 25 個舊任務 2.03 秒，上限 1.5 秒），退路是叫 BOSS 自己跑 `status` | `dk-status --json` 對已結案的任務走快取或只讀 INDEX |
| 2026-12-25 | boss 波 1 Minor 7 | 放行後領導寫過一行 process 才不見，`--grant-min` 抓不到、名額一直占著（讀碼推論，未實測） | 排程器對 BOSS 派的 `running` 題也查領導在不在，連續幾輪不在就標 `stopped` |
| 2026-12-25 | donelatch 波 1 Minor | `dk-metrics` 不認得 `timeout … late (no kind down)`，這種逾時不計入統計（reviewer 實測） | `dk-metrics` 的逾時樣式補這一種，README 的統計說明一起改 |
| 2026-12-25 | donelatch 波 1 Minor | `dk-spawn`、`dk-wave-close` 不清 `<agent>.late`，同名重派的 reviewer 又掛掉時會少熔斷一次；領導仍收得到 `[TIMEOUT]`（reviewer 模擬實測） | 關 pane 與派工時一併刪 `.late` |
| 2026-12-25 | donelatch 波 1 Minor | `dk-msg` 的 `round_answered` 清 `.late` 那一行沒有測試守著（reviewer 拿掉後測試仍綠） | 補一條：回覆後再逾時不走「未熔斷」 |
| 2026-12-25 | donelatch 波 1 Minor | `dk-watch` 推完「全員完成」用 `marker_add` 記 `delivered`，這個競態沒有測試守著（reviewer 改回 `>>` 後測試仍綠；現在的程式實測是對的） | 補一條：通知領導的當下標記被刪，不得憑空造出 `delivered` |
| 2026-12-26 | prflow 波 1 Minor | `dk-ship sync`：主樹有已 staged 的紀錄且要真合併時 exit 3，誤說「會被覆蓋」（reviewer 實測） | 訊息補一句「或已 staged」 |
| 2026-12-26 | prflow 波 1 Minor | `dk-ship` 的 `fragment_check` 沒查進 `beta` 的 PR 不得改 `.dkbo/VERSION`、`CHANGELOG.md`，註解卻寫規矩同 `tools/pr-policy`；改到時等 CI 才紅（reviewer 讀碼） | 改準註解，或補查這一條 |
| 2026-12-26 | prflow 波 1 Minor | `56_deliver.bats` 有幾處管線接 `grep -q`，違反約束字面；bats 沒開 pipefail 不會誤紅，既有測試也有 82 處（reviewer 讀碼） | 與既有的一起改寫，或把約束寫明只管腳本 |
| 2026-12-26 | prflow 波 1 Minor | `merge_index`：兩邊各自加了一模一樣的 INDEX 列，合完變兩列（reviewer 實測；AC2 字面是撞鍵兩列都留） | 整列完全相同時只留一列 |
| 2026-12-26 | prflow 波 1 Minor | 兩台主機都派過雜務時，`tasks/_chores/messages.log` 兩邊都在檔尾加行，`dk-ship sync` 會衝突停下（reviewer 實測）；這台與雲端並行時會反覆遇到 | 比照 BACKLOG、`decisions.md`，兩邊都只加行時自動合 |
| 2026-12-26 | prflow 波 1 Minor | 交付的 CI 紅時，`dk-ship` 狀態列只寫 `dk-ship ci <sha>`，沒提已建的待決項（reviewer 讀碼） | 交付的那種補「見 dk-pending」 |
| 2026-12-26 | prflow 波 1 Minor | `dk-leader --run` 開工前的 `sync` 只限等鎖 30 秒，`git fetch` 沒有時限，網路半通時會卡到 TCP 逾時（reviewer 讀碼） | 給 fetch 加時限，逾時照樣只警告 |
| 2026-12-26 | prflow 波 1 Minor | 交付監看途中人換了工作分支，通知仍寫舊分支名（reviewer 讀碼） | 通知用實際更新的那條分支 |
| 2026-12-26 | prflow 波 1 Minor | `56_deliver.bats` 的「鎖最多等 30 秒」只查腳本裡有沒有 30 這個數字，上限改壞也不會紅（reviewer 讀碼） | 改成斷言實際傳給 `sync` 的等鎖上限 |
| 2026-12-26 | prflow 波 1 Minor | 「交付停下」的待決項沒收掉時，同類再停只寫 log 不通知；之後交付成功也不會自動收掉（backend-docs 對照實作，領導讀碼確認） | 交付成功時收掉同類題；同類但原因不同時更新題目並通知 |
| 2026-12-26 | prflow 波 1 Minor | `dk-ship sync` 合併紀錄檔衝突的瞬間，若另一個腳本剛好寫 INDEX，那次寫入可能被蓋掉（backend-ship 推論，未實測） | INDEX 的寫入端也拿同一把鎖 |
| 2026-12-26 | lanes 波 1 Minor | `中` 的任務第 1 輪必改 0 之後再加第 2 波或難度 L，`dk-task-new --gate1` 不跑 `dk-brief-check`，照樣放行並凍結 `level 中`（reviewer 實測；舊行為也不跑） | 有 `級別：` 行時 `--gate1` 一律跑一次 `dk-brief-check` |
| 2026-12-26 | lanes 波 1 Minor | 標頭誤寫成半形 `級別:中` 會被當成舊 brief，級別與檢查方法全部不查、不提醒（reviewer 實測） | `dk-brief-check` 看到半形冒號就 WARN |
| 2026-12-26 | lanes 波 1 Minor | 驗收標準內文剛好出現「檢查：」就算有寫檢查方法（reviewer 實測） | 只認契約的 `（檢查：…）` 寫法 |
| 2026-12-26 | lanes 波 1 Minor | `dk-brief-review` 派工後、記 `round` 前被中斷，改過 brief 再跑會覆寫第 1 輪快照，第 2 輪的 diff 少一段（reviewer 刪掉 round 行模擬重現） | 有 `spawned` 而沒有 `round` 時另存一份或提醒 |
| 2026-12-26 | lanes 波 1 Minor | 大改中之後，第 2 輪拿整份重讀切片的人（替補等）沒被要求看「標中對不對」，審完就能收尾（reviewer 用測試替身實測） | `render_recheck` 在有 `級別：` 行時也插那一句 |
| 2026-12-26 | lanes 波 1 Minor | 題目先被 `dk-queue remove`、之後才跑 `dk-task-new`，`.task.env` 不會留佇列記號，被當成人開的任務（reviewer 用測試替身實測；需求檔也沒了，機會小） | `--from` 指向佇列需求檔路徑時也留記號 |
| 2026-12-26 | lanes 波 1 Minor | `brief-review settled` 的交代只寫 `…` 仍算有交代（reviewer 實測） | 去掉標點後是空的就不算 |
| 2026-12-26 | cloudchief 波 1 Minor | brief 任一段的 code block 裡有行首 `## ` 的內容，切片會從那行截斷，圍欄沒關（reviewer 實測；`dk_brief_section` 既有行為） | 讀段落時略過圍欄內的行 |
| 2026-12-26 | verify 實跑 | 結案時填的 `report.md`「時間」段可能混進 `shell-init: error retrieving current directory: getcwd…`（`dk-task-close` 的 `fill_timeline` 把 stderr 一起收；本倉 boss 任務的 report 也有） | 只收 stdout，或先 `cd` 到主樹再呼叫 `dk-timeline` |
| 2026-12-26 | verify 實跑 | 全新安裝的專案，任務記憶 commit 帶進 `.blocked/`（含 `panes.lock`）與 `.panes` 這些執行期檔（`install.sh` 的 `.gitignore` 沒列） | 確認是否有東西需要它們進版控；沒有就加進 `install.sh` 的忽略清單 |
| 2026-12-26 | verify 實跑 | 雲端從 Claude session 裡起 `herdr server`，pane 繼承 `CLAUDE_CODE_SESSION_ID` 等變數，多個員工的逐字紀錄寫進同一個檔；對 `/clear` 恢復與 context 量測的影響未驗 | `CLOUD.md` 起 server 那一步先用 `env -u` 拿掉，實測後寫進去 |
| 2026-12-26 | hubagents 整枝評議 Minor 3、7 | `dk-ws check` 只看產品資料夾與 `$DK_WS`：更上層的 `CLAUDE.md`（總目錄 `~/ws` 時的 `~/CLAUDE.md`）一樣擋住 `AGENTS.md` 卻印「沒有問題」（已重現）；`CLAUDE_CONFIG_DIR` 換掉的使用者層設定也沒認（Claude Code 端未實測） | 人要的話往上查到 `/`；`CLAUDE_CONFIG_DIR` 先實測再認 |
| 2026-12-26 | hubagents qa 疑慮 | 沒有 `HOME` 又沒設 `DK_WS` 時，`dk-ws check` 以 `HOME: unbound variable` 中止（改動前就如此） | 印一行要人設 `DK_WS` 再退出 |
| 2026-12-26 | hubagents 波 1（領導實跑） | `dk-wave-open` 的切片不含 brief 的「做法」與官方規則段，寫在「做法（給成員）」的話成員看不到（領導追加指示時踩到） | 切片帶上「做法」段，或範本註明要寫進全域約束 |
| 2026-12-26 | subworker 波 1 Minor | 拿不到 pane 與 session id 時任務共用 `.sessions/none`，後開的蓋掉前一個綁定（reviewer 實測；結案只清綁本任務的那個） | 子代理任務拿不到 session id 就直接報錯 |
| 2026-12-26 | subworker 波 1 Minor | 已交件的 dev 被 `dk-wave-close --agent` 移出名單後，本波不再記 `dev-done`，叫 qa 的提醒也沒有（reviewer 實測） | 判交齊時把移出的人算進去或排除 |
| 2026-12-26 | subworker 波 1 Minor | `dk-pending`（`dk-ship` 讀碼看是同一個寫法）在子代理任務仍叫 `herdr notification`；沒有 herdr 時 `answer` 記 `undelivered`，`dk-metrics` 送不到會多算（reviewer 實測） | 通知前先看 `dk_subagents` |
| 2026-12-26 | subworker 波 1 Minor | `dk-guard` 把 here-string（`<<<`）當成 heredoc，後面幾行都不檢查：下一行的 `git push` 放行（reviewer 實測；本任務之前就有，兩種模式都一樣） | 分開認 `<<<` 與 `<<`，會改到多窗格的判定，要單獨審 |
| 2026-12-26 | subworker 波 1 Minor | `dk-leader --run` 收半成品時，worktree 資料夾不在就只比登記路徑、不看分支；人自己的 worktree 剛好同路徑又暫時不在時會丟 index（reviewer 實測） | 從 `git worktree list --porcelain` 一起讀 `branch`，不是任務分支就報錯 |
| 2026-12-26 | subworker 波 1 Minor | 依賴鉤子留下的常駐程式會一直拿著 `dk-leader --run` 的鎖（reviewer 實測；訊息已教用 `fuser` 找） | 起鉤子時關掉鎖的 fd，另想辦法判斷鉤子還活著 |
| 2026-12-26 | subworker 波 2 qa | 換 session 後沒先 `dk-resume <短名>` 就跑 `dk-wave-close`，不在 herdr 裡會看到 `not running inside herdr`，沒說要先 `dk-resume`（qa 實測；文件已補） | `dk_require_host` 找不到綁定又在 Claude Code 裡時，多印一句 |
| 2026-12-26 | subworker 整枝評議 | `dk-ws upgrade` 失敗說「已還原」，卻留下斷掉的連結 `.claude/agents/dkbo-worker.md`（reviewer 實測；再升級成功就正常） | 還原時也認 `agents` 的連結 |
| 2026-12-26 | subworker 整枝評議 | 在 herdr 裡開、從 herdr 外結案的子代理任務，`.sessions/<pane id>` 會留著、指向已結案的任務（reviewer 實測） | 結案時清掉所有綁本任務的檔 |
| 2026-12-26 | subworker 整枝評議 | 子代理只帶 `DK_AGENT`、沒帶 `DK_TASK_DIR`，guard 又沒跑時，`dk-resume <短名>` 仍會改掉領導的綁定（reviewer 實測） | 拿掉 `DK_TASK_DIR` 非空的條件，重驗多窗格與雜務員工 |
| 2026-12-26 | subworker 結波（領導實跑） | 雲端機器上基底就紅的測試六條：`12_task_close`「沒有 flock」（rm 保護包裝）、`45_ship`「pushurl 是同一個倉」（git 代理 403）、`26_watch_events`「兩條都收」與 `39_procs` 三條（根因沒查）。每個任務結波都過不了測試閘、只能 `--force`，`--auto` 也必退回 | 查 26、39 的根因；環境做不到的改成 skip 並寫明原因 |
| 2026-12-26 | subworker 結波（領導實跑） | `dk-wave-close` 單線跑整套要一小時，四份並行約 19 分鐘 | `DK_TEST_CMD` 支援並行分片 |
| 2026-12-26 | subworker 波 1、2（領導實跑） | 員工把測試放背景後畫面閒置，`dk-watch` 就推 `[TIMEOUT] 閒置`；本任務 6 次全是誤報 | 判閒置前看 pane 底下還有沒有子行程 |
| 2026-12-26 | subworker 結案（領導實跑） | `dk-task-close --auto` 只要驗收標準那行任何位置出現「【未達成】」就當成未達成；條文裡提到這個標記（例「沒跑成就標【未達成】」）會誤判退回 | 只認行尾的標記，或 `dk-brief-check` 先警告 |
