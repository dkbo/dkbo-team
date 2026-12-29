# dkbo 快速開始

dkbo 讓 Claude Code 帶一組 AI 員工做開發：你說需求，領導拆工、派員工、派人審查、跑測試，合併前讓你拍板，也可以設成自動合併。所有功能的細節在 [MANUAL.md](MANUAL.md)。

1. 安裝：照下面「給 AI 的一鍵安裝」貼一段指令。
2. 執行 `/dkbo-init`：自動偵測，最多問三題。
3. 開始用，三種說法：

| 你想 | 怎麼說 | 會發生什麼 |
|---|---|---|
| 做一個功能 | `/dkbo-brain` 加上需求 | 領導先給看法；小改動一人做一人審就合併，大的拆成任務，開工前給你確認 |
| 一次清掉很多小題目 | 「開始自動修 issue」（`/dkbo-auto`） | 一題一題做、審過就自動合併；要你決定的集中在最後一次問 |
| 看現在做到哪 | `.dkbo/bin/dk-status`、`.dkbo/bin/dk-pending` | 進度，與等你回答的事 |

不用裝 herdr 就能用（員工是子代理）；想看到每位員工各一個視窗，再裝 herdr 並在它裡面開 Claude Code。

## 前置需求
- 要用多窗格才需要：herdr ≥ 0.9.0（`herdr --version`），且你在 herdr 的 pane 裡（`echo $HERDR_ENV` 印 `1`）。版本不是只寫在文件上：`install.sh` 與每支 dk-* 都會驗。只用子代理模式可以不裝 herdr（見「派工方式」）：子代理任務的 dk-* 不檢查它，`install.sh` 沒看到只警告；版本太舊照舊擋。
- git ≥ 2.17、jq ≥ 1.5、bash 3.2+（macOS 內建的就夠）。`flock` 是軟依賴：缺了 `dk_env_set` 退化成無鎖寫入，不會崩。
- 至少一個 AI CLI：`claude` / `codex` / `agy`。領導這一側用哪個由 `settings.env` 的 `DK_LEADER_KIND` 決定（預設 `claude`，`/dkbo-init` 會問）；其餘當員工與第二、第三意見。
- 目標專案是 git repo，且工作樹乾淨。

## 給 AI 的一鍵安裝
把下面整段貼給在目標專案根目錄開啟的 Claude Code（或任何能跑 bash 的 agent）。它裝最新的正式版；要指定版本就改 `VER`：

> 請在目前專案安裝 dkbo。依序執行以下指令，任何一步失敗就停下回報，不要自行變通：
>
> ```bash
> for c in jq git claude; do command -v "$c" >/dev/null || { echo "缺少 $c"; exit 1; }; done
> git status --porcelain | grep -q . && { echo "工作樹不乾淨，請先 commit 或 stash"; exit 1; }
> REPO=https://github.com/dkbo/dkbo-team.git   # fork 的話改這裡
> VER=master   # master＝最新正式版；要指定版本就填 tag，看 https://github.com/dkbo/dkbo-team/tags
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
4. 在 Claude Code 執行 `/dkbo-init`：用 `dk-detect` 偵測 AI CLI、測試指令與依賴鉤子，最多問三題，寫好 `settings.env` 的「基本」段、預填 `.dkbo/PROJECT.md`、掃描既有 CLAUDE.md / AGENTS.md 與 dkbo 規則的衝突、檢查 MCP 需求。

## 驗證
```bash
.dkbo/bin/dk-whoami            # leader
.dkbo/bin/dk-version           # dkbo 0.23.0
ls -l .claude/skills .agents/skills | grep dkbo   # 十六個 symlink
ls -l .claude/agents/dkbo-worker.md              # 子代理模式用的定義檔（symlink）
tail -1 AGENTS.md CLAUDE.md     # 分別是入口行與 @AGENTS.md（多 repo 產品沒有 `CLAUDE.md`，只看 AGENTS.md）
```

## 更新 dkbo
只更新核心，保留你的 `tasks/`、`PROJECT.md`、`decisions.md` 與自訂角色：
用 .dkbo/bin/dk-version 看目前版本。`master` 是最新正式版，要指定版本就換成 tag。
```bash
VER=master && tmp=$(mktemp -d) && git clone -q --depth 1 --branch "$VER" https://github.com/dkbo/dkbo-team.git "$tmp"
rsync -a --exclude=tasks --exclude=PROJECT.md --exclude=decisions.md --exclude='roles/*' --exclude=.sessions --exclude=settings.env "$tmp/.dkbo/" ./.dkbo/
rsync -a --ignore-existing "$tmp/.dkbo/roles/" ./.dkbo/roles/   # 只補新角色，不覆蓋既有
rm -rf "$tmp" && .dkbo/install.sh && git add -A && git commit -m "chore: update dkbo"
```
產品資料夾（`~/ws/<產品>`）不用逐個做：拿新版的 dkbo 跑 `dk-ws upgrade "<你的原話>"`，一次更新全部（規則見「產品資料夾與多倉」）。
