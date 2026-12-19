# 消除審批停頓
來源：人的口頭需求   需求原文：request.md
分支：dk/noprompt   worktree：（/dkbo-run 交棒時建立）

## 目標（≤3 行）
讓 claude 員工不再停在權限審批等人：已知會跳審批的指令由 PreToolUse hook 當場拒絕並告知替代做法；守望對會自己解開的審批先等它自解；`PROTOCOL.md` 過期的 acceptEdits 敘述改成正面指示。
不做：agy 的資料夾信任詢問、codex 的額度選單、起跑前體檢、額度備援、`dk-metrics`、收 mattpocock 其他 skill；不升版、不 push；領導（`dk-leader`）不掛 hook。

## 全域約束
bash 3.2+；不得使用 bash 4 語法（關聯陣列、${x^^}、declare -A、mapfile）；依賴只有 herdr 0.9.0、git ≥ 2.17、jq ≥ 1.5、flock，不得新增必要依賴；`date -d`／`date -r` 不得使用
shellcheck 零警告；`37_shellcheck.bats` 的檔案集合要加進 `.dkbo/hooks/dk-guard`
否定斷言一律用 tests/helpers.bash 的 refute_grep（grep 類）或 refute（其他指令），不得寫 `! cmd`；`35_test_hygiene.bats` 會擋
既有測試語意不變：不刪、不放寬，只允許新增斷言或隨行為改期望值；`04_docs.bats` 的行數上限不得放寬（`skills/run/SKILL.md` ≤60、`PROTOCOL.md` ≤120）——補規則要改寫既有句子收進去
改任何檔之前先 `grep -l <檔名> tests/unit/*.bats`：引用它的測試檔不在你的可改欄、而你的改動會讓它紅，就 `[ESCALATE]`，不要自己改
`kind_args` 的輸出一個字都不變（`dk-leader` 與 `13_leader`、`23_leader_kind` 共用它）；guard 的旗標走新函式
新增的 settings.env 鍵只有 `DK_GUARD_DENY_RE` 一個；新增的 kinds 變數只有 `KIND_BLOCK_GRACE_SEC` 一個；不新增 bin、不新增 skill；新測試檔只准 `tests/unit/40_guard.bats` 一個
本倉是 public：註解、測試、文件、CHANGELOG 不寫下游專案名與其員工名，一律寫「下游專案 A／B」「某位 qa」
面向使用者與員工的文案是繁體中文；不升版：變更併入 CHANGELOG 的 `## Unreleased` 節，`.dkbo/VERSION` 與 README 的 `VER=` 不動
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill 文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`，不得當編輯路徑
取紅一律 cp 到獨立目錄或 `git archive <base>` 解到暫存目錄做，不在 worktree 用 `git stash`／`git checkout -- <檔>`（同波四人共用一個 worktree）
領導跑的是主樹的腳本、員工是主樹的 `dk-spawn` 開的：本任務的 hook 與守望寬限在本任務內一次都不會生效；report 不得宣稱「本波已用到」，也不要啟動任何 agent 來實測（PROTOCOL 禁止）
守望用畫面文字判審批與額度：`kinds/*.sh` 的 `KIND_BLOCK_RE`／`KIND_QUOTA_RE` 原文與 `PROTOCOL.md` 第 40 行不要整段 `cat` 到終端（用 Read 工具或 `grep -c`），否則你會被誤判成卡審批或撞額度
backend-guard、backend-wire、backend-watch 送出 `[DONE]` 給 leader 之後，再前景送一則同內容的 `[DONE]` 給 backend-docs；backend-docs 等三則都到了才跑完整測試填條數

## 驗收標準
- [ ] AC1 （guard 的判定）新檔 `.dkbo/hooks/dk-guard`（可執行）：從 stdin 讀 Claude Code PreToolUse 的 JSON，取 `.tool_input.command`；判定為拒絕時 exit 2 並在 stderr 印**一行**：`dkbo guard: 已擋下 <樣式名>。<替代做法>。做不到就 dk-msg leader "[ESCALATE] …"，不要換寫法繞過。`；放行時 exit 0、不印任何東西。拒絕清單與各自的替代做法：① `git push`（任何形式）→ 不 push，合併由領導做；② `git reset --hard`、`git clean`（任何旗標）→ 還原單一檔用編輯工具改回，或 ESCALATE；③ `git branch -d`／`-D`／`--delete` → 不刪分支；④ `git stash`（`list`、`show` 以外的子指令與裸 `git stash`）、`git checkout .`、`git restore .`、`git checkout -- <路徑>`、不帶 `--staged` 的 `git restore <路徑>` → 共用 worktree，取紅用 cp 或 `git archive <base>` 到獨立目錄；⑤ `rm` 同時帶遞迴與強制旗標（`-rf`、`-fr`、`-r -f`、`-R -f`、`--recursive --force` 任意順序與合寫）→ `rm -r <一個寫明的路徑>`；⑥ `rm` 的任一參數含未加引號的萬用字元（`*`、`?`、`[`）或命令替換（`$(`、反引號，引號內也算）→ scratchpad 不用清，worktree 內用 `rm -r <一個寫明的路徑>`；⑦ `pnpm deploy`、`pnpm cp` → 部署不是員工的事；⑧ 命中 `DK_GUARD_DENY_RE`（見 AC3）→ 樣式名寫 `專案自訂`
- [ ] AC2 （guard 的比對嚴謹度，`40_guard.bats` 逐條有測試）先把指令依未加引號的 `;`、`&&`、`\|\|`、`\|`、換行切成段，每段去掉開頭的 `VAR=值` 指派與 `sudo`／`command`／`env` 前綴後，只看該段的指令字與其參數。必須**放行**：`git commit -m "fix git push docs"`、`echo "rm -rf /tmp/x"`、`grep -n 'git reset --hard' PROTOCOL.md`、`git stash list`、`git checkout -b feat/x`、`git checkout main`、`git restore --staged a.txt`、`rm -r build/out`、`rm a.txt b.txt`、`rm -f one.png`、`rm "a*b.txt"`、`git branch -a`、`pnpm deployment-check`。必須**拒絕**：AC1 每一類至少一例，加上 `git restore a.txt`、`cd x && git push origin HEAD`、`FOO=1 git push`、`git -C sub push`、`rm -f $S/*.png`、`rm out/*`、`rm -r "$(cat d)"`、`rm -fr build`、`bash -c 'git push'`、`sh -c "rm -rf x"`（`bash -c`／`sh -c` 的字串參數遞迴判一層）。`xargs rm`、`find -delete`、`eval`、背景 `&`、子殼 `(…)`、`{ …; }` 不處理，寫進 report 的「## 疑慮」當已知缺口。**失敗放行**：stdin 不是 JSON、沒有 `.tool_input.command`、沒有 jq 時 exit 0；`DK_ROOT` 沒設或 `settings.env` 讀不到時只略過 `DK_GUARD_DENY_RE`、內建清單照常判（`40_guard.bats` 一條：`DK_ROOT` 指向不存在的目錄時 `git push` 仍被拒）（guard 是省停頓用的，不是安全邊界；邊界仍是 worktree 與 `dk-wave-close` 的 diff 比對）；上方註解寫明這一點
- [ ] AC3 （專案自訂樣式）`settings.env` 新鍵 `DK_GUARD_DENY_RE`（預設空字串＝無）：非空時是一條 ERE，guard 對**每一段**（AC2 切出來、去掉前綴後的文字）比對，命中就拒絕。guard 用 `$DK_ROOT/settings.env` 讀它（`DK_ROOT` 是員工 pane 的環境變數；沒設就略過這一條）。`.dkbo/settings.env` 與 `.dkbo/templates/seed/settings.seed.env` 都加這一鍵與一行註解。`40_guard.bats` 兩條：設了命中會拒絕、空字串不影響
- [ ] AC4 （只掛在員工身上）新檔 `.dkbo/hooks/claude-employee.settings.json`：只含一個 PreToolUse、matcher `Bash` 的 hook，command 是 `"$DK_ROOT"/hooks/dk-guard`（不寫死絕對路徑，`.dkbo/` 要能整個搬）。三個 kinds 檔各加函式 `kind_guard_args`：claude 回 `--settings <DK_ROOT>/hooks/claude-employee.settings.json`（DK_ROOT 展開成當下的絕對路徑），codex、agy 回空字串（契約同 `kind_session_args`）。`dk-spawn` 與 `dk-chore` 把它接在既有參數後面；`dk-leader` 不接。`dk-chore` 另在雜務記錄檔 `.sessions/chores/<agent>` 多寫一行 `kind=<kind>`（`11_chore` 斷言一條）。測試：`07_spawn` 一條（claude 員工的 `agent start` 參數含 `--settings` 與該路徑、codex 員工不含）、`11_chore` 一條（同上）、`13_leader` 不改、`23_leader_kind` 只由 backend-guard 把 settings.env 的 `DK_` 鍵數期望值 11→12（隨 AC3），兩者仍綠（領導參數不含 `--settings`）、`03_kinds` 一條（三個 kind 的 `kind_guard_args` 回傳值）。`install.sh` 的 chmod 涵蓋 `.dkbo/hooks/dk-guard`，`14_install` 補一條斷言。report 記下 `claude --version` 與 `claude --help` 裡 `--settings` 那一行的原文（只看說明，不啟動 agent）
- [ ] AC5 （授權）新檔 `.dkbo/hooks/LICENSE-mattpocock-skills`，內容逐字取自 request.md 末段；`dk-guard` 檔頭註解寫明：做法改編自 mattpocock/skills 的 `skills/misc/git-guardrails-claude-code`（MIT，copyright Matt Pocock），並一句話說明改了什麼（切段比對、擴充清單、拒絕訊息附替代做法、失敗放行）
- [ ] AC6 （守望寬限）`kinds/claude.sh` 新變數 `KIND_BLOCK_GRACE_SEC=150`，上方註解寫依據（實跑 5 次審批都在 30 秒到 2 分鐘內自動拒絕、領導 5 次都裁定不重派）；codex、agy 不設（視為 0，行為與現在完全相同）。`dk-watch` 對寬限 > 0 的 kind：畫面命中審批字樣（`assess` 的那條路）或 herdr 回 `blocked` 時，第一次只記 `.blocked/<agent>` 標記與時間，**不**送 `[BLOCKED]`、**不**叫 `herdr notification show`、**不**記 `blocked <agent>`；之後每一輪若仍卡著且距第一次 ≥ 寬限秒數（herdr 狀態那條路取 `DK_BLOCK_SEC` 與寬限的較大值），才照現在的方式通知一次（訊息開頭 `[BLOCKED] from dk-watch: <agent> 卡在審批` 不變，可在後面補「（已等 <N> 秒未自解）」）。寬限內畫面恢復：刪標記並記 process 一行 `block self-cleared <agent> <N>s`。輪詢（`tick`）、事件訂閱（`--events`）、雜務（`--chores`）三條路行為一致；事件訂閱命中後不得在寬限內搶先通知。雜務模式的 kind 取自雜務記錄檔 `.sessions/chores/<agent>` 的 `kind=<kind>` 行（`dk-chore` 新寫的一行，見 AC4 與共用契約；沒有這一行的舊記錄檔視為寬限 0）；雜務沒有 process.md，自解那一行改寫進 `tasks/_chores/messages.log`：`<dk_now> dk-watch block self-cleared <agent> <N>s`。`09_watch`／`26_watch_events` 補：claude 員工寬限內不通知、寬限內恢復記 `block self-cleared`、超過寬限通知恰好一次、codex 員工照舊當場通知、雜務模式的 claude 員工同樣有寬限。時間用既有測試操縱標記時間戳的手法，不得真的 sleep 150 秒
- [ ] AC7 （PROTOCOL）`.dkbo/PROTOCOL.md`「停止條件」段第二段改寫：刪掉「你跑在 acceptEdits 模式…等人按」的說法；改成正面指示並說明機制——claude 員工的危險指令會被 guard 當場拒絕（訊息以 `dkbo guard:` 開頭），收到就照訊息的替代做法做，做不到就 ESCALATE，不要換寫法繞過；scratchpad 不用清；worktree 內刪檔用 `rm -r <一個寫明的路徑>`，不帶 `-f`、不用萬用字元、不用 `$(…)`。第一段（不 push、不改寫歷史…）語意不變。全檔 ≤120 行；`grep -c acceptEdits .dkbo/PROTOCOL.md` 為 0
- [ ] AC8 （run SKILL）`.dkbo/skills/run/SKILL.md`「故障」段講員工 `[BLOCKED]` 的那一條改寫（不加行，全檔 ≤60 行）：說明 claude 員工的審批守望會先等 `KIND_BLOCK_GRACE_SEC` 秒，所以推來的 `[BLOCKED]` 代表它沒有自己解開，照舊「讀畫面 → 記 ruling → `--resume` 重派並叫它改用不需審批的做法」；process 出現 `block self-cleared` 是它自己解開了、不用處理；被 guard 擋下的指令不會產生 `[BLOCKED]`。`25_docs_policy` 既有斷言（含 `員工 \`[BLOCKED]\``、不得出現「告知人去按審批」）仍綠，並補一條斷言 run SKILL 含 `block self-cleared` 與 `KIND_BLOCK_GRACE_SEC`
- [ ] AC9 （說明文件）`.dkbo/README.md`：settings 鍵的說明處加 `DK_GUARD_DENY_RE`；kinds 契約的說明處加 `kind_guard_args` 與 `KIND_BLOCK_GRACE_SEC`；加一小段「員工 guard」講它擋什麼、只對 claude 員工生效、失敗放行、來源與授權檔位置。頂層 `README.md`／`README.en.md` 若有列 settings 鍵或授權資訊就同步，沒有就不動。`CHANGELOG.md` 的 `## Unreleased` 節追加：feat(guard)、feat(watch)、docs(protocol) 各一條，加一條「升級」提醒（用 rsync 升級的專案要確認 `.dkbo/hooks/dk-guard` 有執行權限；改過 `kinds/claude.sh` 的專案升完要重改；hook 與寬限尚未實跑驗證；150 秒只比觀察到的最長倒數多 30 秒，接近上限的倒數仍可能先送出 `[BLOCKED]`；`DK_ROOT` 路徑含空白時 `--settings` 會被切斷，與既有的 `--add-dir` 同一個限制），並把「測試：N bats（+M）」那一行更新成實跑值
- [ ] AC10 `tests/run.sh` 全綠（含 `35_test_hygiene`、`37_shellcheck` 實跑不是 skip）；每位 dev 的 report「## 測試」附自己 AC 的取紅紀錄

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-guard | .dkbo/hooks/dk-guard, .dkbo/hooks/LICENSE-mattpocock-skills, .dkbo/settings.env, .dkbo/templates/seed/settings.seed.env, tests/unit/40_guard.bats, tests/unit/37_shellcheck.bats, tests/unit/23_leader_kind.bats, tests/unit/34_kind_down.bats | .dkbo/bin/**, .dkbo/lib/**, tests/helpers.bash, tests/stub/** | — |
| backend-wire | .dkbo/hooks/claude-employee.settings.json, .dkbo/kinds/**, .dkbo/lib/kinds.sh, .dkbo/bin/dk-spawn, .dkbo/bin/dk-chore, .dkbo/install.sh, tests/unit/03_kinds.bats, tests/unit/07_spawn.bats, tests/unit/11_chore.bats, tests/unit/14_install.bats | .dkbo/bin/**, .dkbo/lib/**, .dkbo/hooks/**, tests/helpers.bash, tests/stub/** | — |
| backend-watch | .dkbo/bin/dk-watch, tests/unit/09_watch.bats, tests/unit/26_watch_events.bats | .dkbo/lib/**, .dkbo/kinds/**, .dkbo/bin/**, tests/helpers.bash, tests/stub/** | — |
| backend-docs | .dkbo/PROTOCOL.md, .dkbo/skills/run/**, .dkbo/README.md, README.md, README.en.md, CHANGELOG.md, tests/unit/04_docs.bats, tests/unit/25_docs_policy.bats, tests/unit/21_version.bats | .dkbo/bin/**, .dkbo/lib/**, .dkbo/kinds/**, .dkbo/hooks/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| 守望寬限變數 | backend-wire | backend-watch, backend-docs | `kinds/claude.sh` 一行 `KIND_BLOCK_GRACE_SEC=150`；codex、agy 不設。讀法：source 該 kind 檔後取 `${KIND_BLOCK_GRACE_SEC:-0}`；讀取的程式寫在 `dk-watch` 內（`lib/kinds.sh` 不為它加函式）。backend-watch 的測試自己在夾具的 kinds 檔寫入這個變數，不依賴 backend-wire 先交件 | 動它要先 ESCALATE |
| guard 介面 | backend-guard | backend-wire, backend-docs | 路徑 `.dkbo/hooks/dk-guard`（可執行，stdin 讀 PreToolUse JSON）、`.dkbo/hooks/LICENSE-mattpocock-skills`；settings 鍵 `DK_GUARD_DENY_RE`；拒絕訊息以 `dkbo guard: 已擋下` 開頭、exit 2；失敗放行 | 動它要先 ESCALATE |
| guard 接線 | backend-wire | backend-docs | 路徑 `.dkbo/hooks/claude-employee.settings.json`（command 是 `"$DK_ROOT"/hooks/dk-guard`）；函式 `kind_guard_args`（claude 回 `--settings <DK_ROOT 絕對路徑>/hooks/claude-employee.settings.json`，codex、agy 回空）；`dk-spawn`、`dk-chore` 接、`dk-leader` 不接 | 動它要先 ESCALATE |
| 自解的記錄行 | backend-watch | backend-docs | 任務：process 一行 `block self-cleared <agent> <N>s`；雜務：`tasks/_chores/messages.log` 一行 `<dk_now> dk-watch block self-cleared <agent> <N>s`（N 是從第一次看到審批到恢復的秒數）；`[BLOCKED] from dk-watch: <agent> 卡在審批` 開頭不變 | 動它要先 ESCALATE |
| 雜務記錄檔 kind 行 | backend-wire | backend-watch | `.sessions/chores/<agent>` 多一行 `kind=<kind>`，與既有欄位同格式；缺這一行視為寬限 0。backend-watch 的測試在夾具自己寫這一行，不等 backend-wire 交件 | 動它要先 ESCALATE |

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-guard | AC1–AC3、AC5：`dk-guard` 的切段比對與拒絕清單、`DK_GUARD_DENY_RE`（含兩份 settings 檔）、授權檔與檔頭註解、`37_shellcheck` 的檔案集合。先寫紅測試再實作 | L | 40/37 全過；shellcheck 零警告；report 的「## 測試」有紅綠 | 預設 |
| 1 | 實作 | backend-wire | AC4，以及 AC6 的 `kinds/claude.sh` 變數那一行與註解：settings JSON、三個 kinds 的 `kind_guard_args`、`KIND_BLOCK_GRACE_SEC=150`、`dk-spawn`／`dk-chore` 接線、install 的 chmod（`dk-guard` 由 backend-guard 建檔，你的測試在夾具裡自己放一個假檔，不依賴他先交件）。先寫紅測試再實作 | M | 03/07/11/14 全過；13/23 未改且仍綠；shellcheck 零警告；report 的「## 測試」有紅綠 | |
| 1 | 實作 | backend-watch | AC6（`dk-watch` 與測試的部分）：三條路的審批寬限與 `block self-cleared` 行。先寫紅測試再實作 | M | 09/26 全過；shellcheck 零警告；report 的「## 測試」有紅綠 | |
| 1 | 實作 | backend-docs | AC7–AC9：PROTOCOL 停止條件第二段、run SKILL 的 `[BLOCKED]` 條、`.dkbo/README.md`、CHANGELOG Unreleased。名稱與行格式照「共用契約」表逐字抄；等另三位的 `[DONE]` 都到了，在 worktree 跑完整 `tests/run.sh`，把 CHANGELOG 的測試條數填成實跑值再送 `[DONE]` | M | 04/21/25 全過；全套實跑綠（紅了對擁有者送 `[BUG]` 並回報 leader）；CHANGELOG 測試條數等於實跑值 | |
