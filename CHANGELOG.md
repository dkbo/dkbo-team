# Changelog

新條目寫進 `changes/<任務資料夾名>.md`（一個任務一個小檔，規則見 `changes/README.md`），不再往 `## Unreleased` 加；出版時用 `tools/changelog-release <版本> --tests <N>` 合成新版本節。

## 0.25.0 — 2026-12-31

- fix(dk-task-new): 大任務自動過關卡①時，可改範圍寫成資料夾（`src/store/**`）也會看裡面現有的檔名，有危險檔就停下並點名是哪一個；以前只看範圍的字面，寫成資料夾會直接放行。測試、文件與一般資料夾不受影響
- fix(dk-msg): 寫給 `leader` 的先寫進 `messages.log` 再叫醒他，領導在忙就改背景等，寄件人不陪等；以前領導在 turn 裡看 log、寄件人等他閒，兩邊會互等幾分鐘。叫不醒領導時另記一行 `[UNDELIVERED]`，不再回非零
- feat(settings): 效率版的領導與規劃用 opus/medium（原本大任務是 opus/low）；做事 sonnet/medium、審查 opus/medium 不變。特難與極難兩題只換領導實測，修到同一標準後合計：opus/medium 83.5 分、27.5 美元，opus/low 105.4 分、34.7 美元，sonnet/medium 118.5 分、28.0 美元。每種只跑一次，差距大半來自計畫拆一波或兩波，品質看不出差別。
- test(boss): 測試收尾等背景程式停手才刪資料夾，免得 CI 偶爾全部通過卻整檔算紅
- feat(settings): 模型只留兩種配法，`settings.env` 的 `DK_PROFILE` 選一個，不分工作難易、不再用 haiku。`efficient`（效率版，預設）：領導與規劃 opus/medium、做事 sonnet/medium、計畫審查與程式審查與總審 opus/medium；`economy`（經濟版）：全部 sonnet/medium。輕量路線也照它
- 移除（settings）：出廠角色檔的 `tiers:` 三檔、`DK_REVIEW_TIER` 這個設定，總審不再另外拉到 high。文件不再教人選檔位；波次表的難度欄只看份量，不決定模型
- 升級（模型配法）：沒加 `DK_PROFILE` 就是效率版，審查會比以前貴一點，要省就加 `DK_PROFILE="economy"`。角色檔自己留著 `tiers:` 的、`DK_REVIEW_TIER="M"`、`--model` 與 `--effort` 都照舊有效；codex、agy 不受影響
- docs(readme): 中英 README 照現況改寫：開頭講定位與兩種派工方式，安裝與「三種開始方式」移到最前面，skill 表獨立出來；補上怎麼選派工方式、`dk-detect`、`DK_PROFILE` 管不到子代理領導，並說明首頁是 `beta`、正式版要看 `master`
- docs(manual): `dk-ship deliver` 改成已在真的 GitHub 上跑成（自動交付還沒）；`SUBAGENTS.md` 的整枝評議不再寫固定 high
- docs(readme): 看進度的指令改成 `dk-resume <任務>` 與 `dk-queue`；原本寫的 `dk-status` 不帶 `--json` 會直接報錯
- 測試：2254 bats（+9；無小檔測試明細）

## 0.24.0 — 2026-12-29

- chore(settings): `.claude/settings.json` 加上只讀指令的允許清單（計畫檢查、`dk-kind`、`dk-whoami`、看 herdr 員工畫面、查雲端 session 狀態），在本倉開發時少按幾次允許；會寫入、推送、合併的指令照舊要問。
- docs(cloud): 雲端總管可以全自動：人在總管說一次「全自動，CI 全綠就合併」，總管把原話逐字帶給執行 session，核對得上就直接做到合併進收件分支；發正式版、刪除、改權限照舊每次要問。範本補上環境、權限模式與名稱怎麼選（.dkbo/CLOUD.md）。
- docs(cloud): 雲端總管加上省 token 的做法（不反覆查進度、回傳只放結論），setup script 範例多信任 `/dkbo-verify` 的臨時專案路徑（全新機器上是否免詢問尚未驗證）。
- fix(ci): 發正式版時同一份內容的整套測試不再重複跑：`release/*`、`hotfix/*` 分支那次負責跑，到 `master` 的 PR 與合進 `master` 之後查得到同一個 git tree 的紀錄就跳過，`master` 直接發布；PR 在分支那次正在跑時也會跳過，合併前要看分支那次也綠。只認每一份都真的跑完整套且全綠的紀錄，精簡版與被跳過的不算，之後又有失敗也不算；查不到、查詢失敗或內容不同都照跑。判斷在 `tools/ci-dedupe`，流程見 `changes/README.md`。
- fix(ws): 多 repo 產品（`DK_REPOS` 非空）的產品資料夾只用 `AGENTS.md`，`dk-ws init`、`dk-ws upgrade`、`install.sh` 不再建 `CLAUDE.md`；有它時 Claude Code 不讀 `AGENTS.md`，底下 repo 自己的規則會讀不到。單 repo 專案不變。
- feat(ws): `dk-ws check` 對多 repo 產品列出產品資料夾與總目錄裡擋住 `AGENTS.md` 的 `CLAUDE.md`、`.claude/CLAUDE.md`、`CLAUDE.local.md`。
- docs(ws): 寫明版本需求、兩種都讀的使用者層設定、資料夾名有 `-` 時的手動加法（`web_admin=web-admin`）。
- 升級（hubagents）：直接讀 `AGENTS.md` 需要 Claude Code 2.1.277 以上。`dk-ws upgrade` 會移除只有 `@AGENTS.md` 的產品層 `CLAUDE.md`；有其他內容的會提醒你自己併進 `AGENTS.md`。
- feat(workers): 派員工可二選一：多窗格（`panes`，預設，行為不變）或子代理（`subagents`，領導用 Claude Code 的 Agent 工具派員工與審查員，全程不需要 herdr）。`settings.env` 的 `DK_WORKERS` 是專案預設，`dk-task-new --workers panes|subagents` 改單一任務，開了就凍結。
  - 只支援 Claude，要 Claude Code 2.1.292 以上；佇列、BOSS、雜務固定多窗格；沒有守望。限制見 `.dkbo/SUBAGENTS.md`。
  - 子代理任務的交棒（`dk-leader --run`）不開 tab、不換領導；員工訊息一律經領導轉；`dk-status --json` 任務摘要多 `workers`。
  - 子代理的 Bash 另擋只准人或領導做的指令（授權、推送、開任務、派工、結波、結案等）；資料夾沒信任時 guard 不跑。
  - `install.sh` 沒看到 herdr 改成警告後照裝；版本太舊照舊擋。
  - 整套流程的端到端實跑：2026-12-26 用 Claude Code 2.1.358 跑成（單波、一位 dev、沒有 qa 員工）。
- 升級（子代理模式）：更新後重跑 `.dkbo/install.sh`，才有 `.claude/agents/dkbo-worker.md`；沒有 `DK_WORKERS` 這個鍵就是多窗格。
- feat(verify): 新增 `/dkbo-verify` 技能與 `dk-verify`：把 dkbo 全新裝進拋棄式專案，用真的 AI 員工跑完一個小任務，逐步回報哪裡過、哪裡壞，跑完清掉臨時專案與自己開的 workspace。只有人叫才跑（花額度）；claude 第一次在臨時專案要問信任資料夾時停下來交給人，不代按。
- 升級（verify）：更新後重跑 `.dkbo/install.sh`，才找得到 `dkbo-verify` 技能。
- feat(run): 設了 `DK_PR_BASE` 的專案（走 PR 交付），收尾不再在本機跑整套，整套交給 PR 的 CI，本機只跑相關測試；沒設的專案照舊由領導在合併前跑一次。
- test: `tests/run.sh --changed` 對常被提到的檔收窄：`settings.env` 只選讀本倉那一份的測試；README、CHANGELOG、SKILL 與 `.dkbo/` 的說明檔只選文件測試與真的讀它的測試。`bin`、`lib`、`hooks`、`tools` 的腳本照舊提到就選。漏掉的由 CI 整套補上。
- feat(timeline): `dk-timeline` 多一張「花在哪」的表：計畫與審計畫、寫程式、審查來回（含修必改）、等測試與結波、其他、合計；缺紀錄的印 `—`。
- fix(timeline): 沒走 `dk-review` 派審查的波（沒有 `review N spawned` 行）改認 `model N … review` 行，`review N r3:` 這種複看行也算；這類任務的審查時間不再是「—」，dev 時間也不再把返工算進去。
- fix(settings): 本倉的 `DK_RISK_PATHS` 補上 `.dkbo/bin/dk-chore` 與 `.dkbo/lib/light.sh`：輕量路線自己的把關程式不能再用輕量路線改，審查等級一律 heavy。
- fix(settings): 本倉的 `DK_TEST_CMD` 加 `--jobs 4`，本機結波的測試同時跑 4 個檔。
- fix(task-close): 填時間表時 `dk-timeline` 的警告不再混進 `report.md`；失敗時照舊印出原因、不動「## 時間」。
- fix(install): `.gitignore` 補上任務的執行期檔 `.blocked/`、`.panes`、`.panes.tmp`；舊專案重跑 `.dkbo/install.sh` 就會補。
- fix(spawn): `--report`、`--tier`、`--kind`、`--split` 放最後忘了帶值時，講清楚缺什麼並 exit 1，不再靜默離開。
- fix(ci): CI 的整套測試改成分 8 份、每份同時跑機器核心數個測試檔，照 `tests/durations.tsv` 的秒數分配；到 `beta` 的 PR 改跑整套，不再精簡（`--changed` 留給本機用）。
- fix(ci): `tests/run.sh --jobs N`：一個行程一個測試檔，每檔整段印出、最後印彙總；任何一檔當掉、逾時或結果比應跑的少，都以非 0 結束並印 `# 不完整：`（CI 轉成 `::error::`）。不帶 `--jobs` 時照舊。秒數表用 `tests/run.sh --jobs "$(nproc)" --record` 更新。
- fix(ci): 最久的 9 個測試檔各拆成 `NN_x.bats` 與 `NN_x_b.bats`，共用的函式在 `NN_x.bash`；`--changed` 與 `!` 斷言掃描一併涵蓋 `.bash`。
- feat(known-red): 新指令 `dk-known-red`，登記任務開工前就紅的測試。它在任務起點的乾淨 worktree 真的跑一次才登記；之後結波與接主分支時，紅的全在登記裡才放行，多一條、認不出輸出、登記檔被改過都照擋。沒登記的任務行為不變。
  - 放行不算全過：process 記 `tests known-red …`，`report.md` 多一段「## 已知的紅測試」，摘要加「已知紅 K 條」，`dk-status` 的 `tests_ok` 是 `false`；`dk-task-close --auto` 會退回等人。
  - 接過較新的主分支時，另在那個主分支 commit 再跑一次：主分支已經修好、合起來又紅的照擋。
  - 接主分支後紅了、之後才登記的，可以直接重跑 `dk-task-close`，不必先開修復波。
  - 登記時若乾淨 worktree 比任務 worktree 少了被忽略的檔（`.env`、依賴），會警告並記進 process 與 report，因為那可能是假紅；不擋。
  - 限制：只認 bats 的 TAP 輸出與單一條指令、只支援單 repo、不支援雜務。員工不能跑，遇到起點就紅的測試照常交件並在 report 註明。
- feat(chore): 輕量路線 `dk-chore … --light --files "…"`：小的程式改動由 1 位做、1 位審，不寫 brief、不分波。必改 0 而且測試綠才合併，有必改退回同一位修、同一位複看（`--review`、`--fix`）；多窗格與子代理都能用。
  - 碰到 `DK_RISK_PATHS` 就擋下、改走 `/dkbo-plan`，`--allow-risk` 也不放行；開頭、派審查、收尾各查一次。
  - 測試指令只認 `settings.env`（多 repo 是 `DK_TEST_CMD_<名>`）；只寫在 `settings.local.env` 的不算，派不出去。
  - 判成小的程式改動預設走這條；不帶 `--light` 的 `--code` 行為不變，只留給一兩行的雜事或人指定不用審。
- feat(roles): `backend`、`frontend` 的 M 檔改成 `opus/low`；其他角色與 `KIND_DEFAULT_TIERS` 不動。
- docs(run): 修必改、補漏續用原本那位，只有他卡住或上下文快滿才換；員工只跑相關測試，整套由領導在整枝評議後、合併前跑一次（本倉用 `tests/run.sh --jobs 4`）。切片沒寫測試閘時的預設文字也跟著改。
- feat(workers): 補子代理模式的缺口。
  - `dk-review`、`dk-brief-review` 可以用 `--model`、`--effort` 指定審查員。
  - 領導跑 `dk-*` 時，stderr 會提醒哪位子代理超時還沒交件。
  - 查得到已經結束的子代理，關掉時不再要求先停一次；查不出來就當成還在跑。
- docs(cloud): 雲端任務預設用子代理模式，寫明原因與驗證到哪裡，交代範本多一行；本機預設仍是多窗格。
- fix(task-close): 結案填時間表在 macOS 內建這類 awk（original-awk）會中斷；改成各種 awk 都能用的寫法。gawk 沒實測。
- 升級（輕量路線）：更新後重跑 `.dkbo/install.sh` 並開新的 Claude Code session（子代理定義檔多掛一支 hook，舊 session 不一定讀得到）。更新不會蓋掉既有角色檔，要用新的 M 檔就自己把 `roles/backend.md`、`roles/frontend.md` 改成 `opus/low`。
- fix(repo): .gitignore 補上任務執行期檔 3 行（.blocked/、.panes、.panes.tmp），跑 install.sh 不再改到它
- feat(workers): `DK_WORKERS` 與 `--workers` 多一個值 `auto`：在 herdr 裡用多窗格，不在就用子代理。任務與輕量雜務都認，選好就凍結。新安裝的預設改成 `auto`
- feat(workers): 設定寫死 `panes` 又不在 herdr 裡時，錯誤訊息說出兩條出路（`--workers subagents`，或改成 `auto`）
- 升級（既有專案）：`settings.env` 不會被改，照舊用原本的值；要自動選就自己把 `DK_WORKERS` 改成 `"auto"`
- fix(pending): `dk-pending grant` 不收開工時就說過的話（需求原文、佇列的「開始」原話），領導不能拿它替自己放行停下的關卡
- fix(chore): 同一台 herdr 上別的專案正在用的雜務員工編號會跳過，兩個專案同時跑輕量雜務不再撞名
- feat(cloud): 新增 `dk-cloud "<需求>"`，把一件事送到 Claude Code 雲端；預設做到開好 PR，`--auto "<人的原話>"` 才會在 CI 全綠後合併
- feat(ship): `dk-ship deliver` 在只有 `gh api` 能用的主機（Claude Code 雲端）也能開 PR、合併；雲端沒寫 `DK_GH` 時自動用 `api`
- feat(install): `.claude/agents/dkbo-worker.md` 改成跟 skills 一樣提交進版控，雲端不用再寫 setup script
- docs(cloud): `CLOUD.md` 改寫：總管改用 Claude Projects，加上每晚與 issue 標籤自動觸發的設定與提示
- fix(auto): 收 GitHub issue 改用 `gh api`，雲端也能用
- 升級（雲端）：`.gitignore` 有 `.claude/agents/dkbo-worker.md` 的專案要在雲端用的話，拿掉那一行並提交該檔；只在本機用不用改
- feat(kinds): 照 18 次評測換 claude 的預設檔位：一般（M）`sonnet/medium`，難的與領導（L）`opus/low`；S 檔不動。用 `dk-ws upgrade` 更新時，自己改過的角色檔不會被蓋掉，要手動換
- feat(queue): 開始時說過「做到合併」的題目，多波或超過 3 位成員的計畫審過就自動開工；碰到 `DK_GATE1_HOLD`、`DK_RISK_PATHS` 或危險類別的路徑照樣停下
- fix(kind): 額度恢復時間換算剛好跨過整分時差一分鐘（測試因此偶發紅）；現在時間與 epoch 改成同一次取
- fix(dk-ws): 判斷資料夾有沒有寫進 .gitignore 時只認 .gitignore 這個來源；git 被包過的環境（例如雲端 session）不再把 .git/info/exclude 誤當成 .gitignore
- fix(tests): 夾具不再帶進主樹的雜務紀錄（tasks/_chores/），輕量雜務收尾 commit 紀錄後雜務測試不會變紅
- fix(dk-metrics): --all 偶爾中途死掉（退出碼 141）：取時長的 awk 提早離開，讓上游吃到 SIGPIPE；改成讀到底
- fix(cloud): `dk-cloud` 不在互動終端（領導代跑、排程、管線）時不再硬送而失敗，改成存好需求、印一行指令給人貼（exit 4）
- chore(repo): 本倉的 `.claude/agents/dkbo-worker.md` 進版控，雲端開機就有員工定義檔
- fix(queue): 「做到合併回 main」「做到合併進 beta」這類後面帶分支的說法也認得，大任務不再誤停在開工確認
- feat(queue): 自動佇列不再一定要 herdr。不在 herdr 裡、`DK_WORKERS` 是 `auto` 或 `subagents` 時，由說「開始」的那個 Claude Code 對話用子代理一題接一題做：`dk-queue next` 給下一題，`dk-queue watch <短名>` 當逾時鬧鐘，換對話用 `dk-queue resume` 接手
- feat(queue): 退回、逾時停住佇列、等人的跳過、待決清單都跟在 herdr 裡一樣；在 herdr 裡的行為不變。BOSS 仍要 herdr
- fix(pending): 子代理任務的待決項答覆後不再記「送不到領導」，改印出怎麼在目前的對話接著做
- feat(init): `/dkbo-init` 最多問三題（測試指令、低風險題目要不要自動開工與合併、做完合到哪個分支），其餘自動偵測或用預設；新增 `dk-detect`，只看不寫，印出可直接抄進 `settings.env` 的值
- feat(init): 安裝與更新指令改抓 master（最新正式版），不用手改版號，也不再要求在 herdr 裡
- fix(kinds): 沒有 herdr 時偵測不到任何 AI CLI
- 升級（新安裝的預設）：`settings.env` 範本分成「基本」與「進階」兩段；`DK_RC` 預設改成關，要手機遠端再自己開。已有的專案不變
- refactor(ship): 移除一個任務一條 PR 的流程（`dk-ship pr`、`pr-watch`、`pr-findings`、`pr-merge`）；走 PR 一律用收件分支（`DK_PR_BASE`＋`dk-ship deliver`）
- docs: 使用手冊拆成兩份：`.dkbo/README.md` 是快速開始，`.dkbo/MANUAL.md` 是查詢手冊
- docs(boss): BOSS 層標成實驗、暫停擴充；功能不變
- 升級（一任務一 PR 移除）：原本用 `dk-ship pr` 的專案，在 `settings.env` 設 `DK_PR_BASE="<收件分支>"` 改用 `dk-ship deliver`；沒設就照舊本機合併再 `dk-ship push`
- test: 移除只測一任務一 PR 流程的 42 條，新增 1 條確認舊指令會被擋下
- 測試：2245 bats（+334；chore-chiefauto +1：25_docs_cloudchief 1；cidedupe +24：57_ci_dedupe 21、54_shard 3；hubagents +32：14_install 10、48_ws 16、25_docs_hubagents 6；subworker +117：01_common 4、05_task_new 8、06_msg 11、07_spawn 9、08_wave_close 6、09_watch 1、10_resume 7、12_task_close 6、13_leader 17、14_install 4、16_brief_check 2、18_wave_open 3、20_review 2、25_docs_subworker 20、28_brief_review 3、38_status 1、40_guard 11、47_session_hook 1、59_workers_e2e 1；verify +10：58_verify 10；chore-closefast +9：32_timeline 8、54_shard 1；chore-smallfixes +4：07_spawn 1、12_task_close 2、14_install 1；cifast +17：61_run_jobs 15、37_shellcheck 1、54_shard 1；knownred +38：60_known_red 38；lightroute +86：12_task_close 4、20_review 3、25_docs_lightroute 6、25_docs_subworker 1、28_brief_review_b 3、61_light 44、62_subagents_gap 25；chore-auto-workers +4：05_task_new_b 3、61_light 1；chore-benchfix +2：43_pending 1、11_chore_b 1；chore-cloud +5：64_cloud 5、56_deliver 4、25_docs_cloudchief -4；chore-defaults +5：44_queue 5；chore-kind-minute +1：34_kind_down 1；chore-light-closeout +3：36_fixture 1、41_metrics 1、48_ws_b 1；chore-reltest +1：64_cloud 1；chore-session-queue +10：44_queue_session 10；chore-simple-install +6：63_detect 6）

## 0.23.0 — 2026-12-26

- test: 到 `beta` 的 PR 改跑精簡測試（新的 `tests/run.sh --changed <base>`：固定的快速檢查＋跟改動有關的測試檔），合進 `beta` 後只跑 shellcheck 與版本測試就出 pre-release；整套 bats 只在 `release/*`、`hotfix/*`、`master`、到 `master` 的 PR、`v*` tag 跑，也可對開發分支手動執行 `ci`。
- test: CI 的 bats 分成 4 台同時跑（`tests/run.sh --shard I/N`，依測試數分配）；夾具不再複製歷史任務的 `waves/`、`briefs/`、`state/`，挑掉進行中任務也改成一次讀完，每條測試的準備時間不再隨任務數變長。
- fix(spawn): 員工、雜務與領導剛起來時沒收到首段提示而閒著，自動補送一次；停在權限或信任確認、狀態不明時不補送，照舊標 `prompt-failed`。
- fix(wave-close): 報告「### 紅」「### 綠」的證據寫成縮排程式碼區塊（4 格或 tab）也算，不再退回重寫。
- fix(timeline): 每波的 dev 時長算到第一次派審查前的交件；之前把等審查與補件的時間也算成 dev。
- feat(settings): 新增 `.dkbo/settings.local.env`：這台主機專用、不進版控，蓋在 `settings.env` 上面；只當資料讀，只認清單裡的鍵，審查人數、guard、關卡①不能從這裡放寬。沒有這個檔行為不變。
- feat(ship): 新增 `DK_GH`（`auto`／`api`／`off`）與 `DK_PUSH_MAIN`，描述這台主機的 GitHub 能力；經過代理的雲端主機 `gh auth status` 會誤報沒登入，設 `DK_GH="api"` 就能照用 `gh api` 查 CI。
- 升級（hostlocal）：重跑 `install.sh`，它會把 `.dkbo/settings.local.env` 加進 `.gitignore`。測試指令被本機設定換過的任務不會自動合併。
- feat(release): 支援 `x.y.z-beta.N` 試用版：`tools/changelog-release` 收 beta 版號、只印說明不動檔，小檔留到正式版才合成；流程見 `changes/README.md`。
- fix(ws): `dk-ws upgrade`、`check` 比版本時 beta 比同號正式版舊；以前會把裝了 beta 的產品當成已是最新，升不到正式版。
- fix(test): 測試收尾不再殺歷史任務紀錄裡的 PID；以前同號的無關行程會被誤殺，CI 因此偶發 `Terminated`。
- feat(release): 版號與發布改由 GitHub Actions 處理：合進 `beta` 自動出 pre-release，`prepare-release` 產生發布 PR，合進 `master` 自動發布並合回 `beta`；hotfix 走同一條路。流程見 `changes/README.md`。
- test: `21_version` 的 CHANGELOG 首節檢查改成每一版都成立的形狀，不再逐版手寫關鍵字。
- feat(close): 任務紀錄不再把差異包與測試 log（`tasks/<任務>/waves/`）提交進版控，檔案仍留在本機；結案時紀錄裡的家目錄路徑換成 `~`，不再帶出使用者名稱。
- 升級：重跑 `.dkbo/install.sh`，會在 `.gitignore` 補 `.dkbo/tasks/*/waves/`。已經提交過的舊檔不動。
- test: `50_boss` 停止排程器後等行程真的退出再檢查，消掉偶發紅燈。
- fix(watch): 「全員完成」推過之後有人返工（自己改回 `working`，或兩輪守望之間改掉又改回 `done` 並重送 `[DONE]`），他再交件就再推一次；還沒送達的那一則在返工時作廢。
- fix(watch): 排隊的 `[TASK]`／`[BUG]` 在員工寫好 `done` 之後才送達時，他回 `[DONE]`／`[FIXED]` 給 leader 就算這一輪交件，state 不必再改；不再漏推「全員完成」、誤報閒置，也不再把已回覆的 reviewer 判逾時並熔斷 kind。
- fix(watch): 同樣晚到而 reviewer 一直沒回覆時，`[TIMEOUT]` 只請領導核對最後一則指派，不熔斷 kind；畫面真的有額度字樣仍照 `[LIMIT]` 熔斷。
- feat(plan): 流程級別與精簡審查。領導開任務或派雜務前先判小／中／大、一句話講原因，人可以改；小走雜務，中走簡短計畫（不追問、1 波、審 1 輪），大先追問（最多 5 題，回答寫進 `request.md` 的 `## 追問`）再走完整計畫。判斷規則只在 `LEADER.md`「流程級別」
  - `dk-brief-check`：`級別：` 只收 中、大、中（人指定）、大（人指定）；`中` 超過 1 波、3 位成員或有難度 L 就 FAIL（人指定只 WARN）；有 `級別：` 行時每條驗收標準同一行要寫 `（檢查：<方法>）`
  - 計畫審查：第 2 輪只複查改過的地方（每輪存 `briefs/brief.r<N>.md`）；仍有必改時逐條記 `brief-review settled` 就能收尾過關卡①（`中` 至少 1 個有效輪、`大` 至少 2 個，審途中由大改中的也要 2 個；佇列任務含已移出佇列的不收尾）；第 1 輪切片請 reviewer 一併複核級別
  - `dk-task-new --gate1` 把級別記成 process 的 `level` 行；`dk-metrics` 多印流程級別，`--all` 彙總分 中、大、未分級
- 升級（流程級別）：沒有 `級別：` 行的舊任務行為不變。新開的任務 brief 範本帶 `級別：大`，照判出的級別改。「中」已在真的任務上實跑一次，「大」尚未
- feat(review): 審查分級。新增 `dk-tier [N|--task]`，看 diff 判 `small`／`medium`／`heavy`，印等級、理由、行數、程式檔數、危險類別。行數只算程式的增＋刪，測試、文件、`changes/`、`.dkbo/tasks/` 不算；≤130 行且沒碰到危險類別是 small，碰到危險類別、>400 行或 >20 個程式檔是 heavy，其他是 medium。判不出來回非零，呼叫端當 heavy。`--raise medium|heavy "<理由>"` 只能往上調。規則只在 `.dkbo/lib/tier.sh` 一份
- feat(review): `dk-review` 沒指定 `--tier` 就照等級派：small 1 位 M 檔，medium 照設定，heavy 2 位、切片分工不同（一位照驗收標準逐條核對，一位專找漏洞與會壞掉的情況）。指定了就照指定的；只有一波的任務維持 L 檔 high effort
- feat(review): 審查之後只改了 `changes/*.md`、`README*`、`docs/` 的一般文件，`dk-wave-close` 改記 `review-docs`、列出檔名，`dk-task-close --auto` 不再退回。`SKILL.md`、角色、範本這類會影響 AI 的文件、測試、程式，以及混在一起的，照舊記 `review-drift` 退回
- feat(chore): 程式雜務碰到危險類別時 `dk-chore-close` 不合併，pane、worktree、分支都留著，請人改開任務；人明講要放行才用 `--allow-risk "<人的原話>"`，類別與原話寫進雜務檔的關閉行與 INDEX
- feat(metrics): `dk-metrics` 印每波的審查等級；`--all` 多一張「審查等級」表，按等級列任務數、審查抓到的 Important、審後才發現的問題，不到 20 個任務標「樣本不足」，舊任務列「未記錄」
- 升級（審查分級）：settings 多一個鍵 `DK_RISK_PATHS`（專案自己的危險路徑，空白分隔的 glob，預設空）；沒加也能用，只靠通用的危險類別判斷
- fix(run): 員工切片多一段「## 測試閘」，寫明交件前跑哪一條測試指令：brief 有這一段就逐字照抄，沒有就印這台生效的 `DK_TEST_CMD`（含 `settings.local.env` 覆寫，多 repo 逐 repo 一行）。以前切片沒帶，員工可能跑錯測試。
- docs(cloud): 新增 Claude 雲端總管說明（.dkbo/CLOUD.md）
- feat(ship): 長期分支只收 PR 的專案，本機也能從頭做到尾。`settings.env` 設 `DK_PR_BASE="<收件分支>"` 後，任務照舊在本機合併進工作分支，`dk-ship deliver "<人的原話>"` 把工作分支開 PR、等 CI、綠了用 merge commit 合併、拉回來；紅了或卡住進待決清單
  - `dk-ship sync` 只拉不推（`tasks/INDEX.md` 一列一列三方合併）；`dk-leader --run` 切 worktree 之前先跑一次
  - `dk-ship auto-deliver on "<人的原話>"`：長期同意，之後任務與程式雜務結案自動交付；只在這台有效、只限交付到收件分支
  - 推之前查私有字（`settings.local.env` 的 `DK_PRIVATE_WORDS`）、email 與本機絕對路徑，誤判用 `--allow <短 sha>` 放行
  - 走 PR 交付的專案，結案清路徑時專案根也換成 `<專案根>`
  - 尚未在真的 GitHub 上實跑
- feat(test): `tests/run.sh --changed <base>` 把還沒 commit 與未追蹤的檔也算進去；本倉 `DK_TEST_CMD` 改跑 `tests/run.sh --changed origin/beta`
- 升級（PR 交付）：不設 `DK_PR_BASE` 行為不變。要用：在 `settings.env` 自行加 `DK_PR_BASE="<收件分支>"`（更新 dkbo 不會改你的 `settings.env`）、私有字寫進 `settings.local.env` 的 `DK_PRIVATE_WORDS`、`gh auth login`，再開工作分支（`git switch -c host/<名字>`）
- 測試：1911 bats（+262；chore-betaci +4：54_shard 4；chore-fasterci +4：54_shard 4；chore-firstprompt +9：07_spawn 3、08_wave_close 3、11_chore 1、13_leader 1、32_timeline 1；chore-hostlocal +14：52_settings_local 6、08_wave_close 1、11_chore 1、12_task_close 2、45_ship 2、47_session_hook 1、48_ws 1；chore-prerelease +6：36_fixture 1、01_common 1、42_changelog_release 3、48_ws 1；chore-releaseflow +10：53_release_flow 10；chore-slimrecords +4：55_slim_records 4；donelatch +20：06_msg 2、09_watch 18；lanes +73：05_task_new 23、15_brief_lib 2、16_brief_check 10、25_docs_lanes 12、28_brief_review 16、41_metrics 6、44_queue 4；chore-dktier +44：56_tier 23、20_review 9、11_chore 6、41_metrics 3、25_docs_tier 3；cloudchief +19：18_wave_open 9、25_docs_cloudchief 10；prflow +55：56_deliver 46、25_docs_prflow 7、54_shard 2）

## 0.22.0 — 2026-12-25

- feat(kinds): Haiku 5.5（2026-10-07 發布，第一個有 effort 的 Haiku）進 S 檔：frontend、backend 的 S 由 `sonnet/medium` 改 `haiku/medium`，it 的 S 由 `sonnet/medium` 改 `haiku/high`（多步驟終端操作）。`kinds/claude.sh` 的 `KIND_MODEL_EFFORTS` 加上 `haiku:low,medium,high,xhigh,max`；`KIND_DEFAULT_TIERS` 不動。qa、pm、reviewer 是抓錯的關卡，不換；M 檔不用 haiku。依據（註解在 `kinds/claude.sh`）：AA 的 haiku/medium 34 分 $0.05、haiku/high 38 分 $0.08，對 sonnet/medium 41 分 $0.48；FrontierCode medium ≈ high；但 TTFT 13–28s，牆鐘不比 sonnet/medium 快。**沒有實跑數據**，品質出問題退回 `sonnet/medium` 並記 `trial:` 行。
- test: `03_kinds` 的「未知 model」改用 `fable/low`（haiku 現在是合法 model）；`11_chore` 的 frontend S 檔期望值改成 `--model haiku --effort medium`。
- feat(guard): 新增員工 guard。`hooks/dk-guard` 是 PreToolUse hook，讀 stdin 的 JSON、取 `.tool_input.command`，把已知會讓 claude 員工停在權限審批的指令當場拒絕（exit 2，訊息一行、以 `dkbo guard: 已擋下` 開頭並附替代做法）：`git push`、`git reset --hard`、`git clean`、刪分支、`git stash` 與還原整批檔案、`rm -rf`、帶萬用字元或 `$(…)` 的 `rm`、`pnpm deploy`／`pnpm cp`。指令先依 `;`、`&&`、`||`、`|`、`&`、換行切段、去掉 `VAR=值`、`sudo`／`command`／`env`／`time`／`nohup`／`exec`／`timeout` 包裝與 shell 保留字（`if`、`then`、`else`、`elif`、`do`、`while`、`until`、`!`）前綴，只看指令字與參數，引號內的字樣不誤擋；`bash -c`／`sh -c` 遞迴判一層；`$( … )` 與 heredoc 內文（如 `git commit -m "$(cat <<'EOF' … EOF)"`）照 shell 規則走，內文裡不成對的括號與引號不會誤擋。失敗放行（stdin 不是 JSON、沒有 jq 時整個放行；讀不到 `DK_ROOT`／`settings.env` 或 `DK_GUARD_DENY_RE` 不是合法 ERE 時只略過專案自訂樣式）。它是省停頓用的，不是安全邊界，邊界仍是 worktree 與 `dk-wave-close` 的 diff 比對；已知不處理 `xargs rm`、`find -delete`、`eval`、子殼、`{ …; }`。
  - `settings.env` 新鍵 `DK_GUARD_DENY_RE`（預設空字串；一條 ERE，對每一段比對，命中就拒絕）。`hooks/claude-employee.settings.json` 只含一個 matcher `Bash` 的 hook，command 是 `"$DK_ROOT"/hooks/dk-guard`。三個 kinds 檔新增 `kind_guard_args`（claude 回 `--settings <DK_ROOT>/hooks/claude-employee.settings.json`，codex、agy 回空字串；`kind_args` 的輸出一字不變）；`dk-spawn`、`dk-chore` 接上它，`dk-leader` 不接；`dk-chore` 另在 `.sessions/chores/<agent>` 多寫一行 `kind=<kind>`。`install.sh` 的 chmod 涵蓋 `hooks/dk-guard`。
  - 做法改編自 mattpocock/skills 的 `skills/misc/git-guardrails-claude-code`（MIT，copyright Matt Pocock），授權全文在 `hooks/LICENSE-mattpocock-skills`；改了切段比對、擴充清單、拒絕訊息附替代做法、失敗放行。
- feat(watch): `kinds/claude.sh` 新變數 `KIND_BLOCK_GRACE_SEC=150`（codex、agy 不設，視為 0，行為不變）。依據：實跑 5 次審批都在 30 秒到 2 分鐘內自動拒絕，領導 5 次都裁定不重派。`dk-watch` 對寬限 > 0 的 kind，畫面命中審批字樣或 herdr 回 `blocked` 時，第一次只記 `.blocked/<agent>` 標記，不送 `[BLOCKED]`、不跳通知、不記 `blocked`；仍卡著且距第一次 ≥ 寬限秒數才照舊通知一次（herdr 狀態那條路取 `DK_BLOCK_SEC` 與寬限的較大值）。寬限內恢復就刪標記並記 `block self-cleared <agent> <N>s`（任務寫 process，雜務寫 `tasks/_chores/messages.log`）。輪詢、`--events`、`--chores` 三條路一致；雜務的 kind 取自 `.sessions/chores/<agent>` 的 `kind=` 行，舊記錄檔沒有這一行就視為寬限 0。
- docs(protocol): `PROTOCOL.md` 停止條件第二段刪掉過期的 acceptEdits 敘述，改成正面指示：claude 員工的危險指令會被 guard 當場拒絕，收到就照替代做法做、做不到就 ESCALATE、不要換寫法繞過；scratchpad 不用清，worktree 內刪檔用 `rm -r <一個寫明的路徑>`。`skills/run/SKILL.md` 的員工 `[BLOCKED]` 條改寫（推來代表沒自解；`block self-cleared` 不用處理；被 guard 擋下的指令不產生 `[BLOCKED]`）；`.dkbo/README.md` 新增「員工 guard」一節並補 `DK_GUARD_DENY_RE`、`kind_guard_args`、`KIND_BLOCK_GRACE_SEC`；兩份頂層 README 的目錄樹同步。
- test: 新檔 `40_guard`（guard 的放行／拒絕／失敗放行／自訂樣式）；`23_leader_kind` 的 settings 鍵數隨 `DK_GUARD_DENY_RE` 改期望值；`34_kind_down` 把過期的寫死日期（2026-11-11）改成 2030；`03_kinds`、`07_spawn`、`11_chore`、`14_install` 各補 `kind_guard_args`、`--settings`、`kind=`、chmod 的斷言；`09_watch`、`26_watch_events` 補寬限的各條路徑；`25_docs_policy` 補 PROTOCOL、run SKILL、README、CHANGELOG 的斷言。
- 升級：frontend、backend、it 三份角色檔的 S 檔改了，`kinds/claude.sh` 也改了；用 rsync 升級的專案若改過這些角色的 kind 或 tiers，升完要重改回去。**Claude Code 2.1.293 的 `haiku` 別名仍指 Haiku 4.5**：要在使用者層 `settings.json` 的 `env` 設 `ANTHROPIC_DEFAULT_HAIKU_MODEL=claude-haiku-5-5`，否則 S 檔跑的是 4.5；別名更新後即可刪掉。沒有新的 settings 鍵、`.task.env` 鍵、依賴、lib、skill。
- 升級（hooks 與寬限）：新增 settings 鍵 `DK_GUARD_DENY_RE`、新目錄 `hooks/`、新的 kinds 變數 `KIND_BLOCK_GRACE_SEC` 與函式 `kind_guard_args`。用 rsync 升級的專案要確認 `.dkbo/hooks/dk-guard` 有執行權限（`chmod +x`，或重跑 `install.sh`）；改過 `kinds/claude.sh` 的專案升完要重改；舊的 `settings.env` 沒有 `DK_GUARD_DENY_RE` 就當空字串。**hook 與寬限尚未實跑驗證**（本任務內都不會生效）。150 秒只比觀察到的最長倒數多 30 秒，接近上限的倒數仍可能先送出 `[BLOCKED]`。`DK_ROOT` 路徑含空白時 `--settings` 會被切斷，與既有的 `--add-dir` 同一個限制。
- feat(finish): 結案方式在關卡①由人決定並凍結：`等人`（預設，現況）、`自動合併`、`自動合併並關 tab`。人的決定寫在 brief 標頭 `結案方式：` 那一行（`dk-brief-check` 驗三個合法值，舊 brief 沒有這一行視為等人），`dk-task-new <short> --gate1` 凍結成 `.task.env` 的 `DK_FINISH`（`wait`／`merge`／`merge-close`）並另記 process `finish <值>`（`gate1 approved` 那一行不變）；執行領導不得改 `DK_FINISH`。選了自動的任務，領導寫完報告後跑 `dk-task-close --auto`：十個條件（結案方式、非 in-tree 與多 repo、每波審查全 ok、有通過的整枝評議、審查後沒有改動、測試沒紅過也沒被跳過、沒有 `【未達成】`、開工後主分支沒動、無合併衝突、HEAD 是最後一次結波的 commit）全部成立才合併，`merge-close` 另在 `DK_TAB_CLOSE_DELAY` 秒（預設 5）後關任務 tab；不成立的全部列出，stdout 與 process 記 `auto-declined: <原因>`、report 第 2 行寫 `⚠ 未自動合併：<原因>`、exit 6（帶 `--auto` 不回 3），什麼都不合併；自主裁定不擋合併。每一次合併成功（含 in-tree）在 report.md 的 `結果：` 行下加一行 `摘要：<merged 或 in-tree> <sha>・自主裁定 <N> 條・遺留 <M> 條`。`skills/run/SKILL.md`、`skills/plan/SKILL.md`、`.dkbo/README.md`、兩份頂層 README 同步；未達成標記統一為 AC 行尾的 `【未達成】`，整枝評議被取代的 skipped 理由只認 `單波`、`修復波` 兩個開頭。**`--auto` 尚未實跑驗證**，本任務自己的結案方式是等人。
- test: `16_brief_check`、`05_task_new`、`13_leader`、`12_task_close` 補結案方式與 `--auto` 的各條判定、退回、摘要與關 tab；`25_docs_policy` 新增 3 條（run SKILL、plan SKILL、README 與 CHANGELOG 的結案方式字串）。
- 升級（結案方式）：舊 brief 沒有 `結案方式：` 那一行，視為等人，行為與先前相同。`--auto` 刻意從嚴，開工後主分支有別的任務或雜務合併進來就會退回等人；整枝評議的 Important 被判不修時會退回等人；專案沒設 `DK_TEST_CMD`、有純文件波跳過審查、測試曾經紅過、審查後有人改過檔、結波後在 worktree 手動補過 commit 時，一律退回等人，不是功能壞了；`--auto` 尚未實跑驗證。用 rsync 升級的專案沒有新的 settings 鍵、依賴、bin；`.task.env` 新鍵只有 `DK_FINISH`，新環境變數 `DK_TAB_CLOSE_DELAY` 選用。
- feat(brief-review): 計畫審查改成收斂迴圈。審查結論要改、領導改完 brief，就請**同一位** reviewer 續看（`dk-brief-review --recheck`，整份 request 與 brief 重讀），某一輪必改為 0 才放行關卡①；上限 4 個有效輪，到上限仍有必改就停下來把走勢（`必改數走勢：第1輪 4 → 第2輪 0`）給人看，由人三選一：`dk-task-new <short> --gate1 --over-cap "<原話>"` 照現狀開工、`dk-brief-review --recheck --over-cap "<原話>"` 再審一輪、`dk-task-close --abandon`。收斂後仍可 `--recheck` 再審（動到必改等級的內容時，腳本放行）。領導不能提前喊停：`--gate1` 的閘順序是既有三道 → 未結束的一輪 → 收斂 → 結案方式，沒過就擋。新增 process 行 `brief-review round <N> <別名…>`（每輪一條，輪內補派記同 N）與 `brief-review over-cap: <人的原話>`，既有的 `spawned`／`verdict`／`skipped` 與 `gate1 approved` 行格式不變；每位 reviewer 每輪各寫一份報告（第 N 輪 `state/reviewer-<別名>.r<N>.report.md`），必改數以報告結論為準、0 只能來自報告、`skipped` 蓋不過最後一個有效輪的必改。`--recheck` 對 pane 還在的 reviewer 送 `[TASK] 第 N 輪複看`，pane 不在才派同 kind 的替補（`--kinds <k>` 只用在替補）；新範本 `templates/brief-reviewer-recheck.md`；別名池由 p1–p6 擴到 p1–p12。`skills/plan/SKILL.md` 第 5、6 步改寫成迴圈（每輪等該輪全員、晚到者算在它的那一輪、收斂前不關 pane），`.dkbo/README.md` 新增迴圈說明，兩份頂層 README 同步。依據：一次的任務領導改完沒複看就過了關卡①；另一次四輪必改 4 → 4 → 3 → 2，第二輪起抓的是前一輪修法引出的新問題，到上限時第 4 輪的修改沒人看過、只能交人決定；改成續看是為了不必每輪重開 pane、重讀全部材料。
- 升級（計畫審查迴圈）：進行中、已有 `要改` 的 verdict 卻還沒過關卡①的任務，升級後 `--gate1` 會被擋——要改完 brief 後 `dk-brief-review --recheck` 複看到必改為 0，或到上限（4 個有效輪）由人決定。舊制任務第一條 round 行之前都算第 1 輪。沒有新的 settings 鍵、`.task.env` 鍵、依賴、bin、skill；新增範本檔 `templates/brief-reviewer-recheck.md`。**新閘與續看尚未實跑驗證**（本任務自己的計畫審查是領導手動續看的，本任務內不會生效）。
- feat(metrics): 新增唯讀指令 `bin/dk-metrics`，從任務紀錄（process.md、messages.log、新增的 guard.log）算出可重跑的任務統計。`dk-metrics [<任務>]`（引數規則同 `dk-timeline`）依序印 `## 中斷`（九種事件各一列：卡審批、審批自解、額度、逾時熔斷、逾時未熔斷、整波逾時、閒置、守望死、herdr 降級，加「送不到」「guard 擋下」與三大類小計——卡審批、額度、逾時）、`## 計畫審查`（每輪的必改數與別名，加走勢字串，直接呼叫 brloop 在 `lib/review.sh` 的輪計算函式）、`## 波審查`（每波的審查輪數、Important、`review-drift`、測試紅、略過，整枝評議一列，修復波一行）、`## 結案`（結案方式、狀態、自主裁定數、`auto-declined` 原因逐條）、`## 時間`（原樣附 `dk-timeline` 的輸出）。`dk-metrics --all [<dkbo 目錄>…]` 印一任務一列的跨任務總表（24 欄，缺值印 `—`）加 `## 彙總`（事件與三大類加總、退回原因次數、選自動合併與實際自動合併的個數、計畫審查輪數分布、Important 與修復波總數）；引數是別的專案的 `.dkbo/` 路徑時一併列出，「專案」欄取該目錄上一層的資料夾名，路徑不存在就 exit 1 且不印半張表。process.md 一律錨定行首時間欄之後、整行形狀要對上才算，`ruling:`、`note:` 等自由文字行與領導手寫的 `timeout …` 註記不計；耗時不另寫計算，呼叫 `dk-timeline`。不寫任何檔、不叫 herdr、不升版，在 herdr 外也跑得動。依據：先前人工翻 26 個任務的 process.md 才數出卡審批 6、額度約 28、逾時約 47，而 autofinish 的自動合併條件之後要依實跑數據放寬，需要可重跑的數字。
  - `hooks/dk-guard` 每次拒絕（exit 2）之前，若 `DK_TASK_DIR` 是可寫的目錄，就追加一行 `<YYYY-MM-DDTHH:MM> <代理名或 ?> <樣式名>` 到 `$DK_TASK_DIR/guard.log`（只追加、不輪替）；寫失敗一律吞掉，exit code 與 stderr 訊息不變，放行時絕不寫，雜務員工（沒有 `DK_TASK_DIR`）不寫。
  - 說明：`.dkbo/README.md` 新增 `dk-metrics` 一段（兩種用法、事件與三大類定義、修復波與自動合併的近似定義、guard.log、「送不到」會被結構性誤送墊高、計畫審查沿用 brloop 的計法、跨專案用法），兩份頂層 README 的指令表加一列，`skills/run/SKILL.md` 提到它。
- test: 新檔 `41_metrics`（夾具四份＋heredoc 造的錨定與壞資料案例）；`40_guard` 補 guard.log 的各條路徑；`25_docs_policy` 新增 1 條（README 三份、run SKILL、CHANGELOG 的 `dk-metrics` 字串）。
- 升級（metrics）：`guard.log` 只有升級後新派的 claude 員工才會寫（codex、agy 員工沒有 hook），升級前的任務沒有這個檔，「guard 擋下」一律印 `—（無紀錄）`；用 rsync 升級的專案要確認 `bin/dk-metrics` 有執行權限（`chmod +x`，或重跑 `install.sh`）。「送不到」會被結構性誤送墊高（dev 對沒有 qa 的那一波送 `[DONE]` 也記 `[UNDELIVERED]`），修復波與自動合併都是從行文推斷的近似值。沒有新的 settings 鍵、`.task.env` 鍵、依賴、skill。**`dk-metrics` 尚未在下游專案實跑**，guard 的紀錄點在本任務內也不會生效（領導跑的是主樹的腳本）。
- feat(parallel): 多任務並跑的跨任務重疊檢查。`dk-brief-check` 在既有各段之後多一段「並跑」：讀每個進行中任務（含計畫中）的 brief 所有權表，與本 brief 比對，**只 WARN、不擋**。有非熱點重疊每個對方任務一行 `WARN 並跑 <短名>（<計畫中或進行中>）: 與本任務重疊：<本方 glob>↔<對方 glob>`；只撞熱點是一行 `INFO 並跑 …`（不計入 WARN、不影響 `OK`）；讀不到對方所有權表是 `WARN 並跑 <短名>: 讀不到所有權表，無法比對`；沒有任何 `WARN 並跑` 就印 `並跑：可（…）`。判定函式搬進 `lib/ownership.sh` 成為 `dk_glob_overlap G1 G2`，任務內與跨任務共用同一支。
  - `settings.env` 新鍵 `DK_HOTSPOTS`（空白分隔，預設空，只影響並跑檢查的 WARN／INFO 分級）；本倉設為 `CHANGELOG.md README.md README.en.md .dkbo/README.md tests/unit/25_docs_policy.bats`。`tests/helpers.bash` 的 `fixture_copy_dkbo` 改成複製後丟掉夾具裡所有進行中任務的資料夾，夾具不再帶著來源 repo 的進行中任務。
- feat(queue): `dk-task-close` 變成合併佇列。前置檢查過了就取鎖 `$DK_ROOT/.sessions/merge.lock`（`DK_MERGE_LOCK_WAIT` 秒，預設 1800，等不到 exit 1、記 `merge-lock timeout`；沒有 `flock` 就警告、記 `merge-lock unavailable`、無鎖照舊）；主分支在開工後有新的程式變動就先 merge（不 rebase）接進任務分支，記 `main-sync <前> <主> <後>`，再重跑 `DK_TEST_CMD`（log 在 `waves/main-sync.test.log`），綠了才預檢與合併。
  - 退出碼：接入或預檢有真衝突 exit 3（`main-sync conflict: <檔…>`，worktree 還原）；接入後測試紅 exit 7（merge commit 留在任務分支，沒有修復波就重跑只會得到 `main-sync blocked`，`--no-sync` 也繞不過）；帶 `--auto` 一律 exit 6。新旗標 `--no-sync`（只給人手動用，不能與 `--auto`、`--abandon` 併用）。多 repo、in-tree、legacy 任務不接，行為照舊。
  - `--auto` 的條件：⑧ 放寬成「需要接主分支時，接上了且接入後測試綠」（新退回原因 `接主分支有衝突`、`接主分支後測試紅`、`接主分支後沒有測試`）；⑥ 多一條，process 有 `main-sync tests failed` 就退回（`接主分支後測試紅過`，之後開了修復波也一樣）；⑩ 認得接入 commit，從最後一條 `commit <sha> wave <N>` 順著其後的 `main-sync` 行走到的 sha 要是任務分支 HEAD 的前綴。
  - 接入後測試沒跑完就中斷，重跑會先補跑測試再判（`--no-sync` 也不能跳過）；主樹 detached HEAD 時不結案；測試期間主分支又動了，`--auto` 退回、不帶 `--auto` 警告後照常合併。接入衝突手動解完重跑會先補跑測試（最後一次結波之後有 merge commit、卻沒有接入測試結果的都一樣，`--no-sync` 也不能跳過）。
- docs(changelog): CHANGELOG 改成一個任務一個小檔：新條目寫進 `changes/<任務資料夾名>.md`（雜務 `changes/<YYYY-MM-DD>-chore-<slug>.md`），規則見 `changes/README.md`；出版時由 `tools/changelog-release <版本> --tests <N>` 把 `## Unreleased` 節與所有小檔合成一個新版本節。文件測試改放 `tests/unit/25_docs_<任務短名>.bats`，用 `changes_text` 讀自己的條目，出版後不必改。`run`／`plan` SKILL、`.dkbo/README.md`、兩份頂層 README、`PROJECT.md` 同步。
- test: 新檔 `42_changelog_release`（出版合成）、`25_docs_parallel`（本任務文件斷言）；`16_brief_check` 補並跑各情境與夾具不帶進行中任務、`22_ownership` 補 `dk_glob_overlap`、`12_task_close` 補合併佇列與 ⑧⑥⑩ 的新行為（原「退回⑧: 主分支在開工後有新 commit」改期望值）、`23_leader_kind` 的 settings 鍵數 12 → 13、`37_shellcheck` 檔案集合加上 `tools/changelog-release`。
- 升級（並跑）：`settings.env` 新鍵 `DK_HOTSPOTS`，rsync 升級的專案要自己補（不補視為空）；`dk-task-close` 結案會多跑一次完整測試（接主分支後），可能變慢；選了自動合併的任務以前遇到主分支有動就退回，現在會接入、測試後合併；合併佇列與重疊檢查**尚未實跑**。
- feat(metrics): `dk-metrics` 看得出哪個 kind／檔位／模型／effort 的工作第一次交付就過審。單一任務在 `## 時間` 之後多一節 `## 席次`（每一席＝一波裡一位 dev：模型、effort、Important／qa／測試紅／Minor 返工次數、結果是 `通過`、`沒通過`、`待歸屬`、`接手`、`進行中` 或 `—`）；`--all` 在彙總之後多一節 `## 首次通過率`（按 kind／檔位／模型／effort 分列，席次少於 20 標 `樣本不足`）。仍是唯讀、零 token。
- feat(spawn): `dk-spawn` 在 `spawn …` 行之後記一行 `model …`（實際傳給 CLI 的模型與 effort）。返工記到人：`dk-process "rework <波> <成員或 none> important|minor|qa|tests"`（形狀不合 exit 2）；qa 直接送 dev 的 `[BUG]` 由 `dk-msg` 送達後自動記 `qa`，領導送 `[BUG]` 給 dev 時多印一句提醒。
- docs(run): 手記的 `trial:` 行退役，改看 `dk-metrics --all` 的 `## 首次通過率`。run SKILL 寫明返工行何時記、結案前把「待歸屬」補齊；PROTOCOL、`kinds/claude.sh` 註解、三份 README 同步。`KIND_*` 的值不變。
- test: 新檔 `25_docs_tierstats`（文件斷言與記錄端接統計端的端到端測試）；`07_spawn`、`06_msg`、`36_process`、`41_metrics` 補模型行、返工行與兩張表。
- 升級（首次通過率）：不用改設定。升級前的任務沒有 `model` 行，模型與 effort 一律印「未記錄」；領導要改用 `rework` 行記返工。這套記錄與統計**尚未實跑**。
- feat(queue): 新指令 `dk-queue`：需求檔排進佇列，`start "<人的原話>"` 起背景執行器（零 token），一次跑一項、合併了才開下一項，退回、失敗、超時或領導不見就停下整個佇列。
- feat(pending): 新指令 `dk-pending`：要人決定的事集中成編號清單，`answer "1A 3B"` 分送回各任務，授權類只收人的一句原話；`dk-resume` 開頭印待決項數。
- feat(gate1): `dk-task-new --gate1 --auto` 讓佇列任務在低風險時自動過關卡①（預設關閉），任一條件不成立就進待決清單；`dk-leader --queue` 開規劃領導。
- docs(auto): 新 skill `/dkbo-auto`（人說「開始自動修 issue」這類話就用它）；plan、run 篇寫佇列任務與答覆之後的做法，`LEADER.md` 寫授權規則。
- 升級（自動佇列）：
  - `settings.env` 兩個新鍵 `DK_GATE1_AUTO`（預設 `"0"`）與 `DK_GATE1_HOLD`；讀不到時視為 `"0"` 與空，要開自動過關卡①就兩個一起加。
  - 重跑 `.dkbo/install.sh` 才有 `/dkbo-auto` 的 symlink。
  - 尚未實跑：佇列與自動過關卡①只用假 herdr 測過。
- fix(guard): `DK_GUARD_DENY_RE` 是壞的 ERE 時，`dk-guard` 在 bash 5.3 放行不再往 stderr 印 `invalid regular expression`；擋與放行的判斷不變。
- fix(ci): `bats` 步驟紅的時候把失敗的測試名稱印成公開註記（`::error::`，最多 10 條），不必登入就看得到；退出碼照舊。
- fix(ci): 修掉 shellcheck 0.12.0 的 12 條警告。11 條是 `pipefail` 下「管線接 `grep -q`」的競態（`dk-brief-review`、`dk-spawn`、`dk-task-close`、`dk-task-new`、`dk-watch`），改成 here-string，對外行為與訊息不變；`dk-msg` 的 `queue_leave` 是誤報，disable 註解補上 SC2329。CI 的 shellcheck 清單補上 `hooks/dk-guard`、`tools/changelog-release`、`tests/run.sh`。
- test: `37_shellcheck` 新增一條守住 `ci.yml` 的 shellcheck 清單與 `sc_targets` 是同一個集合（沒裝 shellcheck 也跑）；`25_docs_policy` 的全形括號配對斷言改成不受 locale 影響，`LC_ALL=C` 下不再誤紅。
- fix(metrics): 多 repo 結波的測試紅（`<repo> failed (…, forced)`，不限排第幾個）現在算進「測試紅」欄與待歸屬，該席不再印成「通過」。
- fix(metrics): 「guard 擋下」總數與逐樣式次數用同一個條件（guard.log 至少 3 欄的行），總數等於各樣式之和。
- fix(metrics): 「## 時間」節不再混進 `dk-timeline` 成功時的 stderr 警告；失敗時照舊印第一行錯誤。
- fix(msg): 領導送 `[BUG]` 給 `pm`／`pm-*` 不再印返工提醒。
- fix(task-close): 接主分支前找不到最後一次結波的 sha（或 `DK_BASE`）時，錯誤訊息印出那個 sha 與來源。
- docs(run): 換人時先記 `rework` 再 `--handoff`；`dk-task-close` exit 7 的測試紅不記 `rework`。
- docs(readme): 「開發與測試」的 shellcheck 指令補上 `.dkbo/hooks/dk-guard` 與 `tests/run.sh`。
- test: 收緊 `dk-metrics` 的錨定與彙總斷言；README 的 shellcheck 清單納入一致性測試。
- fix(metrics): 多 repo 結波行裡以 `failed` 開頭的 repo 名不再讓全綠的波被算成測試紅。
- fix(watch): 輪詢與訂閱同時清同一個審批標記時 `block self-cleared` 只記一行；標記改用 `mv` 原子認領（不靠 `flock`），也不會再造出首行是 `notified` 的標記。
- fix(brief-review): `--recheck` 派的替補與第 2 輪起的輪內補派，首段提示的報告路徑與切片一致（`.r<N>.report.md`）；`dk-spawn` 新增 `--report <絕對路徑>`。
- fix(resume): `dk-resume` 偵測 herdr 還原後沒有 `DK_AGENT` 環境變數的員工 pane，印出重派指令。
- refactor(brief): 「結案方式：」的取值收進 `lib/brief.sh` 的 `dk_brief_finish`，`dk-brief-check` 與 `dk-task-new --gate1` 共用。
- test: 假 herdr 支援逐 pane 的 `pane process-info` 回應。
- feat(session): `dk-leader` 起的 claude 領導打 `/clear` 之後自動補回進度並接著做；resume 與 compact 只補進度。
- feat(session): 對話長度到 `DK_CTX_WARN`（新鍵，單位 token）時提醒人可以清了。
- feat(chore): 程式雜務合併前先接主分支、跑完整測試，綠了才合併；紅了 exit 7、衝突 exit 3、主樹有會被覆蓋的未 commit 改動 exit 1，什麼都保留（合併成功才關 pane）；只合併測過的那個 commit：已追蹤檔不乾淨、測試期間分支有新 commit、主樹是 detached HEAD 或有做到一半的 git 操作、找不到雜務分支的 worktree 也是 exit 1；新旗標 `--skip-tests "<原因>"` 略過並留痕。
- fix(resume): 對已結案的任務跑 `dk-resume` 只印看板，不再叫回守望、不寫任何檔。
- docs: `.dkbo/README.md` 加「清對話自動恢復」與「雜務測試關卡」兩節，兩份頂層 README、brain 與領導共同規範同步。
- 升級（清對話與雜務）：
  - 雜務關閉會變慢：`--code` 雜務的 `dk-chore-close` 要先跑一次 `DK_SETUP_CMD` 與完整測試；`DK_TEST_CMD` 空的只警告照走。
  - `settings.env` 多 `DK_CTX_WARN` 一個鍵。升級不會改你的 `settings.env`，不補就沒有長度提醒；要提醒就自己加 `DK_CTX_WARN="150000"`。`/clear` 自動恢復不需要任何鍵。
  - 依賴鉤子或測試會改已追蹤檔的專案關不掉程式雜務，要先修鉤子或測試（或用 `--skip-tests`）。
  - `dk-chore-close` 不認得的參數改為 exit 1（原本靜默忽略）。
  - 升級前就在跑的領導沒有掛新 hook，重新起過才有。
  - 尚未實跑：真的 `/clear` 與真的 hook 觸發沒有驗過，只用假 herdr 測過。
- feat(ship): 新指令 `dk-ship`：`push "<人的原話>"` 推主分支並在背景等 CI（零 token），`ci` 查 CI 結果（不知道就回 exit 4，不說成綠或紅），CI 紅了進待決清單，`fix-request` 產修復任務的需求檔。
- docs(auto): `/dkbo-auto` 寫 CI 紅的待決項怎麼接、佇列跑完之後問人一句再推送；`LEADER.md` 的授權段列入推送；三份 README 加 `dk-ship`。
- feat(ship): 選用的 PR 流程（要有登入好的 `gh`）：`dk-ship pr` 開 PR 並在背景等 CI 與審查、`pr-watch` 續等、`pr-findings` 看審查留言、`pr-merge` 憑人的原話合併；`/dkbo-run` 的結案段寫走 PR 的任務怎麼做、審查留言怎麼分流，`LEADER.md` 的授權段列入合併 PR。
- 升級（PR 與 CI）：
  - `gh` 與 `curl` 都是選用，必要依賴與 `settings.env` 的鍵都沒增加；沒有 `gh` 一樣能推送，公開倉用 `curl` 查 CI，私有倉要有登入好的 `gh` 才查得到。
  - 抓取與推送指到不同倉（`pushurl`、`pushInsteadOf`）時 `dk-ship push` 不推（exit 2）；刻意這樣分開的人自己 `git push`。
  - PR 流程尚未實跑：只用替身與本機 bare repo 測過；沒有 `gh` 的專案照原本的方式本機合併後推送。第一次實跑建議開 PR 後先用唯讀的 `dk-ship pr-findings` 確認讀得到審查。
  - `dk-ship ci` 只在本倉唯讀實跑過（走 `curl`、結果是綠的）；推送、背景監看、CI 紅與限流只用本機 bare repo 與替身測過。
- feat(title): 任務 tab 自動顯示「產品・任務・狀態」並隨進度更新，手動改過的 tab 不覆蓋；佇列任務的規劃 tab 一樣會更新；領導的 session 名改成「產品・任務」。
- feat(title): 新指令 `dk-title`：看任務目前的標題、`set` 改給人看的任務名、`auto` 恢復自動。
- feat(rc): 執行領導的 claude 依 `DK_RC` 開 Remote Control，手機上看得到同樣的「產品・任務」；規劃領導、員工、雜務、reviewer 不開。
- docs(title): `.dkbo/README.md` 加「取名與遠端控制」一節，兩份頂層 README 加 `dk-title` 與兩個新鍵；`/dkbo-init` 問產品名與要不要開 RC。
- 升級（取名與 RC）：
  - `settings.env` 多 `DK_PRODUCT`（空＝用資料夾名）與 `DK_RC` 兩個鍵。升級不會改你的 `settings.env`，不補就不開 RC；要開就自己加 `DK_RC="1"`。
  - RC 開著的期間對話內容會存在 Anthropic 伺服器；每台機器第一次要先手動打一次 `/rc` 按過確認，否則 lead 啟動會卡在對話框。
  - 升級前已在跑、tab label 還是 `dk/<短名>` 的任務會被接手、改成新格式。
  - 升級當下已在佇列規劃中的任務，規劃 tab 仍叫 `plan/<短名>`、不會被更新；交棒後的任務 tab 照常。
  - RC 尚未實跑：只用假 CLI 驗過參數；tab 改名只用假 herdr 測過（真 herdr 只唯讀確認過 `tab get`）。
  - 與原構想不同：狀態只顯示在 tab，session 與 RC 標題固定是「產品・任務」。
- feat(ws): 新指令 `dk-ws`，把產品放成 `~/ws/<產品>/<repo>`（根目錄 `DK_WS`）：`init` 建產品、`add` 放 repo（本機資料夾要 `--move` 加人的原話，用搬的）、`list`／`check` 看與查、`upgrade` 一次更新各產品的 dkbo、`remote` 建私有紀錄倉。
- feat(task-close): 多 repo 任務可以 `--auto`：逐 repo 接主分支、任一接過就全部重測、全過才一起合（主 repo 最後）；中途失敗 exit 4 停下，排除原因後重跑接著合。
- feat(ship): 多 repo 專案可以用 `dk-ship push`：一次推整個產品，任一 repo 前置不過就一個都不推；子 repo 先、主 repo 最後，各自等 CI；`ci`、`fix-request` 用 `<名>:<sha>`。
- feat(chore): 多 repo 專案的程式雜務用 `dk-chore --code --repo <名>`，接主分支、測試、合併都在那個 repo。
- docs: `.dkbo/README.md` 加「產品資料夾與多倉」一節，兩份頂層 README、領導共同規範與 init、run、auto、brain 篇同步。
- 升級（產品資料夾與多倉）：
  - 不用改設定，單 repo 專案行為不變；新的環境變數只有 `DK_WS`（預設 `$HOME/ws`）。
  - 多 repo 專案選了自動合併的任務原本一律退回等人，升級後條件全過就會自動合併；不想自動合併就在關卡①選「等人」。
  - 多 repo 任務結案現在會接主分支、重跑各 repo 的測試；缺 `DK_TEST_CMD_<名>` 的 repo 有變更時 `--auto` 會退回。
  - `dk-ws upgrade` 只保留你改過的角色檔；改過的腳本與其他發佈檔會換成新版（舊版在 git）。
  - 多 repo 專案的程式雜務現在一定要帶 `--repo <名>`（沒給就 exit 1），主 repo 也要寫名字。
  - 多 repo 專案原本要自己到各 repo 推，現在 `dk-ship push "<原話>"` 會一次推整個產品。
  - 既有專案不會被搬動；要放進產品資料夾用 `dk-ws init` 再 `dk-ws add … --move "<原話>"`。
  - 尚未在真的多倉產品上實跑：只用暫存目錄、本機 bare 倉與假 herdr／假 gh 測過。
- feat(boss): 新指令 `dk-boss`：一個常駐的 BOSS session 看 `ws` 底下所有產品（`status`、`pending`），一次回待決（`answer`、`grant`、`drop`），收單後照順序派給各產品（`order`、`add`、`go`、`next`、`remove`），全機同時只跑 `BOSS_MAX` 個任務；另有 `start`／`stop`／`resume`、`enroll`／`unenroll`、`run`、`upgrade`。
- feat(boss): 新 skill `/dkbo-boss`；claude 的 BOSS `/clear`、resume、compact 之後自動補回身分、`notes.md` 與看板。
- docs: `.dkbo/README.md` 加「BOSS 層」一節，兩份頂層 README、`ENTRY.md`、`LEADER.md` 與 brain、plan、run、auto 篇同步。
- 升級（BOSS）：
  - 不用 BOSS 的專案行為不變，產品的 `settings.env` 沒有新的鍵。
  - 重跑 `.dkbo/install.sh` 才有 `/dkbo-boss`。
  - BOSS 要從 dkbo 原始碼倉跑 `dk-boss start`，之後用的就是那一份。
  - 產品要你用 `dk-boss enroll` 同意過才會被派工；同意會把該產品的 `DK_GATE1_AUTO` 設成 `"1"` 並 commit。
  - BOSS 預設開 Remote Control（`BOSS_RC="1"`，對話內容會存在 Anthropic 伺服器）。
  - 尚未在真 herdr 上實跑：只用暫存的 `DK_WS`、假 herdr、假 claude 測過。
- 測試：1649 bats（+843；parallel +91：12_task_close 35、16_brief_check 17、22_ownership 8、23_leader_kind 1、25_docs_parallel 9、42_changelog_release 21；tierstats +47：07_spawn 12、06_msg 6、36_process 6、41_metrics 11、25_docs_tierstats 12；autoq +68：44_queue 42、43_pending 16、25_docs_autoq 8、10_resume 2；cifix +3：37_shellcheck 3；cigreen +1：37_shellcheck 1；minorfix +7：41_metrics 4、06_msg 1、12_task_close 1、37_shellcheck 1；minorfix3 +13：26_watch_events 4、10_resume 3、28_brief_review 2、07_spawn 2、41_metrics 1、15_brief_lib 1；clearchore +76：11_chore 38、47_session_hook 22、25_docs_clearchore 10、10_resume 2、23_leader_kind 2、03_kinds 1、14_install 1；shipci +87：45_ship 77、25_docs_shipci 10；titlerc +49：46_title 41、25_docs_titlerc 7、03_kinds 1；wsrepo +118：48_ws 37、49_multirepo_close 33、25_docs_wsrepo 19、11_chore 14、45_ship 13、33_repos 2；boss +88：50_boss 50、51_boss_seat 18、25_docs_boss 14、47_session_hook 5、48_ws 1）

## 0.21.0 — 2026-10-24

- feat(layout): `settings.env` 新鍵 `DK_LAYOUT`，預設 `grid`（原本的切格版面，行為不變）；設成 `tabs` 就不切窗格，一人一個 herdr tab。dev／qa／reviewer 從 tab 2 起各開一個 tab（tab 名＝agent 名，照舊記 `DK_TABS`，`dk-task-close` 照舊收），tab 1 只留領導；pm（`worktree: false`）開在主樹的獨立 tab；`dk-chore` 在領導所在的 workspace 開 `chore-<角色>-N` tab；規劃領導（`dk-leader <short> "<名>"`）開 `plan/<short>` tab；`dk-leader --run` 本來就開 tab，不變。值打錯或留空一律當 `grid`。
  - herdr 0.9.0 實測：tab 裡最後一個 pane 關掉時 tab 會自己消失，所以 `dk-wave-close`、`dk-chore-close`、`--resume` 照舊關 pane 即可，不另外關 tab。
  - `lib/layout.sh`：tabs 模式下 `dk_layout_slot` 每次回 `NEWTAB`，`dk_layout_even` 不 resize（清空的 tab 照樣關）。`lib/common.sh` 新增 `dk_tabs_mode`，`dk_settings` 載入並 export `DK_LAYOUT`；`dk-chore` 改為也讀 settings。
  - tabs 模式下 `dk-spawn --split`、角色檔的 `split:` 不起作用；`dk-brief-check` 不再發「超過 tab 1 格數」的 WARN。
  - **尚未在真 herdr 上整波實跑**，只在 stub 上驗過。
- test: `17_layout` 新增 2 條（tabs 模式的槽位、不 resize 但收空 tab），`07_spawn` 2 條（員工開 tab、pm 開 tab 不記 `DK_TABS`），`11_chore` 1 條，`13_leader` 1 條；`16_brief_check` 格數那條加驗 tabs 模式不警告；`23_leader_kind` 的 settings 鍵數 10 → 11；`21_version` 首節清單換成 0.21.0 的條目。
- 測試：806 bats（+6；`17_layout` 2、`07_spawn` 2、`11_chore` 1、`13_leader` 1）；shellcheck 零警告，並由 `37_shellcheck` 守。
- 升級：新增 settings 鍵 `DK_LAYOUT`；用 rsync 升級的專案若保留舊的 `settings.env`，沒有這個鍵就照 `grid` 跑，要 tabs 模式自己加一行 `DK_LAYOUT="tabs"`。另動 `bin/dk-spawn`、`bin/dk-chore`、`bin/dk-leader`、`bin/dk-brief-check`、`lib/common.sh`、`lib/layout.sh`、`LEADER.md`、`skills/init/SKILL.md`、`templates/seed/settings.seed.env`。沒有新的 `.task.env` 鍵、依賴、lib、skill。

## 0.20.0 — 2026-10-04

- feat(kinds)!: claude 三檔重排，S、M 改用 Sonnet 5.5，L 上限降到 opus/medium。`KIND_DEFAULT_TIERS` 由 `S=opus/low M=opus/medium L=opus/high` 改成 `S=sonnet/medium M=sonnet/high L=opus/medium`。角色檔：pm、frontend、backend、qa、it 的 S 一律 `sonnet/medium`；pm、frontend、backend、qa、reviewer 的 M 由 `opus/medium` 改 `sonnet/high`，it 的 M 由 `opus/low` 改 `sonnet/medium`（推理量也升一階）；pm、frontend、backend、qa、reviewer 的 L 由 `opus/high` 改 `opus/medium`，it 的 L 本來就是 `opus/medium`。領導（`dk-leader` 讀 `KIND_DEFAULT_TIERS` 的 L）與例行波審查（`DK_REVIEW_TIER=L`）因此都變成 opus/medium；reviewer 的 M 與 L 仍解析到不同旗標。依據：2026-09-30 AA 的 S 段 sonnet/medium 41 分 $0.59 6.8s 對 opus/low 42 分 $0.55 20.4s，打平而快三倍；M 段 sonnet/high 47 分 $1.08 對 opus/medium 51 分 $1.34、L 段 opus/medium 51 對 opus/high 54 $1.82 42s，使用者取速度與額度，接受分數差。**沒有實跑數據**：原訂累積兩三筆 `trial:` 行再改，使用者決定先改；品質出問題退回 opus 時照記 `trial:` 留證據。
- feat(review): `dk-review` 新增 `--effort E`，只換 effort、檔位照實記（照傳 `dk-spawn --effort`，process 的 spawn 行尾加 `override-effort <E>`）；不帶值就死，該 kind 不收的 effort 在開 pane 前就死。opus/high 不再是任何檔位的預設，只在兩處拉上去：
  - 整枝評議：`dk-review --task --tier L --effort high`；只有一波的任務，波 1 審查就是整枝評議，照同樣派；修復波代替整枝評議的 `dk-review N --tier L` 也加 `--effort high`。整枝評議是全任務唯一一次看整份 diff，漏掉的問題要到合併後才浮出來。
  - 第二輪換腦袋時原本就是 L 檔：`dk-spawn … --handoff … --tier L --effort high`。L 已是最高檔，不加 effort 就只能換 kind。
  - `skills/run/SKILL.md` 與 `PROTOCOL.md` 照此改寫。
- test: `20_review` 新增 1 條（`--effort` 換值、不帶值與不合法即死且不派人），`--task` 那條改驗 `--effort high` 與 process 紀錄；`07_spawn`、`11_chore`、`13_leader`、`23_leader_kind`、`28_brief_review` 的旗標期望值跟著新檔位改；`21_version` 首節清單換成 0.20.0 的條目。
- 測試：800 bats（+1；`20_review` 1 條）；shellcheck 零警告，並由 `37_shellcheck` 守。
- 升級：六份角色檔的 tiers 都改了，`kinds/claude.sh` 的 `KIND_DEFAULT_TIERS` 也改了。用 rsync 升級的專案若改過角色檔的 kind 或 tiers（例如把某個角色換成 agy），升完要重改回去。另動 `bin/dk-review`、`lib/review.sh`、`skills/run/SKILL.md`、`PROTOCOL.md`。沒有新的 settings 鍵、`.task.env` 鍵、依賴、lib、skill。

## 0.19.0 — 2026-10-03

- feat(procs): 新增 `lib/procs.sh`，收員工留下的 listen 行程。herdr 關 pane 只收前景行程，qa 用 nohup／& 起的 `vite preview` 會一直活著佔埠：下游專案 B 的 5174 被一支 9/25 的行程佔了八天，三個任務（兩個專案）的 brief 都撞上它。判斷「綁在某個 worktree 上」的依據：cwd 在 worktree 裡，或命令列寫著 worktree 路徑或它的 scratchpad 編碼（非英數字元換成 `-`）。只收 listen 中的行程；領導站在主樹，它起的 dev server 不算。listen 清單取自 `ss -ltnpH`，沒有 ss 就用 `lsof`，兩者都沒有就什麼都不做。
  - `dk-wave-close` 關 pane 後收掉綁在本任務 worktree 上的 listen 行程，記 `reap <pid> port <p>`；`--no-worktree` 的任務（worktree 就是主樹）不收。
  - `dk-task-close` 刪 worktree 前同樣收一次，記 `reap <pid> (<worktree>)`。
  - `dk-wave-open`（含 `--refresh`）先收綁在本專案已刪除 worktree 上的孤兒，記 `reap orphan <pid> port <p> (<worktree>)`。明文路徑看 `.worktrees/` 之後第一段是否還在；scratchpad 編碼無法反解，改拿現存的 worktree 逐一編碼比對。接著檢查本波成員在獨佔資源欄宣告的 `port:N`，被佔用就 WARN（印出佔用的 pid、命令列與換埠步驟）並記 `port-busy <port> (<成員>) pid <pid>`，照樣開波。
- feat(kind): kinds-down 多一份帳號層（`${DK_ACCOUNT_DIR:-$XDG_STATE_HOME/dkbo}/kinds-down`，預設 `~/.local/state/dkbo/`）。額度跟著 CLI 登入走：agy 在下游專案 A 撞了額度，下游專案 B 20 分鐘後照樣派 agy reviewer，空等到整波逾時才發現，這是第三次。`dk_kinds_down_set`（`dk-watch` 判熔斷、`dk-kind down` 都走它）同時寫專案層與帳號層，帳號層的任務名欄帶專案名（`<專案>/<任務>`）。`dk_kinds_down_rows` 合併兩層，每個 kind 只留一列、取較晚恢復的，專案層排前面；`dk-kind up` 兩層一起清。`dk-kind status`、`dk-resume`、`dk-status` 的 `kinds_down` 都讀合併後的結果。
- feat(watch): 波次表的型態欄可寫 `待命`，給只修 qa 回報 BUG 的成員用。這種成員要等 qa 驗完才交得了件，算進 dev 聚合的話「dev 全員完成」會拖到 qa 結束才發，領導只能靠整波逾時醒來派審查（下游專案 B 的 tankart 波 3 空等 19 分鐘）。`dk-watch` 的聚合與閒置提醒都跳過待命成員：聚合訊息寫 `（N 位：…；待命 <成員> 不等）`，process 行尾加 ` standby: <成員>`。`dk-wave-close` 的 gate 0 照舊要求它 `status: done`。`lib/brief.sh` 新增 `dk_brief_wave_standby`。
- feat(spawn): `dk-spawn` 新增兩道派工前檢查。
  - 波次表成員手上的切片波號不是開著的那一波（或根本沒有開著的波）就拒絕，並指出該先 `dk-wave-open`。依據：tankart 波 4 開波失敗後，同一行的 dk-spawn 照跑，兩人拿到波 3 的切片。reviewer、計畫審查、雜務員工不吃波次切片，不受影響。
  - 別名寫成 `<角色>-<別名>` 時，去掉重複的角色前綴並提醒。依據：`dk-spawn babylon babylon-hud` 的 state 名變成 `babylon-babylon-hud`，對不上切片。
- feat(brief): `dk-brief-check` 新增三項檢查。
  - qa 這類 group: review 的成員，可改欄可以寫 `—`（腳本與截圖放 scratchpad）；其他成員寫 `—` 照舊 FAIL。
  - 可改欄的 glob 若在 brief 其他地方緊接著被寫成「占位／不得寫入」就 FAIL，並指出行號。依據：所有權閘只看 glob，擋不住照 glob 寫進 worktree 的人，tankart 的 qa 兩次把腳本寫進 `scripts/qa/<任務>/`。
  - 同波 dev 工作量不均時 WARN：同波有 L 也有 S，或檔位不同、AC 數差 1.5 倍以上（且最多的至少 3 條）。工作量看難度欄的檔位，加上「做什麼」與「完成條件」兩欄提到的 AC 編號，範圍展開、重複不計；待命成員不算。另外，同一個角色在同一波拆成兩位，共用契約裡卻沒有它們之間的契約，也 WARN。拿六個已結案任務的 brief 回測，只有實際最快與最慢差 10 分鐘以上的波（13、23、29 分鐘）會提醒（13、23、29 分鐘，另一波是後來該寫成待命的那一波），全是 L 檔的波不吵。
- feat(review): `dk-review-pack` 另寫 `waves/N.diff.sums`，每個變更檔一行，含 repo、檔名與 -U10 diff 的 cksum；`dk-review-pack N --sums` 只印、不寫。`dk-wave-close` 拿最後一份 sums 比對最終 diff：一樣記 `review-covered N`；審查後又改過、新增或還原的檔就列出來，記 `review-drift N: <檔…>`，不擋結波。沒有 sums 的舊差異包不比對。依據：下游專案 A 的 cuteui，reviewer 以為 qa 還在改而跳過 e2e，其實快照就是最終版，結案報告卻寫「沒有未經審查的波」。
- docs: 以下文件同步本版的行為。
  - `skills/run/SKILL.md`：開波時的孤兒收拾與 port-busy、開波失敗就停、待命成員不算進聚合、`review-drift` 怎麼處理；`trial:` 行多記耗時（spawn 到 `[DONE]` 的分鐘數）與 qa 首輪 `[BUG]` 數，試跑的是 qa 本人時改記漏驗條數——返工次數看不出改用 Sonnet 是不是把成本轉給了 qa 與 reviewer，速度也是試 Sonnet 的主要理由之一。
  - `skills/plan/SKILL.md`：qa 寫 `—`、不劃占位 glob、型態 `待命`、排波看最重的那位（拆人或分波的判準）。
  - `roles/qa.md`：腳本放 scratchpad、自己起的 server 交件前要關。
  - `roles/reviewer.md`：差異包裡 qa 的檔照樣審。
  - `templates/brief.md`：型態欄的三種值。
  - `LEADER.md`、`.dkbo/README.md`：帳號層熔斷。
  - 兩份頂層 README 的 `dk-kind` 列。
- test: 為本版的行為補測試。
  - 新增 `tests/unit/39_procs.bats`（6 條，用 `exec -a` 起假的 listen 行程）。
  - `07_spawn` +3、`09_watch` +2、`16_brief_check` +5、`19_review_pack` +3、`34_kind_down` +4。
  - 新增 `tests/stub/ss`：單元測試不得看到開發機上真的 listen 行程。
  - `helpers.bash` 的 `setup_project` 把 `DK_ACCOUNT_DIR` 與 `XDG_STATE_HOME` 指進夾具。
  - `16_brief_check` 的 tab 格數那條改成只斷言格數 WARN，因為同角色拆五位另有新的 WARN。
  - `30_isolation` 的白名單加 `DK_ACCOUNT_DIR`。
  - `21_version` 首節清單換成 0.19.0 的條目。
- 測試：799 bats（+23；`39_procs` 6、`07_spawn` 3、`09_watch` 2、`16_brief_check` 5、`19_review_pack` 3、`34_kind_down` 4）；shellcheck 零警告，並由 `37_shellcheck` 守。
- 升級：多一個 lib（`lib/procs.sh`），`roles/qa.md` 與 `roles/reviewer.md` 各多一句。用 rsync 升級的專案若改過這兩份角色檔，要手動合併。另有一個新環境變數 `DK_ACCOUNT_DIR`，選填，給測試隔離用。沒有新的 settings 鍵、`.task.env` 鍵、依賴、skill。`ss`／`lsof` 兩者都沒有的機器，行程收拾不生效，其餘照舊。

## 0.18.1 — 2026-10-01

- docs(anon): 出貨碼（`bin/`、`lib/`、`kinds/`、`skills/`、`settings.env` 與 seed 範本）、`tests/` 的註解、`decisions.md` 與本檔先前各版的條目，不再寫外部專案的名稱：改成「下游專案 A／B」，任務名裡帶專案名的改成 `sw`，`DK_REPOS` 範例改成 `../api-backend`、`../shared-lib`。事件、數字與根因的描述不變。依據：vendoring `lib/` 的下游 repo 會把這些名字一起帶出去。`.dkbo/tasks/` 的任務紀錄與舊 tag 不動。
- test: `21_version` 首節清單換成 0.18.1 的條目；沒有行為改動。
- 測試：776 bats（+0；只改註解與文件）；shellcheck 零警告，並由 `37_shellcheck` 守。
- 升級：只有註解與文件改字，`roles/` 不受影響；沒有新 settings 鍵、新 `.task.env` 鍵、新依賴、新 lib、新 skill。

## 0.18.0 — 2026-10-01

- feat(spawn): `dk-spawn` 新增 `--model M` 與 `--effort E`，各換角色檔位 spec 的一半，沒給的那半照 `--tier`（`--tier S --model sonnet --effort medium` → sonnet/medium）；與 `--kind` 併用時換的是該 kind 的 `KIND_DEFAULT_TIERS`。模型與 effort 照舊由 `dk_kind_args` 對該 kind 的 `KIND_MODEL_EFFORTS` 驗，不合法在開 pane 前就死；不帶值也死。process 的 spawn 行照實記本來的檔位，尾端加 `override-model <M>`／`override-effort <E>`（`(kind tier)` 格式不變，`dk-watch` 照樣讀得到 kind）；`--handoff` 的 ruling 一併記換成的模型與 effort。依據：Sonnet 5.5 更新後 AA 的 sonnet/medium（41 分、$0.59、總回應 6.8s）與 S 檔的 opus/low（42 分、$0.55、20.4s）打平而快三倍，要能不改角色檔就實跑比較。
- docs(run): run SKILL 派工那一步補 `--model`／`--effort` 用法（`--tier` 永遠填這份工作本來的檔位），並規定試跑別的組合時成員交付後記 `trial: <模型>/<effort> 替 <原 spec> — <成員> 返工 N 次、審查 Important N 條`，累積兩三筆再決定改不改 `KIND_DEFAULT_TIERS`。
- docs(kind): `kinds/claude.sh` 的註解換成 Sonnet 5.5 更新後的 AA 數據（S／M／L 三段的分數、每題成本、總回應時間），舊的 sonnet/low 24 分作廢；`KIND_DEFAULT_TIERS` 不變，S 檔先實跑再換。
- test: `tests/unit/07_spawn.bats` 新增 4 條（`--model`、`--effort` 各一條換值與 process 紀錄、各一條不合法與不帶值即死且不碰 herdr）；`21_version` 首節清單換成 0.18.0 的條目。
- 測試：776 bats（+4；`07_spawn` 4 條）；shellcheck 零警告，並由 `37_shellcheck` 守。
- 升級：只動 `bin/dk-spawn`、`kinds/claude.sh`、`skills/run/SKILL.md`，`roles/` 不受影響；沒有新 settings 鍵、新 `.task.env` 鍵、新依賴、新 lib、新 skill。

## 0.17.0 — 2026-09-25

- feat(status): 新增唯讀指令 `dk-status`，給獨立 repo 的 dkbo-team-dashboard 讀任務記憶，dashboard 不再直接解析 markdown。兩種模式：`dk-status --json` 印 list 文件（`schema_version`、`dkbo_version`、`generated_at`、`kinds_down`、`tasks`；`tasks` 依資料夾名升冪，每筆是任務摘要：狀態、分支、worktree、任務 tab、目前波次、計畫與已關閉的波數、建立／關卡①／結案／最後更新時間、`.panes` 列數與 ruling、`[自主]` ruling、Minor、`[UNDELIVERED]`、`[ESCALATE]` 計數）；`dk-status --json <任務>` 印 detail 文件（`<任務>` 收資料夾名或短名，短名取日期最晚的那個，規則同 `dk-timeline`），在摘要之外加 `repos`、`brief`（目標、驗收標準與勾選、所有權、波次表）、`waves`（每波開波／dev 完成／派審／裁定／關閉時間、測試原文與 `tests_ok`、commits）、`members`（state 各鍵）、`panes`、`rulings`、`events`、`messages` 與 `skipped_lines`。stdout 是單行 JSON（一律由 jq 產生），exit 0／1（找不到任務，stderr `dk: no task '<x>'`）／2（用法錯，stderr `dk-status: 目前只支援 --json（用法：dk-status --json [<任務>]）`）。唯讀：不寫、不建、不刪任何檔，不呼叫 herdr、不看 session 綁定，在 herdr 外（`HERDR_ENV`、`HERDR_PANE_ID` 都 unset）照樣成功；`kinds_down` 只列未過期的列（經 `dk_kinds_down_rows`）。任務目錄缺檔時對應欄位給 `null` 或 `[]`，時間戳不合法的 process／messages 行與解析不出寄件人或類型的 messages 行略過、計進 `skipped_lines`。`schema_version` 是 1，相容規則：只加欄位不升 `schema_version`，改名、刪欄、改型別、改語意才升，消費端遇到不認識的欄位要忽略。不做：用量、逐字稿、herdr 即時狀態、人讀輸出、雜務、所有權對照實際 diff。
- docs(status): 新增 `.dkbo/status-schema.md`，列出 list 與 detail 的每一個鍵（型別、可否為 null、來源檔、一句說明）與相容規則，並寫明 `kinds_down[].until` 是本地時間（跨時區用 `until_epoch`）、messages 內文的換行續行會計進 `skipped_lines.messages`、閘門結果去 `events[]` 的 `wave-close`、`violation`、`unreported`、`review` 找。
- docs(readme): 三份 README 的指令表（`.dkbo/README.md` 是「日常使用」段）各加 `dk-status --json [<任務>]` 一列，`.dkbo/README.md` 另加「給 dashboard 讀的 JSON」一段（兩種用法、不呼叫 herdr、相容規則、指向 `status-schema.md`）。
- test: 新增 `tests/unit/38_status.bats` 守 AC1–AC10（介面與 exit 碼、list／detail 頂層鍵、欄位來源、缺檔容錯、JSON 特殊字元逐字取回、唯讀、schema 文件反向防漂移、list 不逐行叫 jq、三份 README 提到 `dk-status`）；`21_version` 首節清單換成 0.17.0 的條目。
- 測試：772 bats（+16；新增 `38_status` 16 條：AC1 介面兩條、AC2 兩條、AC3、AC4 四條（含 members 依檔名碼點排序）、AC5 兩條（含檔尾沒有換行）、AC6、AC7、AC8、AC9、AC10）；shellcheck 零警告，並由 `37_shellcheck` 守。
- 升級：多一個 bin（`dk-status`）與一份文件（`status-schema.md`），`roles/` 不受影響；沒有新 settings 鍵、新 `.task.env` 鍵、新依賴、新 lib、新 skill。

## 0.16.0 — 2026-09-24

- feat(watch): reviewer 逾時時若 `agent_status` 仍是 `working`，不再熔斷它的 kind（不寫 `DK_KIND_DOWN`、不寫專案層 kinds-down），改推一次 `[TIMEOUT] from dk-watch: <agent> 逾時但仍在工作（未熔斷）`、process 記 `timeout <agent> working (no kind down)`，同一輪只推一次；它不再 working 且仍未交，才走既有的逾時熔斷；`agent_status` 拿不到照舊熔斷。依據：tasktab 整枝評議時 claude L 檔 reviewer 正在寫 report 就被判逾時，codex 與 agy 已先熔斷，一下子三個 kind 全倒。
- feat(watch): dev 與 qa 新增閒置逾時：`agent_status` 為 idle／done、這一輪還沒交、距計時起點超過 `DK_REVIEW_TIMEOUT_MIN` 分鐘，推 `[TIMEOUT] from dk-watch: <agent> 閒置 <N> 分鐘未交（state 不是這一輪的 done）`、process 記 `idle <agent> <N>min`，**永不熔斷 kind**。計時起點 dev 是最後一次送達指派的 epoch（`.panes` 第 3 欄），qa 是它與本波 dev 聚合時間（`.blocked/wave-N.devdone` 新增的 `at=<epoch>` 行）的較晚者，聚合前不計時。`.blocked/<agent>.idle` 記當時的 epoch，同一次指派只推一次，重新指派自動重新武裝。working、blocked 與 reviewer 不走這條。
- feat(kind): `dk-kind down <kind> [--until YYYY-MM-DDTHH:MM] [--note <文字>]`——領導從畫面、CLI 狀態列、前一個任務的 ruling 或人告知確認額度耗盡時手動登記專案層熔斷。`--until` 以本地時間純算術解析（標 exact），沒給就現在＋5 小時（標 guess）；經 `dk_kinds_down_set` 寫一列（agent 寫 `leader`），綁著任務時同時加進 `DK_KIND_DOWN`；process 記 `kind <k> down (leader) until <本地時間>[ (guess)]`，stdout 印 `kind <k> down until <本地時間>[ (guess)]`。未知 kind、格式錯或已過去的時間 exit 2。依據：ops 的 ruling 已寫明 codex 要到 Oct 11 才恢復，但沒有寫入路徑，testtrust 的計畫審查照樣派了 codex 與 agy、各白燒一個 pane。
- feat(review): `dk-review` 與 `dk-brief-review` 可以只補派一位：同一個 label 已有 `<label> spawned` 行時，新 reviewer 的別名跳過最新那一行已列的（別名池擴成 `a`–`f` 與 `p1`–`p6`），新的 spawned 行＝上一行的名單＋這次新派的，`dk-wave-close` 與 `--gate1` 看得到完整名單；不關、不重派已在的 reviewer。別名池用完時的錯誤提示改叫人記 `dk-process "<label> skipped: <理由>"` 收掉這一輪，不再叫人 `dk-wave-close --agent`——關 pane 不會把別名還回來。先前 `--kinds codex` 重跑會命名成 p1，`dk-spawn` 先關同名 pane，等於殺掉正在跑的 claude p1。
- feat(msg): 領導送給員工的 `[TASK]`／`[BUG]`／`[DECISION]`／`[STOP]` 一律背景送：當場返回並印 `dk-msg: 改在背景等 <target> 閒下來再送（結果記在 messages.log），你直接往下做`，背景最多等 30 分鐘（`DK_MSG_TRIES`／`DK_MSG_WAIT_MS` 可覆寫），送達才做 `redispatch`；同一收件者的多則背景訊息以 flock 照送出順序逐則送；最終送不到照舊記 `[UNDELIVERED]`，並另記 process `undelivered <target> [<type>]`（`dk-resume` 印得出）。先前對 working 員工只等 5 分鐘就放棄，multirepo 三則 `[DECISION]`／`[TASK]` 都這樣送不到。
- feat(msg): 重派已交付的 dev 會重新聚合：`redispatch` 的對象是 group=dev 且波次開著時，刪掉他本波的交付 latch（`.blocked/wave-N.<state 名>.done`）與聚合標記 `wave-N.devdone`，並把 `.blocked/<agent>.spawn` 改寫成此刻 state 的 cksum——他改寫 state 為 done 才會再推聚合，不會被上一輪的 done 誤推。送達時對方 state 已是 `status: done` 的 dev，訊息尾端附 `（你已交付過：做完先改寫 state 再回 [FIXED]）`。背景送達時改寫 `.panes` 第 3 欄，與 `dk-spawn`（刪舊列、append）和 `dk-wave-close`（`--agent`、收波清空）共用同一把 `.blocked/panes.lock`（隨 `.blocked/` 在結案時刪掉，不進任務記憶），不會互相蓋掉對方剛寫的列。
- feat(process): `dk-process` 拒收以 `minor ` 或 `minor:` 開頭但不合 `DK_MINOR_RE` 本文的行（如 `minor task: …`），exit 2，stderr 印 `dk-process: minor 行格式不符（要 "minor: …" 或 "minor <波號>: …"），整枝評議讀不到這種行`；其他行照收。先前這種行照收不警告，整枝評議的累積 Minor 表靜默漏掉它。
- feat(brief): `dk-brief-check` 新增無主測試檔 WARN：可改欄裡不含萬用字元、不是 `.md` 的路徑，取檔名在 `git ls-files` 的測試檔裡找，命中的測試檔不在任何人的可改欄就印 `WARN 所有權: <測試檔> 引用了 <檔名>…，但沒人擁有它（改行為時斷言舊行為的測試會紅）`；只 WARN 不 FAIL。multirepo 因此升報過三次。
- feat(brief): `dk-wave-open` 切片的波次表列與所有權列改用看得懂 `\|` 跳脫的共用切法（`lib/brief.sh`），「做什麼」欄寫 `a\|b` 不再少一欄；`dk-brief-check` 加欄數閘：所有權表每列 3 或 4 欄、波次表每列 7 欄（跳脫的 `\|` 不算分隔），否則 FAIL 並指出哪一列。所有權重疊檢查（`all_globs`）也改用同一套切法，可改欄含 `\|` 時不再切斷 glob 而漏判或誤判重疊。
- feat(brief): 共用契約的擁有者、消費者欄可寫 `<成員>@波<N>`（單一成員跨多波時「波 1 產出、波 3 消費」）；`dk-brief-check` 驗成員存在、波號存在、該成員在第 N 波有列。不帶 `@` 與 `—` 行為不變，`templates/brief.md` 的說明句同步。
- feat(brief): 員工切片的「## 倉庫」段多一句：編輯一律用上面的 worktree 路徑，`$DK_ROOT` 指向主樹的 `.dkbo/`、只拿來跑 bin。ops 波 1 的 S 檔員工拿 `$DK_ROOT/…` 當編輯路徑，把 10 個檔寫進主樹。
- feat(leader)!: `dk-leader <short> --run` 的任務 tab 改開在**你叫 `/dkbo-run` 當下所在的 workspace**：`HERDR_WORKSPACE_ID` 非空就用它，空才退回 `.task.env` 的 `DK_WORKSPACE`；兩者不同時回寫 `DK_WORKSPACE` 為當下值、process 記 `workspace <舊> → <新>（--run 開在當下所在的 workspace）` 並印一行提示。語意反轉（0.11.0 起是計畫那一刻記下的 workspace）：人在 A 計畫、幾天後從 B 叫 run，tab 先前會開在 A，眼前的 B 什麼都沒有。人拍板選「開在你當下所在的」。
- feat(wave): state 行數上限改成 `touched:` 清單項以外 ≤20 行——`dk-wave-close` 的 `state too long` 警告不再計入 `touched:` 之後以 `  - ` 開頭的連續行，員工首段提示同步。一波動 24 個檔的成員先前寫不進 20 行。
- fix(repos): 多 repo 模式下 `dk_glob_check` 驗 `<名>:` 前綴時用 `printf … | grep -qx`，grep 命中就退出、printf 偶爾還沒寫完就吃 SIGPIPE，呼叫端開著 pipefail 時整條管線非零——合法的 repo 名被 `dk-brief-check` 判成「未知的 repo 名字」（直呼 3000 次約 20 次）。改成 here-string；`dk-brief-check`、`dk-wave-close`、`dk-wave-open` 裡同類寫法一併改掉。
- fix(wave): `dk-wave-close` 檢查裁定行有沒有交代每位 reviewer 時改成詞界比對（別名前面要是行首或空白），`note:`、`if:` 不再冒充 `e:`、`f:` 的交代而讓閘靜默放行。
- docs(protocol): `PROTOCOL.md` 測試規則補取紅做法：一律 cp 到獨立目錄或 `git archive <base>` 解到暫存目錄，不在共用 worktree 用 `git stash`／`git checkout -- <檔>`（ops 波 4 夥伴並跑的測試讀到舊碼假紅兩次，stash 堆疊也跨 worktree 共用），`templates/report-employee.md` 的「### 紅」同義一句；雜務段重複的 `dk-msg leader "[DONE] <一句結果>"` 收成一次；state 段改寫成新的行數規則。
- docs(leader): `LEADER.md` 新增「額度」段：派 reviewer 或員工前先 `dk-kind`；任何來源確認某 kind 額度耗盡，當下 `dk-kind down <k> [--until …]`，不能只寫在 ruling 裡。run SKILL 的故障段改寫 reviewer `[TIMEOUT]` 那條（仍在工作的不關 pane、照常等；熔斷版才關並補派）、新增 dev／qa 閒置逾時的處理（先看 messages.log 有沒有它在等的 `[DECISION]`／`[UNDELIVERED]`，再補送或 `--resume`；交接波等夥伴 `[DONE]` 時觸發是預期內），補派 reviewer 直接再跑 `dk-review --kinds <k>`、失敗那位寫 `<別名>: skipped (<理由>)`，領導訊息已是背景送；plan SKILL 的計畫審查補派同理（`dk-brief-review --kinds <k>`）。
- docs(readme): 三份 README 的 `dk-kind` 補 `down`、`dk-task-close` 補「任務 tab 不自動關（最後一行印 `herdr tab close <id>`）」，`dk-watch` 與疑難排解的 `[TIMEOUT]` 說明補兩種新訊息；三份 README、`LEADER.md`、`PROJECT.md`、run SKILL 與 `tests/integration/README.md` 的 tab 位置說法改成「你叫 `/dkbo-run` 當下所在的 workspace」。`tasks/BACKLOG.md` 刪掉本版收掉的 17 列（A–C 類）。
- feat(watch): 守望程序死了會留遺言、也有人把它叫回來。`dk-watch` 的三種背景啟動（`--ensure` 的輪詢、`--events`、`--chores`）有 `setsid` 就用 `setsid` 起（不用 `setsid -f`，記下的 pid 仍是 dk-watch 本身），沒有照舊 `nohup`；stdout／stderr 不再丟 `/dev/null`，改追加到 `.sessions/<任務目錄名>.watch.log`（雜務 `.sessions/chores.watch.log`），每隻背景行程寫 `<時間> start <poll|events|chores> pid <pid>`、結束寫 `exit … rc=<rc>`、收到訊號寫 `signal <SIG> …`（HUP 記完繼續跑，INT／TERM 記完結束）。`--ensure` 發現記錄的 pid 已死時，在 `watch restarted`／`events started` 之前先記 process `watch died: <poll|events> pid <舊 pid> last: <log 裡該 pid 的最後一行或 no log>`（pid 比對看詞界）；整段以 flock 串行化（`.sessions/<任務目錄名>.watch.lock`），並行呼叫不會起兩隻。`dk-msg` 綁著任務時每個寫進 messages.log 的出口（含 dev 對 leader 的 `[DONE]` 只落盤那條）之後都跑一次 `dk-watch --ensure`（`DK_NO_WATCH` 設了不跑；`.panes` 已不在＝任務已結案時也不跑，背景送晚到的那一份不會對已 commit 的任務目錄記 `watch died`、改 `.task.env`）。`dk-task-new` 起第一對守望也改走 `--ensure`，任務從建立起就是 setsid 與 watch.log 的守望，不再是沒保護的舊起法撐到第一次死亡。依據：testtrust 波 1 兩隻守望靜默死亡，backend 的 `[DONE]` 沒觸發聚合，任務空轉 53 分鐘，死因至今不明。
- fix(wave-close): gate c 交給 `DK_TEST_CMD`／`DK_TEST_CMD_<名>` 的環境除了 `DK_*` 也剝掉所有 `HERDR_*`（同一個 `clean` 陣列）；`HERDR_PANE_ID` 等繼承值會讓專案測試以為自己在領導的 pane 裡，打到真 herdr。`PATH`、`HOME` 等照舊。
- fix(ownership): `lib/ownership.sh` 的 `dk_owned` 只讀 `## 檔案所有權` 段、用 `lib/brief.sh` 看得懂 `\|` 跳脫的切法，不再對整份 brief 裸 `awk -F'|'`——可改欄含 `\|` 時不再錯位，別段表格第一格剛好等於成員名也不會被誤判成擁有；`dk-spawn` 的 `first_glob` 與 `dk-brief-check` 取波次成員的兩處同樣改用跳脫感知切欄（後者只為一致，舊碼本來不受影響）。
- test: shellcheck 進測試套件——新增 `tests/unit/37_shellcheck.bats`，對全域約束的檔案集合（`.dkbo/bin/* .dkbo/lib/*.sh .dkbo/install.sh .dkbo/kinds/*.sh tests/run.sh`）跑 shellcheck、零警告才過，沒裝就 skip，並對含 SC2086 的暫存腳本自我驗證不是空轉；`tests/run.sh` 不改。測試夾具不再帶進主樹的進行中任務：`tests/helpers.bash` 抽出 `fixture_copy_dkbo`，照舊 `cp -r` 並清 `.sessions/`，來源是 git 倉時再刪掉 `.dkbo/tasks/` 下未追蹤的項目、把與 HEAD 不同的追蹤檔（INDEX、decisions 等）還原成 HEAD 版（只用 plumbing，不搶 `.git/index.lock`）；worktree 未 commit 的 `.dkbo/` 改動照樣進夾具，`tasks/` 底下的除外。`11_chore` 補 `dk-chore-close` 記錄檔遺失且模板沒有 `branch:` 行時把空 branch 當成 `-` 的那道守衛。
- docs(run): run SKILL「每次醒來先做」第 1 條的 watcher 句補上 `dk-msg`（員工送 `[DONE]` 時）也會就地重啟、死因看 `.sessions/<任務>.watch.log`、process 記 `watch died`；`PROJECT.md` 的測試指令改說 shellcheck 由 37 守，目錄慣例補夾具丟掉主樹任務資料夾；`tasks/BACKLOG.md` 再刪本任務收掉的 6 列。
- 測試：756 bats（+100；`09_watch` 逾時不熔斷與閒置逾時、`34_kind_down` 的 `dk-kind down`、`20_review`／`28_brief_review` 補派命名、`06_msg` 背景送與重派、新增 `36_process` 的 minor 行格式、`16`／`15`／`18` 的 brief 工具、`13_leader` 的 workspace、`08_wave_close` 的 state 行數、等 `.panes` 鎖與裁定行詞界、`07_spawn` 等鎖、`25_docs_policy` 的 Important4 改守新語意並補 AC14–AC16 三條、`21_version` 首節斷言；守望與測試可信度 +32：新增 `37_shellcheck` 3 條（零警告、檔案集合涵蓋、SC2086 自我驗證）、`09_watch` +10 與 `26_watch_events` +3（setsid 與 pid、watch.log 的 start／signal／exit、`watch died` 詞界、`--ensure` 並行只起一隻）、`06_msg` +5（`[DONE]` 只落盤、`[QUESTION]` 送達與 `[UNDELIVERED]` 出口都叫回守望、`DK_NO_WATCH`、結案後不叫回）、`05_task_new` +1（第一對守望走 `--ensure`）、`08_wave_close` +2（gate c 單／多 repo 剝 `HERDR_*`）、`22_ownership` +2 與 `07_spawn`、`16_brief_check` 各 +1（`\|` 跳脫與別段誘餌）、`36_fixture` +3（`fixture_copy_dkbo` 髒主樹、非 git 來源）、`11_chore` +1（空 branch 守衛））；shellcheck 零警告，並由 `37_shellcheck` 守。
- 升級：`roles/` 不受影響；沒有新 settings 鍵、新 `.task.env` 鍵、新依賴、新 skill、新 bin（`dk-kind down` 是既有 `dk-kind` 的子指令）。`--run` 的 tab 位置語意反轉：要開在計畫時的 workspace，就回那個 workspace 叫 `/dkbo-run`。

## 0.15.0 — 2026-09-23

- feat(run)!: `/dkbo-run` 開跑後不停下來等人（取消關卡②）。`skills/run/SKILL.md` 新增「不停車」段：選擇題、規格缺口、reviewer 意見矛盾、修法取捨、要超過某個上限，一律由領導自己裁定——選若錯代價最小、最容易回退的那個，記 `ruling: [自主] <決定> — <原因> — <若錯代價>`，不用 AskUserQuestion。只剩四種會停：關卡③（合併）、不可逆或破壞性的操作、影響 worktree 以外的動作、brief 壞到每一條路都只能猜（最後一種寫進遺留段、停在關卡③）。依據：下游專案 A 的 autofold 在執行中途問人的 4 題，人 4 題都選推薦項，每題等 1–13 分；人在睡覺時一題就停一整晚。規則參考 superpowers 6.4.1 `subagent-driven-development` 的「Rulings, not stalls」。人自己打字插話仍然照做。
- feat(run): 新增「熔斷器」段取代三處升關卡②（同一 bug 換過腦袋仍沒好、wave-close 測試連兩次失敗、整枝評議的修復輪用完）：停止派人，逐條判——reviewer 判錯或有爭議就 park、真的但後面沒有工作依賴它就 park 並把驗收項標未達成、真的且後面依賴它就選最小改法寫進下一波。整枝評議挑出的 Important 一次全部寫進同一個修復波，修完還有就走熔斷器，不開第二個修復波。
- feat(run): 員工 `[BLOCKED]`（卡在權限審批）不再「告知人去按」：reviewer 交給既有的 `[TIMEOUT]`；dev／qa 由領導看畫面、記 ruling、`dk-spawn --resume` 重派並叫它改用不需要審批的做法，卡第二次換 kind，再卡就 park。
- feat(run): 視覺變更不再等人看畫面才跑整枝評議；qa 每波在 report 附截圖（必要時錄影）並逐條對應 AC，人在關卡③一起看。人剛好在場時，dev 全員完成那一刻告訴他 dev server 網址，追加需求用 `--refresh` 併進本波（headermerge、autofold 的波 2 都是結波後人才看畫面開出來的）。
- feat(report): `templates/report.md` 新增「自主裁定（待你複核）」段，列出 `grep -F ' ruling: [自主]' process.md` 的每一條，照順序、一條不漏、附若錯代價；`LEADER.md` 的裁定段、三份 README 的流程說明同步。
- fix(msg): dev 送給 qa（`.panes` 的 review 組）的 `[DONE]` 改在背景送——`dk-msg` 當場返回，背景那一份照舊等對方閒下來、重試、記 log。前景等忙碌中的 qa 會把 dev 的 pane 卡住：下游專案 A 實測 autofold 22／13 分、下游專案 B 30 分、headermerge 12 分，而 qa 本來就看 dev 的 state 開工。dev 送 dev 的 `[DONE]` 照常前景送。`roles/qa.md` 補「已在測就不必因晚到的 `[DONE]` 重跑」。
- feat(spawn): 員工與雜務員工啟動時帶 CLI session 名（claude 的 `--name <任務>-<角色>`，同領導的 `dk/<short>`），pane 上看得出是哪位角色；codex、agy 沒有對應旗標，不帶。
- test: 否定斷言改成在 bats 下有效的寫法——`tests/` 的 76 處（74 行）`! cmd` 全數換成 `refute_grep`（grep 類，含 `cmd | refute_grep` 管線）或新增的 `refute <cmd>`（`tests/helpers.bash`），其中 48 處原本失效：bats 在 `set -e` 下跑，而 `!` 開頭的述句豁免 `set -e`，不是測試最後一條時命中了也照樣綠。轉換後全數照舊通過，沒有被遮住的真失敗。新增 `35_test_hygiene.bats` 守門：掃 `git ls-files` 列出的全部 `tests/*.bats` 與 `helpers.bash`，出現 `!` 開頭的述句就紅並列出 `檔:行`，掃描器對植入樣本兩向自我驗證。`fixture_task()` 的 `.task.env` 改由 `templates/task.env` 經 `dk_render` 套出（在子 shell source `common.sh`，跟 `dk-task-new` 走同一條路），補回漂移掉的 `DK_TASK_TAB`、`DK_LEADER_PANE`、`DK_NO_WORKTREE`；套完殘留 `{{…}}` 或缺模板鍵就把名字印到 stderr 並回非零讓 setup 紅（先前七個 setup 沒 source `common.sh` 的檔拿到空 `.task.env` 照樣全綠）。`setup_project()` 不再把主樹 gitignore 的 `.sessions/`（`kinds-down`、pane 綁定、`*.watch.pid`）帶進夾具——開發機上一筆未過期的 `kinds-down` 曾讓 `10_resume` 兩條紅。波 1 審查的收尾：掃描器的分隔符與 `!` 之間允許沒有空白（`true;! foo`、`a &&! b`），分隔符補 `|`、`{`、`(`、`else`；自檢只要 `.task.env` 仍含 `{{` 就回非零（`{{FOO}`、`{{FOO` 這種半截的也算，抽不出名字就印整行）；鍵集合測試另擋 `DK_*=` 以外的雜行。只動 `tests/`，安裝包不含它，升級拿不到差異，所以不升版。
- 測試：656 bats（+18；`06_msg` 背景送與 dev→dev 前景送、`07_spawn` session 名、`25_docs_policy` 不停車與背景送兩條；測試可信度 +14：`35_test_hygiene` 5 條（掃描、掃描集合、兩向自我驗證、列出檔:行）、`36_fixture` 9 條（鍵集合與順序且無雜行、各鍵的值、殘留佔位符回非零、半截佔位符 `{{PROBE2` 回非零、抽不出名字的 `{{` 印整行、不靠呼叫端 source、不留變數與函式、`.sessions/` 只剩 `.gitkeep` 兩條））；`04_docs` 的 run SKILL.md 行數上限 50 → 60（多了兩段）；shellcheck 零警告。
- 升級：`roles/` 不會跟著升（rsync `--ignore-existing`），`qa.md` 的截圖要求與 frontend／backend 的說明要手動對照本版改；不改也能用——背景送在 `dk-msg` 那一側生效。沒有新鍵、新依賴、新 skill。

## 0.14.0 — 2026-09-23

- feat(review)!: `DK_REVIEW_TIER` 出廠值由 `M` 改成 `L`（`settings.env`、`templates/seed/settings.seed.env`、`dk_settings` 缺鍵時的預設三處一致）。依據是 18 個已合併任務的 process.md：teamflow 的波審查用 M，6 個任務的整枝評議（L）**全數**再挑出 Important；下游專案 A 的波審查用 L，12 個任務只有 2 個。最直接的是同一份 diff 的對照——tasktab 與 ops 第一次整枝評議時分支上只有波 1，`task.diff` 就是波 1 的 diff：tasktab 的 M 判「Important 0、Minor 0」，20 分鐘後 L 挑出 4 條；ops 的 M 判 1 條，L 再多 2 條。波審查漏掉的問題拖到整枝評議，就要多開一整個修復波（ops、tasktab 的修復循環各約 2 小時，佔任務總時長五成以上）。0.4.0 預設 M 的理由是「密度先於天花板」，但第二個 kind 實跑幾乎全程熔斷，密度實際為 0。兩個專案的程式類型不同（bash 對 Vue），檔位不是唯一變因。`/dkbo-init` 的問法改成預設 L、人要省額度才降 M。
- docs(run): `skills/run/SKILL.md` 結案段補兩條，讓同一份 diff 不被審兩次——單波任務的 L 檔波審查即整枝評議，不再跑 `dk-review --task`（記 `review task skipped: 單波…`）；整枝評議挑出 Important 開的修復波，審查用 `--tier L`，這一輪就算下一輪整枝評議，Important 0 即進關卡③，只有修復動到先前各波沒碰過的檔或跨成員共用契約時才重跑整枝評議。
- docs(plan): 計畫審查達 `DK_REVIEW_MIN` 且意見已採納就送關卡①，不等晚到的 reviewer——它與人讀 brief 並行，人拍板前回來就併入並告訴人改了什麼，沒回來就關掉、補一行 `skipped (關卡①時未回)` 的 verdict 再 `--gate1`（`--gate1` 的兩道閘看最後一行 verdict 與 pane 是否關淨，不用改程式）。tasktab 為一位最後逾時的 agy 多等了 18 分鐘；逾時不寫專案層熔斷，所以下個任務還會再派、再等。
- docs(protocol): 員工做的過程只跑相關測試檔，完整測試只在送 `[DONE]`／`[FIXED]` 前跑一次——wave-close 本來就再跑一次當閘；員工 report 記的全套次數一波最多 4 次，teamflow 一次 2 分 10 秒，且同波共用 worktree 會互相拖慢。
- 測試：638 bats（+4）；`20_review.bats` 出廠檔位改驗 `opus/high`、降 M 改驗 `opus/medium`；`23_leader_kind.bats` 缺鍵預設改驗 L；`25_docs_policy.bats` +4（兩條結案規則、三處出廠值一致、關卡①不等晚到的 reviewer、完整測試只跑一次）；shellcheck 零警告。
- 升級：**既有專案的 `settings.env` 不會跟著改**（升級的 rsync 排除它）。要採用就手改 `DK_REVIEW_TIER="L"`；已經是 L 的不用動。沒有新鍵、新依賴、新 skill。

## 0.13.0 — 2026-09-23

- feat(kinds)!: claude kind 三檔全換 Opus 5.5，只用 effort 分檔——`KIND_DEFAULT_TIERS` 由 `S=sonnet/low M=sonnet/medium L=opus/high` 改成 `S=opus/low M=opus/medium L=opus/high`；六份角色檔照同一條規則改：sonnet 一律換成同 effort 的 opus（qa 的 L 由 `sonnet/high` 改 `opus/high`，it 由 `sonnet/low`／`sonnet/low`／`sonnet/medium` 改 `opus/low`／`opus/low`／`opus/medium`）。依據（2026-09-23，Opus 5.5 發布隔天）：Artificial Analysis Intelligence Index 的 opus/low 42、opus/medium 51、opus/high 54，sonnet/low 24、sonnet/medium 28、sonnet/max 38，fable 5.1 最高 53、價格是 opus 的 2.5 倍；每題成本 opus/low $0.55 與 sonnet/low $0.51 相當（opus 單價兩倍但用的 token 少）。Vals 的 Terminal-Bench 2.1 opus 87.6% 對 sonnet 74.5%，與 AA 方向一致。S 檔另有 Anthropic〈What a task costs on Opus 5.5〉的建議：機械式改動留在 Opus 5.5 low，Sonnet/Haiku 只給查找、不給寫碼——dkbo 的 S 定義正是純機械改動。尚未驗證的是 opus/low 對 sonnet 的實跑比較（第三方只有 AA 分 effort 測過，Vals Index（max）上兩者只差 1 分），第一次實跑 S 檔時留意品質與額度。reviewer 的 M/L 仍解析到不同旗標（`opus/medium` 對 `opus/high`），0.4.0 記下的「M 與 L 不得同義」照舊成立。領導走 L 檔，仍是 `opus/high`，不受影響。sonnet 留在 `KIND_MODEL_EFFORTS`，`--model sonnet` 手動指定仍可用。
- feat(kinds): `KIND_MODEL_EFFORTS` 的 opus 與 sonnet 補上 `xhigh`、`max`（claude CLI 2.1.280 的 `--effort` 已收這兩個值），可用 `--model`/`--effort` 或角色檔手動指定；出廠檔位不用它們。
- 已知風險：Opus 5.5 的安全分類比前代寬（新增 bio、reasoning_extraction），Vals 註記它在多個 benchmark 需要 server-side fallback 補分；員工 pane 被拒答時畫面長什麼樣還沒實測，`KIND_BLOCK_RE` 沒有收——第一次實跑撞到時把原文補進來。
- 測試：634 bats（+1，`03_kinds.bats` 驗 xhigh/max 可用；`20_review.bats` 的 reviewer M 檔改驗 `opus/medium`、`11_chore.bats` 的預設 S 檔改驗 `opus/low`；`03`/`13` 拿來驗「不認得的 effort」的值由 `max` 改成 `ultra`）；shellcheck 零警告。
- 升級：**角色檔不會跟著升**——更新 dkbo 的 rsync 對 `roles/` 是 `--ignore-existing`，既有專案只拿到 `kinds/claude.sh` 的新出廠檔位與 effort 清單，派人時實際用的角色檔 `tiers:` 仍是舊值。要採用就照上面那條規則手動改 `roles/*.md` 的 `S:`/`M:`/`L:` 行（或對照本版 `roles/README.md` 的團隊表）。沒有新鍵、新依賴、新 skill。

## 0.12.1 — 2026-09-23

- fix(install): `templates/seed/` 的起始檔改名為 `*.seed.md`／`settings.seed.env`——0.12.0 用的是 `PROJECT.md`、`decisions.md`、`settings.env` 原名，而「更新 dkbo」那條 rsync 的 `--exclude=PROJECT.md` 等是比對檔名、不分目錄，升級時連 seed 裡的同名檔一起排除，升過級的專案日後缺檔再跑 `install.sh` 會因 seed 不存在而中斷。改名後兩條 rsync 照 README 原樣跑，seed 一個不少。
- 測試：633 bats（+1，`14_install.bats` 照 README 的兩條 rsync 實跑升級並驗 seed 齊全）；shellcheck 零警告。
- 升級：用 0.12.0 升過級的專案照「更新 dkbo」重跑一次即可補齊 seed；沒有新鍵、新依賴、新 skill。

## 0.12.0 — 2026-09-23

- feat(kinds)!: 跨任務的專案層熔斷檔 `.dkbo/.sessions/kinds-down`——`dk-watch` 判定撞額度時除了照舊寫本任務 `DK_KIND_DOWN`，另在這個檔追加或更新一列（同 kind 取較晚的恢復時間，不重複），寫檔走 flock；reviewer `[TIMEOUT]` 造成的熔斷不寫這個檔，因為逾時不代表額度用完。派人前 `dk_review_kinds` 把未恢復的 kind 視同已熔斷：`--kind` 明寫且命中就拒絕（`dk-spawn` exit 1），角色檔預設命中則照派但印警告，避免一次誤判把下一個任務每個角色都擋死。新增 `dk-kind [status]` 看清單、`dk-kind up <k>` 解除（同時清 kinds-down 與綁著任務的 `DK_KIND_DOWN`）；`dk-resume` 的 `kinds down:` 行附印專案層未恢復的 kind。
- feat(kinds): 恢復時間解析全部走可攜純算術，不依賴 `date -d`；agy 認「Resets in <N>h<M>m[<S>s]」與沒有小時的「Resets in <M>m[<S>s]」標 `exact`，codex 認「try again at <月份縮寫> <日><序數>, <年> <時>:<分> <AM|PM>」換算後標 `exact`，兩者都解析不到才用「現在 + 5 小時」標 `guess`。
- fix(codex): `kinds/codex.sh` 的 `KIND_QUOTA_RE` 移除第 3 個分支——它跟 `kinds/claude.sh` 額度式子的第 2 個分支同字串，同時命中「快到額度、切模型」選單的標題與說明文字，把暫時性限流誤判成撞額度並熔斷；第 1、2、4 個分支保留，claude 與 agy 的額度式子不動。此後 codex 只印那個片語不再熔斷——這是想要的，不是回歸；0.11.2「已知仍未處理」的這一項本版已處理。
- feat(watch): `[LIMIT]` 留畫面證據——`handle_limit` 在 `.blocked/<agent>.limit` 追加最多 5 行 `hit: <命中的畫面行>`，送給領導的 `[LIMIT]` 訊息尾端附第一條命中行，process.md 的 `limit …` 行不附（避免領導讀 process 時畫面冒出額度字樣）。`hit:` 行的截斷改按字元數（不是位元組）：原本用 `cut -c` 在 GNU 環境是按位元組截，中文命中行會切出半個 UTF-8 字元，讓真 herdr 拒收這個非法參數、`[LIMIT]` 永遠送不到；改法保證 `.limit` 的 `hit:` 行、kinds-down 的第一條 hit 與送出的 `[LIMIT]` 訊息都是合法 UTF-8。
- feat(flow): `dk-wave-open <N> --refresh` 讓波中改 brief 可重產第 N 波所有成員的切片、重設整波逾時起算點，不改 base、不重派、不刪 `.blocked/wave-N.devdone`（改由 `dk-spawn` 在波開著時加入 dev 成員的同一步刪，避免新成員 spawn 前的空窗重推假聚合）；`dk-msg` 在切片比 brief 舊、或領導有未 ack 的訊息時各印一行提示但照送；dev 送 `[DONE]` 前驗 state 的 `status`／`touched`／`report` 三個頂格鍵與 `touched` 文法，不過拒絕並指出哪裡錯；`dk-task-close` 結案後把時間表「任務」列的結束時間與 report.md 的 `結果：` 行改寫成最終值，不再帶「（進行中）」。
- docs: `skills/run/SKILL.md` 的 `[LIMIT]` 故障段改寫成先驗 `hit:` 再判真假、補送 TASK/DECISION 前讀未 ack、視覺變更任務先給人看畫面、波中改 brief 走 `--refresh` 的流程；三份 README 補 `dk-kind`／`--refresh`；`.dkbo/README.md` 疑難排解補專案層熔斷；`PROTOCOL.md`／`templates/state.md` 寫明 `touched` 的清單文法。整枝評議把問題判成不修、記 BACKLOG 時，ruling 要標明前提是實測還是推測，推測不能當不修的理由（ops 任務把 UTF-8 截斷誤判成「只影響顯示」，多開了一波）。檔位選擇收緊：`skills/plan/SKILL.md` 寫明 S 只給純機械的工作，碰邏輯、閘或規則文件至少 M；`skills/run/SKILL.md` 寫明審查後的修復波成員至少 M；`skills/add-role/SKILL.md` 的 S 定義同步改成「純機械照做、不碰邏輯」。
- fix(install): 全新安裝不再把源碼倉的開發紀錄一起裝進去——三份 README 的一鍵安裝原本 `cp -r` 整個 `.dkbo/`，v0.10.0 起的 tag 都帶著 dkbo 自己的 `tasks/`（任務紀錄、BACKLOG、INDEX）、`decisions.md`（領導會當成你專案的跨任務決策來讀）、`PROJECT.md` 與 `settings.env`（`DK_TEST_CMD=tests/run.sh`）。改成複製前先在暫存 clone 拿掉這五項（與升級的 rsync 排除同一組）；`install.sh` 對缺的 `tasks/INDEX.md`、`tasks/BACKLOG.md`、`decisions.md`、`PROJECT.md`、`settings.env` 從新增的 `templates/seed/` 補空白版，已存在的不動。已用舊指令安裝的專案：`decisions.md` 與 `tasks/` 裡不是自己的條目要手動刪。
- 測試：632 bats（+80）；21/25/04/14 補斷言；shellcheck 零警告。
- 升級：`.dkbo/.sessions/kinds-down` 與其鎖檔 `kinds-down.lock` 是新增的執行期檔（已被 `.gitignore` 排除，不進版控）；新增 bin `dk-kind`；沒有新 `settings.env` 鍵、沒有新 skill、`install.sh` 沒有新 symlink，`.task.env` 沒有新鍵。

## 0.11.2 — 2026-09-23

- fix(codex): codex 的「Approaching rate limits / Switch model」選單會停住等人按 Enter，但 `kinds/codex.sh` 的 `KIND_BLOCK_RE` 沒有這個選單的字樣，`dk-watch` 認不出這種卡住（下游專案 B 實跑樣本 24、64 都漏掉）。式子補上 `Press enter to`——收前綴不收整句：窄 pane 會截掉最後一行的尾巴，實測原文是 `Press enter to confir` 與 `Press enter to con`，整句 `Press enter to confirm` 兩份都認不得。已知仍未處理：寬 pane 上這個選單的標題 `Approaching rate limits` 會先命中額度式子的裸 `rate limit`（`dk-watch` 額度優先），被判成撞額度並熔斷 codex，但這個畫面是「快到了」不是「已耗盡」；實測樣本 2.2 上方另有真的額度用完訊息，所以結果剛好是對的，留待確認 codex 真的耗盡時印什麼再收窄。
- 測試：552 bats（+2，`03_kinds.bats`，用實測原文）；shellcheck 零警告。
- 升級：純修補，沒有新鍵、新依賴、新 skill。

## 0.11.1 — 2026-09-23

- fix(resume): `dk-resume` 的「## BACKLOG」段原本整份 `cat tasks/BACKLOG.md`，而 BACKLOG 是只會長的跨任務記憶——0.11.0 結案後補了四條，恢復包在最後一級降級（process 10 行、state 3 行、裁定 5 行）之後仍超過 150 行，`10_resume.bats` 在 CI 紅掉（v0.11.0 的 tag CI 是紅的；領導在結案前跑的 548 綠是在那四條進來之前）。改成只印表頭與最後 8 條，超出的留一行「另有 N 條較早的，見 tasks/BACKLOG.md」；預算從此不再被 BACKLOG 的長度左右。補兩條測試。
- 測試：550 bats（+2）；shellcheck 零警告。
- 升級：純修補，沒有新鍵、新依賴、新 skill。

## 0.11.0 — 2026-09-22

- feat(tab)!: `dk-leader <short> --run` 實體化任務時，不再開一個新的 herdr workspace，改在任務所屬的 workspace（`.task.env` 的 `DK_WORKSPACE`，計畫時記下；空時退回 `HERDR_WORKSPACE_ID`）用 `herdr tab create --workspace <ws> --cwd <主樹> --label dk/<short> --no-focus --env DK_ROOT=… --env HERDR_ENV=1` 開一個 label `dk/<short>` 的新 tab，在它的根 pane 起執行領導交棒；不再呼叫 `herdr workspace create`／`herdr workspace get`／`herdr tab rename`。任務根 tab 的 id 記進 `.task.env` 新鍵 `DK_TASK_TAB`（計畫階段為空）；`DK_WORKSPACE` 的語意從此固定是「任務所在的 workspace」，`--run` 只在它原本是空字串時用 `HERDR_WORKSPACE_ID` 補上並落盤，非空時一律不動。rollback、幂等檢查（`.repos` 在、`DK_TASK_TAB` 非空但 `herdr tab get` 失敗即拒絕）、`dk-task-close` 結尾提示（`herdr tab close <DK_TASK_TAB 的值>`）、`dk-resume` 的字樣全部從 workspace 改成 tab；`dk-spawn` 的溢出 tab 行為不變（它本來就是 `tab create --workspace "$DK_WORKSPACE"`）。**升級注意**：0.10.0 開出的任務 workspace 這一版不會自動關，看完 report 自己手動關掉。
- 測試：21/25/04 的斷言跟著改；`tests/integration/herdr-real.sh` 的 AC17 探針換成 `tab create`／`tab get`／`tab close`，發版前在真 herdr（nested dktest session）跑過一次。
- 升級：`.task.env` 只新增 `DK_TASK_TAB` 一個鍵，沒有新 `settings.env` 鍵、沒有新 skill、`install.sh` 沒有新 symlink。

## 0.10.0 — 2026-09-20

- feat(workspace)!: 一個任務從此有自己的 herdr workspace，在 `/dkbo-run` 那一刻才建。`dk-task-new` 只建任務資料夾——不切 worktree、不開 workspace，`.task.env` 的 `DK_WORKTREE`／`DK_BASE` 是空的，計畫完可能不做就不先付成本。`dk-leader <short> --run` 把任務「實體化」：切 worktree、跑依賴鉤子、用 `herdr workspace create --cwd <主樹>` 開 label 與 tab 名皆為 `dk/<short>` 的 workspace、在根 pane 起執行領導（`agent start --name dk/<short>`，claude 才帶這個旗標）並改綁 `.sessions`、`DK_LEADER_PANE`。`agent start` 之前任一步失敗，rollback 還原全部 worktree、分支、workspace 與 `.task.env`；重跑是幂等的。單 repo 專案（`DK_REPOS` 空字串）行為相同，只是只切一個 worktree。
- feat(repos)!: 一個任務可以跨 N 個獨立 git repo。新的 `settings.env` 鍵 `DK_REPOS="<名>=<路徑> …"`（第一個是主 repo）；設了它，檔案所有權、`touched`、差異包、`dk-wave-close` 的越界比對、合併全部長出 repo 這個維度，所有面向人的輸出（切片、報告、越界訊息、`file:line`）在多 repo 模式下一律印 `<名>:` 前綴，單 repo 模式一律不印。新函式庫 `.dkbo/lib/repos.sh`：`dk_repos_parse`／`dk_repos_check`／`dk_repos_write`／`dk_glob_split`／`dk_glob_check`／`dk_repo_setup_cmd` 等。`DK_REPOS` 空字串時 0.9.2 的既有測試語意不變。
- feat(setup): 新增 `DK_SETUP_CMD`／`DK_SETUP_CMD_<名>` 依賴鉤子，每個 worktree 切好之後在乾淨環境（`env -u DK_*`，同 gate c 那一套）各跑一次；失敗只警告不 rollback，log 落 `tasks/<t>/setup.<名>.log`。前端 repo 建議 `pnpm install --frozen-lockfile --prefer-offline`——不 symlink 主樹的 `node_modules`（見 `.dkbo/README.md` 的「多 repo 專案」段兩個坑）。
- feat(task-close)!: `dk-task-close` 重寫合併流程為兩階段：先逐 repo 預檢（`merge --no-commit --no-ff` 後 abort），任一衝突就整批不合併並 exit 3、全部列名；主樹本地變更會被覆蓋則 exit 5；預檢全過才真的逐 repo 合併，中途失敗 exit 4 並印 merged／failed／not attempted 三份清單（已合併的不會自動回捲）。任務記憶固定在合併之前先 commit 一次（修掉「暫存中的改名擋住 merge」那個舊債）。**不再自動 `herdr workspace close`**——執行領導自己住在那個 workspace 的根 pane 上，成功結案的最後一行改印 `herdr workspace close <id>` 提醒人手動關。
- feat(gates): `dk-wave-open`／`dk-review-pack`／`dk-wave-close`／`dk-spawn` 全部學會多 repo：`dk-wave-open` 逐 repo 記 base 並在切片印「## 倉庫」段；`dk-review-pack` 逐 repo 分段 `## repo <名>`；`dk-wave-close` 的 gate c 只對本波有變更的 repo 跑各自的 `DK_TEST_CMD`／`DK_TEST_CMD_<名>`、gate d 逐 repo 比對所有權並逐 repo commit；`dk-spawn` 的 pane cwd 落在成員第一個可改 glob 所在 repo 的 worktree，`DK_ADD_DIRS` 對 `.repos` 每一列各出一個 `--add-dir`（單 repo 模式維持只有主樹，不放寬既有斷言）。
- fix(dk-task-new): 開場多驗「主 repo 是 git 根」（`dk_repos_check --no-clean` 的便宜三項），比 0.9.2 早——0.9.2 是靠 `git worktree add` 隱含這個要求，`dk-task-new` 瘦身後不再切 worktree，失敗點從 `/dkbo-run` 提前到 `/dkbo-plan`。
- fix(repos): `dk_repos_check` 的乾淨檢查只看已追蹤檔（`git status --porcelain --untracked-files=no`）——`.dkbo/` 不進版控的專案，未追蹤檔不算髒。
- fix(common): `dk_task_dir` 在 `DK_TASK_DIR` 分支結尾的裸 `return` 改成 `return 0`；裸 `return` 在 EXIT trap 裡回的是觸發 trap 的狀態，會讓掛了 rollback trap 的失敗路徑上 `dk_env_set` 第一行靜默退出。
- fix(brief-check): 所有權與獨佔資源欄用了未加引號的 `for … in $(…)`，被 cwd 的真實檔名做 pathname expansion 展開，多 repo 模式的前綴檢查形同虛設；改成 `while IFS= read -r … <<< "$(…)"`。
- fix(repos): 主 repo 的乾淨檢查排除 `.dkbo/` 底下的路徑（`git status … -- . ':!.dkbo'`）——dkbo 自己的任務記帳（`INDEX.md`／`process.md`…）從 `dk-task-new` 到 `dk-task-close` 之間永遠是已追蹤且已修改，那不是工作樹不乾淨；把 `.dkbo/` 進版控的專案（含本倉）不排除的話，`--run` 會被自己的任務記帳擋死。`.dkbo/` 只存在於主 repo，其餘 repo 這條 pathspec 排除不到東西，行為不變。
- fix(leader,wave-close): `dk-leader --run` 的 `DK_SETUP_CMD` 鉤子與 `dk-wave-close` gate c 的測試指令都跑在 `while read <<< "$repo_rows"` 的迴圈裡；鉤子或測試指令若讀一次 stdin（互動提示、docker compose…），會吃掉迴圈的 herestring，後面的 repo 靜默不跑。兩處都加 `< /dev/null`；`dk-wave-close` 逐 repo commit 那一句雖然 `-m` 下 `git commit` 不讀 stdin，同一個迴圈、同一類曝險，一併加固。
- docs: 三份 README 加交棒（`/dkbo-run` 才建 workspace）、多 repo 前綴、`dk-task-close` exit 3/4/5 與 workspace 不自動關、`DK_SETUP_CMD` 的 pnpm 寫法與 `node_modules` 兩個坑；`PROTOCOL.md` 加 `<名>:` 前綴與共用 worktree 段；`LEADER.md` 補 `DK_REPOS`／`DK_SETUP_CMD`；`roles/reviewer.md` 補 `file:line` 前綴；`PROJECT.md` 補多 repo 事實。
- 測試：539 bats（+113）；shellcheck 零警告。
- 升級：新增三把 `settings.env` 鍵（`DK_REPOS`、`DK_SETUP_CMD`，加上多 repo 專案逐 repo 的 `DK_TEST_CMD_<名>`／`DK_SETUP_CMD_<名>`），沒有新依賴、沒有新 skill、`install.sh` 沒有新 symlink。既有單 repo 專案不設 `DK_REPOS` 就是 0.9.2 的行為，唯一可見差異是 `dk-task-new` 早驗主 repo 是 git 根、`dk-task-close` 不再自動關 workspace（0.9.2 本來就沒有任務專屬 workspace 可關）。

## 0.9.2 — 2026-09-19

- fix(watch): assess()/reviewer 逾時判定加 agent_status=working 與 state done 前提，跳過畫面判定不再誤判額度／審批
- feat(time): 領導看不到時間 —— process.md 每一行都有時間戳，卻沒有任何一支腳本讀它，於是「這一波跑多久了」「該不該催」全憑感覺，結案 report 也說不出時間花在哪。這一版把那些既有時間戳接起來：`lib/common.sh` 新增 `dk_ts_minutes "YYYY-MM-DDTHH:MM"`（純算術的 days_from_civil；`date -d` 是 GNU 限定、`date -j` 是 BSD 限定、`mktime` 是 gawk 限定，三條路各自會在另外兩種機器上斷掉），三支腳本共用同一份換算與同一套「缺來源印 `—`」的政策。`dk-resume` 的「本波」段多兩行（`任務已進行 Xh Ym`、`本波已進行 Ym`），「在線員工」每位附 `等了 N min`（dev 與 reviewer 一致）。`dk-wave-close` 成功關波時印並記一行 `wave N 耗時 Mm（dev Am、審查 Rm）`。新腳本 `dk-timeline [<任務>]` 只讀 process.md 印一張 markdown 表（任務、計畫、每波的開關與 dev／審查、結案），零 token、不寫任何檔；`dk-task-close` 結案時把它填進 `report.md` 的「## 時間」段（`templates/report.md` 同步加這一段）。只認 process.md 既有的行首 token，不新增任何要員工或領導多填的欄位。回歸樣本用真跑過的 log（`tests/fixtures/` 的 highfix 與 flowgap 原樣複製，數字與領導人手算的逐欄一致），外加一份手改成跨午夜的 `crossday-process.md` —— 曆法是自己算的，只在同一天內對的實作在單日樣本上完全看不出來。
- 測試：426 bats（+27）；shellcheck 零警告。

## 0.9.1 — 2026-09-19

- fix(watch): dev 完成聚合只看 state 的 `^status: done`，而 state 檔跨波共用、`.devdone` 標記逐波 —— 成員跨兩波時，**開波到員工寫下第一份 state 之間的空窗會被判成「dev 全員完成」**（flowgap 實測兩次），誤發後標記寫成 `delivered`，真正完成時永遠不再通知，領導從此只能手動追蹤。改法：`dk-spawn` 在每次 spawn（含 `--resume`／`--handoff` 重派）當下把 state 內容的 `cksum` 存成 `.blocked/<agent>.spawn`，聚合要求「`status: done` 且內容與快照不同」才算這一輪的交付；認定過就落一個 `.blocked/wave-N.<成員>.done` latch，重派不會把已認定的完成打回未完成。不看 state 的 `wave:` 欄（員工漏填會靜默永不通知，比誤報更糟），也不看 mtime（`date -r` 在 GNU 與 BSD 語義不同）。沒有快照檔的 legacy 任務照舊只看 status。`dk-wave-close` 收波與 `--agent` 關單人時一併清 latch。
- fix(wave-close): gate c 用 `bash -c "$DK_TEST_CMD"` 跑測試，把領導整包 `DK_*` 環境餵給子行程；專案的測試只要 source 到會寫 `${DK_X:-預設}` 的東西就會照繼承值打到真 repo（2026-09-19 領導在自己 session 跑 gate c，在源碼倉建了 7 個 worktree 與 8 個分支）。改成以 `env -u` 逐一剝掉所有 `DK_*` 再執行，`PATH`、`HOME` 等非 `DK_*` 照舊；仍在 `DK_WORKTREE` 內跑，測試非零仍拒絕關波，`--force` 照舊放行。
- fix(kinds): `kinds/agy.sh` 的 `KIND_QUOTA_RE` 收了裸 `quota`，而 agy 的啟動橫幅就叫 `bal@host (Antigravity Starter Quota)` —— 每個 agy 員工一 spawn 就被判撞額度、該 kind 當場熔斷。改成只收耗盡的說法（`quota reached|quota exceeded|rate limit|usage limit|resource exhausted`；實測原文 `Individual quota reached, Resets in 102h11m1s`），`lib/kinds.sh` 的通用回退式 `DK_RE_QUOTA_ANY` 同步收窄。`dk-watch` 對 reviewer `[TIMEOUT]` 附加 `(quota?)` 的那條另寫的寬鬆式子（`rate limit|quota|429|usage limit`）廢除，改走該 kind 的 `KIND_QUOTA_RE` 同一條路徑。`kinds/claude.sh` 的 `KIND_QUOTA_RE` 同一波再收窄一次：移除裸 `approaching your`（「快到了」不是「已耗盡」，且是極常見英文片語，員工畫面上出現這兩個字就會被誤判熔斥），只留實測過的耗盡片語 `usage limit|rate limit`。
- fix(watch): `dev_delivered()` 的 latch 原本一旦落下就無條件視為「已交付」，qa 把某位 dev 退回 `status: working` 之後，只要同波其他人交齊，仍會被判成全員完成並推出聚合 `[DONE]`——跟開波空窗那條誤發是同一個洞，只是觸發條件換成「退件」。改成 latch 只豁免「內容與快照相同」那一關，`status: done` 本身仍要每輪重新確認。
- docs: 三份 README 的 herdr 版號誤標成 0.9.1（含疑難排解那列的錯誤訊息原文），與 `lib/common.sh` 的 `DK_HERDR_MIN="0.9.0"` 不符；改回 0.9.0，六處。新增 `21_version.bats` 測試守住兩者一致。
- 測試：399 bats（+14）；shellcheck 零警告。

## 0.9.0 — 2026-09-19

- feat(brief)!: brief 新增 `## 全域約束` 段（橫切所有波的硬要求，一行一條），流進三份切片模板（成員、波審查、計畫審查）的 `{{CONSTRAINTS}}` token。`dk_brief_constraints()` 有 reader 與測試。
- feat(brief): 共用契約段改成表格（契約｜擁有者｜消費者｜形狀／簽名｜變更流程），`dk_brief_interfaces()` 有 reader 與測試；`dk-brief-check` 驗表格的擁有者與消費者都在檔案所有權表內。**`dk-brief-check` 對 0.9.0 之後建立的 brief 多兩道 FAIL（全域約束為空、共用契約表格的擁有者／消費者不在所有權表）；進行中的舊任務只拿到 WARN**，判別器是段落與表頭存不存在，不看內容。
- feat(report)!: report 的 `## 測試` 分成 `### 紅`／`### 綠` 兩節，`dk-wave-close` 的 gate b 要求每節至少兩行非空內容（指令列與輸出）；首行 `不適用: <理由>` 是單行豁免。**沒有測試的波兩節都寫「不適用: <理由>」**。
- feat(methods): 新增 `.dkbo/methods/debugging.md`（六段除錯方法：先重現、往回找第一個說謊的地方、一次改一件事、二分法縮範圍、寫下排除了什麼、修好的定義）。`PROTOCOL.md` 的 BUG 列指向它；首輪提示帶 TDD 順序（先寫失敗測試、跑它確認失敗、再寫最小實作）與除錯指路。
- feat(review): 整枝評議（`dk-review --task`）的 reviewer 切片帶本任務累積的 Minor（來自 `process.md` 的 `minor` 列），逐條 triage；逐波審查不帶，避免同一條風格意見在每一波都被重讀一次。`dk-task-close` 對「有 minor 但 report 沒提」只警告不阻擋結案。
- feat(spawn): 新增 `dk-spawn --handoff "<原因>"`——修復迴圈換腦袋的正式入口，隱含 `--resume`，自己落 `ruling:` 一行進 `process.md`，首輪提示改用接手版文案（讀上一位的 state／report、不要照它的路再走一次）。不帶原因 exit 非零。修復迴圈上限從一次改成兩輪：BUG → FIXED → 再驗仍失敗 → 換腦袋（`--handoff`）→ 再驗仍失敗才 ESCALATE。`PROTOCOL.md` 與 `skills/run/SKILL.md` 同步。
- fix(protocol): `[FIXED]` 列要求內文附一句根因，有測試守著。
- fix(minor)!: `minor` process 行原本沒有生產者，換一個任務就靜默失效；`skills/run/SKILL.md` 第 4 步補教領導逐條 `dk-process "minor N: <一句> <file:line>"`。`dk-review` 與 `dk-task-close` 對 minor process 行共用同一個 pattern（`lib/common.sh` 的 `dk_minor_lines`/`dk_minor_count`），不再各養一份互相看不見的正規表示式；`dk-task-close` 比對 report.md 是否提到 minor 時也忽略範本自己的指引行（`^（` 開頭），否則那行的「Minor」三個字會把警告永遠消掉。
- fix(roles): `roles/backend.md`、`roles/frontend.md`、`roles/qa.md` 的修復迴圈文字改成兩輪，跟 `PROTOCOL.md` 一致（原本仍寫「修一次」，員工首輪提示第一項讀到的正是角色檔）。
- fix(prompt): 首輪提示的 TDD 那一句只發給 `group: dev` 的成員；`dk-spawn --handoff` 的 ruling 改到 pane 與 agent 真的起來之後才落盤，spawn 失敗不再留下假裁定。
- fix(wave-close): `不適用` 豁免同時接受半形 `:` 與全形 `：`。
- fix(tests): 測試的 `setup_project` 整包 `cp -r .dkbo` 進 fixture，連源碼倉自己的 `settings.env` 一起帶走。源碼倉為了 dogfood 任務的 gate c 把 `DK_TEST_CMD` 設成 `tests/run.sh` 之後，每一條「閘全過」的 wave-close 測試都在假 worktree 裡去跑一個不存在的指令，16 條紅。現在 fixture 的 `DK_TEST_CMD` 一律清空，要測 gate c 的測試自己 append 一行蓋掉；`30_isolation.bats` 多一條守著。
- **已知問題**（flowgap 實跑打出來的八條全記在 `.dkbo/tasks/BACKLOG.md`，這一版沒有修，兩條要先知道）：
  - `dk-watch` 的 dev 完成聚合只看 state 的 `status: done`，但 state 檔跨波共用。**任何成員跨兩波以上，第二波一開波就可能收到假的「dev 全員完成」**（開波到員工寫下第一份 state 之間的競態，實測兩次），而且誤發後 `.devdone` 標記寫成 delivered，**真正完成時不再通知**。領導收到聚合先看 `dk-resume` 的 state 對不對得上本波，別直接打差異包；四道閘擋不住零產出的波（report 跨波留存、空 diff、測試照綠）。0.8.0 起就存在，不是這一版造成的。
  - `dk-wave-close` 的 gate c 用 `bash -c "$DK_TEST_CMD"` 跑測試，繼承領導整包 `DK_*` 環境。專案的測試若會讀 `DK_*`（目前只有 dkbo 自己），會在真實 repo 上動手。測試端已在這一版修掉，腳本端的 `env -u` 留到下一版。
- 測試：385 bats（+8）；shellcheck 零警告。
- 升級：照 README 的 rsync 流程走即可。這一版沒有新依賴、沒有新 `settings.env` 鍵、沒有新 skill、`install.sh` 沒有新 symlink。`roles/` 是 `--ignore-existing`，既有專案不會拿到「碰到 bug 先讀 methods/debugging.md」那一行——真正對既有專案生效的載體是首輪提示，升級後立刻生效。

## 0.8.1 — 2026-09-19

- refactor(review): 審查的 spawn 迴圈收進 `lib/review.sh`，`dk-review` 與 `dk-brief-review` 不再各養一份。兩支原本有 14 行逐字重複 —— 別名指派、`dk-spawn` 呼叫與 rc 捕捉、prompt-failed 三分支、`spawned` 累積、結尾的 `dk_die`／`dk_process`／`echo` —— 真正不同的只有 `dk_render` 那一句與訊息裡的名字。0.8.0 已評估過抽法可行但選擇先出貨，這一版收掉。
- 切法是兩段：呼叫端自己跑 render 迴圈把切片產齊，`dk_review_spawn` 只管派 —— 它假設 `briefs/reviewer-<別名>.md` 已經在那裡。沒有回呼、沒有 eval，bash 3.2 相容（用位置參數走訪別名，不用陣列索引）。順手也抽了 `dk_review_aliases`：只抽 spawn 迴圈的話，render 迴圈會變成 `for k in $use` 卻不用 `k`（shellcheck SC2034），而用 `disable` 蓋掉一個**真的沒用到**的變數是在掩蓋味道；抽出來之後兩邊的 `i` 計數一起消失，「別名清單與 kind 清單一一對應」也有了明確的出處。
- **行為一個字都沒變**，而且是量過的：`tests/unit/20_review.bats` 與 `28_brief_review.bats` 共 24 筆的 TAP 輸出，重構前後逐字相同。這兩支對那 14 行的三個分支（正常、prompt-failed、全數 spawn 失敗）都有測試蓋著，所以那份綠是真的擋得住事的綠。`dk-review` 48→37 行，`dk-brief-review` 45→34 行。
- 測試：354 bats（±0 —— 純重構不該需要新測試，需要的話就表示它不是純重構）；shellcheck 零警告。
- 升級：照 README 的 rsync 流程走即可。只動 `lib/` 與 `bin/` 兩支腳本，沒有新檔案、沒有新 symlink、`settings.env` 沒有新鍵。從 0.8.0 升上來的人不會看到任何行為差異。

## 0.8.0 — 2026-09-19

- feat(plan)!: **計畫本身現在也會被第二個腦袋看過。** 執行階段每一波都有多模型審查閘（`dk-review`），但 `brief.md` 從來沒有 —— 領導寫完、跑過 `dk-brief-check`（機械閘、零 token）就直接到關卡①請人拍板，而那時所有人都還沒開工，改起來最便宜。新增 `dk-brief-review`：派 2–3 個不同 kind 的 reviewer 讀「需求原文 + brief」，各自出一份固定格式的意見，領導一輪收齊後裁定、改 brief，才准過關卡①。
- 它**不是第四個階段**。領導仍然只有 brain / plan / run 三個階段：`dk-brief-check` 與 `dk-brief-review` 是同一層的兩道閘，審的是同一個物件，一個用 shell 驗形狀，一個用模型看內容。名字跟著物件走，所以叫 `dk-brief-review` 而不是 `dk-plan-review` —— `plan.md` 這個一等公民在目前版本還不存在。別名固定 `p1 p2 p3` 而不是 `a b c`：後者會被每一波的 `dk-review` 覆蓋掉 `state/reviewer-a.*`。
- feat(task-new): 需求原文逐字落檔成 `request.md`，成為任務資料夾的一等公民。`--from` 指向可讀檔案時逐字複製，否則產一份指導抄錄的空殼。計畫審查要回答的是「這份計畫做出來會不會是人要的東西」—— 沒有原文，reviewer 只能拿 brief 審 brief。
- feat(gate1): 沒有計畫審查的結果就不放行關卡①。`process.md` 缺 `brief-review` 的 verdict／skipped 行、verdict 沒交代每一位**真的派出去**的 reviewer、計畫審查的 pane 還沒關乾淨，三者任一都拒絕。
- fix(gate1): 三筆實作與審查當場打出來的缺陷。**空殼判斷**：`dk-task-new` 沒給 `--from` 時一定會 render 出約 300 bytes 的空殼，`[ -s ]` 在這條最常見的路徑上恆真 —— reviewer 因此拿著一段「叫人去抄原話」的說明文字當需求原文在審計畫；改用空殼最後一行的 sentinel 判斷是否真的填過。**閘 2 的時序**：`process.md` 是 append-only，verdict 之後可能又補一行 skipped（派完才熔斷），這時最新的決定是「跳過」；原本只挑最後一行 verdict 去逐別名檢查，會拿陳舊的 verdict 挑錯、跟已經放行的閘 1 互相矛盾，把領導卡死在補一份已經不需要的裁定上。**錨定**：改好時序後用 `case *" brief-review verdict"*` 認那一行，但那是子字串比對 —— skipped 的自由文字只要提到「brief-review verdict」幾個字就被誤判成裁定，等於用另一種觸發條件把同一個死結裝回去；改成對該行重新錨定的 `^[^ ]+ brief-review verdict`。
- feat(msg): **dev 的 `[DONE]` 只落盤，不逐筆吵領導。** 每一則訊息送達都是把對方整個 context 重跑一輪 user turn —— 本文兩百字不是成本，對方累積的 context 才是。四人波就是四次全量喚醒，而領導在收齊之前做不了下一步（`dk-review-pack` 要的是整波的差異）。改由 `dk-watch` 在本波 dev 全員 `status: done` 時推一則聚合。刻意**不**降的三種：`[DECISION]`（員工 ESCALATE 後在等的答案，員工不讀 log，降了就永遠卡著）、`[FIXED]`（領導靠它決定何時重打差異包請 reviewer 複看）、dev→qa 的 `[DONE]`（qa 等它才開工）。真相來源是 state 檔不是訊息，與 `dk-wave-close` 的 gate 0 同一個。換傳輸層省不到任何 token，要省的是喚醒次數。
- 配套兩個閘：`dk-msg` 對「state 還沒 done 就送 `[DONE]`」當場 exit 2（少了它，那則 DONE 沉進 log，而 `dk-watch` 也因為 state 沒 done 不推聚合，整波會靜悄悄卡到整波逾時才有人吭聲）；`dk-wave-close --agent` 重置 `.devdone` 標記（被單獨關掉的多半是撞額度、等著換 kind 重派的，標記若停在 delivered，補上的那位做完也不會再有人通知領導）。
- fix(kinds): agy 不再停在工具審批。實跑症狀是 agy 員工經常卡在 `Requesting permission for: rg …`，而 `dk-watch` 只能推 `[BLOCKED]` 叫人去按。agy 1.2.6 沒有 claude `auto` 的等價檔位 —— `--mode` 只吃 `accept-edits` 與 `plan`，而 `accept-edits` 只放行編輯，每一個 shell 指令都要人按。claude 在 0.2.2 撞過同一面牆並改成 `auto`，codex 走 `-a never`，只有 agy 一直留在等價於 `acceptEdits` 的設定上。逐條往 `permissions.allow` 補追不完（按指令字串前綴比對，`git diff <sha> -- <path>` 各記一條，`dk-msg` 那條還綁死絕對路徑、換專案即失效）。三個 kind 至此對齊同一句話：**員工是無人看管的 pane，邊界由 worktree 隔離、`dk-wave-close` 的真實 diff 所有權比對與 git 來撐，不是靠 CLI 的審批 UI**。`--sandbox` 不能拿來補這個邊界 —— 實測它把檔案系統視角搬到 `~/.gemini/antigravity-cli/scratch/`，員工看不到自己的 worktree；新增的測試同時擋住未來有人想用它。另一個根因（agy 的 `trustedWorkspaces` 逐路徑精確比對、不繼承上層）是互動模式才有的對話框，headless 測不到，記進 `decisions.md` 等下次實跑確認。
- fix(watch): **複看的 reviewer 不再永久靜默，逾時量的是這一輪。** 下游專案 A 實跑查到、0.6.2 刻意排進 BACKLOG 的兩筆，其實是同一個語意缺陷的兩個出口：`.panes` 的 epoch 被當成「spawn 時間」寫入，卻被 `dk-watch` 與 `dk-resume` 當成「這一輪等了多久」在讀。reviewer 交完首輪後被派複看，它的 state 還停在上一輪的 `status: done`，而逾時分支對 done 無條件 `continue` —— 熔斷、桌面通知、送領導的 `[TIMEOUT]` 三個出口全程空轉。而**只修這一條會更糟**：第二輪的 epoch 不重置，複看一派出去就已經超過 `DK_REVIEW_TIMEOUT_MIN`，當場誤判逾時並熔斷一個活得好好的 kind。兩者必須一起修。
- 現在 `dk-msg` 送達 `[TASK]` 後重設該列的 epoch，epoch 就此正名為「最後一次指派」。只在**送達後**重設：送不到的指派沒有開始任何一輪，先重設只會把卡住的人藏起來。同時清掉上一輪的 `.timeout`（留著的 `delivered` 會讓這一輪永遠不再報），並存下 state 此刻的 `cksum` —— `dk-watch` 靠「內容有沒有變過」分辨這一輪交的 done 與上一輪留下的 done；沒有那個標記就表示它從沒被重新指派過，首輪的 done 照樣算數。為什麼**不**用 mtime：`date -r` 在 GNU 與 BSD 語義不同，`dk-chore-tidy:24` 已經為同一個理由裁定過一次。為什麼**不**由 `dk-msg` 把 state 的 `status` 改回 `working`（最短的那條路）：`PROTOCOL.md:34` 寫死「只有本人能寫自己的 state 與 report 檔」。重設對所有 `[TASK]` 收件者生效而不只 reviewer —— 壞掉的是 epoch 的語意本身，`dk-resume` 的 `TIMEOUT?` 讀的是同一欄。
- refactor(review): 抽出 `lib/review.sh`（`dk_review_tier`、`dk_review_kinds`）供兩支審查腳本共用。兩者的 spawn 迴圈仍有 14 行逐字重複，已評估兩段式抽法可行，這一輪選擇先出貨 —— 記在 BACKLOG，下次動這兩支任一支時一起收。
- 測試：354 bats（+50）；shellcheck 零警告。新增 `tests/helpers.bash` 的 `refute_grep`：bats 跑在 `set -e` 下，而 POSIX 規定 `! cmd` 這種形式豁免 `set -e`，所以 `! grep -q x file` 這樣寫的否定斷言只要不在測試最後一行，**命中了也照樣 ok** —— 這個 repo 裡好幾條斷言一直是假的。用一個普通函式回非零，`set -e` 才抓得到。
- 升級：照 README 的 rsync 流程走即可。這一版沒有新 skill，`.dkbo/install.sh` 沒有新 symlink 要建（照跑無害）；`settings.env` 也沒有新鍵。**一個要自己看的地方**：更新指令對 `roles/` 是 `--ignore-existing`（只補新角色、不覆蓋既有），所以既有專案的 `roles/reviewer.md` 仍是舊的單行職責，不會拿到「計畫審查」那一段。這不影響計畫審查跑得起來 —— 格式的載體是 `templates/brief-reviewer-plan.md`（在覆蓋範圍內），角色檔那段是給新專案的；想同步的人自己 diff 一次即可。

## 0.7.0 — 2026-09-16

- feat(entry)!: **升級後開新 session 不再自動變成領導。** 舊行為是 `AGENTS.md` 的入口行 → `ENTRY.md` → `LEADER.md`，於是任何在專案根目錄開的 session 一啟動就被 61 行領導規範接管，想在同一個專案做別的事得先跟它拔河。現在 `ENTRY.md` 的 `leader` 分支只告訴你「這個專案裝了 dkbo」並列出三個 skill，不再指向規範檔。要開團隊流程得自己叫：`/dkbo-brain`（諮詢、分流、雜務、評議波）、`/dkbo-plan`（開任務到關卡①）、`/dkbo-run`（派工、跑波、審查、結案）。
- refactor(leader)!: `LEADER.md` 從 61 行瘦身成三階段共用的部分（領導硬邊界、`dk-*` 位置、`settings.env` 八鍵、裁定格式、階段導航、上下文吃緊怎麼辦），階段規範搬進 `skills/{brain,plan,run}/SKILL.md`，每篇第一行都是「先讀 `.dkbo/LEADER.md`」。共用段落只有一份，改一次改一處 —— 0.6.1／0.6.2／0.6.3 動的都是這類段落，抄三份必定不同步。
- fix(resume): `dk-resume` 的指路從命令句改成條件句（「若你要接手推進，先讀…」）。`ENTRY.md` 聲明它是唯讀看板，它自己就不能反過來命令一個只想看狀態的 session 接管。
- fix(leader-cmd): `dk-leader` 開第二位領導的第一則提示改成「讀 `.dkbo/LEADER.md` 與 `.dkbo/skills/plan/SKILL.md`」。走 SKILL.md 路徑不走斜線指令 —— 那個 pane 可能是 codex 或 agy。
- fix(docs): 更新用的 rsync 拿掉 `--exclude=LEADER.md`。該排除的理由是「`/dkbo-init` 已客製過它」，但 init 自 0.2.0 起就不再改寫 `LEADER.md` 的 prose，這條排除會讓升級漏掉新版規範。
- 測試：304 bats（+2）；shellcheck 零警告。新增兩筆：`ENTRY.md` 的 leader 分支要講明「你不是領導」、`install.sh` 要把五個 skill 都接進兩個 skill 目錄；原本斷言 `LEADER.md` 內容的那幾筆，改成斷言三篇階段規範各自涵蓋自己的命令。
- 升級：照 README 的 rsync 流程走即可，**最後一步的 `.dkbo/install.sh` 不能省** —— 三個新 symlink 靠它建。`AGENTS.md` 的入口行不用改。跳過這步不會報錯，是安靜失效：新版 `ENTRY.md` 不再自動把人接管成領導，而三個 skill 的 symlink 還沒建，於是 dkbo 什麼都不做、也不告訴你哪裡錯了。

## 0.6.3 — 2026-09-14
- fix(spawn): qa 不再對半成品下驗收判定。同一場下游專案 A 實跑：波 1 的 frontend 與 qa 在 07:20 同一秒 spawn，qa 07:27 讀到 helper 收斂只做了一半的 worktree，判定 AC5 沒過、發 `[QUESTION]` 問「現在能開始驗還是等你收斂完」，然後停在那裡——07:39 才收到 frontend 的「你看到的是收斂前快照」。**12 分鐘空轉，外加一份假的驗收失敗**。
- 根因是三層都沒有人告訴 qa 要等：`templates/brief.md` 的波次表只說「同一波的列相鄰」，沒說 dev 與 qa 不能同波（下游專案 A 的 brief 完全照著寫）；`dk-wave-open:17` 的 `for m in $members` 一次把全波 spawn 完，沒有順序概念；`dk_first_prompt` 說的是「讀完後**開始做**分給你的項目」，`roles/qa.md` 說的是「依 brief 驗收標準**逐條驗證**」。qa 對半成品下判定，是完全照著 dkbo 的指示做的。
- 為什麼**不**照 BACKLOG 原本寫的「延後 spawn `group: review` 的成員」：qa 有一大段不依賴 dev 產出的前置，而且是 role 檔明文要求的——起環境、測試帳號、mobile/桌面兩種 UA、探測腳本骨架。延後 spawn 會把這段時間整個丟掉，而那正是並行的價值。真正錯的只有一件事：**qa 不知道自己的驗收依賴誰、那個人交差了沒**。所以閘門是「知情」不是「延後」：新增 `dk_brief_wave_upstream`（同一波裡 `group: dev` 的成員），`dk-spawn` 把它算出來餵進首輪提示——不擋前置，只擋判定。
- 為什麼主要載體是**首輪提示**而不是 `roles/qa.md`：更新 dkbo 的指令是 `rsync -a --exclude='roles/*'` 加 `rsync -a --ignore-existing roles/`——**角色檔只補新的、不覆蓋既有**。任何像下游專案 A 那樣把 `roles/qa.md` 擴充成自己版本的專案，升級後永遠拿不到寫在角色檔裡的修正，這個洞會一直留著。`lib/prompt.sh` 在覆蓋範圍內，升級就生效。角色檔骨架同步加了一條，那是給新專案的。
- reviewer 不受影響：它不在波次表裡（由 `dk-review` 派、`--isolated` 讀收齊後的 diff pack），`dk-spawn` 的條件明確要求該成員真的被排進這一波才帶上游。
- fix(brief): `dk_brief_wave_upstream` 的迴圈最後一位不是 dev 時，`[ … ] && echo` 會讓函式回非零，呼叫端在 `set -e` 下整支退出——寫測試時當場踩到，結尾補 `return 0`。同型的 `&&` 結尾在這個 repo 裡不只一處，值得下次順手掃。
- 測試：302 bats（+8）；shellcheck 零警告。

## 0.6.2 — 2026-09-14
- feat(watch): 守望改看畫面，不再只信 herdr 的 `agent_status`。實跑事故：下游專案 A 的 paramleak 任務，reviewer-c（agy）停在權限審批 UI —— 畫面上白紙黑字寫著 `Requesting permission for: rg …` 與 `Run this command?` —— 而 `herdr agent get` 回的是 **`idle`**；reviewer-b（codex）撞到 `You've hit your usage limit`，回的也是 **`idle`**。dk-watch 的 blocked 偵測唯一的訊號就是 `agent_status == blocked`，於是 `DK_BLOCK_SEC=60` 的安全網、桌面通知、送領導的 `[BLOCKED]` 三個出口對這兩個 kind **全程空轉**，`.blocked/` 底下一個標記檔都沒生出來。領導等了 20 分鐘，等到的是逾時兜底，不是安全網 —— 而它一直以為那兩位還在工作。
- 根因不在 herdr 壞掉，而在 dkbo 把「卡住」押在一個只認得部分情況的訊號上。herdr 自己的文件寫得很清楚：`blocked` 是「Herdr recognized an approval or question UI」—— 認不認得出來，取決於它有沒有為那個 CLI 寫過 detector。agy 的審批 UI 它沒認出來，codex 的額度畫面根本不是審批 UI。唯一不會騙人的是**畫面上印出來的字**。現在每個 kind 在自己的 `kinds/<k>.sh` 宣告 `KIND_BLOCK_RE` 與 `KIND_QUOTA_RE`（`dk_kind_re` 讀，未知 kind 退回通用式、絕不回空 —— 空式子會讓 `grep -E ''` 命中每一行，把守望變成「所有人都卡住了」），`agent_status` 退成第二訊號：claude 的審批它認得，留著沒壞處。
- feat(watch): 新增 `dk-watch --events`，走 herdr 的事件訂閱而不是輪詢。`herdr pane wait-output --regex` 底層就是 socket API 的 `pane.output_matched` 訂閱，畫面一冒出審批或額度字樣就回來，不必等下一個 tick。`dk-task-new` 與 `--ensure` 現在起兩條獨立的命脈 —— 30 秒輪詢（`DK_WATCH_PID`）與事件訂閱（`DK_EVENTS_PID`）—— 一條死了另一條還在；`dk-task-close` 兩條都收。
- 為什麼**不**直接對 herdr 的 unix socket 講 `events.subscribe`：那要新增一個 socket client（python 或 socat），而 dkbo 到今天為止只依賴 bash 3.2／jq／git／herdr 本身。`pane wait-output` 是同一個訂閱的 CLI 包裝，而且測試能用現成的 herdr stub 演。為什麼**輪詢不拿掉**：訂閱是長連線，herdr 一升級重啟它就沒了 —— 事故當下領導 pane 上正掛著 `Update installed · Restart to apply`。推送是快路徑，輪詢是慢但不會消失的底，跟 0.5.2「訊息投遞不再押在一個會掉的名字上」是同一種教訓。
- fix(watch): 撞額度不必再等 `DK_REVIEW_TIMEOUT_MIN`。額度偵測本來埋在 reviewer 逾時分支裡，要先耗滿 20 分鐘才會去讀畫面 —— 而那行字在撞到的當下就在畫面上了。現在它是獨立的一條，任何員工（不只 reviewer）撞到就當場熔斷該 kind 並推 `[LIMIT]` 給領導。新的訊息型別寫進 `PROTOCOL.md` 與 `LEADER.md`：`[BLOCKED]` 是等人按一下，`[LIMIT]` 是按審批也救不回來，處置不同，不要當成同一件事。
- fix(watch): reviewer 逾時不再把「在等人按審批」誤判成「這個 kind 掛了」。事故裡活得好好的 agy 被寫進 `DK_KIND_DOWN`，之後的整分支評議只剩 claude 一家 —— 少掉的那兩份意見不是因為沒額度，是因為守望把它斬了。逾時觸發時先讀畫面：命中審批特徵就只報 `[BLOCKED]`，不熔斷。
- 排進 BACKLOG 三筆（同一場實跑查到、這一版刻意沒做）：dev 與 qa 同波並行導致 qa 對半成品驗收、逾時分支對 `status: done` 的無條件 skip、`.panes` 的 epoch 不隨第二輪派工重置。
- 測試：294 bats（+17）；shellcheck 零警告。stub 的 `agent_read.json` 預設畫面從「撞額度」改成中性 —— 新的 tick 會讀每一個員工的畫面，預設帶著額度字樣的話，每個測試裡的每個人都會被判成撞額度。三個真的要測額度的測試改成自己講明白（`quota_screen`），不再隱性依賴 stub 的預設值。`teardown_project` 收拾 `--ensure` 起的背景行程，否則它們會在後面的測試裡繼續消耗 pid —— 兩個認 pid 的 `--ensure` 測試就是這樣間歇性紅的。

## 0.6.1 — 2026-09-13
- fix(chore): 雜務員工現在知道執行環境是全隊共用的。實跑事故：`chore-qa-21`，一件交代明寫「探測切換球種的 API 與 WebSocket 幀序，**不改 src/**」的唯讀 QA 雜務，跑去 `kill` 主樹的 dev server 進程並 `nohup pnpm dev` 重啟，接著去探別的 worktree 的 9001 埠。兩次都被 auto mode classifier 判 `[Interfere With Workloads]` 擋下 —— **它判對了**。主樹上有領導，其他 worktree 裡有同事，而那台 dev server 是所有人共用的。
- 洞在於：任務那側 `brief.md` 有「獨佔資源」欄（`db`、`port:3000`、`docker`…，模板原話：「worktree 隔離檔案，不隔離執行環境」），而**雜務沒有 brief** —— `dk-chore` 的提示叫員工讀 `roles/<role>.md`、`PROTOCOL.md`、`PROJECT.md`，三份沒有一份提過這件事。員工發現 dev server 卡住就去重啟它，是完全合理的推論；沒有人告訴過它那是共用的，也沒有人給過它一條合法路徑。現在提示與 `PROTOCOL.md` 的雜務段各補一條，並指向 `dk-msg leader "[ESCALATE] …"`。
- fix(kinds): `codex` 與 `agy` 補上 `--add-dir $DK_PROJECT_ROOT`。員工的 cwd 是 worktree，但切片、state、report、diff pack 全在主樹的 `.dkbo/` 下 —— `claude.sh` 早就寫明這一點並補了旗標，另外兩個漏掉：codex 的 `-s workspace-write` 與 agy 的 `--mode accept-edits`，primary workspace 同樣只有 worktree。三個 CLI 的 `--help` 都有 `--add-dir`。這個缺口一直沒被觸發，是因為 agy 只當過 reviewer（唯讀），而 codex reviewer 在 0.5.2 修掉那個投遞洞之前**一次都沒真的收到過任務**。
- 為什麼**不**照原始需求「在 init 就把三個 CLI 的權限放寬」：查下去發現被擋的動作本來就該擋。放寬只會讓下一個員工成功 kill 掉領導腳下的 dev server —— 0.3.1 已經因為同類事故丟過一次未 commit 的改動。截圖上那個看似無辜的 `curl localhost:9000` 是同一串的第三次，「3 consecutive actions were blocked」是累積計數要人去看 transcript，不是那條 curl 危險。
- 查證紀錄進 `decisions.md` 三則：classifier 這次判對了、Claude Code 權限的三個硬事實（`permissions.allow` 擋不住 classifier；專案層 permissions 需要 workspace 被信任過，信任按路徑前綴繼承所以 `DK_WORKTREE_DIR` 設到專案外會靜默失效；`settings.local.json` 常被 gitignore 擋著、worktree 裡不存在）、三個 kind 都要 `--add-dir`。
- chore(backlog): 清掉 5 筆 —— 自主巡檢那筆移除，4 筆「已裁定不做」的把裁定理由搬進它們該在的位置後刪除（`&` 測試是 tripwire、`$(cat)` 比對今天不可達 → 寫進 `01_common.bats`；六個呼叫點措辭要一起改 → 寫進 `common.sh`；那一行冗餘斷言 → 直接刪掉，比留個註解說它冗餘乾淨）。BACKLOG 從 9 筆降到 3 筆，剩下的每一筆都真的還有事要做。
- 測試：277 bats（+3）；shellcheck 零警告。

## 0.6.0 — 2026-09-13
- feat(chore): 雜務檔改成一天一夾。實跑三天累積 33 個 `.md` 平躺在 `_chores/` 底下，展開就是一面牆；日期本來就寫在每個檔名前面，把它提到資料夾上，檔名就只剩內容（`_chores/2026-09-10/commi.md`）。`dk-chore-close` 的 legacy 反查改掃兩層，0.5.0 之前留在根層的舊檔照樣關得掉。
- feat(chore): 新增 `dk-chore-tidy`。根層舊檔歸位到日期資料夾、`messages.log` 整份 append 進 `archive/YYYY-MM.log` 後清空。兩件事合成一支指令，是因為它們的前提是同一個：`.sessions/chores/` 非空就拒絕。搬走在途雜務的檔會讓記錄檔的 `file=` 失效，截斷 log 會讓它的 `logline=` 指錯行 —— 一道閘門同時擋住兩種壞法，而閘門成立時「整份歸檔」才是安全的（沒有任何 `logline=` 指著它）。收掉 BACKLOG 那筆「`_chores/` 只增不減、沒有歸檔機制」。
- feat(chore): agent 編號改成回收最小可用號。舊的 `count(_chores/*.md) + 1` 只增不減，跑到第 33 件就是 `chore-qa-33`；而編號真正要保證的只有「同時在跑的不撞」，那件事的真相是 `.sessions/chores/<agent>`（存在 ⟺ 它還在跑），不是雜務檔的數量。改成從 1 找第一個沒被佔的號之後，號碼永遠停在同時在跑的件數（實務上個位數），而且**編號與檔案佈局徹底脫鉤** —— 0.5.1 修的那個撞號情境（人整理過 `_chores/`，編號重算回同一個數字，新雜務撿到上一輪的 `[DONE]`）從根本上不再可能發生。`logline=` 留著，它現在守的是更窄也更明確的一件事：陳舊 `[DONE]` 不算數。`dk-chore:40` 的「執行記錄已存在」守衛從主要防線退成 race 保險，刻意不刪。
- fix(chore): 雜務檔的防撞後綴從 `-$n` 改成在該日資料夾內遞增找空位。這是上一條引進的洞：`$n` 現在會回收，同一天同 slug 的第三件會算出跟第二件一樣的 `-1` 檔名，而舊寫法 `[ ! -e "$cf" ] || cf="${cf%.md}-$n.md"` 只試一次就放棄 —— 第三件會靜靜覆蓋掉第二件的雜務檔。
- 為什麼 `messages.log` **不**跟著切日期：一件 23:50 開、00:10 回報的雜務，`[DONE]` 會落在隔天的檔裡，而 `dk-chore-close` 的閘門在今天的檔裡找不到它 —— 關不掉。活躍的 log 只有一份，跨午夜就不是問題；增長由 `dk-chore-tidy` 處理，那是有閘門保護的明確動作。
- 為什麼舊檔**不**自動搬：`dk-chore` 每次都偷偷搬一次檔案，等於讓一個派工指令兼差做檔案系統手術，而且它跑的時候正好有雜務在跑（自己那件），閘門條件天生不成立。tidy 是人明確跑的。
- 其他目錄**不動**：`tasks/<日期>-<short>/` 早就一任務一夾，任務內的 `state/`／`briefs/`／`waves/` 隨任務有界（實跑最多 10 個檔）、跑完整夾歸檔；`.sessions/chores/` 是短命執行記錄，關掉就刪。扁平累積的從頭到尾只有 `_chores/` 這一處。
- 測試：274 bats（+9）；shellcheck 零警告。

## 0.5.2 — 2026-09-12
- fix(msg): 收件者名字對不上 herdr 時，訊息不再靜默全滅。下游專案 A 的 sw 任務實跑，`messages.log` 13 筆有 **12 筆 `[UNDELIVERED]`** —— 唯一送到的那筆是領導放棄 `dk-msg`、改用 `herdr agent prompt` 直送的。兩個方向各壞一邊，而且是兩個獨立的洞：(1) 員工的 `dk-msg leader` 被 `dk_leader_name` 解析成 `leader-<short>`，但領導 pane 在 herdr 裡的 `name` 是 `null`，`herdr agent get leader-sw` 回 `agent_not_found`；(2) 領導照 `LEADER.md` 的 `dk-msg <reviewer>` 佔位符打了短名 `reviewer-a`／`frontend`，而 `dk-spawn` 註冊的是 `sw-reviewer-a`／`sw-frontend` —— `dk-msg` 只對字面 `leader` 做解析，其他對象原樣丟給 herdr。
- 這個故障穿的是「對方忙到送不進」的衣服：`agent_not_found` 讓 `wait` 與 `prompt` **雙雙**回非零，跟 0.2.3 修的那個「一次就判死」長得一模一樣，所以 0.2.3 加的三次重試在這裡只是把同一個必敗的動作做三遍。`dk-msg` 現在先解析對象（短名補上任務前綴、對 `.panes` 查真名），送不到再退回 **pane id**：那是 herdr 唯一不靠 rename 的把手。對照組就在隔壁 —— `dk-chore` 記的 `leader=w9:p1` 是 pane id，雜務那側的 `messages.log` 幾乎全通。
- fix(watch): 守望的三個出口（`[BLOCKED]`、reviewer `[TIMEOUT]`、整波 `[TIMEOUT]`）同樣走 `dk_leader_name`，同樣全滅。`.blocked/sw-reviewer-b.timeout` 躺在磁碟上、沒有 `delivered`，而領導是自己發現 reviewer-b 沒動的。`notify_leader` 補上 `DK_ROOT_PANE` 退路（雜務那側本來就是 pane id，維持不變）。
- fix(task-new): rename 回 `rc=0` 不等於生效。`dk-task-new` 那行本來就是為「領導 pane 不是 `dk-leader` 開的」準備的補救，21:29 它跑過了、`process.md` 卻一片乾淨 —— 守衛只看 exit code。現在 rename 後把名字讀回來比對，不符就記 `process.md` 並提示訊息改走 pane id。**0.2.3 已經為同一個症狀修過一次**（RESULTS-2026-09-11 ④：「pane 只要曾被命名過就跳過 rename」），那次修的是**要不要做**，這次修的是**做了有沒有成**。
- 下游災情兩筆，都不是它們看起來的那件事：`sw-reviewer-b` 整場沒收到 `[TASK]`、閒置到逾時，被記成 `kind codex down` —— codex 沒壞；`sw-frontend` 三次 `[ESCALATE]` 求授權全部投不到，又被 Stop hook 擋著不能收工，只好自行改了不在它所有權清單裡的 `src/api/<模組>.spec.ts`（事後由 ruling 追認）。**兩筆都是靜默投遞失敗長出來的假象**，而領導對著錯的原因做了裁定。
- 為什麼**不**只補 `herdr agent rename`（領導在事故現場的救火）：那治的是這一次。pane 是誰開的、herdr 有沒有重連、rename 有沒有生效，都不在 dkbo 控制之內，而失敗是靜默的；名字是**衍生**的把手，pane id 是**原生**的。為什麼**不**讓 `dk-msg` 一律改用 pane id：`messages.log` 那一欄是人與 `dk-wave-close` 在讀的，`w9:pT` 讀不出是誰。名字負責可讀，pane id 負責送達。
- 測試：265 bats（+9）；stub 補上兩件真 herdr 的行為，否則這個故障在測試裡無從被看見：`HERDR_STUB_MISSING` 讓指定對象回 `agent_not_found`，`agent rename` 會真的改變之後 `agent get` 讀到的名字（`HERDR_STUB_RENAME_NOOP=1` 演靜默失敗）。shellcheck 零警告。

## 0.5.1 — 2026-09-12
- fix(chore): 完成訊號綁上這件雜務的生命期。記錄檔多一欄 `logline=`（建立當下 `_chores/messages.log` 的行數），`dk-chore-close` 只看那之後的行。0.5.0 的撞號守衛擋的是「記錄檔還在就拒絕同名」，但有一條路徑繞過它：一件雜務正常跑完關閉後記錄檔就刪了，而它的 `[DONE]` 永遠留在 append-only 的 `messages.log` 裡；等有人整理逐漸變大的 `_chores/*.md`（agent 編號正是 `count(_chores/*.md) + 1` 算出來的），編號重算回同一個數字，新雜務的記錄檔是乾淨的、守衛不會觸發，而閘門會撿到上一輪的 `[DONE]` 立刻放行 —— `--code` 的話等於合併一個員工從沒回報過的分支。`messages.log` 只增不減、`_chores/*.md` 是人會去清的那一個，所以這不是「會不會」而是「什麼時候」。順帶讓閘門對任何陳舊 `[DONE]` 免疫，不只這個情境。
- fix(chore): `dk-chore-close` 在讀取端也驗 agent 名。`dk-chore` 早就有 `[[ "$agent" =~ ^[a-z][a-z0-9_-]{0,31}$ ]]`，但那是**寫入端**；操作者打的字是從 `dk-chore-close <agent>` 進系統的，而 `$agent` 會組成 `rm -f` 的路徑、也會被內插進 `sed` program。同一條規則在讀取端再擋一次。
- fix(chore): `rollback()` 補上雜務檔與記錄檔。它的契約是「還沒有人進去過就清乾淨」，但先前只清 worktree 與分支；`--code` 雜務在 trap 掛上之後、`herdr agent start` 之前若被 Ctrl+C 或磁碟出事，`$cf` 與 `$crec` 會留下來 —— 而 0.5.0 之後「記錄檔存在 ⟺ 雜務在跑」，一個孤兒記錄檔會讓 `dk-watch --chores` 永遠不退出，且那時 `dk_index_add` 還沒跑，INDEX 裡看不到它。
- 這三條都是 0.5.0 最終審查延後、實跑前重新評估後決定收掉的；其餘延後項維持延後。
- 測試：256 bats（+3）；shellcheck 零警告。

## 0.5.0 — 2026-09-12
- fix(chore): 雜務檔不再一檔兩主。實跑收尾發現兩件事——`dk-chore-close chore-it-19` 回 `no chore file for chore-it-19`（員工把雜務檔整份重寫成自己的報告格式，`成員：`／`branch:`／`pane:` 全沒了）；人工補回欄位關掉之後，`tasks/INDEX.md` 那列仍停在 `working`，而 `dk-chore-close` 回了 0。查下來是**同一個結構缺陷的兩個出口**：雜務檔同時裝著系統的識別碼（`成員：` `branch:` `workspace:` `pane:` `leader:`）與員工的進度（`status:` `touched:` `結果：`），而 `dk-chore` 的第一段提示與 `PROTOCOL.md:60` 正是叫員工去寫那個檔案的。員工要「更新」一個檔案，最自然的動作就是重寫整份。對照組是任務那側：`dk-spawn` 把 agent→pane 寫進 `.panes`，員工從不碰它——**雜務沒有 `.panes` 的對應物**。
- 另外三個出口當時沒被觸發：(1) `dk-watch --chores` 同樣從雜務檔 `sed` 出 `成員：` 與 `leader:`，員工重寫後那件雜務靜默地從 blocked 名單消失；(2) 更糟的是 `[ "$working" = 1 ] || exit 0` 的 `working` 來自掃描所有雜務檔的 `^status: working`，**一個員工重寫自己的檔案會讓整個守望行程退出，連帶放掉同時在跑的其他雜務的 blocked 偵測**；(3) 若 `成員：` 僥倖留著而 `branch:` 掉了，`git merge --no-ff ""` 失敗會吐出 `merge conflict on ; ask the human`——訊息是錯的，而 `herdr pane close ""` 靜默 no-op、pane 留著不關。五個出口裡只有 `no chore file` 那個會誠實報錯。
- feat(chore): 執行狀態搬到 `.dkbo/.sessions/chores/<agent>`（gitignored，`key=value` 純文字，用 `sed` 讀**不 source**——`instr` 來自領導打的字，可能含引號與 `$`）。完成訊號改讀 `tasks/_chores/messages.log` 的 `[DONE]` 行（`dk-msg` 寫的，員工的 markdown 碰不到；`[UNDELIVERED]` 也算完成，因為員工確實交差了只是投遞失敗）。雜務檔從此**整份是員工的，機器完全不讀**。收尾從 `sed -i` 改成 append 一行 `關閉：<時間> done|abandoned — <結果>`：append 不管員工把檔案改成什麼樣都會成功。
- fix(index): `dk_index_set` 沒命中時回非零，六個呼叫點全部接上警告。名稱是 INDEX 的主鍵，而主鍵對不上是靜默的——這是上面第二件事能活到事後才被發現的原因，而六個呼叫點裡有四個在任務那側（人手動整理過 `INDEX.md` 就會踩到同一顆雷）。
- 為什麼**不**把提示語寫得更嚴厲叫員工別重寫整份檔案：那是把正確性押在一個 LLM 對格式的自制力上，對不同 kind、不同檔位、不同上下文長度的員工效果不同，而失敗是靜默的。為什麼**不**多加幾條 fallback 反查（用 branch 或 pane 倒推 agent）：那是在同一個壞結構上疊防線，真相仍住在員工的寫入面，每加一條「真相在哪」就更模糊一分。為什麼**不**給 INDEX 加 id 主鍵：名稱現在由記錄檔供應、開檔時寫一次就不再變，主鍵已經穩定，要補的是失敗的音量不是主鍵。
- `dk-chore-close` 保留 legacy 分支（0.5.0 之前開的雜務沒有記錄檔，走舊的 grep 反查 + `status: done` 閘門），但 **`dk-watch` 刻意不做**：做了就等於「誰在跑」又有兩個真相來源，正是這次要消滅的病。在途舊雜務升級後失去 blocked 守望直到被關掉為止，關閉不受影響。
- 已知代價：雜務檔的 `status:` 從此可能永遠停在 `working`（那是員工的欄位，機器不再改它，真相在 `關閉：` 那行與 INDEX）；員工做完卻忘記跑 `dk-msg` 就關不掉（`--abandon` 會跳過 merge），不加 `--done` 人工覆寫是刻意的——那等於在新界線上開一個後門。
- fix(chore): 最終審查收掉這次改動自己新開的兩個出口（同一個結構缺陷的殘餘）。`[DONE]` 的判定從此錨定在行首的 timestamp（`^[^ ]*`），不再是不設防的 `^.*`——員工可寫的訊息本文含一句偽造的 `-> … [DONE] …` 就能騙過閘門，正是這次要消滅的病換了個地方。`dk-chore` 撞號時（員工刪了自己的雜務檔，agent 編號重算撞上正在跑的那個）現在會先拒絕，不會覆蓋或牽連活著的執行記錄。記錄檔寫入改成 `.tmp` + `mv` 的原子寫，`dk-chore-close` 對 legacy 分支的空 `branch` 也加了防呆，不再把「記錄檔遺失」誤判成「merge 衝突」。
- 測試：253 bats（+13，其中三條是事故本體：員工重寫雜務檔後仍關得掉、員工刪掉雜務檔後仍留下可 commit 的記憶、員工重寫雜務檔不影響守望名單；另兩條是最終審查加的：偽造的 `[DONE]` 不算數、撞號時拒絕且不留第二個 pane）；shellcheck 零警告。

## 0.4.0 — 2026-09-12
- feat(review): 新增第八個設定鍵 `DK_REVIEW_TIER`（`M` 或 `L`，預設 `M` 維持相容）。`dk-review` 的檔位改從它來，`--tier` 仍逐次覆寫。審查是全隊最吃推理的位置，卻跟 dev 同樣預設 M；而 reviewer 是 `--isolated` 唯讀、只讀一個 diff pack + brief、單輪，升到 L 的邊際成本遠低於一個要跑 20–60 分鐘的 dev pane。現在這是一個設定，不是一次改角色檔的手術。
- 為什麼**不**把 `roles/reviewer.md` 的 `M: sonnet/medium` 直接改成 `opus/high`（這是收到的原始提案）：`dk-review` 收 `--tier M|L`，兩個值會解析到同一組旗標，旗標變成**靜默的 no-op**；結案評議的 `dk-review --task --tier L` 從此與例行波審查無異，失去加碼的意義；而 tier 在別處一律是「切片難度」（`dk-spawn`、`dk-chore` 都預設 M），讓某一個角色的 M 改指頂配，同一個字在不同角色就不同義。審查政策本來就住在 `settings.env`（`DK_REVIEW_KINDS` / `DK_REVIEW_MIN` / `DK_REVIEW_TIMEOUT_MIN`），第四把鑰匙也該放在那裡。
- `/dkbo-init` 第 3 步改問八鍵，並在問 `DK_REVIEW_TIER` 時要求先確認 `DK_REVIEW_KINDS` 已有第二個 kind：**密度先於天花板**。0.2.2 加 `dk-wave-close` 第五道閘，正是因為實跑兩波都派了 claude + codex、兩波都只有 claude 進裁定，`DK_REVIEW_MIN=1` 讓領導每次都合法地靜默放行，多模型審查的實際生效率是 0。換一個不同模型抓到的錯誤類別，跟同一個模型想得更久抓到的，不是同一批。
- 測試：240 bats（+6，其中一條釘住出廠預設仍是 M、一條釘住 `roles/reviewer.md` 的 tier 語義沒被動過）；shellcheck 零警告。

## 0.3.1 — 2026-09-12
- fix(chore): `dk-chore` 不再把正在工作的員工腳下的 worktree 與分支刪掉。兩個缺陷疊在一起造成一次實際的資料遺失（下游專案 A 的 `chore/chore18`，員工改完 `GameModule.vue` 尚未 commit，整個 worktree 與分支消失，`git branch -a` 也查無此分支）：(1) 第一段提示用的是 `--wait --timeout 60000`，而 `herdr agent prompt --wait` 的預設語意是等**這一輪跑完**（`--help`：matches idle, done, or blocked），任何真的要動手的雜務第一輪都超過 60 秒，於是必然回 timeout；(2) 那個非零在 `set -e` 下觸發了還掛著的 `trap rollback EXIT`，rollback 執行 `worktree remove --force` 與 `branch -D`。**0.2.2 已經針對 `dk-spawn` 修過同一條**（「等這一輪結束 ≠ 提示送到了沒」），但 `dk-chore` 與 `dk-leader` 兩處漏掉了；在 `dk-chore` 這一處它不只是誤判，而是會毀掉工作。
- fix(chore): rollback 的契約收斂成「還沒有人進去過就清乾淨」——`herdr agent start` 一成功就 `trap - EXIT`，而不是拖到腳本最後一行。此後任何一步失敗（`dk_index_add`、`dk-watch`、Ctrl+C）都只報錯不動 worktree：那裡有一個活著的 agent 和它還沒 commit 的改動。提示失敗時 pane 與 worktree 都留著，INDEX 也已寫入（在提示之前），領導可以讀 pane 診斷後重送提示，或 `dk-chore-close <agent> --abandon` 收乾淨。
- fix(leader): `dk-leader` 的第一段提示同樣改成 `--wait --until working --timeout 15000`。領導第一輪要讀 `LEADER.md`、跑 `dk-task-new`、開始寫 brief，一定超過任何合理逾時；舊行為讓一個開得好好的領導 pane 被回報成失敗。這一處沒有破壞性 trap，只是誤報。
- 前例：`_chores/messages.log` 顯示 09-10 23:45 `chore-translator-12` 出過形狀相同的 ESCALATE（`chore-hi-in-144-key` 環境消失）。同一個坑吃掉兩次雜務。
- 測試：234 bats（+3）；shellcheck 零警告。

## 0.3.0 — 2026-09-11
- feat(brief-check): 檔案所有權表新增「獨佔資源」欄（`db`、`port:3000`、`docker`…，逗號分隔），同一波內兩位成員宣告同一個資源即 FAIL。worktree 隔離檔案，**不隔離執行環境** —— 同波兩位 dev 仍會對同一個 dev DB 跑 migration、搶同一個 port、重啟同一組 docker。舊的三欄 brief 照常通過（欄位缺就是沒宣告）。
- feat(watch): 新增 `DK_WAVE_TIMEOUT_MIN`（第七個設定鍵，預設 60 分鐘，0 表示關閉）。`dk-wave-open` 記下 `DK_WAVE_STARTED`，`dk-watch` 超過門檻就推一次 `[TIMEOUT] wave N` 給領導、發一次桌面通知、記一行 process，`dk-wave-close` 收尾時清掉。補的是「員工沒 blocked、reviewer 也沒逾時，但這一波就是卡著不動」這個先前沒有任何守望覆蓋的狀態。訊息走 0.2.1 的 `notify_leader`，送不到會重試。
- feat(herdr): 新增 `lib/herdr.sh` —— `dk_h_soft` 與 `dk_h_note`。dkbo 對 herdr 的呼叫有一種特別危險：吞掉失敗之後還裝作正常。`herdr agent list` 一壞，`dk-watch` 的 `|| return 0` 會讓它每 30 秒安靜地什麼都不做，blocked 與 timeout 永遠偵測不到，而 `process.md` 乾乾淨淨 —— 0.1.5 的 CHANGELOG 已經點名過這件事但沒有動作。現在這類呼叫走 `dk_h_soft`：照樣不崩，但在 `process.md` 留一行 `herdr-degraded: <呼叫>`（每個行程樹只記一次，不洗版），`LEADER.md` 故障段也補了對應處理。
- 範圍裁定（見 `decisions.md`）：**不做**全面收攏 51 個 herdr 呼叫點。失敗就該死的那些非零會自然往上傳，收尾與桌面通知吞掉是對的，硬包一層只是拿 51 處改寫的回歸風險換一個假的抽象；外部評論原本的理由（單一適配點）已由 herdr 版本硬閘與 layer-2 形狀測試涵蓋。
- BACKLOG 清空。
- 測試：231 bats（+8）；shellcheck 零警告。

## 0.2.3 — 2026-09-11
- feat(task-close, chore-close): 結案時把記憶 commit 進主樹。新增 `dk_commit_memory`（`lib/common.sh`）：只 `git add` 並 commit 指定的那幾條路徑（任務目錄、`tasks/INDEX.md`、`decisions.md`；雜務則是雜務檔、`_chores/messages.log`、INDEX），**不碰工作樹上的其他改動**（有測試守住這一點）。先前 `dk-wave-close` 在 worktree 內 commit 程式碼，但任務記憶住在主樹的 `.dkbo/tasks/`，沒有任何腳本碰過它 —— 實跑結案後整個 `tasks/<t>/`（brief、process.md 的 7 條 ruling、每位員工的 state 與 report、report.md）仍是 untracked，一個 `git clean -fd` 就會抹掉，而 README 與 `decisions.md` 都聲稱記憶「進 git」。commit 失敗只警告不擋結案。
- fix(task-new): 領導 pane 的 rename 條件從「完全沒有 agent 名字」改成「還不叫 `leader-<short>`」。pane 只要曾被命名過（例如用 `herdr agent rename` 取過名、或用 `agent start <name>` 起的），rename 就被靜默跳過，而 `dk_leader_name` 固定回 `leader-<short>` —— 員工的 `dk-msg leader` 與 `dk-watch` 的 `[BLOCKED]`／`[TIMEOUT]` 會全部送不到，**且沒有任何警告**，`process.md` 照樣寫得像一切正常。實跑時是手動改名才把訊息接回來的。
- fix(protocol): `[FIXED]` 的方向從「員工→員工」補成「員工→員工、dev→領導」。`LEADER.md` 早就規定領導把 reviewer 的 Important 轉成 `[BUG]` 給 dev、等 dev 的 `[FIXED]` 再重打差異包請 reviewer 複看，但 `PROTOCOL.md` 的類型表沒有這個方向 —— 員工照自己的規範回了 `[DONE]`，於是實跑中 `[FIXED]` 一次都沒出現，RUNBOOK 的驗收條件結構上不可能成立。兩份文件現在對齊，並加了一條測試釘住。
- 測試：223 bats（+4）；shellcheck 零警告。

## 0.2.2 — 2026-09-11
- fix(kinds): claude 員工的權限模式從 `acceptEdits` 改成 `auto`，並加 `--add-dir $DK_PROJECT_ROOT`。實跑（`tests/e2e/RESULTS-2026-09-11.md` ①）顯示 `acceptEdits` 下員工的**每一個協定動作**都在授權之外：讀自己的切片、讀 `PROJECT.md`、寫自己的 state、跑任何 shell —— 因為員工的 cwd 是 worktree 而任務記憶在主樹的 `.dkbo/`。批准一個路徑只會跳出下一個，實跑共人工介入 7 次才走得完一個任務，「領導閒置、員工自己做」根本不成立。對照組是 codex（`-a never -s workspace-write`），整趟零審批。**這是刻意放寬權限**：員工跑在隔離的 worktree 內，`PROTOCOL.md` 的停止條件仍禁止 push／改寫歷史／刪分支／裝依賴／動 `.dkbo/`；要改回嚴格模式就改 `kinds/claude.sh` 一行。
- fix(spawn): `agent start` 失敗時**不再關掉 pane**。實跑中 codex 連續四次 spawn 失敗，原因是 codex CLI 的 `✨ Update available!` 升級提示擋在啟動 —— 但舊行為把 pane（連同那個畫面）關掉，領導只看得到「失敗」兩個字，現場完全無從診斷。現在 pane 保留、`process.md` 記 `spawn <agent> failed: pane <id> kept for diagnosis`，錯誤訊息直接告訴領導怎麼讀它、怎麼收掉。`LEADER.md` 故障段補一條。
- fix(spawn): 第一段提示的等待從 `--wait --timeout 60000` 改成 `--wait --until working --timeout 15000`。`herdr agent prompt --wait` 的預設語意是等**這一輪跑完**（`--help`：matches idle, done, or blocked），不是「提示送到了沒」—— 所以第一輪超過 60 秒的員工會被誤判成 `prompt-failed`，而 `LEADER.md` 會教領導去「重新提示」一個正在工作的 agent，claude 又會把提示排隊，於是它做完後再收到一次同樣的任務。
- fix(msg): `dk-msg` 送不到改成重試（`DK_MSG_TRIES` 預設 3 次、`DK_MSG_RETRY_SEC` 預設 5 秒）才認輸。實跑中 codex reviewer 的 `[DONE]` 在一分鐘內就被判失敗、整筆遺失，而它的報告好端端躺在磁碟上 —— 領導從不知道它交過，於是 `review 1 verdict` 只有一位。
- feat(wave-close): 新增第五道閘：裁定行必須交代每一位真的派出去的 reviewer（`review N spawned` 列出誰就要有誰，沒回來的寫 `<別名>: skipped (<理由>)`）。實跑中兩波都派了 claude + codex，兩波都只有 claude 進入裁定，而 `DK_REVIEW_MIN=1` 讓領導每次都合法地靜默放行 —— 多模型審查的實際生效率是 0，且整個系統看起來一切正常。這道閘讓退化必須被寫下來。
- 測試：219 bats（+2 淨增，另改寫 6 條以對齊新行為）；shellcheck 零警告。

## 0.2.1 — 2026-09-11
- fix(watch): 送給領導的 `[BLOCKED]` 與 `[TIMEOUT]` 不再可能被靜靜吃掉。`dk-watch` 的三處推送（blocked ×2、reviewer timeout）原本直接 `herdr agent prompt` 領導、結果丟棄、標記照寫 —— 而守望觸發的前提正是領導忙著，且「提示送給 working 的 agent 會排隊還是被丟掉」在三個 kind 上都還是 `KIND_PROMPT_QUEUES=unknown`。現在一律走 `notify_leader`：先 `agent wait --until idle --until done`（**有界**，`DK_WATCH_WAIT_MS` 預設 5000 毫秒，背景迴圈不會被卡住），送到才寫 `delivered`；沒送到就留著，下一 tick 重試到送達為止。
- fix(watch): 標記檔從「兩行就算通知過」改成分開的 `notified`（桌面通知已發）與 `delivered`（領導已收到）。桌面通知、`dk_process` 的事件行、以及 reviewer 逾時的 kind 熔斷都只做一次，**且不等領導** —— 熔斷是任務狀態的改變，領導收不收得到訊息都一樣成立。逾時訊息的 `(quota?)` 標記存進標記檔，重試時訊息與第一次逐字相同。
- fix(watch): 雜務那一側同理；`messages.log` 改成送達才記，沒送到不留半筆。0.1.4 之前沒有 `leader:` 行的舊雜務檔沿用原行為（記一行「（無 leader 紀錄）」就收工，不無限重試）。
- docs(leader): 領導回雜務員工那條（`LEADER.md`）是同一個問題的第二處，改成先 `herdr agent wait --until idle` 再 prompt。
- 為什麼不先跑 layer-3 smoke 問出答案：兩條路的終點都是「讓 dk-watch 不要在乎這件事」。直接走那一步是零 token，而且未知數從此不在關鍵路徑上。`KIND_PROMPT_QUEUES` 仍是 unknown，但已不再是安全網的單點。
- 測試：217 bats（+4，含「等 idle 才送」「沒送到就重試且不重複桌面通知」「熔斷不受送達與否影響」「雜務側重試」）；shellcheck 零警告。

## 0.2.0 — 2026-09-11
- feat(leader): 領導這一側的 AI CLI 可選。`settings.env` 新增第六鍵 `DK_LEADER_KIND`（預設 `claude`，`dk_settings` 補預設與 export），`dk-leader` 不再寫死 `claude/opus/high`：kind 取 `DK_LEADER_KIND`，model/effort 取該 kind `KIND_DEFAULT_TIERS` 的 **L 檔**（領導用最高檔），`--kind` / `--model` / `--effort` 仍可逐次覆寫。它也不再自己拼 `--model/--effort`，改走 `dk_kind_args` —— 原本那樣對 codex 會送出它不認的旗標，而且漏掉 `kind_args` 該帶的權限模式。`dk-leader` 先前完全沒呼叫 `dk_settings`，順帶補上。
- feat(init): `/dkbo-init` 第 2 步拆成兩問（領導 kind，預設偵測目前 pane 的 CLI；員工主模型），第 3 步從五鍵變六鍵，並新增入口檔佈線一步。佈線放在 init 而不是 `install.sh`：install 跑在 init 之前，那時還不知道領導是誰，讓它無條件生出 `GEMINI.md` 會在 claude-only 的專案裡塞垃圾。
- refactor(docs): `LEADER.md` 去 claude 化。`/dkbo-init`、「用 add-role skill」這類 Claude Code 專屬呼叫改成指路 `.dkbo/skills/<name>/SKILL.md`（括號註明 Claude Code 的斜線指令），`/clear` 改成「清掉自己的上下文」。一份規範三種 kind 共用，不做 if/else 分歧。
- fix(kinds): `KIND_MODELS` × `KIND_EFFORTS` 的笛卡兒積驗證換成逐 model 宣告的 `KIND_MODEL_EFFORTS`。`agy models` 實測：`gemini-3.1-pro` 只有 `high` 與 `low`，**沒有 medium**，但笛卡兒積會放行 `gemini-3.1-pro/medium`，錯誤要等到 `herdr agent start` 才爆 —— 而那時 pane 已經切出去、`.panes` 也寫了。出廠檔位剛好都避開，所以這個洞一直沒被觸發。`agy` 的 `kind_args` 同時從 `--model <id>-<effort>` 改成 `--model <id> --effort <e>`（實測兩種都可用，但後綴與 `--effort` 同時給會衝突；分開傳較乾淨）。兩件都做才有意義：改傳法不會讓本地擋下不存在的組合。
- fix(docs): README 的 `bash 5` 比實際需求嚴格三個大版本，改成 `bash 3.2+`。`dk_ver_ge` 刻意避開 `sort -V` 就是為了 macOS，而 macOS 內建的正是 bash 3.2 —— 程式碼跑得動，是文件把門檻寫高了。新增 bats 掃 `.dkbo/` 不得出現 bash 4+ 語法（`declare -A`、`mapfile`、`${x,,}` 等），把文件宣稱變成機械閘，跟 0.1.5 對 herdr 做的事同一個路數；該測試會先種一個違規再掃，確認掃描真的有牙齒。
- fix(docs): 補查證出來、README 沒列的真實依賴：`git ≥ 2.17`、`jq ≥ 1.5`、`flock`（軟依賴，缺了 `dk_env_set` 退化成無鎖寫入不會崩）。早先以為需要的 `column`、coreutils `timeout`、python、node 經逐字查證並未被任何程式碼使用（grep 命中的全是註解與 herdr 自己的 `--timeout` 旗標），不列入。
- chore(docs): `docs/` 移出版控（`git rm -r --cached docs/design` + `.gitignore`）。已定案的結論寫進 `.dkbo/decisions.md`，待實作的寫成任務的 `plan.md`；README 與 BACKLOG 的九處引用改成不帶路徑的描述，CHANGELOG 的歷史條目不動（那是當時的事實）。新增 bats 擋住任何進版控的文件再指向 `docs/design`。
- test: 新增 `CHANGELOG` 最上面的版本段必須等於 `.dkbo/VERSION`。先前 `VERSION` 是 0.1.4 而 CHANGELOG 頂端已是未發布的 0.1.5，版本一致性測試只比對 VERSION 與三份 README，抓不到這個落差 —— 那個狀態下推 `v0.1.5` tag 會被 CI 擋。
- 測試：+13 bats；shellcheck 零警告。

### 0.1.5 的內容（未單獨發版，併入 0.2.0）
- feat(herdr): herdr 版本從「文件上的期望」變成實際的閘。`lib/common.sh` 新增 `DK_HERDR_MIN="0.9.0"`（低於即拒跑）與 `DK_HERDR_VERIFIED="0.9"`（`tests/integration/herdr-real.sh` 實測過 JSON 形狀的系列）；`dk_herdr_check` 解析 `herdr --version`，讀不到版本或低於下界就 `dk_die`，高於已驗證系列則每個行程樹提醒一次去跑整合測試。`dk_require_herdr`（每支 dk-* 都會過）與 `install.sh` 都呼叫它 —— install 不要求 `HERDR_ENV`，從普通 shell 安裝仍可。版本比較用自帶的 `dk_ver_ge`（純 bash，逐段十進位比較）而不是 `sort -V` —— `sort -V` 是 GNU 擴充、macOS 的 sort 不保證有，缺了會讓 `dk_herdr_check` 把每一支 dk-* 都判成「herdr 太舊」而全面停擺；字串比較則會把 0.10.0 判成小於 0.9.0。兩個陷阱測試都有覆蓋，另加前導零不被當八進位、`-rc1` 這類後綴忽略、`0.9` 等於 `0.9.0`（刻意與 `sort -V` 不同：對下界檢查而言短版本不是舊版本）。實測 `herdr --version` 20 次共 17ms，擋在每支指令上的成本可以忽略。
- 為什麼需要這道閘：dkbo 對 herdr 的假設（`pane split --ratio` 是 anchor 保留的份、`--amount` 是面積比例、`pane read` 回純文字）是實測 0.9.0 得到的，而 herdr 呼叫的失敗是刻意吞掉的（`dk_layout_even || true`、`agent list || return 0`，見測試「herdr failure is swallowed」）。換版時的表現不是報錯，而是版面悄悄歪掉、`agent list` 取不到 agents 之後 **dk-watch 永遠偵測不到 blocked** —— 整套安全網變成 no-op 而看起來一切正常。
- test(integration): `herdr-real.sh` 開頭印出實際 herdr 版本是否落在 `DK_HERDR_VERIFIED`，超出時提示驗完就把常數往上調。stub 支援 `HERDR_STUB_VERSION` 假裝任何版本。
- 測試：200 個 bats（+7）；shellcheck 零警告。

## 0.1.4 — 2026-09-11
- fix(wave-close): 越界比對從「員工自報的 `touched:` 清單 + 只印警告」改成真正的機械閘。新增 `dk_changed_files`（`lib/ownership.sh`）用丟棄式 index 取 worktree 自本波 base 起的真實變更檔，含未 commit 與未追蹤、`.gitignore` 照舊生效、不碰員工的 index；本波沒有任何成員擁有的檔案一律 `exit 1`（`--force` 例外，並在 process 記 `violation unowned:`）。改到不屬於自己的檔、在 worktree 裡動 `.dkbo/` 規則檔，現在都關不掉這一波。
- feat(wave-close): 自己擁有但沒寫進 `touched` 的檔列為 `unreported change`（警告、不阻擋，記 process）。
- feat(wave-close): 波的 commit 收進腳本。四道閘全過、pane 關完後在 worktree 內 `git add -A && git commit`，訊息預設 `wave N: <成員>`，`-m "<訊息>"` 可覆寫；無變更不空 commit；commit 失敗回非零並記 process。領導不再手動 commit，波的邊界等於 commit 邊界。
- refactor: `wave-open N base <sha>` 的解析收攏成 `dk_wave_base`（`lib/common.sh`），`dk-review-pack`、`dk-resume`、`dk-wave-close` 共用。
- docs: LEADER.md 第 5 步與三則新故障處理、PROTOCOL.md 的 `touched` 說明、兩份 README、`.dkbo/README.md`；`docs/design/2026-09-10-external-review-response.md` 加第 6 節，更正該文第 3 節「三道機械閘」的說法。
- 無主但預期會變的檔（lockfile 之類）不另開設定鍵：要動就在 brief 的檔案所有權表列給某位成員。
- ci: 新增 `.github/workflows/ci.yml` —— 每次 push 與 PR 跑 `tests/run.sh` 與 shellcheck（含 `install.sh`、`kinds/*.sh`，與 README 記載的範圍對齊）；推 `v*` tag 時另驗 tag 等於 `.dkbo/VERSION` 且 CHANGELOG 有該版條目。版本字串一致性做成 bats 測試（`.dkbo/VERSION` 與兩份 README 的版本行、三處 `VER=v…` pin、`install.sh` 與 `dk-version` 的範例輸出共八處必須一致），本機 `tests/run.sh` 就會抓。
- fix(watch): 守望不再會無聲消失。`dk-watch --ensure` 幂等重啟：用 `ps -p <pid> -o args=` 比對完整命令列（不是 `kill -0` —— PID 會被回收，`kill -0` 會把一個無關行程當成 watcher 還活著），死了就重啟並記 `watch restarted`。`dk-spawn`、`dk-wave-open`、`dk-resume` 都會呼叫；`dk-resume` 另外在「本波」段印一行 `watch:` 狀態。原本 watcher 只由 `dk-task-new` 啟動一次，機器睡眠或行程被殺之後 `[BLOCKED]`／`[TIMEOUT]`／kind 熔斷整層就靜靜不見了，而領導的判斷依賴它存在。
- feat(watch): 雜務也有守望了。`dk-watch --chores` 掃 `tasks/_chores/*.md` 裡 `status: working` 的雜務做 blocked 偵測（沒有 reviewer 逾時那套），推 `[BLOCKED]` 給該件雜務自己的領導並記進 `_chores/messages.log`；由 `dk-chore` 幂等啟動，最後一件雜務關掉後自己退出。pid 與 marker 放 `.sessions/`（已被 gitignore）。`templates/chore.md` 新增 `leader:` 欄（`dk-chore` 本來就算出這個值，只是沒寫下來）；0.1.4 之前的雜務檔沒這欄，退化成只發桌面通知。
- 測試：193 個 bats（+29）；shellcheck 零警告。

## 0.1.3 — 2026-09-10
- docs(decisions): 定調路線：一位人類、一位領導、同時 3 到 6 位員工、一個 herdr 視窗；不做 event bus、agent registry 評分、任務 DAG、金額預算。
- docs(design): 新增 `docs/design/2026-09-10-external-review-response.md`，記錄對外部評論的四處事實更正（wave-close 三道機械閘已存在、wave close 與 merge 本來分開、reviewer 為隔離的不同 kind、版本）與逐點裁定。
- docs(backlog): 排入 herdr 呼叫收攏進 `lib/herdr.sh`、整波逾時 `DK_WAVE_TIMEOUT_MIN` 兩項。
- docs(readme): `dk-resume` 隨時可跑當狀態總覽，不必等失憶才用。
- 不改任何腳本。

## 0.1.2 — 2026-09-10
- docs(protocol): 停止條件加「不跑會跳權限確認的指令」（`rm -rf`、`git push`、`git reset --hard`、`git clean`、部署類）。員工跑在 acceptEdits，專案的 `ask` 規則會讓指令停在確認提示等人按，pane 沒人看就永遠卡住；改用不加 `-f` 的單一路徑刪除或工具自帶清理，否則 ESCALATE。
- fix(close): `dk-task-close`、`dk-chore-close` 在 worktree 有未 commit 變更時拒絕結案（exit 1），不再被 `worktree remove --force` 無聲丟掉；要丟才用 `--abandon`。
- fix(close): 合併成功後刪掉 `dk/<short>`、`chore/<slug>` 分支（`branch -d`，只刪已合併的），分支不再隨任務數累積。
- fix(task-new): `worktree add` 之後任何一步失敗都會回收 worktree、分支與半寫的任務資料夾，同名任務可以直接重開。
- refactor(chore): `--code` 雜務改用原生 `git worktree add`（`.worktrees/chore-<slug>`，同樣吃 `DK_WORKTREE_DIR`），不再經 `herdr worktree create` 另開 workspace；員工 pane 從領導 pane 切出。同 slug 的雜務尚未關閉時拒絕重開。舊的 herdr workspace 雜務仍由 `dk-chore-close` 用 herdr 移除並 `git worktree prune`。

## 0.1.1 — 2026-09-10
- fix(chore): 雜務員工改用 `dk-msg leader` 回報。舊做法直接 `herdr agent prompt` 領導，領導忙碌或剛 `/clear` 時訊息會被吃掉，領導永遠不知道要 `dk-chore-close`；dk-msg 會等領導閒置再送，並記到 `tasks/_chores/messages.log`。
- fix(chore): 多行交代不再撐壞 `tasks/INDEX.md`（名稱只取第一行、`dk_index_add` 壓平換行），也不再讓 chore 檔名帶換行（`dk_slug`）。之前多行交代會讓 `dk-chore-close` 找不到檔、INDEX 狀態永遠停在 working。

## 0.1.0 — 2026-09-10
第一個標版本。

- 領導／員工基本流程：`dk-task-new`、`dk-spawn`、`dk-msg`、`dk-wave-close`、`dk-watch`、`dk-resume`、`dk-chore`、`dk-task-close`、`dk-leader`。
- 每波審查閘：`dk-wave-open`、`dk-review-pack`、`dk-review`（1–3 位 reviewer、kind 熔斷）、`dk-wave-close` 三檢查（裁定、dev 報告 `## 測試`、`DK_TEST_CMD`）。
- 事前防線：`dk-brief-check`、成員 brief 切片、員工報告檔、`.dkbo/settings.env`。
- 多人版面：領導佔 tab 1 左欄，員工依格填位，第 5 位起自動開新 tab，關 pane 後動態均分。
- 任務 worktree 改用 `git worktree add`（`.worktrees/<short>`）。
- 真 herdr 0.9.0 驗證：`pane split --ratio` 是 anchor 保留的份、`pane resize --amount` 是面積比例、`pane read` 回純文字。
- 套件名統一為 dkbo，repo `dkbo/dkbo-team`；shellcheck 零警告。
