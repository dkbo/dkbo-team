---
name: dkbo-init
description: 第一次在專案啟用 dkbo 時執行。自動偵測 AI CLI、測試指令與依賴鉤子，只問最多三題，寫好 settings.env、佈線入口檔、預填 PROJECT.md、檢查 MCP 需求。
---
# dkbo init

能偵測的不問，其餘用預設；**最多問三題**，用一次 AskUserQuestion 問完（沒有這個工具就一則訊息列完）。人主動提到的進階項目才往下問。

0. 前置檢查：`git status --porcelain .dkbo AGENTS.md CLAUDE.md .claude .agents`。有輸出就停下，請人先 commit（員工的 worktree 只看得到已 commit 的檔案）。
1. 偵測：執行 `.dkbo/bin/dk-detect`。它印出可用的 AI CLI、`DK_LEADER_KIND`、`DK_REVIEW_KINDS`、測試指令、依賴鉤子（例：有 `pnpm-lock.yaml` 就是 `pnpm install --frozen-lockfile --prefer-offline`）、隔壁的 git repo 與遠端。`settings.env` 已經有非空值的鍵保留原值，不重問。
2. 問三題，偵測得到的放第一個選項：
   - **測試指令**（`DK_TEST_CMD`）：`dk-detect` 猜到的先照著跑一次確認能用，再請人確認；猜不到就請人給，沒有就留空，並講明「留空＝合併前不會跑測試」。
   - **要不要讓低風險題目自動開工、自動合併**（`DK_GATE1_AUTO`）：不要（預設，每一題開工前等人）；要（`"1"`：`/dkbo-auto` 的題目由腳本判低風險就開工，測試與審查都過就合併；你說「做到合併」的，要分好幾波的大題目計畫審過也會自己開工；碰到登入、金流、CI 這類危險路徑照樣停下等人）。這是長期授權，要人自己選，不替人選也不標成推薦。
   - **做完合到哪裡**（`DK_PR_BASE`）：合回目前分支（預設，留空）；開 PR 進某個分支、CI 綠了才合併（填分支名）。遠端不是 GitHub 或是多 repo 就不問。
2b. 角色檔出廠就是 claude（一般工作 M 是 `sonnet/medium`，難的 L 是 `opus/low`），領導也是 claude 時不動。人要求員工用別的 kind，或 claude 不可用時：`.dkbo/roles/*.md` 每一檔把 `kind:` 改成該 kind，用 `.dkbo/kinds/<kind>.sh` 的 `KIND_DEFAULT_TIERS` 覆寫 `tiers:` 三檔（reviewer 沒有 S），同步 `.dkbo/roles/README.md` 的表，列給人看。
3. 寫 `.dkbo/settings.env`：只改「基本」那一段，值加引號，註解留著；`DK_WORKERS` 用預設 `auto`（在 herdr 裡用多窗格，不在就用子代理，見 `.dkbo/SUBAGENTS.md`）。「進階」那一段不動。
3b. 入口檔佈線：`install.sh` 已寫好 `AGENTS.md`（`讀 .dkbo/ENTRY.md 並依其行事。`），單 repo 專案另有 `CLAUDE.md`（`@AGENTS.md`）。多 repo（`DK_REPOS` 非空）不建 `CLAUDE.md`：有它 Claude Code 就不讀 `AGENTS.md`，底下各 repo 自己的規則會讀不到（直接讀 `AGENTS.md` 要 2.1.277 以上）。第 3 步把 `DK_REPOS` 從空改成多 repo 時，重跑一次 `.dkbo/install.sh` 收掉只有 `@AGENTS.md` 的那個；它印「保留」或「沒有移除」就把那一行轉給人處理。`install.sh` 跑在本 skill 之前、那時還不知道領導是誰，所以不會無條件生出其他入口檔。依 `DK_LEADER_KIND` 確保對應入口檔存在：`claude` → 單 repo 是 `CLAUDE.md`、多 repo 是 `AGENTS.md`，`codex` → `AGENTS.md`（install 已做，只需確認）、`agy` → 建 `GEMINI.md` 一行 `讀 .dkbo/ENTRY.md 並依其行事。`。已存在就不動。`DK_REVIEW_KINDS` 裡的 kind 同樣要有入口檔（reviewer 也要讀得到 ENTRY.md）。
3c. 多 repo：`settings.env` 的 `DK_REPOS` 已經有值（例如 `dk-ws` 建的產品資料夾）或人說要跨 repo 才做。要跨 repo 就寫 `<名>=<路徑>` 空白分隔、第一個是主 repo（路徑 `.`），名字 `[a-z][a-z0-9_]{0,15}`，例：`DK_REPOS="app=. api=../api-backend"`；寫好再跑一次 `dk-detect`，照 `DK_REPOS` 逐 repo 填 `DK_TEST_CMD_<名>` 與 `DK_SETUP_CMD_<名>`，一次給人確認。產品資料夾的主 repo `hub` 只放 `.dkbo/`，它的 `DK_TEST_CMD` 通常留空（要加 repo 用 `dk-ws add`）。
4. 預填 `.dkbo/PROJECT.md`：先讀既有的 `CLAUDE.md`、`AGENTS.md`、`.claude/rules/*.md`（若存在），從中抽技術棧、測試指令、慣例；再看 package.json / pyproject.toml / go.mod / Cargo.toml / Makefile 補齊。保持 ≤40 行，不重複既有指令檔已寫的規則，只寫事實。存檔後把內容給人看。
4b. 衝突掃描：比對既有指令檔與 `.dkbo/PROTOCOL.md`、`.dkbo/LEADER.md`、`.dkbo/skills/{brain,plan,run}/SKILL.md` 會打架的規則，至少查這幾類：要求使用 subagent 或平行 agent、要求直接 commit/push 到 main、禁止建分支或 worktree、要求每次改動都問人。逐條列出「既有規則 vs dkbo 規則」，讓人決定改哪一邊。不自動修改既有檔案。
5. MCP 檢查：對每個已選 kind 執行 `bash -c '. .dkbo/lib/common.sh; . .dkbo/lib/kinds.sh; dk_kind_load <kind>; kind_mcp_list'`，比對所有角色檔 `mcp:` 清單。缺的列出，並印出對應指令範本（`claude mcp add <name> -- <cmd>` / `codex mcp add <name> -- <cmd>` / `agy mcp add <name> <cmd>`）讓人自己執行。不要代寫含認證的設定。
6. 結束時先講結論：可以開始用了（`/dkbo-brain` 提需求，或 `/dkbo-auto` 自動做一批）。再列：可用工具、「基本」每一個值、已佈線的入口檔、缺少的 MCP，並說「都可以改，跟我說就好」。進階項目一行帶過，人問了才細講：危險路徑 `DK_RISK_PATHS`、產品名 `DK_PRODUCT`（留空＝用專案資料夾名）、審查檔位 `DK_REVIEW_TIER`、版面 `DK_LAYOUT`、手機遠端 `DK_RC`（預設關；開了對話內容會存在 Anthropic 伺服器，而且這台機器要先手動打一次 `/rc` 按過確認，否則 lead 會卡在對話框）。`git worktree` 不會帶 `node_modules`，所以才有依賴鉤子；不要用 symlink 連主樹的。最後提醒人 commit。
