# cloudchief-backend-docs 報告（波 1）
## 做了什麼
- `.dkbo/CLOUD.md`（新）：限制、三種角色、流程、授權界線、已知限制、環境設定、交代範本七段。
- `README.md`、`README.en.md`：各加一小節（4 行）加文件清單 1 行，共各 5 行。
- `tests/unit/25_docs_cloudchief.bats`（新）：10 條。
- 返工（`waves/1.rework.md` backend-docs 段 6 項）：`dk-ship` 那條補「未驗證」；範本的「我」改「使用者」；「未實測」統一成「未驗證」；兩頁官方文件寫出頁名加連結；命名改「已驗證」；環境設定加「在雲端 session 跑 dkbo」，只寫清單給的事實。
## 測試
### 紅
指令：`tests/run.sh tests/unit/25_docs_cloudchief.bats`（文件還沒寫）
輸出：7 條全 `not ok`，首條 `awk: cannot open ".../.dkbo/CLOUD.md" (No such file or directory)`；AC10 那條 `README.md 要有兩個連結`
### 綠
指令：`tests/run.sh tests/unit/25_docs_cloudchief.bats`（PATH 含 scratchpad 的 shellcheck）
輸出：`1..7`，7 條全 `ok`
### 測試閘（AC11）
指令：`tests/run.sh --version && ls tests/unit/{04,18,24,29,33,35,52,55}_*.bats tests/unit/25_docs_*.bats | LC_ALL=C.UTF-8 xargs -P4 -I{} tests/run.sh {}`
結果：exit 0，227 個 `ok`、0 個 `not ok`（含 8 個 skip）。跑的當下 worktree 含 backend 未 commit 的改動。
### setup script 實跑（從 CLOUD.md 抽出）
- `bash -n`、shellcheck：零警告。
- `env -i HOME=<暫存>`，在 `git archive HEAD` 解出的暫存 `dkbo-team/` 旁執行兩次：都 exit 0；`.claude.json` 寫入兩個鍵、權限 600；skills symlink 建好（此時 herdr 已是 0.9.5，跳過下載）。
- 下載分支：用替身 `herdr`（回報舊版）與替身 `install`，實際下載 release、`sha256sum -c` 回 OK，沒有動到 `/usr/local/bin/herdr`。
- 沒做：全新機器上完整跑（文件標「未驗證」）。
### 返工：紅
指令：`tests/run.sh tests/unit/25_docs_cloudchief.bats`（加了 3 條、`CLOUD.md` 還沒改）
輸出：`1..10`，1–7 `ok`，8–10 `not ok`（首個原因依序：還有「未實測」、缺 `root pane id`、缺 `問使用者`）
### 返工：綠
指令：同上
輸出：`1..10`，10 條全 `ok`
### 返工：測試閘
指令：同「測試閘（AC11）」那一條
結果：exit 0，0 個 `not ok`；宣告 230 條，行首 `ok` 229 行，另 1 行與 `getcwd` 雜訊黏在同一行（合計 230，含 8 個 skip）。
## 自我審查
- 官方兩頁（claude-code-on-the-web、cloud-environments）用 curl 重抓核對：建環境入口、root／啟動前、Limited 預設、暫停與回收、封存、方案、代理擋刪分支／tag／GraphQL 都對得上。
- README 的 `git diff --stat` 各 5 行。
- `CLOUD.md` 不含 email、`env_`、`session_`。
## 疑慮
- 有兩點超出 request.md 的事實清單，請 reviewer 對照：
  1. 環境快取（約五分鐘內跑完會快取，之後的 session 不再跑 setup script）。出自 cloud-environments 的「Environment caching」。它可能讓 dkbo 安裝不在之後的 session 重跑，影響未驗證，文件已標明。
  2. 「`dk-ship` 的 PR 指令與 `deliver` 在雲端用不了、設 `DK_GH="api"`」。依 `.dkbo/README.md` 的 `DK_GH` 說明與官方的 `gh pr` 403 推得，這次沒實跑。
- claude-code-on-the-web 有寫「從終端機用 `claude -p … --cloud <id>` 送訊息給雲端 session」；文件只寫「沒有說明雲端 session 之間怎麼開、怎麼傳訊」，沒提這個指令。
- 「在雲端 session 跑 dkbo」那段的事實來自返工清單（開這個任務的雲端 session 實測），我沒有自己重跑。
- 既有現象（不改）：跑 bats 時 teardown 前後會印 `sh: 0: getcwd() failed`，`25_docs_lanes` 也有。
- 官方另寫代理不限制 push 能更新哪些分支，要靠 GitHub 的分支保護；request 沒要求，沒寫進文件。
