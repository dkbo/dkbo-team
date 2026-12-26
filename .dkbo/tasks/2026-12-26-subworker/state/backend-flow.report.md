# subworker-backend-flow 報告（波 1）
## 做了什麼
- 共用契約（`.dkbo/lib/common.sh`）：`dk_session_key`、`dk_subagents`（直接讀綁定任務的 `.task.env`，不必先 `dk_task_env`）、`dk_require_host`；`dk_task_env` 先 unset 再讀 `DK_TASK_WORKERS`；`dk_settings` 多 `DK_WORKERS`（預設 panes）；最低版本 `DK_CLAUDE_MIN`。
- AC1、AC2、AC3(a)（`dk-task-new`）：`--workers`、凍結、`workers <值>` 行；佇列任務固定 panes（說明印在 stderr，stdout 仍只有任務目錄）；前置缺的一次列完。
- AC3(d)（`dk-brief-check`）：非 claude 的成員、審查欄（含「預設」時的 `DK_REVIEW_KINDS`）印 WARN。
- AC8：`dk-task-new`、`dk-leader --run`、`dk-resume`、`dk-task-close`、`dk-status` 在子代理任務都不叫 herdr（人在 herdr 裡開也一樣）。
- AC9：`install.sh` 連定義檔、補 `.gitignore`、沒 herdr 改警告。本倉 `.gitignore` 也加這一行。
- AC10 定義檔：`.dkbo/agents/dkbo-worker.md`。
- 端到端：`tests/unit/59_workers_e2e.bats`。
- 測試輔助（`tests/helpers.bash`）：`no_herdr`、`claude_host [session]`、`FIXTURE_WORKERS`；`setup_project` 多洗掉 Claude Code 的環境變數。

判斷過的小事：
- `DK_WORKERS` 設定值不合法時，就算有給合法的 `--workers` 也 exit 1（壞設定早點看到）。
- `--workers` 跟 `--gate1` 一起給會 exit 1（模式已凍結）。
- 換 session 改綁時不拿掉舊 session 的綁定，結案才一次清掉所有 `cc-*`。
- process.md 會進版控，交棒行寫 `handoff run-leader subagents`，不記 session 編號。
## 測試
### 紅
tests/run.sh tests/unit/01_common.bats
not ok 31 subworker: dk_session_key …：dk_session_key: command not found（31–34 四條紅）
tests/run.sh tests/unit/05_task_new.bats -f subworker
not ok 1、2、3、4、7、8（`grep -qx 'DK_TASK_WORKERS="panes"'`、`run dk-task-new login x --workers subagents` failed；5、6 兩條守既有行為，本來就綠）
tests/run.sh tests/unit/13_leader.bats -f subworker ／ tests/run.sh tests/unit/10_resume.bats -f subworker
not ok 13 的 1–4（第 5 條守既有行為，本來就綠）、10 的 1–4（dk: not running inside herdr）
12_task_close、38_status、16_brief_check、14_install 各檔 -f subworker
12：4 條紅（dk: not running inside herdr）；38：1 條紅；16：2 條紅（只印 OK）；14：3 條紅（沒有 symlink；沒 herdr 時 exit 127），AC10 定義檔那條寫的時候檔已在，本來就綠
### 綠
tests/run.sh tests/unit/{01,05,10,12,13,14,16,23,38,59}（各檔分開跑整檔）
01 34/34、05 86/86、10 27/27、13 45/45、14 29/29、16 70/70、23 12/12、38 17/17、59 1/1、36 13/13、48 56/56（斷言沒改）；12 是 118/119，紅的那條見下
tests/run.sh --changed origin/beta --shard 1/4 … 4/4（四片並行，合起來就是整套 76 檔 2053 條）
2002 條過、51 條紅，逐條查過：
- 41_metrics 42 條：backend-disp 的 lib/review.sh 載入路徑，他已修，重跑 41 整檔 43/43。
- 基底（`git archive HEAD` 解到暫存目錄）同樣紅、屬本機環境：09 兩條（訊息長度 ≤200）、26 一條（訂閱器行程）、39 三條（listen 行程）。12「沒有 flock」一條也在基底重跑過，原因是本機 PATH 前面有 rm 包裝。
- 45「pushurl 是同一個倉」一條：代理擋外連（403）；基底也紅是領導的結論，我沒有自己在基底重跑。
- **還紅、不是環境**：21_version「every dkbo version string」。README 寫了 2.1.292，那條測試只放行 2.1.277／281／285。README 是 backend-docs 的檔，21_version.bats 沒有人擁有，已升報領導。
37_shellcheck（PATH 加上領導給的 shellcheck）
8/8，零警告；在 backend-disp 最後幾處修正之前跑的
測試閘是在同波夥伴還在改檔時跑的，之後只重跑了 41、35、59、38、21、39，沒有再跑整套；結波那一次才是最終版。
## 自我審查
- 38 我寫的新測試第一次跑紅：夾具有兩個 beta，測試選錯對象，改的是測試不是程式。
- 子代理任務在 herdr 內外都斷言「假 herdr 的呼叫紀錄是空的」（05、12、13、10、59）。
- 59 的員工動作由測試代打，但身分、路徑、環境變數都取自真的派工檔；沒有起真的子代理。
## 疑慮
- 定義檔的 frontmatter hook 只驗了指令本身擋得住，真的 Claude Code 會不會載入要看波 2 的 AC12。
- （`dk-leader --run` 收下 `--kind` 等旗標不提示的事，返工已修）
## 返工（波 1 審查，fix2）
1. `dk-leader --run` 中斷後重跑：根因是捷徑只看 `.repos` 在不在，而它在切 worktree 之前就寫好。改成要 `DK_WORKTREE`、`DK_BASE` 非空且每一列的 worktree 都在；不成立就收掉重切、鉤子重跑。
   - 先全部查過才動手。worktree 有未 commit 的變更（含未追蹤）、分支上有新 commit、或路徑不是 worktree 卻有檔案 → 報錯寫明怎麼處理，不刪任何東西。
   - 加了一把鎖：前一次 `--run` 或它的依賴鉤子還活著就報「還在跑」，不會把它正在切的 worktree 收掉。
   - 順帶：已結案的子代理任務再跑 `--run` 會報錯（否則新的判斷會把它重切出來）。
2. `dk-session`：也認整行的 `handoff run-leader subagents`。
3. 結案時 `.sessions/none` 綁的是這個任務就清，綁別的不動。
4. `--kind`／`--model`／`--effort` 在子代理任務的 `--run` 印一行「用不到，已忽略」。
### 紅
bats -f 'subworker fix2' tests/unit/{13_leader,12_task_close,47_session_hook}.bats
13：7 條全紅（例：not ok 1 鉤子跑到一半被砍 → 重跑收掉重切…；not ok 2 …「沒切 shared」）；12：1 條紅（綁別的任務不動那條守既有行為，本來就綠）；47：1 條紅
### 綠
bats -f 'subworker fix2' tests/unit/{13_leader,12_task_close,47_session_hook}.bats
13 7/7、12 2/2、47 1/1
受影響的整檔：13 52/52、47 29/29、10 27/27、59 1/1、35 5/5、37 8/8（有 shellcheck）；12 是 120/121，紅的是已知環境紅「沒有 flock」。
改了 dk-leader:152 的 SC2337（here-string）之後重跑：37 8/8、13 52/52、59 1/1。照返工單沒有跑整套，由結波跑。
## 返工 2（第 2 輪複看，fix3）
1. 半成品裡有被 gitignore 的檔：整個資料夾改名成 `<worktree>.kept-<N>` 留著、印出位置，再重切；沒有才直接收掉。改名前先拿掉裡面的 `.git` 指標，否則重切的 worktree 用同一個登記名，在舊資料夾下 git 指令會動到新的那一個。
2. 收之前核對那個 worktree 簽出的是 `dk/<短名>`、而且屬於同一個 repo；不是就報錯，什麼都不動。
3. 鎖被佔的訊息加上 `fuser <鎖檔>`，並提醒可能是鉤子留下的常駐程式。
留著的 `.kept-<N>` 結案時不會自動刪，要人自己刪。
### 紅
bats -f 'subworker fix3' tests/unit/13_leader.bats
not ok 1（沒有印 .kept-1、直接收掉）、not ok 2（沒擋別的分支的 worktree）、not ok 3（訊息沒有 fuser）
### 綠
bats -f 'subworker fix' tests/unit/13_leader.bats
10/10（fix2 七條、fix3 三條）
最終版整檔：13 55/55、59 1/1、37 8/8（有 shellcheck）、35 5/5。
## 返工 3（第 3 輪複看，fix4）
專案路徑經過 symlink 時，改名留存後登記收不掉。根因：`git worktree list` 印真實路徑，而程式拿 symlink 路徑比字串。
- 新增 `real_path`：從還在的那一層上層資料夾取 `pwd -P`，再接回後面的名字，`$rwt`（或它的上層）已不在也算得出來。登記一律用它比、用它收。
- 沒有用 `git worktree prune`；測試確認人自己另一個「資料夾暫時不在」的 worktree 登記還留著。
### 紅
bats -f 'subworker fix4' tests/unit/13_leader.bats
not ok 1、not ok 2：error: cannot delete branch 'dk/login' used by worktree at <真實路徑>
### 綠
bats -f 'subworker fix' tests/unit/13_leader.bats
12/12（fix2 七條、fix3 三條、fix4 兩條）；整檔（37 有 shellcheck）：
13 rc=0 1..57 ok=57 not_ok=0
59 rc=0 1..1 ok=1 not_ok=0
37 rc=0 1..8 ok=8 not_ok=0
35 rc=0 1..5 ok=5 not_ok=0

# 波 2（整枝評議修復：reviewer-b Important 1）
## 做了什麼
- `dk-resume`：`DK_AGENT` 非空、自己的任務（`DK_TASK_DIR`）是子代理模式、又帶名字 → 只印那個任務的恢復包，stderr 一句「dk-resume: 你是子代理 <名>，只看不改綁定」。不寫 `.sessions`、不起守望、不動任何檔。
- `dk-guard`：`SUB_RULES` 的 `dk-resume` 從放行改成 `只准 dk-resume -`。沒有 `agent_id` 時判定不變。
- 根因：子代理與領導共用 session（在 herdr 裡共用 pane），`dk-resume <短名>` 照 `dk_session_key` 寫到的是領導的綁定。
- 另外發現：帶著派工檔環境變數時，舊碼印的是自己任務的內容（`DK_TASK_DIR` 蓋過綁定），綁定卻改到別的任務，畫面上看不出異狀。只看的路徑改成印指名的任務。
- 領導（`DK_AGENT` 空）與多窗格員工的行為不變，有對照測試。
## 測試
### 紅
tests/run.sh tests/unit/10_resume.bats -f 'subworker review' ／ tests/run.sh tests/unit/40_guard.bats -f 'subworker review'
10：not ok 1、2（沒有只看：綁定照舊路徑改掉、印的是自己任務）；40：not ok 1「沒擋：dk-resume other」
（10 的第 3 條對照當時也紅，是我比對的字串「只看」撞到 brief 範本內文，改成「只看不改綁定」）
### 綠
tests/run.sh tests/unit/10_resume.bats -f 'subworker review' ／ tests/run.sh tests/unit/40_guard.bats -f 'subworker review'
10 3/3、40 1/1
整檔（LC_ALL=C.UTF-8，五檔同時跑；37 的 PATH 加上 shellcheck）：10 30/30、40 46/46（1 條 skip：root 不受唯讀目錄限制）、37 8/8、35 5/5、59 1/1
照返工單沒有跑整套。
## 自我審查
- 10 的輸出有 `sh: 0: getcwd() failed` 雜訊；`git archive HEAD` 的基底跑同一檔也有，與這次無關。
## 疑慮
- 資料夾沒信任（guard 不跑）且子代理沒帶派工檔環境變數時，`dk-resume <短名>` 仍會改綁：腳本分不出他和領導（兩者 `DK_AGENT` 都空）。
