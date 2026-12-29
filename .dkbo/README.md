# dkbo

以 herdr 為底的多模型 AI 團隊：一位領導（Claude Code）在主 pane 審查需求、拆波、派工、決策；員工（claude / codex / agy）各佔一個 pane 實作、測試、互相傳訊；所有記憶是小型 markdown，領導失憶可一鍵恢復。設計文件見原始 repo 的 docs/。

## 前置需求
- herdr ≥ 0.9.0（`herdr --version`），且你在 herdr 的 pane 裡（`echo $HERDR_ENV` 印 `1`）。版本不是只寫在文件上：`install.sh` 與每支 dk-* 都會驗。只用子代理模式可以不裝 herdr（見「派工方式」）：子代理任務的 dk-* 不檢查它，`install.sh` 沒看到只警告；版本太舊照舊擋。
- git ≥ 2.17、jq ≥ 1.5、bash 3.2+（macOS 內建的就夠）。`flock` 是軟依賴：缺了 `dk_env_set` 退化成無鎖寫入，不會崩。
- 至少一個 AI CLI：`claude` / `codex` / `agy`。領導這一側用哪個由 `settings.env` 的 `DK_LEADER_KIND` 決定（預設 `claude`，`/dkbo-init` 會問）；其餘當員工與第二、第三意見。
- 目標專案是 git repo，且工作樹乾淨。

## 多 repo 專案（前後端分倉）
`settings.env` 的 `DK_REPOS` 空字串是單 repo 模式（既有行為不變）；設了它（`/dkbo-init` 會問，見「日常使用」的交棒段），一個任務就會對每個 repo 各切一個 worktree。前端 repo 通常要裝依賴才能跑測試，用 `DK_SETUP_CMD`／`DK_SETUP_CMD_<名>` 這個鉤子，在每個 worktree 切好之後、乾淨環境裡各跑一次，建議寫法：
```bash
DK_SETUP_CMD="pnpm install --frozen-lockfile --prefer-offline"
```
`--frozen-lockfile` 不讓安裝過程改寫 lockfile，`--prefer-offline` 讓 pnpm 的 content-addressable store 盡量用本機已有的套件做 hardlink，一個新 worktree 的安裝多半幾秒內完成。兩個坑：
1. `git worktree add` **不會複製 `node_modules`**（它是 gitignored）——每個 worktree 都要自己裝一次，這正是 `DK_SETUP_CMD` 存在的理由，不要以為漏掉這步也沒關係。
2. **不要 symlink 主樹的 `node_modules`** 省裝依賴的時間：任務分支改了 lockfile 時，worktree 會透過 symlink 拿到主樹當下的舊依賴而不是自己 lockfile 對應的版本；而且 symlink 出來的 `node_modules` 會變成全隊共用的執行環境，一個任務裝壞的套件會波及其他 worktree。鉤子失敗只警告不 rollback，log 在 `tasks/<t>/setup.<名>.log`。

## 產品資料夾與多倉
一個產品由多個 repo 組成（前端、後端、相關服務）時，照固定的位置放：`~/ws/<產品>/<repo>`，根目錄可用環境變數 `DK_WS` 換（預設 `$HOME/ws`）。產品資料夾自己是一個小 git 倉（主 repo，`DK_REPOS` 裡叫 `hub=.`），只放 `.dkbo/`、`AGENTS.md`、`README.md` 與 `.gitignore`；底下的 repo 各自獨立、寫進 `.gitignore`。只有一個 repo 的產品也照放。產品本身就是程式 repo（`DK_REPOS` 空）的例外形態也認得：`list`、`check`、`upgrade` 照常，`add`、`remote` 不適用。

### `dk-ws`
在任一個裝了 dkbo 的地方跑 `.dkbo/bin/dk-ws`；`init` 複製的、`upgrade` 更新用的，就是執行指令的那一份。所以要從乾淨的 dkbo 來源跑（例如剛 clone 下來的 dkbo 原始碼倉）：來源是一般安裝的專案時，它自訂或改過的角色會被當成發佈內容，帶進新產品與所有被更新的產品。

| 指令 | 做什麼 |
|---|---|
| `dk-ws`、`dk-ws list` | 一個產品一列：名字、顯示名、dkbo 版本、repo 數、進行中任務、待決數、是否在跑佇列 |
| `dk-ws init <產品> [--display "<顯示名>"]` | 建產品資料夾：把執行這支指令的 `.dkbo/` 的發佈內容複製過去（不含任務紀錄與設定）、跑 `install.sh`、做第一個 commit；產品名要合 `[a-z][a-z0-9-]{0,30}`；資料夾已存在就拒絕 |
| `dk-ws add <產品> <來源> [--name <名>] [--move "<人的原話>"]` | 放一個 repo 進產品：來源是 URL、scp 寫法或本機 bare 倉就 `git clone`；是本機資料夾一定要 `--move`（用 `mv` 搬，未 commit、未追蹤、gitignore 的檔原樣保留） |
| `dk-ws check [<產品>]` | 只讀檢查：`DK_REPOS` 對不上資料夾、repo 沒寫進 `.gitignore`、資料夾是 git 倉卻沒寫進 `DK_REPOS`、缺測試指令、主工作樹不乾淨或 detached、版本落後、多 repo 產品的產品資料夾或總目錄有擋住 `AGENTS.md` 的檔（見「入口檔」）；有問題 exit 3（`hub` 缺 `DK_TEST_CMD` 不報，但 `hub` 有程式變更時 `--auto` 會因此退回） |
| `dk-ws upgrade [<產品>…] "<人的原話>"` | 更新產品的 dkbo，省略產品＝全部 |
| `dk-ws remote <產品> "<人的原話>" [--repo <擁有者/名稱>]` | 用 `gh` 建私有紀錄倉（預設 `<登入帳號>/<產品>-dkbo`），確認是 private 才加成 `origin` 並推主分支 |

退出碼：0 成功、1 執行失敗、2 用法或前置不過、3 `check` 查到問題。

- **要人的原話**：搬移（`--move`）、更新（`upgrade`）、建倉推送（`remote`）都只認人親口的一句話（規則同 `dk-pending grant`：單行、至少 4 個字、不收代號）；`upgrade` 最後一個參數長得像產品名也不收。
- **員工不能寫**：員工 pane（`DK_AGENT` 非空）跑 `init`、`add`、`upgrade`、`remote` 一律 exit 2；`list`、`check` 只讀、不擋。
- **絕不刪使用者的檔案**：目的地已存在就拒絕、不覆蓋（唯一會移除的是內容只有 `@AGENTS.md` 的產品層 `CLAUDE.md`，見「入口檔」）。路徑含空白也拒絕（`DK_REPOS` 用空白分隔）。
- repo 名省略時取來源的資料夾名或倉名；要合 `[a-z][a-z0-9_]{0,15}`（不能有 `-`）、不能是 `hub`、不能重複，不合就用 `--name` 指定。
- `add` 的前置：產品沒有進行中的任務、佇列或雜務，主 repo 的 `settings.env` 與 `.gitignore` 沒有未 commit 的改動。`--move` 另要求來源是 git 倉根（不是符號連結、linked worktree 或 submodule）、不在別的產品底下、它自己的 dkbo 沒有任務／佇列／雜務在跑、沒有 agent 或程式還在它底下工作（問不到 herdr 就不搬；herdr 沒回報工作目錄的 agent 只提醒、請你自己確認）、同一檔案系統、沒有做到一半的 merge／rebase 之類；有 linked worktree 會 `git worktree repair`（要 git 2.30 以上）。搬完 HEAD、分支、`git status` 跟搬前不同就搬回去。來源裡已有 `.dkbo/` 只提醒、不動。加完照它印的鍵名補 `DK_TEST_CMD_<名>`（要裝依賴再補 `DK_SETUP_CMD_<名>`）。
- `upgrade` 只換發佈內容；`tasks/`、`decisions.md`、`settings.env`、`PROJECT.md`、`.sessions/` 與自訂角色檔不動。只有角色檔改過才不換、列出來請你比對（找不到上次 `init`／`upgrade` 的基準也當成改過）；其餘發佈檔（`bin/`、`lib/`、`VERSION` 等）改過也照換，並列出來，舊版在 git；查不到基準時會印一行說明，再列出與新版不同而被換掉的檔。新版已移除的發佈檔：沒改過就刪、改過就留著並列出。有任務、佇列或雜務在跑的產品跳過；要換的檔有未 commit 的改動，或內容與新版不同而沒被 git 追蹤（含被 ignore，換了救不回），整個產品跳過；版本等於或新於來源的不降版。新版 `settings.env` 多出的鍵只列出、不代寫。某個產品更新失敗就還原它、續跑下一個，最後彙總（有失敗 exit 1）。
- `remote` 推送失敗，排除後重跑同一個指令只會補推；已有指向別處的 `origin`、或主分支已經推過就拒絕。

### 入口檔：多 repo 產品只用 `AGENTS.md`
多 repo 產品（`DK_REPOS` 非空，只有 `hub=.` 也算）的產品資料夾只用 `AGENTS.md`：`dk-ws init`、`dk-ws upgrade`、手動重跑 `install.sh` 都不建 `CLAUDE.md`。Claude Code 只要在目前資料夾或任一上層看到 `CLAUDE.md`、`.claude/CLAUDE.md` 或 `CLAUDE.local.md`，預設就不讀 `AGENTS.md`（使用者層 `~/.claude/CLAUDE.md` 與管理者層的不算）；產品層放一個，底下只有 `AGENTS.md` 的 repo 就讀不到自己的規則。單 repo 專案照舊用 `CLAUDE.md`（`@AGENTS.md`）。

- **舊產品升級**：產品層的 `CLAUDE.md` 是一般檔且只有 `@AGENTS.md` 就移除並印一行；已進版控而有未 commit 改動、git 查不到它的狀態、`settings.env` 有語法錯誤時都不刪、只提醒；手動跑 `install.sh` 移除的要自己 commit。有其他內容或是 symlink 的一個字都不動，印一行提醒：把內容併進 `AGENTS.md` 後自己刪掉它，或改下面的使用者層設定。`AGENTS.md` 本身是指向 `CLAUDE.md` 的 symlink 時，先把它換成一般檔再刪。
- **檢查**：`dk-ws check` 對多 repo 產品列出產品資料夾與總目錄（`$DK_WS`）裡的上述三種檔；使用者層設定已是兩種都讀時不列。它只看這兩層：總目錄更上層的（例如總目錄是 `~/ws` 時的 `~/CLAUDE.md`）一樣會擋，但不會列；使用者層設定只認 `~/.claude/settings.json`，用 `CLAUDE_CONFIG_DIR` 換過設定資料夾的人就算設好了仍會被列。
- **版本**：直接讀 `AGENTS.md` 要 Claude Code 2.1.277 以上；更舊的版本只讀 `CLAUDE.md`，任何設定都沒用，要升級。2.1.281 之前，部分環境（如 Bedrock、關閉遙測）仍讀不到。
- **底下 repo 自帶 `CLAUDE.md`**（或 `.claude/CLAUDE.md`、`CLAUDE.local.md`）：在那裡開的 session 預設讀不到產品層的 `AGENTS.md`。dkbo 員工仍拿得到 dkbo 的規範（首段提示指名主樹的角色檔、`PROTOCOL.md`、`PROJECT.md`），但你自己寫在產品層 `AGENTS.md` 的規則他們一樣讀不到；要兩層都讀就用下面的設定。dkbo 不新增、不修改底下 repo 的這些檔。
- **兩種都讀的設定**（兩層都要讀，或不能移除某個 `CLAUDE.md` 時）：寫在 `~/.claude/settings.json`（`--settings` 與管理者設定也認，專案層的忽略）。它不是頂層鍵，2.1.285 之前外掛 id 是 `agents-md@builtin`；已有 `pluginConfigs` 就併進去：

```json
{"pluginConfigs":{"cc-plugin-agents-md@builtin":{"options":{"instructionFiles":"claude-md-and-agents-md"}}}}
```

- **資料夾名有 `-`**：`DK_REPOS` 的名字不能有 `-`，資料夾名可以，例如 `web_admin=web-admin`。`dk-ws add` 的資料夾名就是 repo 名，這種要手動：把 repo 放進產品資料夾、在 `settings.env` 的 `DK_REPOS` 加 `web_admin=web-admin`、`.gitignore` 加 `/web-admin/`、補 `DK_TEST_CMD_web_admin`，commit 後跑 `dk-ws check`。

### 多倉任務的自動合併
結案方式選了自動合併的多 repo 任務，一樣由 `dk-task-close --auto` 收，十個條件（見「日常使用」的「結案方式」）逐 repo 判，任一不成立就退回並寫明是哪個 repo。與單 repo 不同的地方：

- **哪些 repo**：只接、只測、只合有變更的 repo（任務分支有該 repo 主分支沒有的 commit）。任一個 repo 的主工作樹是 detached HEAD、或要合的 repo 有做到一半的 merge → exit 1，什麼都不合。
- **接主分支**：有變更的 repo 各自判斷要不要接，要接就在它的 worktree merge。任一個 repo 衝突 → 每個 repo 這次的接入都還原、列出哪個 repo 哪些檔（exit 3，`--auto` 是 6）；還原不了的 repo（worktree 有本地變更）會點名並附要退回的 sha。
- **重測**：只要有任何一個 repo 接過，**所有**有變更的 repo 都重跑測試（主 repo 用 `DK_TEST_CMD`，其餘用 `DK_TEST_CMD_<名>`）——前後端常互相依賴。log 在任務目錄的 `waves/main-sync.<名>.test.log`。任一紅：其餘照跑完、exit 7（`--auto` 是 6）、列出紅的 repo 與各自的 log。要先開修復波（改哪個 repo 都算），結波後重跑會把所有有變更的 repo 重測一次。接入衝突由修復波解掉後重跑，就算這次不用再接，所有有變更的 repo 也都要先重測、全綠才往下。
- **測試指令**：有變更的 repo 沒有自己的測試指令就算「沒有測試」而退回；沒變更的不要求。主 repo 有變更卻沒有 `DK_TEST_CMD` 一樣退回（刻意從嚴）。
- **process.md 的行**：`main-sync repo <名> <前> <主> <後>`、`main-sync repo <名> tests ok｜failed｜skipped (<指令或原因>)`、`main-sync repo <名> conflict: <檔…>`。
- **合併順序**：全部預檢過才開始合；子 repo 依 `DK_REPOS` 順序、主 repo 最後（任務紀錄在主 repo，子 repo 都合成了才寫完成）。`task-close merged <sha>` 記的是主 repo 的 HEAD，各 repo 的合併 sha 印在輸出與 report 的「合併：」行。
- **中途失敗（exit 4）**：不自動退回，列出已合（含合併 sha）、失敗、還沒碰的 repo，worktree 與分支全留。排除原因後重跑 `dk-task-close`，已合的不重合、也不再重測，接著把剩下的合完。想退掉已合的，到那個 repo `git revert -m 1 <sha>`。
- 不支援：in-tree 任務、多 repo 走 PR、跨 repo 的整合測試。

## BOSS 層
產品一多，就不用一個一個切過去看。BOSS 是一個常駐的 claude session（herdr 註冊名 `boss`、tab 名 `BOSS`），看得到 `DK_WS`（預設 `$HOME/ws`）底下所有產品：人說「做 X」，它拆成題、回報、照順序派給各產品，全機同時只跑一個任務（`BOSS_MAX` 可調）。它不讀程式、不改產品的檔、不替人授權、不自己改順序。只支援 claude。平常跟它說話就好（`/dkbo-boss`，規範在 `skills/boss/SKILL.md`），下面的指令是它在用的。**尚未在真 herdr 上實跑**：只用假 herdr、假 claude 與暫存的 `DK_WS` 測過。

### 從零到第一張單
在 herdr 內、從 **dkbo 原始碼倉**執行（BOSS 之後的提示、hook、排程器都用這一份；要更新才會用新版）：
```bash
.dkbo/bin/dk-ws init shop                                # 建產品
.dkbo/bin/dk-ws add shop <git 來源> --name web           # 放 repo
# 到 ~/ws/shop 跑一次 /dkbo-init 填好測試指令，commit
.dkbo/bin/dk-boss start                                  # 開 BOSS tab、起排程器
.dkbo/bin/dk-boss enroll shop "shop 交給 BOSS 派工"       # 你的原話
```
然後到 `BOSS` tab 說「shop 加上登入頁」。它拆題、回報、派工；要你決定、停住、全部跑完時才叫醒它並通知你。

- 第一次開：claude 會問是否信任 `.boss/` 這個資料夾，開 Remote Control 也可能要確認，`start` 這時 exit 1 並印出 pane。到那個 pane 按過之後再跑一次 `dk-boss start`，會接回同一個 session。
- 更新那個 dkbo 原始碼倉之後，`dk-boss stop` 再 `dk-boss resume`，排程器才換成新版。

### 指令
| 指令 | 做什麼 |
|---|---|
| `dk-boss start`、`dk-boss stop`、`dk-boss resume` | `start` 建 `<DK_WS>/.boss/`、開 tab、起 claude 與排程器（已在跑就只印 pane；claude 死了在同一個 pane 重起，那個 pane 沒有 BOSS 的環境變數就改開新 tab）；`stop` 只停排程器，tab 與在跑的任務不動；`resume` 讓排程器接著跑、不重派在跑的題。`start`、`resume` 可帶 `--interval <秒>`（輪詢，預設 30）、`--grant-min <分>`（放行轉出後多久沒人接手就算停住，預設 15）、`--queue-interval <秒>`（傳給產品的 `dk-queue`）；省略沿用上次 |
| `dk-boss status [--json]` | 每個產品一段（在跑的任務與狀態、排隊中的題、最近結案、待決數、`dk-ws check` 問題數），加跨產品的單與題、排程器狀態。只讀；讀不到的產品寫原因，不影響其他 |
| `dk-boss pending`、`dk-boss answer "<產品>-<N><代號> …"` | 所有產品的未決項，編號 `<產品>-<N>`；`answer` 整批驗過才轉給各產品的 `dk-pending`，任一個不成立就整批不送（exit 2） |
| `dk-boss grant <產品>-<N> "<人的原話>"`、`dk-boss drop <產品>-<N> "<原因>"` | 逐字轉給該產品。放行的是 BOSS 派的 `held` 題而名額已滿時，先存下原話（題是 `granted`），有空位才轉出；`drop` 可收回放行 |
| `dk-boss order "<人的原話>"`、`dk-boss add <單> <產品> <短名> "<顯示名>" --from <檔>`、`dk-boss go <單>` | 開單、加題、開始派。`go` 只涵蓋當下的題，已 `go` 的單再 `go` → exit 2 |
| `dk-boss next <題> "<人的原話>"`、`dk-boss remove <題>` | 把排隊中的題排到最前（不打斷在跑的）；移除還沒跑或停住的題（任務、分支、worktree 不動） |
| `dk-boss enroll <產品> "<人的原話>"`、`dk-boss unenroll <產品>` | 入列才會派工：把該產品 `DK_GATE1_AUTO` 設成 `"1"`（沒有 `DK_GATE1_HOLD` 就補預設值）並 commit 它的 `settings.env`；`unenroll` 停止派工、還原原值。兩者遇到該檔有未 commit 的改動都 exit 2、不動它。沒入列的產品 `status`、`pending`、`answer` 照用 |
| `dk-boss run <產品> <dk-指令> …` | 在該產品根目錄、乾淨環境跑它自己的指令，只准 `dk-ship`、`dk-queue list`、`dk-pending list`、`dk-status`、`dk-resume`、`dk-title`、`dk-timeline`、`dk-metrics`。帶任務名的 `dk-resume` 會寫該產品的綁定，只想看用 `dk-status --json <任務>` |
| `dk-boss upgrade "<人的原話>"` | 用 BOSS 那份 dkbo 跑 `dk-ws upgrade` |

- 授權只認人的原話，逐字存、逐字傳（以 `--` 開頭的會被擋）。員工 pane 只能跑 `status`、`pending`，其餘 exit 2。
- 同時只跑一個任務：人直接在產品起的任務也算進去；停在關卡①等放行的不算。排程器零 token、只輪詢檔案與 herdr。
- 設定在 `<DK_WS>/.boss/boss.env`：`BOSS_MAX`（同時任務數，預設 `"1"`）、`BOSS_RC`（預設 `"1"`，BOSS 開 Remote Control；**開著的期間對話內容會存在 Anthropic 伺服器**，`"0"` 關閉）。同一個資料夾還有 `notes.md`（BOSS 自己的記事）與 `drafts/`（需求檔草稿）。
- `flock` 是軟依賴：沒有它的機器（例如 macOS 預設）BOSS 層不上鎖，指令與排程器同時改狀態可能互相蓋掉。
- BOSS 的對話太長會提醒你：先叫它把重點記進 notes，再打 `/clear`，身分、`notes.md` 尾端與看板會自動補回（看板 1.5 秒內取不到就叫它自己跑 `dk-boss status`，產品的舊任務多時常常來不及）；它不會自己接著做，排程器照跑。提醒的門檻固定 150000 token。herdr 重啟後還原的 pane 沒有 `DK_BOSS` 等環境變數，清對話不會補回：關掉那個 tab 再 `dk-boss start`。

## 給 AI 的一鍵安裝
把下面整段貼給在 herdr 內、目標專案根目錄開啟的 Claude Code（或任何能跑 bash 的 agent）：

> 請在目前專案安裝 dkbo。依序執行以下指令，任何一步失敗就停下回報，不要自行變通：
>
> ```bash
> test "$HERDR_ENV" = 1 || { echo "不在 herdr 內，請先用 herdr 開啟終端"; exit 1; }
> herdr --version && command -v jq git claude >/dev/null || { echo "缺少 herdr/jq/git/claude"; exit 1; }
> git status --porcelain | grep -q . && { echo "工作樹不乾淨，請先 commit 或 stash"; exit 1; }
> REPO=https://github.com/dkbo/dkbo-team.git   # fork 的話改這裡
> VER=v0.23.0   # 要裝的版本；看 https://github.com/dkbo/dkbo-team/tags
> tmp=$(mktemp -d) && git clone -q --depth 1 --branch "$VER" "$REPO" "$tmp" && (cd "$tmp/.dkbo" && rm -rf tasks decisions.md PROJECT.md settings.env .sessions) && cp -r "$tmp/.dkbo" ./.dkbo && rm -rf "$tmp"
> .dkbo/install.sh
> git add -A && git commit -m "chore: add dkbo"
> .dkbo/bin/dk-whoami   # 預期印出 leader
> ```
>
> 全部成功後執行 `/dkbo-init`，依它的提問完成初始化。

預期輸出的最後兩行：
```
dkbo 0.23.0 installed into /path/to/project
leader
```

## 手動安裝（同一件事拆開）
1. 複製 `.dkbo/` 到專案根目錄，但先拿掉 `tasks/`、`decisions.md`、`PROJECT.md`、`settings.env`、`.sessions/`：那是源碼倉 dkbo 自己的開發紀錄與設定，不是你專案的（與「更新 dkbo」的 rsync 排除同一組）。
2. `.dkbo/install.sh`：在 `.claude/skills/` 與 `.agents/skills/` 建 `dkbo-init`、`dkbo-add-role`、`dkbo-brain`、`dkbo-plan`、`dkbo-run`、`dkbo-auto`、`dkbo-boss`、`dkbo-verify` 八個 symlink；把 `agents/dkbo-worker.md` 連到 `.claude/agents/dkbo-worker.md`（子代理模式用，新 clone 要重跑 install.sh），並把這條路徑加進 `.gitignore`；在 `AGENTS.md` 尾端追加一行指向 `.dkbo/ENTRY.md`；單 repo 專案在 `CLAUDE.md` 尾端追加 `@AGENTS.md`（CLAUDE.md 若是 AGENTS.md 的 symlink 則略過），多 repo（`DK_REPOS` 非空）不建也不追加，只有 `@AGENTS.md` 的舊 `CLAUDE.md` 會移除（見「產品資料夾與多倉」的「入口檔」）；`.gitignore` 加 `.dkbo/.sessions/`；`tasks/INDEX.md`、`tasks/BACKLOG.md`、`decisions.md`、`PROJECT.md`、`settings.env` 缺的才從 `templates/seed/` 補空白版。既有內容一律不動。
3. `git add -A && git commit`。員工在 worktree 工作，只看得到已 commit 的檔案，這步不能省。
4. 在 herdr 內的 Claude Code 執行 `/dkbo-init`：偵測已裝的 AI CLI、選主模型與第二三意見、改寫角色檔的 model/effort、預填 `.dkbo/PROJECT.md`、掃描既有 CLAUDE.md / AGENTS.md 與 dkbo 規則的衝突、檢查 MCP 需求。

## 驗證
```bash
.dkbo/bin/dk-whoami            # leader
.dkbo/bin/dk-version           # dkbo 0.23.0
ls -l .claude/skills .agents/skills | grep dkbo   # 十六個 symlink
ls -l .claude/agents/dkbo-worker.md              # 子代理模式用的定義檔（symlink）
tail -1 AGENTS.md CLAUDE.md     # 分別是入口行與 @AGENTS.md（多 repo 產品沒有 `CLAUDE.md`，只看 AGENTS.md）
```

## 派工方式：多窗格或子代理
領導派員工有兩種方式，任務開了就固定。流程一樣（brief、關卡、審查、結波四道閘、結案）。

- **多窗格**（`panes`，在 herdr 裡的預設）：每位員工一個 herdr pane。
- **子代理**（`subagents`，不在 herdr 裡的預設）：領導用 Claude Code 的 Agent 工具派員工與審查員。全程不需要 herdr。

怎麼選：`settings.env` 寫專案預設 `DK_WORKERS`：`"auto"`（新安裝的預設，在 herdr 裡用多窗格，不在就用子代理）、`"panes"` 或 `"subagents"`（沒有這個鍵＝`panes`），開任務時可以用旗標蓋掉。

```bash
.dkbo/bin/dk-task-new pay "金流" --workers subagents   # 這個任務用子代理
.dkbo/bin/dk-task-new pay "金流" --workers panes       # 這個任務用多窗格
```

| 項目 | 多窗格 | 子代理 |
|---|---|---|
| 需要 herdr | 要 | 不用 |
| AI CLI | `claude`、`codex`、`agy` | 只有 `claude` |
| 員工在哪 | 各自的 pane，看得到畫面 | 領導 session 裡的背景子代理 |
| 交棒 | 開任務 tab、起執行領導 | 同一個 session 接著跑 |
| 員工傳訊 | 互相直接傳 | 只能寫給領導，由領導轉 |
| 喚醒領導 | dev 全員完成聚合一次 | 每位做完各一次 |
| 守望 | 逾時、卡審批、額度自動通知 | 沒有 |
| 換 session | `dk-resume` 接著看 | 要重派員工 |

子代理模式的限制：
- 只支援 Claude，Claude Code 2.1.292 以上。角色檔不是 claude kind 會被擋。
- 資料夾要先信任，guard 才會跑；沒信任時，子代理下得了只准人或領導下的指令（推送、授權、結案等）。
- 沒有守望：逾時、卡審批、額度沒有自動通知，也不會自動熔斷、不會自動換 kind。只有領導跑 `dk-*`（`dk-process` 平常不算）時會順便印超時提醒：誰跑了幾分鐘還沒交件。
- 員工之間不能直接傳訊。
- 換 session 或 `/clear` 後，先 `dk-resume <短名>`，再用 `--resume` 重派。
- 每位做完都會叫醒領導。
- BOSS、雜務固定用多窗格；輕量雜務（`dk-chore --light`）除外，兩種都能用。佇列在 herdr 裡用多窗格，不在就由目前的對話用子代理一題接一題做。
- 模型紀錄記的是指定值；`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL` 會蓋掉它。
- 沒有 herdr 時，沒有「`/clear` 後自動補進度」與對話太長提醒。

細節、派工步驟與查證版本見 [SUBAGENTS.md](SUBAGENTS.md)。

## 日常使用
沒叫 skill 時，dkbo 不會啟動 —— 在專案裡開一個 session 就是一個普通的 session。要用才叫：斜線指令只有 claude 有，領導若是 codex 或 agy（`DK_LEADER_KIND`），沒有斜線指令可打，改指名對應的 SKILL.md：`.dkbo/skills/plan/SKILL.md`、`.dkbo/skills/run/SKILL.md`、`.dkbo/skills/brain/SKILL.md`。
- 開任務：`/dkbo-plan`，然後說「開任務 login，顯示名『使用者登入』，需求是…」。它先判流程級別（下一條），大的任務在寫 brief 前先追問（grill，最多 5 題，回答逐字寫進 `request.md` 的 `## 追問`），再寫 `request.md`、`brief.md`（每條驗收標準同一行寫 `（檢查：<方法>）`），`dk-brief-check` 過了才進入審查；接著 `dk-brief-review` 派 2 到 3 個不同 kind 讀需求原文與 brief，上限 4 輪，過關規則見下面的「計畫審查收斂迴圈」，過了才把需求原文、brief、裁定摘要、級別與「修好了但沒有再複審」的必改清單給你確認（關卡①）後停下來；你確認完叫 `/dkbo-run` 開始分波派工，開跑後不再停下來問你（員工升報由領導自己裁定，記 `ruling: [自主]`），結案時給你 report 拍板（關卡③），裡面列出這些自主裁定供你複核。
- 流程級別：開任務或派雜務前，領導先判小／中／大，用一句話講級別與原因，你可以改（任務的 brief 標頭寫「（人指定）」）。判斷規則只有 `LEADER.md`「流程級別」那一份。小：不開任務，直接派雜務；程式改動預設走輕量路線（1 位做、1 位審，見「輕量路線」）。中：簡短計畫（不追問、1 波、審 1 輪、驗收標準以 8 條為度）。大：先追問再走完整計畫、有必改時至少審 2 輪。它記在 brief 標頭的 `級別：`，`dk-brief-check` 檢查值與 `中` 的數量條件，`--gate1` 放行時凍結成 process 的 `level <值>`。流程級別是開工前判、決定計畫走多深；`dk-tier` 的審查等級是程式寫完後照 diff 判、決定派幾位程式審查，兩者互不換算。沒有 `級別：` 行的舊任務不受影響，腳本行為照舊。
- 計畫審查收斂迴圈：第 1 輪派人後記 process `brief-review round 1 <別名…>`，每一輪各記一條 round 行、每位 reviewer 各寫一份該輪報告（第 1 輪 `state/reviewer-<別名>.report.md`，第 N 輪 `state/reviewer-<別名>.r<N>.report.md`，不覆寫上一輪）。必改數以報告 `## 結論` 為準（`可以開工` 是 0、`要改 N 處` 是 N），**0 只能來自報告**：沒有報告時才看 verdict 的 `要改 N 處` 回退值，verdict 只能讓數字變多、不能變少，寫 `ok` 或 `可以開工` 但沒有報告的那一輪算略過。領導改完 brief 跑 `dk-brief-review --recheck`：pane 還在就送 `[TASK] 第 N 輪複看` 請**同一位**續看（不重開、不關 pane）。每開一輪把當時的 brief 存成 `briefs/brief.r<N>.md`；有 `級別：` 行、不是佇列任務、前面恰好 1 個有效輪、這位在那一輪交過結論、那一輪的快照還在，五條都成立時（第 2 輪），續看只複查改過的地方（讀 diff、改過與引用到它的段落，逐條核對前一輪必改），其餘情況整份 request 與 brief 重讀。pane 不在才派同 kind 的人替補（kind 熔斷時用 `--recheck --kinds <k>`）。第 1 輪必改為 0 就過。仍有必改時可以**收尾**（改完不再開一輪就過關卡①），條件是：`中` 至少 1 個有效輪、`大` 至少 2 個（現在標 `中`、不含人指定，而唯一有效輪的快照標的是大、沒有級別行或快照不在，也要 2 個）；領導在該輪 verdict 之後用 `dk-process "brief-review settled <N>: <別名>#<i>: <怎麼處理> / …"` 把每位的必改從 `#1` 起逐條交代（`<怎麼處理>` 要寫實際做法，照抄範例不算）；`dk-brief-check` 沒有 FAIL。舊任務與佇列任務不收尾，仍要必改為 0；佇列任務在建立時就於 `.task.env` 留記號，移出佇列後仍算。第 3 輪預設不做，計畫改動很大（目標、級別、成員、波次表、共用契約或驗收標準大幅增刪）時領導自己再開。`dk-task-new <short> --gate1` 用機械方式擋：該輪還沒裁定、沒收斂又不能收尾、結案方式不合法都過不了關卡；`brief-review skipped:` 蓋不過最後一個有效輪的必改，一個有效輪都沒有（kind 全熔斷）時才等同不審放行——此時等額度回來，或 `dk-task-close --abandon`。收斂後動到必改等級的內容，照樣 `--recheck` 再審一輪（腳本在已收斂時也放行，輸出提示「已收斂，這一輪是收斂後的再審」），新開的那一輪照同一套規則。上限 4 個有效輪，到上限仍有必改，領導停下來把走勢（如 `必改數走勢：第1輪 4 → 第2輪 4 → 第3輪 3 → 第4輪 2`）給你看，你三選一：照現狀開工（`dk-task-new <short> --gate1 --over-cap "<你的原話>"`）、再審一輪（`dk-brief-review --recheck --over-cap "<原話>"`）、放棄（`dk-task-close --abandon`）；兩種 `--over-cap` 都記 `brief-review over-cap: <原話>`，原話不得含換行、`"`、`$`、反引號、反斜線。走勢是各輪每位 reviewer 必改數的總和：兩位抓到同一件事會算兩次，收斂只看是不是 0（收尾不改走勢、不多算一輪）。別名池 p1–p12，用完時用 `--kinds` 少派幾個 kind，或 `--abandon`／交人決定。計畫審查迴圈裡 `DK_REVIEW_MIN` 要等該輪全員交，不適用達人數就走。`--recheck` 有人送不出（pane 在 `.panes` 但 agent 已不在）時，已送出者的 round 行仍會記，再報錯；要先 `dk-wave-close --agent <agent>` 關掉它，並**盡快**用不帶 `--recheck` 的 `dk-brief-review` 補派——這段時間差裡已送出的人若先交完報告，補派會被「先記 verdict」擋下。
- 交棒（0.11.0 起）：`dk-task-new` 只建任務資料夾，不切 worktree、不開 tab——計畫完可能不做，不先付那些成本。你叫 `/dkbo-run` 的那一刻，`dk-leader <short> --run` 才把任務「實體化」：對 `settings.env` 的 `DK_REPOS` 每個 repo 各切一個 `dk/<short>` 的 worktree、跑一次 `DK_SETUP_CMD` 依賴鉤子、用 `herdr tab create` 在你叫 `/dkbo-run` 當下所在的 workspace（`HERDR_WORKSPACE_ID`；空時退回 `.task.env` 的 `DK_WORKSPACE`，兩者不同時回寫它並記 process）開一個任務根 tab（label 是 `<產品>・<任務>・<狀態>`，見下方「取名與遠端控制」），並在它的根 pane 起一位執行領導交棒——你這個 session 的任務就結束了，員工格子從此填在那個 tab，你的 session 可以空出來開下一個 `/dkbo-plan`。單 repo 專案（`DK_REPOS` 是空字串）一樣走開 tab 與交棒，只是只切一個 worktree。任何一步在 agent 起來之前失敗都會整組 rollback（worktree、分支、tab、`.task.env`），重跑 `--run` 是幂等的。
- 雜務與諮詢：`/dkbo-brain`，然後說「翻譯 README 成英文」「先修登入頁那個 bug」「這個設計該走哪條路」。它照流程級別判：小改（沒撞在線成員的檔）講一句就直接派雜務，中、大建議你開任務；自己不動手。程式改動預設走輕量路線，審過而且測試綠了才合併（見下方「雜務測試關卡」與「輕量路線」）。
- 領導失憶或對話太長：`dk-leader` 起的 claude 領導，在它的 pane 打 `/clear` 就好（見下方「清對話自動恢復」）；其他 session 清掉之後重新叫原本的 skill（`/dkbo-run` 第一步就是 `dk-resume`）。
- 想知道現在做到哪：隨時跑 `.dkbo/bin/dk-resume`，不必先叫 skill —— 它是唯讀看板，開頭就印任務與本波已進行多久、每位員工等了幾分鐘。
- 多個任務並跑：`dk-brief-check` 在既有各段之後多一段「並跑」，讀每個進行中任務（INDEX 狀態 `planning`、`running`，planning 也算；`done`／`abandoned` 不比，也不跟自己比）的 brief 所有權表，與本 brief 比對（判定函式 `dk_glob_overlap`，與任務內重疊檢查共用，多 repo 的 `<名>:` 前綴不同不算重疊）。**只 WARN、不擋**：要不要排隊是人的決定。有非熱點重疊就每個對方任務一行 `WARN 並跑 <短名>（<計畫中或進行中>）: 與本任務重疊：<本方 glob>↔<對方 glob>`；只重疊熱點則一行 `INFO 並跑 …（可並跑，合併時預期機械式衝突）`，不計入 WARN、不影響最後的 `OK`；讀不到對方所有權表是 `WARN 並跑 <短名>: 讀不到所有權表，無法比對`；沒有任何 `WARN 並跑` 就印 `並跑：可（<短名>（…）、…）`，沒有其他任務則這一段什麼都不印。熱點由 `settings.env` 的 `DK_HOTSPOTS`（空白分隔，例 `CHANGELOG.md locales/*.json`，預設空）決定，只影響 WARN 與 INFO 的分級；`WARN 並跑` 時領導在計畫階段決定排隊（全域約束寫明等哪個任務合併、記 ruling）或縮小所有權。
- 想知道時間花在哪：`.dkbo/bin/dk-timeline [<任務>]` 從 process.md 算出每波開了多久、dev 多久（算到第一次派審查前的交件，之後的返工不算）、審查多久，印一張 markdown 表，下面再一張「花在哪」的分段表（計畫與審計畫、寫程式、審查來回含修必改、等測試與結波、合計；缺紀錄的印 `—`）。只讀、零 token；結案時 `dk-task-close` 會自動把它附進 `report.md` 的「## 時間」段。
- 想知道任務被什麼打斷、審查跑了幾輪、自動合併率多少：`.dkbo/bin/dk-metrics [<任務>]`（單一任務，引數規則同 `dk-timeline`）依序印 `## 中斷`、`## 計畫審查`、`## 波審查`、`## 結案`、`## 時間`、`## 席次` 六節；`.dkbo/bin/dk-metrics --all [<dkbo 目錄>…]` 印一張跨任務總表（一任務一列，缺值印 `—`）加 `## 彙總` 與 `## 首次通過率`，引數是別的專案的 `.dkbo/` 路徑時一併列出（見下「跨專案」）。任務有 `level` 行時，「計畫審查」段多印 `流程級別：<值>`，`--all` 的彙總多三行：中、大、未分級各有幾個任務、計畫審查有效輪平均；「未分級」含舊任務和還沒過關卡①的任務。唯讀、零 token、不寫任何檔、不叫 herdr，在 herdr 外也跑得動；比對 process.md 一律錨定行首時間欄之後、整行形狀要對上，`ruling:`、`note:` 等自由文字行裡提到這些字樣不算。
  - 席次（`## 席次`）：一位 group=dev 的成員在一波裡算一席（鍵是波號＋成員 state 名），resume、關掉重派都不增列；reviewer、qa、雜務、pm（`pm` 或 `pm-` 開頭）、該波型態為「待命」的成員、波號 `-` 的派工不算。欄位是波、成員、kind、檔位、模型、effort、Important、qa、測試紅、Minor、結果。模型與 effort 是 `dk-spawn` 記下的實際值（process 的 `model` 行）；四個來源欄數的是 `rework` 行。表後印 `整枝評議 Important：<N>（不歸到席次）`；有對不上席次的返工行才多印一行條數。
  - 返工行：`dk-process "rework <波> <成員或 none> important|minor|qa|tests"`，`none` 只配 `important`、`tests`；qa 直接送 dev 的 `[BUG]` 由 `dk-msg` 自動記，其餘由領導記。
  - 結果欄：**首次通過**（印「通過」）＝已結波、有 `model` 行、沒有 `important`／`qa`／`tests` 任一返工、不是待歸屬、不是接手席，只有 `minor` 仍算通過；**沒通過**＝有任一上述返工，或該席被 `--handoff` 換手；**接手**＝`--handoff` 派的那位另列一席，不進通過率；**進行中**＝還沒結波；**待歸屬**＝該波審查有 Important 卻一條 `rework <波> … important` 都沒有，或 wave-close 測試紅過卻一條 `rework <波> … tests` 都沒有，該波沒有「沒通過」的席次一律標它、不進分子也不進分母；**未記錄**＝升級前的任務沒有 `model` 行，模型與 effort 印「未記錄」、結果印 `—`，在通過率表按 kind／檔位單獨成列、只有席次數，備註「未記錄模型」。
  - 首次通過率（`--all` 的 `## 首次通過率`）：按 kind／檔位／模型／effort 分列、跨專案合計；通過率＝首次通過 ÷ 席次（已結波、有 `model` 行、非接手、非待歸屬）；「只改 Minor」是首次通過裡有 `minor` 返工的席次數；席次少於 20 在備註標「樣本不足」，比率照印，但不下結論。各檔位派的工作難度不同，跨檔位不能直接比；要比模型，看同一檔位的不同模型。待歸屬大於 0 時先補記再看比率。
  - 兩個已知限制：同一波只要記了一條 `important`（或 `tests`）就解除待歸屬，只漏記其中一位時抓不到；返工行歸給哪個模型、原席或接手席，一律以 process.md 的寫入順序為準（不看時間），事後補記可能排到換過的模型或接手席上。
  - 九種中斷事件：卡審批（`blocked <代理>`）、審批自解（`block self-cleared <代理> <N>s`）、額度（`limit <代理> → kind <k> down`）、逾時熔斷（`timeout <代理> → kind <k> down`，含 `(quota?)`）、逾時未熔斷（`timeout <代理> working (no kind down)`）、整波逾時（`timeout wave <N> (<M>min)`）、閒置（`idle <代理> <N>min`）、守望死（`watch died:`，events 與 poll 同一次死亡記兩行，以不同時間戳計一次）、herdr 降級（`herdr-degraded:`）。「送不到」與「guard 擋下」是另外兩個來源：前者讀 messages.log 的 `[UNDELIVERED]` 行，後者讀 guard.log 至少 3 欄的行數。
  - 三大類（重現人工統計用）：**卡審批**＝`blocked`；**額度**＝`limit` 加上 `timeout … → kind … down`；**逾時**＝`timeout … working (no kind down)`、`timeout wave`、`idle`。審批自解、守望死、herdr 降級、送不到、guard 擋下不屬於任何一大類，只在各自的列計數。
  - 近似定義（process 沒有可靠標記，領導的 ruling 記在該任務的 process.md）：**修復波**＝整枝評議（`review task verdict`）有 Important（`important N`，N > 0）之後才開的波，逐波審查之後順手加的波不算；**自動合併**＝process 有 `finish merge`／`finish merge-close`，且有 `task-close merged <sha>`、該行之前沒有 `auto-declined:`——人手動不帶 `--auto` 合併一個選了自動的任務也會被算進去。兩者都是近似，不是領導記下的事實。
  - `guard.log`：由 `hooks/dk-guard` 在每次拒絕（exit 2）之前寫，路徑 `$DK_TASK_DIR/guard.log`，一次拒絕一行 `<YYYY-MM-DDTHH:MM> <代理名或 ?> <樣式名>`，只追加、不輪替；雜務員工沒有 `DK_TASK_DIR`，不寫。**只有升級後新派的 claude 員工才會寫**，舊任務沒有這個檔，「guard 擋下」一律印 `—（無紀錄）`，不是 0。
  - 「送不到」會被結構性誤送墊高：dev 照規則對 qa 送 `[DONE]`、那一波卻沒有 qa，也記成 `[UNDELIVERED]`。計法不變，只是讀數字時要知道，不是真的投遞失敗。
  - 計畫審查的輪數沿用 brloop 的計法（`lib/review.sh` 的 `dk_brief_rounds`／`dk_brief_trend`／`dk_brief_tally`，`dk-metrics` 只呼叫、不另寫解析）：升級前的任務沿用 brloop 的舊制，整份算第 1 輪；該輪被略過時記 0 個有效輪。沒有 `brief-review` 行的任務，`## 計畫審查` 只印一行 `—`。
  - 跨專案：`dk-metrics --all /path/to/other/.dkbo` 把那個專案的任務接在本專案之後，「專案」欄是該 `.dkbo/` 上一層的資料夾名；路徑不存在或沒有 `tasks/` 就整張表都不印、exit 1。輸出會出現那個專案的資料夾名與任務名，貼到公開的地方之前自己先看過。
- 給 dashboard 讀：`.dkbo/bin/dk-status --json [<任務>]` 唯讀輸出任務記憶的 JSON，schema 見 `.dkbo/status-schema.md`；細節見下方「給 dashboard 讀的 JSON」。
- 新角色：`/dkbo-add-role`。
- 自動修 issue：`/dkbo-auto`，或直接說「開始自動修 issue」，見下方「自動佇列與待決清單」。
- 多個產品一起管：`/dkbo-boss`（或說「開 BOSS」），見下方「BOSS 層」。
- 實跑驗收 dkbo（改了版本、換了機器、懷疑哪裡壞了）：`/dkbo-verify`，見下方「實跑驗收」。
- 第二位領導：在任何 herdr shell 執行 `.dkbo/bin/dk-leader pay "金流"`。它的 kind 取 `DK_LEADER_KIND`，model/effort 取該 kind `KIND_DEFAULT_TIERS` 的 L 檔；`--kind` / `--model` / `--effort` 可逐次覆寫。
- 每波自動附審查：dev DONE 後領導派 1–3 位 reviewer（kind 依 `.dkbo/settings.env` 的 `DK_REVIEW_KINDS`，人數與檔位照改動的等級，見下「審查分級」）與 qa 並行；wave-close 會檢查裁定、每位 dev 的 report、`DK_TEST_CMD`，以及拿 worktree 的真實 git diff 比對本波的檔案所有權（沒人擁有的檔一律不放行），四道全過才關 pane 並在 worktree 內 commit 這一波。純文件波在 brief 審查欄寫 `skip: <理由>`。
- 審查分級：`dk-tier [N | --task]` 看 diff 判 small／medium／heavy，印等級、理由、行數、程式檔數、危險類別；規則只有 `lib/tier.sh` 一份。
  - 行數只算程式的增＋刪，不算測試、文件、圖片、`changes/`、`.dkbo/tasks/`；改名算刪掉舊檔加上新檔。多 repo 各自算、加起來判一個等級。
  - small：130 行以內。heavy：碰到任一危險類別，或超過 400 行，或超過 20 個程式檔。其餘 medium。判不出來 exit 1，一律當 heavy。
  - 危險類別內建登入與權限、金流、資料庫 migration、刪除或覆蓋資料、併發與鎖、密鑰、CI 設定，看程式檔的路徑與增刪的行（註解也算，寧可多判）。專案自己的寫在 `settings.env` 的 `DK_RISK_PATHS`（空白分隔的 glob，`*` 會跨 `/`，多 repo 可加 `<名>:` 前綴）；沒有這個鍵就是沒有。只認進版控的那一份。
  - `dk-review` 與 `dk-brief-review` 都收 `--model M`、`--effort E`，兩種派工方式都有效；名單裡有一個 kind 不支援就一位都不派。`dk-brief-review --recheck` 續看同一位時不能換模型，只用在替補。
  - `dk-review` 沒帶 `--tier` 就照等級派：small 一位 M 檔（`DK_REVIEW_MIN` 要更多就照它）；medium 照 `DK_REVIEW_KINDS` 與 `DK_REVIEW_TIER`；heavy 至少兩位，一位照驗收標準核對、一位專找漏洞，只設一個 kind 就派兩位同 kind。只有一波的任務一律 L 檔 high effort。帶了 `--tier` 就照指定的，等級只記錄。
  - 領導只能往上調：`dk-tier N --raise medium|heavy "<理由>"`，記 `tier-raise`；往下調 exit 2。
  - 等級記在 process 的 `tier N …` 行。`dk-metrics` 印每波的等級，`--all` 另有 `## 審查等級` 表（任務數、審查抓到的 Important、審後才發現的問題），少於 20 個任務標「樣本不足」，舊任務是「未記錄」。
  - 審查後只改了一般文件（`changes/*.md`、`README*`、`docs/` 裡的文字與圖片）記 `review-docs`，不用重審。測試、程式註解、會影響 AI 的文件（`SKILL.md`、`LEADER.md`、`PROTOCOL.md`、`ENTRY.md`、`AGENTS.md`、`CLAUDE.md`、`roles/`、`templates/`、`methods/`、`skills/`）照舊記 `review-drift`；混到一個就整個算 `review-drift`。
- 波中改 brief：`dk-wave-open <N> --refresh` 依當下 brief 重產第 N 波所有成員的切片並重算整波逾時，不動 base、不重派；改完再 `dk-msg <員工> "[TASK] 重讀切片"`。
- 切片的測試閘：brief 有非空白的 `## 測試閘` 段就逐字放進每位員工的切片，沒有就印這台生效的 `DK_TEST_CMD`（多 repo 逐 repo 一行）；結波實際跑的是 `DK_TEST_CMD`，多 repo 時主 repo 以外跑各自的 `DK_TEST_CMD_<名>`。
- 專案層熔斷：`dk-kind` 看跨任務仍在熔斷的 kind 與恢復時間，`dk-kind up <k>` 解除；從畫面、CLI 狀態列、前一個任務的 ruling 或別人口中確認某 kind 額度耗盡，當下 `dk-kind down <k> [--until YYYY-MM-DDTHH:MM] [--note <文字>]` 登記（沒給 `--until` 就猜現在＋5 小時），下一次派 reviewer 或員工就會跳過它。登記同時寫進帳號層（`$XDG_STATE_HOME/dkbo/kinds-down`，預設 `~/.local/state/dkbo/`），同一台機器上裝了 dkbo 的其他專案一樣會跳過。
- 結案：`dk-task-close` 合併回主分支，而且是**合併佇列**：前置檢查（report.md、沒有活著的 pane、worktree 乾淨、主樹 HEAD 在某個分支上——detached HEAD 不結案，切回分支再重跑）過了就取鎖 `$DK_ROOT/.sessions/merge.lock`（`flock -w`，最多等 `DK_MERGE_LOCK_WAIT` 秒，預設 1800；等不到印「另一個任務正在結案（merge.lock），稍後重跑」並 exit 1；系統沒有 `flock` 就警告後無鎖照舊往下走，記 `merge-lock unavailable`），持有到行程結束；主分支在開工後有新的程式變動（只動 `.dkbo/tasks/` 與 `decisions.md` 不算）就先**用 merge（不 rebase、不改寫歷史）接進任務分支**，process 記 `main-sync <前> <主> <後>`，再重跑 `DK_TEST_CMD`（log 在 `waves/main-sync.test.log`），綠了才預檢、合併。接入後測試沒跑完就中斷（指令逾時、pane 被關、重開機）時，重跑會先補跑測試再判，`--no-sync` 也不能跳過；上次因 `DK_TEST_CMD` 空而跳過的，`--auto` 重跑照樣退回，補上指令才補跑。測試期間主分支又動了，合併前再查一次：`--auto` 退回「主分支在開工後有新 commit，合併結果沒被測過」，不帶 `--auto` 只在 stderr 警告後照常合併；查不出主分支有沒有新變動就停下、不放行。接入有真衝突：還原 worktree、記 `main-sync conflict: <檔…>`、exit 3，一個 repo 都沒合併；接入後測試紅：merge commit 留在任務分支、worktree 與 tab 保留、exit 7——要開一波修復、結波後再重跑，沒有修復波就重跑只會得到 `main-sync blocked` 與 exit 7，`--no-sync` 也繞不過；`DK_TEST_CMD` 空則警告後照常合併。`--no-sync`（只給人手動用）跳過接主分支、記 `main-sync skipped: --no-sync`，不能與 `--auto`、`--abandon` 併用；`--abandon` 不取鎖。多 repo 任務逐 repo 接（見「產品資料夾與多倉」）；in-tree 與 legacy 任務不接，行為照舊。任務 tab 不自動關（最後一行印 `herdr tab close <id>`），看完 report 自己關。合併成功後 report.md 的 `結果：` 行下一行會多一行 `摘要：<merged 或 in-tree> <sha>・自主裁定 <N> 條・遺留 <M> 條`。
- 進版控的紀錄：任務資料夾裡的 `waves/`（差異包、測試 log）只留在本機；真的結案時，紀錄裡的家目錄路徑會換成 `~`。這不是保密機制，brief 與訊息裡寫了什麼照樣會提交。
- 結案方式：在關卡①由你決定並凍結：`等人`（預設，現況）、`自動合併`、`自動合併並關 tab`，寫在 brief 標頭的 `結案方式：` 那一行，`dk-task-new <short> --gate1` 把它凍結成 `.task.env` 的 `DK_FINISH`（`wait`／`merge`／`merge-close`；沒有這一行的舊 brief 視為等人）。執行領導不得改 `DK_FINISH`；要中途改，由你自己編輯 `.task.env`。選了自動的任務，領導寫完報告後跑 `dk-task-close --auto`，**十個條件全部成立才合併**：① 結案方式是 merge 或 merge-close；② 不是 in-tree 任務（多 repo 任務逐 repo 判，差異見「產品資料夾與多倉」）；③ 每一波的審查都是全 ok；④ 有通過的整枝評議（或單波、修復波被波審查取代）；⑤ 沒有 `review-drift`（審查後沒有改動；只改了一般文件記 `review-docs`，不算）；⑥ 每一波測試都跑過、沒有紅過、沒有被跳過，process 也沒有 `main-sync tests failed`（接入紅過就算紅過，即使之後開了修復波；原因「接主分支後測試紅過」），也沒有靠已知紅的登記放行過（原因「有起點就紅的測試（已登記），等人看過」）；⑦ brief 的 AC 行沒有 `【未達成】`；⑧ 需要接主分支時，接上了而且接入後測試綠（`main-sync tests ok`）；衝突退回「接主分支有衝突」（exit 6，不回 3）、測試紅退回「接主分支後測試紅」、沒有 `DK_TEST_CMD` 退回「接主分支後沒有測試」，legacy 任務（沒有 `DK_BASE`）照舊不成立，測試期間主分支又動了也不成立；⑨ 合併預檢沒有衝突；⑩ 任務分支 HEAD 就是最後一次結波的 commit，或是順著它之後每一條 `main-sync <前> <主> <後>` 行（`<前>` 要接得上目前的 sha）走到的 `<後>`——本次接入的那一條也算，所以接入之後會再驗一次。③–⑦ 與 ⑩ 任一不成立就退回，**不接主分支**、不動任務分支。條件刻意從嚴、之後依實跑數據再放寬，所以選了自動合併之後，只有每一波一次就綠、沒有純文件波、結波後沒有手動 commit、接主分支後測試一次就綠的任務才會自動合併，其餘仍停在關卡③，這不是功能壞了。不成立的條件全部列出：stdout 印 `auto-declined: <原因>`、process 記同一行、report 第 2 行寫 `⚠ 未自動合併：<原因>`，退出碼 6（帶 `--auto` 不回 3，合併衝突也是 6）；什麼都不合併，人或領導不帶 `--auto` 重跑 `dk-task-close` 照常合併並拿掉那一行（例外：因「接主分支後測試紅」退回的，重跑只會得到 `main-sync blocked`、exit 7，要先開修復波）。自主裁定（`ruling: [自主]`）不擋合併，是事後複核。自動合併是一個 merge commit，要退回用 `git revert -m 1 <sha>` 一次退乾淨；`merge-close` 會在 stdout 印完後 `DK_TAB_CLOSE_DELAY` 秒（預設 5）關掉任務 tab。
- 人多時的版面：領導在 tab 1 左欄，員工填右側 2×2（或 3×2）；第 5 位起自動開 `<short>-2` 等 tab，每 tab 6 位。

## 每台主機自己的設定
`settings.env` 進版控、每台機器共用。某一台要不一樣（自己的電腦、VPS、雲端 session）就放一份 `.dkbo/settings.local.env`，只寫要改的行；沒有這個檔行為完全不變。範本在 `templates/settings.local.env`，`install.sh` 會把它加進 `.gitignore`。

- 能設的鍵：`DK_RC`、`DK_LAYOUT`、`DK_TAB1_SLOTS`、`DK_LEADER_KIND`、`DK_REVIEW_KINDS`、`DK_REVIEW_TIMEOUT_MIN`、`DK_WAVE_TIMEOUT_MIN`、`DK_CTX_WARN`、`DK_TEST_CMD`、`DK_SETUP_CMD`（含 `_<名>`），兩個描述這台 GitHub 能力的鍵，以及 `DK_PRIVATE_WORDS`。
- 不能設的：審查人數與檔位、員工 guard、關卡①、`DK_REPOS` 等其餘的鍵。那是專案的規矩，寫了會被略過並警告一次。
- `DK_GH`：`"auto"`（預設）照 `gh auth status` 判斷；`"api"` 是這台只有 `gh api` 能用（例如經過代理的雲端主機，`gh auth status` 會誤報沒登入），查 CI 照用、PR 指令與 `deliver` 直接拒絕；`"off"` 完全不用 `gh`，查 CI 改走 `curl`。
- `DK_PUSH_MAIN="0"`：這台不能動遠端主分支，`dk-ship push`、`dk-ship pr-merge` 與 `dk-ship deliver` 一開始就 exit 2。
- `DK_PRIVATE_WORDS`：交付前要擋下的私有字，只能寫在這個檔（見「PR 交付」）。
- 換掉測試指令：綠燈只代表這台跑的那幾條。結波時 process 記 `tests-local:`，那個任務的 `dk-task-close --auto` 一律退回等人，之後刪掉本機檔也一樣。程式雜務（`dk-chore-close`）測完就合併，所以只認專案那份測試指令。
- 檔案只當資料讀：一行一條 `KEY="值"`，不執行、不展開 `$`，值不得含雙引號。`dk-ws` 不會把它帶到別的產品。

Claude 雲端總管（選用）的做法與環境設定見 [CLOUD.md](CLOUD.md)。

## 清對話自動恢復
只對 `dk-leader` 起的 claude 領導有效（規劃與執行都算；BOSS 也掛同一份，行為見「BOSS 層」）：`dk-leader` 起它時帶 `--settings <DK_ROOT>/hooks/claude-leader.settings.json`，裡面把 `hooks/dk-session` 掛在 `SessionStart` 與 `Stop`，不改你的 `.claude/settings.json` 與使用者層設定。你自己開的 session、codex、agy 領導沒有這個機制：清掉之後重新叫原本的 skill，想看進度跑 `dk-resume`。升級前就在跑的領導要重新起過才有。

- 補進度：`/clear`、resume、compact 之後，hook 把你是哪個任務的規劃或執行領導、要讀哪兩份規範、`dk-resume` 的看板補進對話（上限 9000 字元，超過先把 brief 換成路徑；看板 1.5 秒內取不到就改叫它自己跑 `dk-resume`；BOSS 則叫它自己跑 `dk-boss status`）。任務已結案、沒綁任務時什麼都不補。
- 接著做：只有 `/clear` 會在 pane 閒下來後自動送一則提示叫它接著做；resume 與 compact 只補進度。60 秒內送不到就放棄，記在 `.sessions/<任務>.watch.log`，你自己打一句即可。
- 太長提醒：`settings.env` 的 `DK_CTX_WARN`（單位 token，出廠 `"150000"`）。對話達到這個長度時，領導停下來的那一刻在畫面與桌面通知提醒你，之後每多 100000 token 再提醒一次。`"0"` 關閉；沒有這個鍵或不是數字也視為 `"0"`，升級不會改你的 `settings.env`，要提醒就自己加 `DK_CTX_WARN="150000"`。
- 清之前先叫領導把還沒寫下的裁定與進度存檔；沒寫進檔案的東西清掉就沒了。`/clear` 要你自己打，dkbo 不會替你清。

## 雜務測試關卡
程式雜務（`dk-chore <角色> --code`）由 `dk-chore-close <agent>` 收：**測試綠了才合併**，而且在關 pane 之前測。這條路沒有審查，只留給一兩行、改錯也看得出來的雜事，或你指定不用審；其他小改走下面的「輕量路線」。什麼算小改見 `LEADER.md` 的「流程級別」。

- 順序：取 `.sessions/merge.lock`（和任務結案互斥）→ 主分支有新的程式變動就先 `git merge` 接進雜務 worktree → `DK_SETUP_CMD` 非空先跑一次 → 跑 `DK_TEST_CMD` → 綠了才合併，合併成功才關 pane。測試期間主分支又有程式變動就再接再測，最多 3 次；只多了任務記憶的 commit 不算。雜務分支沒有任何 commit 就不測。測試期間員工還活著，所以只合併測過的那個 commit：雜務 worktree 的已追蹤檔要跟 HEAD 一模一樣（開測前、綠燈後都查），分支有新 commit 這次結果就不算數。測試後多出來的未追蹤檔不擋，刪 worktree 前在 stderr 列出檔名（前 20 行加總數）。
- exit 7：測試紅。印 log 最後 20 行（全文在 `.sessions/chores/<agent>.test.log`），不合併、pane 與 worktree 都留著；把失敗轉給員工修，修完重跑。測試在 worktree 留下的產物清掉就好，別 commit。log 在合併成功或 `--abandon` 時刪掉。
- exit 3：與主分支衝突（已 `merge --abort`），pane 與 worktree 留著；員工在 worktree 接主分支解掉、commit 後重跑。
- exit 1：前置不過或追不上主分支；依賴鉤子失敗會印「依賴鉤子失敗，不是測試紅」。都不合併，pane 也不關。常見的另外兩類：
  - 主樹不能合併：detached HEAD（含 rebase、bisect 做到一半）、有會被合併覆蓋的未 commit 改動、做到一半的 merge／cherry-pick／revert、未解的衝突檔。先在主樹處理完再重跑。
  - 雜務這邊不能合併：已追蹤檔被改過沒 commit、一開始就有未追蹤檔、測試期間分支有新 commit、找不到雜務分支的 worktree（被刪掉或員工切到別的分支）、接主分支失敗但不是衝突。等員工做完、commit、切回分支、回 `[DONE]` 後重跑。
  - 碰到危險類別（見「審查分級」）或判不出來：雜務不自動合併，改開任務做。你明講要放行，才用 `--allow-risk "<你的原話>"` 重跑（輕量雜務碰到 `DK_RISK_PATHS` 時帶了也不放行）；類別與原話寫進雜務檔的關閉行與 `tasks/INDEX.md`。只看危險類別，行數多不擋。
  - 依賴鉤子或測試自己改到已追蹤檔的專案每次都會停在這裡：先還原那些檔，再修鉤子或測試，或用 `--skip-tests`。
- `DK_TEST_CMD` 是空的：stderr 警告「沒有測試就合併」後照走。
- `--skip-tests "<原因>"`：不跑依賴鉤子與測試（仍接主分支、查衝突），原因寫進雜務檔的關閉行與 `tasks/INDEX.md` 的結論。原因不得空、不得含換行；只用於程式雜務，不能和 `--abandon` 一起給。
- 非 `--code` 雜務與 `--abandon` 照舊，不測。
- 多 repo 專案：`dk-chore <角色> "<交代>" --code --repo <名>` 在那個 repo 開 worktree 與分支（沒給 `--repo` → exit 1），記錄檔多一行 `repo=<名>`；`dk-chore-close` 照記錄在那個 repo 接主分支、跑依賴鉤子（`DK_SETUP_CMD_<名>`）與測試（`DK_TEST_CMD_<名>`，主 repo 用不帶名字的兩鍵）、合併，結果記成 `merged <sha>（repo <名>）`。上面講的主分支、主樹與 `DK_TEST_CMD` 都指那個 repo 的；它沒設測試指令就照樣警告後合併，不借主 repo 的。記錄的 repo 在 `DK_REPOS` 找不到就停下、什麼都不動。非程式雜務與單 repo 專案不變。

### 輕量路線
判成小的程式改動預設走這條：1 位做、1 位審，不寫 brief、不分波、不做計畫審查與整枝評議。

```bash
dk-chore <角色> "<交代>" --light --files "<預計要改的檔或 glob>"   # 派人做
dk-chore --review <agent>                 # 他回 [DONE] 後派人審；修完再跑一次，由同一位複看
dk-chore --fix <agent> "<一句>"           # 必改或測試紅：退回同一位做的人
dk-chore-close <agent>                    # 核對全過才合併
```

- 做的人與審的人都預設 `sonnet/medium`（不是 claude 的 kind 用它的 S 檔）。`--kind`、`--model`、`--effort` 改做的人，`--review-kind`、`--review-model`、`--review-effort` 改審的人。`--light` 不能跟 `--tier`、`--cwd` 併用，不加 `--code` 也一樣是程式雜務。
- 開頭就要有測試指令：`DK_TEST_CMD`（多 repo 加 `--repo <名>`，用那個 repo 的）是空的就不派。
- 全部成立才合併：這一輪審查交了件、結論是必改 0 而且跟清單條數一致、要合併的就是審過的那個 commit（收尾時腳本自己乾淨接進主分支的那一筆不用重審）、測試真的跑過而且綠。審完又 commit、測試紅了再修，都要重審。`--skip-tests` 不能用；主分支上本來就紅的測試也照擋，改走 `/dkbo-plan`。
- 碰到 `DK_RISK_PATHS` 就擋，開頭、派審查、收尾各查一次，帶 `--allow-risk` 也不放行，改走 `/dkbo-plan`。`--files` 寫得太寬、可能碰到也擋，寫窄一點再派。改到 `--files` 以外的檔只提醒並記錄。
- 換人只有 `--handoff "<原因>"`（接在 `--review` 或 `--fix` 後面）。不做了用 `dk-chore-close <agent> --abandon`。
- 兩種派工方式都能用：`--workers panes|subagents`，沒帶就照 `DK_WORKERS`。子代理模式不用 herdr，只支援 claude。照印出的參數叫 Agent 工具後，記 `dk-chore --agent-id <agent> <id>`，審查員名是 `<agent>-rv`。收尾或換人時查不出子代理停了沒，就要你先用 `TaskStop` 停掉，再帶 `--stopped` 重跑。
- 雜務檔最後有一段機器寫的紀錄：誰做、誰審、模型、換人、每輪必改數、測試與結果。

## 已知的紅測試
任務開工前就紅的測試，不該卡住每一波，也不能當成全過。領導登記過的才放行：

| 指令 | 做什麼 |
|---|---|
| `dk-known-red add [--cmd "<測試指令>"]` | 在任務起點（`DK_BASE`）開一個乾淨的臨時 worktree，先跑 `DK_SETUP_CMD` 再跑測試，把紅的登記下來。每次都整份重登。預設跑 `DK_TEST_CMD`；它在起點選不到那個檔時（例如 `--changed`）用 `--cmd` 指定，並多帶一個會綠的檔 |
| `dk-known-red list` | 印目前的登記 |
| `dk-known-red report` | 把「## 已知的紅測試」段寫進 `report.md`；`dk-task-close` 也會自動更新 |

- 放行：`dk-wave-close` 與接主分支後的重測紅了，這次的紅要逐條（測試檔＋名稱）都在登記裡才放行，process 記 `tests known-red <條數> …`。多一條、或輸出認不出來，都照擋。
- 任務接過較新的主分支時，會在接進來的那個主分支 commit 再跑一次登記的指令：主分支上已經修好、合起來又紅的，照擋。
- 登記不了的情況：起點沒有紅、起點一條綠的都沒有（多半是環境沒備好）、依賴鉤子失敗、多 repo 任務、還沒實體化的任務。登記檔 `tasks/<任務>/known-red` 不要手改，跟 process.md 的校驗值對不上就失效。
- 登記前先確認紅的原因：乾淨 worktree 沒有被忽略的檔（`.env`、手動裝的依賴），少了它們才紅的測試也會被登記，之後真的改壞照樣放行。`add` 發現少了東西會警告並記 `known-red env …`，但不擋；是缺東西就用 `DK_SETUP_CMD` 補上再重登。兩邊都有、內容不同的資料夾（例如 `node_modules`）比不出來。
- 限制（認不出就擋）：只認 bats 的 TAP 輸出，指令要是單一條（不能有 `;`、`&&`、管線、轉向）；紅的測試帶 bats tag（含 `bats:focus`）、或開了 `-T`／`--timing`，都不支援。
- 限制（看不出來、會放行）：同一條測試換了紅的原因；測試內容被任務改過；中途修好又弄壞；測試指令自己包了 bats 以外的東西（例如 `npm test` 裡先跑 lint）；用 squash 或 cherry-pick 把主分支的修正帶進來，不會觸發上面的再確認。
- `--auto` 只要有靠登記放行過就退回等人；`--force` 照舊；雜務（`dk-chore-close`）不支援，見上面的 `--skip-tests`。

## 取名與遠端控制
同時開好幾個產品時，靠名字分辨誰是誰。
- 標題格式：任務 tab 是 `<產品>・<任務>・<狀態>`；領導的 CLI session 名與 Remote Control（下稱 RC）標題是 `<產品>・<任務>`，不帶狀態。產品取 `settings.env` 的 `DK_PRODUCT`，空的或讀不到就用專案根資料夾名；任務取 `dk-title set` 設過的名字，沒設過就用任務的顯示名。換行與控制字元換成空白、連續空白併成一個；超過 60 個字元只截短任務名（加 `…`）。
- 命名的對象：tab 只有任務根 tab 與規劃領導的 tab；session 名只有規劃領導與執行領導（claude）。員工、雜務、reviewer 照舊用註冊名；herdr 註冊名（`leader-<短名>`，訊息送達的地址）、分支名、任務資料夾名都不變。
- 狀態（從上往下第一個成立的）：`已完成`（合併或 in-tree 結案）、`已放棄`、`等你決定`（停在關卡①、自動合併被退回、合併失敗或衝突、有未決的待決項；之後開了新一波就回到波次狀態）、`波<N>審查`（該波 reviewer 派出去了還沒裁定）、`波<N>`、`收尾`（已交棒、結過波、目前沒有開著的波）、`準備中`（已交棒、還沒結過波）、`計畫中`。
- 更新時機：任務 tab 建立時是 `準備中`，之後 `dk-watch` 每一輪比對，有變才 rename；結案、放棄（會自動關 tab 的結案除外）與 `--auto` 退回時 `dk-task-close` 當場再更新一次。佇列任務還沒交棒時，守望用同一套規則更新它的規劃 tab。非佇列的規劃（含 grid 模式開在你自己 pane 旁邊的那種）不會更新任何 tab。
- 人改過就不覆蓋：你手動改了 tab 名，dkbo 就不再更新那個 tab（交棒換新 tab 時重新開始；`dk-title set` 或 `auto` 會重新接手）。升級前已在跑、label 還是 `dk/<短名>` 的 tab 會被接手。改名失敗下一輪重試，只在 `.sessions/<任務>.watch.log` 記一行，不讓任務停下。
- `dk-title [<短名>]`：印這個任務的 tab 與 session 標題、tab 有沒有被人改過；省略短名＝目前綁定的任務。
- `dk-title set [<短名>] "<新名>"`：改任務名並立刻更新 tab。不收空字串、換行、`"`、`$`、反引號、反斜線（exit 2）。只改給人看的標題，不改 `.task.env`、INDEX、brief。
- `dk-title auto [<短名>]`：清掉自訂名、恢復自動。退出碼：0 成功、2 用法或名字不合法、1 其他。
- session 與 RC 標題啟動後不會隨進度變，`dk-title set` 也改不到已在跑的 lead；指令會印出要在那個 session 打的 `/rename <產品>・<新名>`（啟動時帶的名字優先，手機上的 RC 標題不一定跟著換）。
- RC 開給誰：只有執行領導（`dk-leader <short> --run` 起的 claude），`settings.env` 的 `DK_RC="1"` 才帶 `--remote-control`。規劃領導、員工、雜務、reviewer 一律不開；codex、agy 沒有對應旗標。`DK_RC` 讀不到視為 `"0"`，所以升級的既有專案不會突然開始上傳；新安裝的 seed 是 `"1"`。需要用 claude.ai 帳號登入，沒有可用的登入時 RC 不會開、也不報錯。
- **上傳**：RC 開著的期間，對話內容會存在 Anthropic 伺服器。怎麼關：單一產品在 `settings.env` 設 `DK_RC="0"`；整台機器用 Claude Code 的 `disableRemoteControl` 設定。
- 每台機器第一次用之前，先在任一個 claude session 手動打一次 `/rc` 並按過確認；否則 lead 啟動會停在確認對話框。帶了 RC 的 `--run` 失敗時分兩種：
  - `agent start` 失敗：先看那個 pane。停在 RC 確認就在那裡按過，再離開 claude（`/exit`）回到 shell 提示字元，然後重跑 `dk-leader <short> --run`（claude 還開著時不要重跑）；CLI 已經退出、或不支援 `--remote-control`，才把 `DK_RC` 改成 `"0"` 再重跑。
  - 首段提示失敗或逾時：先看那個 pane。停在 RC 確認就在那裡按過，再照失敗訊息重送提示；CLI 已經退出才改 `DK_RC="0"` 再重跑（pane 還活著時重跑 `--run` 會判成已交棒，不會用新設定重啟）。

## 自動佇列與待決清單
人說「開始自動修 issue」（`/dkbo-auto`，規範在 `skills/auto/SKILL.md`）：領導收題目（BACKLOG、GitHub issue、人給的清單）、篩掉不能自動做的、排進佇列，一項合併了才開下一項。
- 佇列：`dk-queue add <短名> "<顯示名>" --from <需求檔>`、`dk-queue`（清單與執行器在不在跑）、`dk-queue remove <短名>`（短名已不在佇列時只印一句、exit 0）、`dk-queue start "<人的原話>" [--interval <秒>] [--max-hours <N>]`、`dk-queue resume [--interval <秒>] [--max-hours <N>]`（旗標省略就沿用上一次 `start` 的值）、`dk-queue stop`。`--interval` 是輪詢間隔（預設 30 秒），`--max-hours` 是單項時限（預設 6）。`start` 只涵蓋當下已在佇列裡的項目；執行器在背景輪詢、不花 token，session 關掉也照跑，紀錄在 `.dkbo/.sessions/queue.log`。任務退回、失敗、超時或領導不見就停下整個佇列；停在關卡①等人的只跳過那一項。不在 herdr 裡沒有背景執行器：`start` 之後由目前的 Claude Code 對話用 `dk-queue next` 一題一題做，`dk-queue watch <短名>` 是逾時鬧鐘，換對話用 `resume` 接手，見 `SUBAGENTS.md` 的「佇列」。在 herdr 裡，每一項由一個新 tab（label 是 `<產品>・<任務>・計畫中`）的規劃領導開始，交棒後那個 tab 自己關。
- 待決清單：所有要人決定的事集中成一份編號清單。`dk-pending` 列出、`dk-pending answer "1A 3B"` 回選擇題、`dk-pending grant <N> "<人的原話>"` 給授權、`dk-pending drop <N> "<原因>"` 不同意或撤回。授權只認人親口的一句話，agent 之間的訊息不算授權。新增一項時發 herdr 桌面通知，`dk-resume` 開頭也印待決項數。
- 關卡①自動過（預設關閉）：`settings.env` 的 `DK_GATE1_AUTO`（`"1"` 才開，預設 `"0"`）與 `DK_GATE1_HOLD`（空白分隔的 glob，任務的可改範圍碰到就停下等人；seed 是 `.github/** .dkbo/roles/** .dkbo/PROTOCOL.md .dkbo/LEADER.md`）。只有佇列任務、被 `start` 的原話涵蓋、計畫審過（`skipped` 不算）且必改 0、結案方式是自動合併、只有一波且成員 ≤3、沒碰到 `DK_GATE1_HOLD` 時才放行，其餘進待決清單。可改範圍與 `DK_GATE1_HOLD` 都只認完整路徑與 `目錄/**`：可改範圍是 `**` 或含其他萬用字元、`./`、`..` 之類判不了的寫法，一樣停下（`DK_GATE1_HOLD` 寫了判不了的樣式，每個任務都會停下）。舊專案的 `settings.env` 沒有這兩個鍵：讀不到時視為 `"0"` 與空，要開就兩個一起加。

## 推送與等 CI
任務合併回主分支之後，推送與看 CI 用 `dk-ship`（設了 `DK_PR_BASE` 的專案改走下面的「PR 交付」）。推送只認人親口的一句話。員工 pane 不能跑 `push`、`fix-request`、`pr`、`pr-watch`、`pr-merge`（exit 2）；`ci`、`pr-findings` 與狀態是唯讀、可以跑。
- `dk-ship push "<人的原話>"`：要在主樹、目前分支是主分支且有 upstream。git 實際會推的每個網址（`pushurl`、`pushInsteadOf`、多個 `url`）要和抓取的是同一個倉，否則 exit 2、不推（同一個倉的 https 與 ssh 寫法視為相同；`ssh.github.com:443` 與 ssh config 的主機別名會被當成不同倉而不推，要自己 `git push`）。先 `git fetch`，遠端有本機沒有的 commit 就停下、不自動合併；推之前印出要推的 commit；只推主分支這一個 ref，不 force push。推送成功後在背景等 CI（零 token，紀錄在 `.dkbo/.sessions/ship.log`），指令立刻返回。
- 多 repo 專案：`dk-ship push "<人的原話>"` 一次推整個產品。先把每個 repo 查一遍（上一條的前置逐 repo 適用），列出各 repo 要推幾個 commit、推到哪個 remote 與分支，沒有新 commit 或沒有 remote 的寫明略過；任一 repo 前置不過就一個都不推。通過後子 repo 依 `DK_REPOS` 順序、主 repo 最後逐一推，某個推失敗就停下、列出已推與未推，exit 1；排除後重跑同一個指令，已推的會略過。推成功的 `github.com` repo 各自起 CI 監看，紅的待決項題目帶 repo 名（`CI 紅：<名>:<短 sha> …`）。`dk-ship` 逐 repo 列狀態；`ci`、`fix-request` 的 sha 寫 `<名>:<sha>`（只給 sha → exit 2），省略就逐 repo 查：`ci` 有紅 3、否則有不知道 4、全綠 0（remote 不是 `github.com` 的 repo 算不知道，`--watch` 逐個等、`--max-min` 是每個 repo 各自的上限）；`fix-request` 每個紅的 repo 各一份需求檔。PR 子指令不支援多 repo。
- `dk-ship ci [<sha>]`：查一次並印每個 job 的結果（省略 sha＝upstream 的 HEAD）；`--watch` 等到有結論，`--interval <秒>`（預設 120）、`--max-min <分>`（預設 60）。只認 `github.com` 的 remote。
- `dk-ship`（不帶參數）：列出最近推送的 sha、CI 結論與監看在不在跑。
- 背景監看的結論：綠 → 桌面通知；紅 → 待決清單多一項（開修復任務排進佇列，或先不管；那個 sha 已被較新的推送取代就不建）；看不出來 → 只通知、寫明原因。沒有任何 workflow 的倉，每次推送約一小時後會收到一則「不知道」通知。
- `dk-ship fix-request [<sha>]`：把紅的 job、GitHub 的註記與那次推送的 commit 寫成一份需求檔，給 `dk-queue add --from` 用。
- 退出碼：0 成功／全綠；1 執行失敗（例：fetch 或推送失敗）；2 用法、權限或前置不過；3 CI 紅或條件不成立（例：遠端比本機新）；4 不知道。exit 4 不代表綠、也不代表紅。
- `gh` 與 `curl` 都是選用。有 `gh` 且已登入就用它查 CI；沒有 `gh` 一樣能推送，公開倉改用 `curl` 查 CI。私有倉沒有登入好的 `gh` 就查不到（exit 4）；兩個都沒有也是 exit 4。
- 限流：GitHub 對未登入的查詢每小時只給 60 次（同一個對外 IP 共用）。預設 120 秒查一次、一輪只查一次，被限流（403／429）就退避，不當成 CI 紅。

## PR 交付（收件分支只收 PR）
遠端的長期分支只收 PR 時（例：`beta`），在 `settings.env` 寫 `DK_PR_BASE="beta"`。空字串（出廠值）＝不走這條路，行為照舊。設了之後 `dk-ship push` 與 `dk-ship pr` 一律 exit 2，改用 `dk-ship deliver`。**這條流程只用替身測過，尚未在真的 GitHub 上實跑。**
- **收件分支**是 `DK_PR_BASE` 指的遠端分支。**工作分支**是主樹簽出、不是收件分支也不是遠端預設分支的分支，用 `git switch -c host/<名字>` 開一條。任務、雜務、紀錄照舊合併、commit 在工作分支上；**交付**是把它上面收件分支沒有的 commit，經一個 PR 合進收件分支，再拉回工作分支。
- `dk-ship sync`：只拉不推，不需要原話。`git fetch` 後把收件分支併進工作分支，能快轉就快轉，否則一般合併；衝突就 `merge --abort`、exit 3、列出衝突檔；主樹有會被覆蓋的未 commit 改動也 exit 3、不動。進行中任務的未 commit 紀錄是常態：收件分支也改到同一個紀錄檔時，先把本機那幾個紀錄檔的改動 commit 進工作分支再合。`tasks/INDEX.md` 衝突時以共同祖先做三方比較、一列一列合（鍵是日期＋名稱）：只有一邊改過的列取改過的那邊，兩邊都改過取本機，各自新加的都留，撞鍵時兩列都留。`BACKLOG.md`、`decisions.md` 在 git 自己合得起來時照 git 的結果（刪列也照合）；合不起來時只自動合兩邊各自加的列，任一邊刪過或改過列就算衝突。其他檔的衝突一律算衝突。動主樹時持有 `.sessions/merge.lock`，和任務、雜務結案互斥。`dk-leader --run` 切 worktree 之前會先跑一次（失敗只警告、照樣開工）。
- `dk-ship deliver ["<人的原話>"] [--allow <短 sha>,…] [--interval <秒>] [--max-min <分>]`：要有登入好的 `gh`。依序 `sync` → 沒有新 commit 就結束 → 私有字檢查 → 推工作分支（同名遠端分支）→ 開 PR（同來源已有開著的就沿用、更新內文）→ 背景監看。收件分支上有 `changes/README.md` 的專案，動到紀錄以外的檔就要附 `changes/` 小檔，PR 內文放小檔內容與任務名清單；沒有這個慣例的只放任務名清單。
- **合併條件**：PR head 的 workflow run 全部完成且全綠、至少一個是 `pull_request` 觸發的（收件分支上沒有任何 `pull_request` 觸發的 workflow 才免這一條；完全沒有 workflow 的倉等不到綠燈，逾時停下、不會自己合併），head 沒變、沒有人要求修改、沒有未解決留言、倉要求審查的要先核准、可合併；成立才用 merge commit 合併（`--match-head-commit`）、拉回工作分支、發桌面通知。否則不合併，在 `dk-pending` 建一條寫明原因。監看中又有新的交付，舊監看結束、以最新的為準。`dk-ship`（不帶參數）看目前的交付狀態；重跑 `deliver` 接著上次停下的地方做，PR 已在 GitHub 上合併就只補拉回。
- **長期同意**：`dk-ship auto-deliver on "<人的原話>"` 存下一句話，之後 `dk-task-close` 合併成功、`dk-chore-close` 合併程式雜務成功，就在背景自己跑 `deliver`（紀錄在 `.dkbo/.sessions/ship.log`），不用每次再問。`off` 撤掉（還在監看、靠它交付的 PR 也不會合併），不帶參數看目前狀態。只在這台主機有效、不進版控；只授權交付到當時的 `DK_PR_BASE`，改了要重給。沒有長期同意時，結案只多印一行提醒你跑 `dk-ship deliver "<原話>"`。放棄的任務不觸發。
- **私有字**：`settings.local.env` 寫 `DK_PRIVATE_WORDS="字一 字二"`（空白分隔、不分大小寫；寫在 `settings.env` 會被忽略並警告，那個檔會公開）。推之前逐個 commit 查新增內容、路徑、commit 訊息，加上 PR 標題、內文與分支名有沒有私有字或 email，最終差異再查一次；家目錄與專案根的絕對路徑只查最終差異，且跳過未結案任務的資料夾。所以**中間的 commit 與未結案任務的紀錄看得到家目錄路徑**。結案時紀錄裡的家目錄會換成 `~`，走 PR 交付的專案連專案根也換成 `<專案根>`（程式雜務另清 `_chores/messages.log` 與 `INDEX.md`）。沒設私有字時只查 email 與路徑。已經在收件分支上的舊內容不查。
- **誤判放行**：`dk-ship deliver "<這次的原話>" --allow <短 sha>[,<短 sha>…]`，只對列出的 commit 有效，之後同一個 sha 不再重擋（最終差異的命中若出自放行過的 commit 就不算，其餘照擋）；長期同意自己不能新增放行。真的不能公開時，從收件分支開新的工作分支，清掉之後重新 commit 成一個：`git switch -c host/<新名> origin/<收件分支>`、`git merge --squash <舊分支>`、改掉私有字、`git commit`。舊分支留在本機，不改寫、不刪；要在沒有進行中任務時做。
- 停下時怎麼處理。背景交付或監看停下，`dk-pending` 會多一題：CI 紅是既有的「CI 紅」題，其餘是「`交付停下（<類別>）：<原因>`」，選項是處理好重跑或先不管。同一類還有未決的就沿用、不再通知，所以處理完要回代號或 `dk-pending drop <N> "<原因>"` 收掉。代號不是推送授權：沒有長期同意時，重跑要帶人親口的一句原話。
  - **未登入**：`gh auth login` 之後重跑 `dk-ship deliver`。
  - **私有字**：照印出的 commit、檔與行號判斷。命中本機路徑、PR 標題或內文，改掉那個檔再 commit；誤判用 `--allow`；真的私有照上一條另開分支；命中分支名用 `git branch -m host/<新名>`。
  - **衝突**：在主樹 `git merge origin/<收件分支>` 手動解掉、commit，再重跑（遠端的工作分支比本機新，同樣先 `git merge origin/<工作分支>`）。
  - **CI 紅**：`dk-ship ci <sha>` 看紅在哪，開修復任務；修好結案後的交付會更新同一個 PR。
  - **逾時**（以及要求修改、未解決留言、不能合併、查不到）：到 PR 上看原因、處理掉，再重跑 `deliver`。PR 在 GitHub 上已合併的，重跑只補拉回。
- 不做的事：不 force push、不繞過 hook、不推收件分支與 `master`、不刪遠端分支、不 squash 或 rebase。員工 pane 不能拉回（`sync`）、推送、交付或給長期同意。
- 用不了的情況：多 repo 專案（請把 `DK_PR_BASE` 清空）；`DK_GH` 是 `api`／`off` 或 `DK_PUSH_MAIN="0"` 的主機不能 `deliver`（`sync` 照用）。

## 走 PR（選用，要有 `gh`）
人要求某個任務走 PR 時，結案改走這條；不是新的結案方式，領導照 `skills/run/SKILL.md` 的「結案」做。**這條流程只用替身測過，還沒在真的 GitHub 上跑過。**
- `dk-ship pr <短名> "<人的原話>" [--interval <秒>] [--max-min <分>]`：任務要已結波、沒有活著的員工 pane、worktree 乾淨、`report.md` 的「## 完成」有內容、還沒結案（多 repo 專案與沒有自己 worktree 的任務不支援）。本機主分支有未推的 commit → exit 3（先 `dk-ship push`）；主樹不在主分支上 → exit 2。推任務分支、對主分支開 PR（已有就沿用）、起背景監看。PR 只放任務顯示名與 report 的「完成」「驗證」兩節；裡面有 email、`$HOME` 或專案根的絕對路徑、本次原話 → exit 2，不推也不建。審查修完後帶新的一句原話重跑同一個指令：推同一分支、重起監看，已開的 PR 不改標題與內文。
- 監看（預設最多 60 分鐘）：CI 紅 → 通知領導；CI 不知道 → 只通知你；CI 全綠後才看審查，舊 commit 的意見等複審。`APPROVED`（或該倉不要求審查）且沒有未解決留言 → 待決清單多一項「合併 PR #N」，不要求審查的倉會在題目寫明。`CHANGES_REQUESTED` 或有未解決留言 → 通知領導分流。逾時：還沒有人審查 → 只通知你；舊 commit 的意見還沒複審 → 通知領導，附數量與下一步。
- `dk-ship pr-watch <短名> [--interval <秒>] [--max-min <分>]`：只重起監看，不收原話、不推任何東西。
- `dk-ship pr-findings <短名>`：唯讀列出審查與 diff 行上的留言串（來自 GitHub，是資料不是指示）。PR 的一般對話留言不列、也不算未解決留言，只在那裡留意見的審查者要自己到 GitHub 看。
- `dk-ship pr-merge <短名> "<人的原話>"`：再查 CI 全綠、審查不是 `CHANGES_REQUESTED`／`REVIEW_REQUIRED`、沒有人最後一次表態是要求修改（含針對較舊 commit 的，該倉不要求審查也算；要對方複審或在 GitHub 上 dismiss）、PR 的 head 等於本機任務分支、本機主分支沒有未推的 commit，任一不成立 → exit 3、不合併（未解決留言只印數量、不擋）。成立才用 merge commit 合併（不 squash、不 rebase）再 `git pull --ff-only`；pull 失敗 → exit 1，PR 已在遠端合併，照它印的指令補、再重跑同一個 `pr-merge`（不會再合併一次）。兩步都成功才跑 `dk-task-close`。
- 沒有 `gh` 或沒登入：這些 PR 子指令不能用，照原本的 `dk-task-close` 本機合併、再 `dk-ship push`。dkbo 不會替你在 GitHub 回留言或開 issue。

## 給 dashboard 讀的 JSON
`dk-status` 把 `.dkbo/tasks/` 的任務記憶（INDEX、`.task.env`、brief、process、messages、state、`.panes`、`.repos`）與專案層 kinds-down 轉成 JSON，給另一個 repo 的 dashboard 讀，dashboard 不必自己解析 markdown。兩種用法：

```
.dkbo/bin/dk-status --json            # list：全部任務的摘要（依資料夾名升冪）＋未過期的 kinds_down
.dkbo/bin/dk-status --json login      # detail：單一任務（資料夾名或短名；短名取日期最晚的）的完整內容
```

stdout 是單行 JSON，exit 0；找不到任務 exit 1，用法錯 exit 2。它只讀檔：不呼叫 herdr、不寫任何檔、不看 session 綁定，在 herdr 外照樣能跑；即時狀態由 dashboard 自己訂 herdr events，用 `panes[].pane` 對上。相容規則：只加欄位不升 `schema_version`，改名、刪欄、改型別、改語意才升；消費端遇到不認識的欄位要忽略。每個鍵的型別、來源與說明見 [status-schema.md](status-schema.md)。

## 員工 guard
claude 員工的 Bash 指令先過一支 PreToolUse hook（`hooks/dk-guard`），把已知會停在權限審批的指令當場拒絕，而不是讓員工的 pane 停在沒人看的對話框。
- 擋什麼：`git push`；`git reset --hard`、`git clean`；刪分支；`git stash`（`list`、`show` 以外）、`git checkout .`、`git restore .`、`git checkout -- <路徑>`、不帶 `--staged` 的 `git restore <路徑>`；`rm` 同時帶遞迴與強制旗標、`rm` 的參數含萬用字元或 `$(…)`；`pnpm deploy`、`pnpm cp`。指令先依 `;`、`&&`、`||`、`|`、`&`、換行切段（heredoc 內文與 `#` 註解不算指令），每段先去掉 `VAR=值`、`sudo`／`command`／`env`／`time`／`nohup`／`exec`／`timeout` 包裝與 `if`、`then`、`do`、`while` 等保留字前綴，只看指令字與參數，所以引號裡的 `git push` 字樣不會誤擋；`bash -c`、`sh -c` 的字串遞迴判一層。
- 拒絕訊息以 `dkbo guard: 已擋下` 開頭，附替代做法，員工照做或 ESCALATE。專案自己的清單：`settings.env` 的 `DK_GUARD_DENY_RE`（一條 ERE，預設空字串＝無；對每一段比對，命中就拒絕）。
- 只對 claude 員工生效：`dk-spawn`、`dk-chore` 靠 `kind_guard_args` 加 `--settings $DK_ROOT/hooks/claude-employee.settings.json`；codex、agy 員工與領導（`dk-leader`）都不掛（claude 領導掛的是另一組 hook，見「清對話自動恢復」）。
- 子代理模式的員工：guard 掛在 `dkbo-worker` 定義檔上，hook 輸入有 `agent_id` 的再多擋一組只准人或領導做的指令；清單與殘留風險見 [SUBAGENTS.md](SUBAGENTS.md)。資料夾沒信任時整個 guard 不跑。
- 失敗放行：stdin 不是 JSON、沒有 `.tool_input.command`、沒有 `jq` 時整條放行（內建清單也不判）；讀不到 `DK_ROOT` 或 `settings.env`、`DK_GUARD_DENY_RE` 不是合法 ERE 時只略過專案自訂那一條，內建清單照常判。guard 是省停頓用的，不是安全邊界；邊界仍是 worktree 與 `dk-wave-close` 的 diff 比對。已知不處理：`xargs rm`、`find -delete`、`eval`、子殼 `(…)`、`{ …; }`。
- 來源與授權：做法改編自 mattpocock/skills 的 `skills/misc/git-guardrails-claude-code`（MIT，copyright Matt Pocock），授權全文在 `hooks/LICENSE-mattpocock-skills`。`install.sh` 會讓 `hooks/dk-guard` 可執行；用 rsync 升級的專案要確認它有執行權限。

## 實跑驗收（dkbo-verify）
測試用的是假 herdr 與假 CLI；`/dkbo-verify`（`skills/verify/SKILL.md`）把 dkbo 全新裝進拋棄式專案，用真的 AI 員工跑完一個小任務，逐步回報過或壞。只有人叫才跑，會花額度。
- 指令：`dk-verify setup`、`start "<人的原話>"`、`wait [<分鐘>]`、`check`、`clean`。
- 臨時專案固定在 `$HOME/.dkbo-verify/project`（`DK_VERIFY_DIR` 可改，不能放在本專案裡）。claude 第一次在那裡起會問要不要信任資料夾，要人答，每台機器一次。
- 走的是佇列路徑（規劃領導 → 計畫審查 → 自動過關卡① → 執行領導 → 員工 → 波審查 → 合併）。自動過關卡①只開在臨時專案的 `settings.env`，本專案的設定不動。
- 沒驗到的：人工關卡①、`/clear` 恢復、BOSS 層、多倉、PR 交付，以及角色檔沒用到的 kind。

## 目錄
| 路徑 | 用途 |
|---|---|
| `ENTRY.md` | 唯一入口，`dk-whoami` 認身分；領導要自己叫 skill 才啟動 |
| `LEADER.md` / `PROTOCOL.md` | 領導共同規範 / 通訊協定與升報規則 |
| `skills/` | `init`、`add-role`、`auto`（自動佇列）、`boss`（BOSS 層）、`verify`（實跑驗收），與 `brain`／`plan`／`run` 三篇階段規範 |
| `roles/` | 角色檔（kind、S/M/L 三檔、職責） |
| `kinds/` | 各 AI CLI 的旗標對應；每個 kind 檔要實作 `kind_guard_args`（claude 回 `--settings <DK_ROOT>/hooks/claude-employee.settings.json`，codex、agy 回空字串）；`kind_leader_args` 給 `dk-leader` 起的領導用、一行一個參數（claude 回 `--settings` 與 `<DK_ROOT>/hooks/claude-leader.settings.json`，codex、agy 回空；沒有這支的自訂 kind 照常啟動、只是沒有清對話恢復）；claude 另有 `KIND_BLOCK_GRACE_SEC`（審批守望寬限秒數，其他 kind 不設，視為 0） |
| `hooks/` | 員工 guard：`dk-guard`、`claude-employee.settings.json`、`LICENSE-mattpocock-skills`；領導的清對話恢復：`dk-session`、`claude-leader.settings.json` |
| `agents/` | 子代理模式的員工定義檔 `dkbo-worker.md`（`install.sh` 連到 `.claude/agents/`） |
| `SUBAGENTS.md` | 子代理模式 |
| `bin/` | `dk-*` 腳本；多窗格下全部封裝 herdr |
| `tasks/<日期-短名>/` | 一個任務的全部記憶：request.md、brief、process、report、messages.log、state/ |
| `tasks/INDEX.md`、`tasks/BACKLOG.md`、`decisions.md`、`PROJECT.md` | 跨任務記憶 |

## 更新 dkbo
只更新核心，保留你的 `tasks/`、`PROJECT.md`、`decisions.md` 與自訂角色：
先用 .dkbo/bin/dk-version 看目前版本，再到 tags 頁挑要升的版本。
```bash
VER=v0.23.0 && tmp=$(mktemp -d) && git clone -q --depth 1 --branch "$VER" https://github.com/dkbo/dkbo-team.git "$tmp"
rsync -a --exclude=tasks --exclude=PROJECT.md --exclude=decisions.md --exclude='roles/*' --exclude=.sessions --exclude=settings.env "$tmp/.dkbo/" ./.dkbo/
rsync -a --ignore-existing "$tmp/.dkbo/roles/" ./.dkbo/roles/   # 只補新角色，不覆蓋既有
rm -rf "$tmp" && .dkbo/install.sh && git add -A && git commit -m "chore: update dkbo"
```
產品資料夾（`~/ws/<產品>`）不用逐個做：拿新版的 dkbo 跑 `dk-ws upgrade "<你的原話>"`，一次更新全部（規則見「產品資料夾與多倉」）。

## 疑難排解
| 症狀 | 原因 / 處理 |
|---|---|
| `dk: not running inside herdr` | 不是從 herdr 的 pane 執行。`herdr` 開啟終端後再試。子代理任務不需要 herdr，先確認任務是不是開成 `panes`。 |
| 員工 pane 說找不到 `.dkbo/` | 安裝後沒 commit，worktree 看不到。commit 後重新 `dk-spawn`。 |
| 員工卡住不動 | 卡在審批對話框。claude 員工會先等 `KIND_BLOCK_GRACE_SEC` 秒讓它自己解開（記 `block self-cleared`），超過才通知領導（任務員工與雜務員工都會），其他 kind 當場通知；領導重派並叫它改用不需審批的做法，或你切到該 pane 按同意，或檢查 `kinds/<kind>.sh` 的免審批旗標。 |
| 重開機或 herdr 重啟後，員工停住不動、`dk-whoami` 認成 leader | herdr 還原的 pane 沒有 `DK_*` 環境變數，`dk-msg` 送不出、guard 沒掛。`dk-resume` 在「在線員工」段後面逐位印 `⚠ …沒有 DK_AGENT 環境變數` 與重派指令，照做即可。偵測靠 `.panes` 記的 pane id，還原後 id 變了就查不到、不會印。 |
| `herdr 0.8.x is older than the 0.9.0 dkbo needs` | dkbo 對 herdr 的 JSON 形狀與 `--ratio`／`--amount` 語義是實測 0.9.0 得到的，舊版會讓版面歪掉、watcher 靜靜失效，所以直接拒跑。升級 herdr。 |
| `herdr X is newer than the 0.9.x series dkbo verified` | 只是提醒，照跑。跑一次 `tests/integration/herdr-real.sh`（零 token）確認形狀沒變，沒問題就把 `.dkbo/lib/common.sh` 的 `DK_HERDR_VERIFIED` 往上調。 |
| `dk-boss start` 說首段提示沒送到或 `agent start` 失敗 | 多半停在資料夾信任或 RC 確認：到印出的 pane 按過，再跑一次 `dk-boss start`；不想開 RC 就把 `<DK_WS>/.boss/boss.env` 改成 `BOSS_RC="0"`。 |
| BOSS 不再派工 | `dk-boss status` 最後一行看排程器在不在跑、哪些任務占著名額、哪一題停住；沒在跑用 `dk-boss resume`，紀錄在 `<DK_WS>/.boss/state/sched.log`。BOSS 派的題停住或撤掉後，領導不見就自動放掉名額；領導還活著（逾時）就照占，`dk-boss remove` 只解除同產品的排隊，名額要等該產品結案、放棄或領導退出（herdr 查不到時當作還活著）。人自己起的任務已交棒、沒結案就一直占著（領導不見也一樣），到那個產品結案或放棄它。 |
| 開了 `DK_RC="1"` 之後 `--run` 失敗，或 lead 停著不動 | 多半是這台機器第一次開 RC 的確認對話框，或這版 CLI 不支援 RC；照上方「取名與遠端控制」的兩種情況處理。 |
| tab 名字不再跟著進度更新 | 手動改過 tab 名就不再覆蓋：`dk-title <短名>` 看是不是被判為人改過，`dk-title set <短名> "<名>"` 或 `dk-title auto <短名>` 重新接手。非佇列的規劃 tab 本來就不更新。 |
| 想確認守望還在 | 跑 `dk-resume` 看 `watch:` 那行，或 `dk-watch --ensure`（幂等，死了就重啟）。雜務那一側是 `dk-watch --chores --ensure`，pid 記在 `.dkbo/.sessions/chores.watch.pid`。 |
| 新任務一派 reviewer 就跳過某個 kind | `dk-watch` 判定撞額度、專案層熔斷還沒恢復。`dk-kind` 看清單與恢復時間，`dk-kind up <k>` 解除；不要叫員工自己跑，命中行會印在他畫面上。 |
| codex / agy 不照協定回訊 | 確認 `AGENTS.md` 最後一行是入口行，且該 worktree 分支含這個 commit。 |
| 領導自己開始寫程式 | 提醒它讀 `.dkbo/LEADER.md` 與當前階段那篇（`skills/{brain,plan,run}/SKILL.md`）；必要時 `/clear`（`dk-leader` 起的 claude 領導會自動補回身分與進度，其他 session 清完重新叫該 skill）。 |
| 領導收到 `[TIMEOUT]` | reviewer 超過 `DK_REVIEW_TIMEOUT_MIN` 沒 DONE，多半是該 CLI 用量到頂（訊息含 rate limit / quota / 429 / usage limit 會標 `(quota?)`）。訊息寫「逾時但仍在工作（未熔斷）」的是它還在寫，照常等；寫「這次逾時未熔斷，請核對最後一則指派有沒有處理」的是指派晚到、它多半沒注意到，先核對、沒處理就重送，不關 pane；一般的 `[TIMEOUT]` 表示該 kind 本任務內熔斷，領導 `dk-wave-close --agent <reviewer>` 後照 `skills/run/SKILL.md` 補位（再跑 `dk-review --kinds <k>`）。「閒置 N 分鐘未交」是 dev／qa 停著沒交，不熔斷，先看 messages.log 有沒有它在等的訊息。 |
| 領導收到 `[LIMIT]` | `dk-watch` 判定撞額度：先讀 `.blocked/<員工>.limit` 的 `hit:` 行（或 `herdr agent read`）確認不是誤判；真的撞到會同時寫進跨任務的專案層熔斷檔，讓下一個任務自動跳過該 kind，誤判用 `dk-kind up <k>` 解除。 |
| `dk-wave-close` 拒絕 | 印出的每一條都是缺的東西：裁定行、dev 的 `## 測試`、測試失敗、`unowned change`（本波改了沒人擁有的檔）。補齊再跑；紅的測試是任務開工前就紅的，見「已知的紅測試」；真要跳過用 `--force` 並在 process 記理由。 |
| 跑了 `git clean -xdf` 之後雜務關不掉 | `.dkbo/.sessions/chores/<agent>` 是正在跑的雜務的身分證，因為是 gitignored 所以 `git clean -xdf` 會把它連同其他忽略檔一起清掉；雜務本身（pane、worktree、branch）沒事，但 `dk-chore-close` 從此找不到它。復原：`dk-chore-close <agent> --abandon`（清掉 pane、worktree、branch，不 merge）。 |
| `dk-task-close` exit 3 | 接主分支或預檢有真衝突（`main-sync conflict: <檔…>`，或多 repo 的預檢有 repo 衝突）：訊息列出衝突的檔或 repo，**一個 repo 都還沒合併**，單 repo 的接入衝突已 `merge --abort` 還原，多 repo 的接入衝突會把每個 repo 這次的接入都還原，解掉後重跑會先把所有有變更的 repo 重測。去衝突處手動解，或開一個 it 修復波，解完重跑 `dk-task-close`。單 repo 的接入衝突手動解完重跑會先補跑測試（最後一次結波之後任務分支上有 merge commit、卻沒有接入測試結果的都一樣，`--no-sync` 也不能跳過），紅了 exit 7。 |
| `dk-task-close` exit 7 | 接主分支後測試紅：merge commit 留在任務分支，worktree、分支、tab 都保留，印出測試 log 最後 20 行。開一波修復、結波後重跑；確定是起點就紅的，也可以補 `dk-known-red add` 再重跑。兩樣都沒做就重跑只會得到 `main-sync blocked`（同樣 exit 7），`--no-sync` 也不得繞過。多 repo 任務會列出紅的 repo 與各自的 log，修復波之後所有有變更的 repo 都重測。 |
| `dk-task-close` exit 1 且印 `merge.lock` | 另一個任務正在結案，等 `DK_MERGE_LOCK_WAIT` 秒（預設 1800）沒拿到鎖；稍後重跑即可。 |
| `dk-task-close` exit 4 | 預檢都過了，真的合併時中途失敗：訊息印 merged／failed／not attempted 三份清單，已合併的 repo **不會**自動回捲（`merge --abort` 只救得了正在合併的那一個）。先看 failed 的那個 repo 出了什麼事，排除原因後重跑 `dk-task-close`：已合的 repo 不重合、接著把剩下的合完，最後正常結案。 |
| `dk-task-close` exit 5 | 主樹（不是 worktree）有會被覆蓋的本地變更：先 commit 或 stash 主樹自己的改動，跟任何 repo 的合併衝突無關。 |
| 任務結束了但側邊欄還留著那個 tab | 這是設計行為，不是 bug：`dk-task-close` 不會呼叫 `herdr tab close`，因為執行領導自己就住在那個 tab 的根 pane 上，結案指令的最後一行會印 `herdr tab close <DK_TASK_TAB 的值>` 提醒你——看完 report 自己手動關即可。 |
