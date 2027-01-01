# dkbo

**繁體中文** · [English](README.en.md)

給 AI 開發者用的開發團隊套件。你說需求，領導（Claude Code）寫計畫、拆工、派 AI 員工實作、派人審查、跑測試，再合併。可以每一關等你點頭，也可以在自動佇列說一句「做到合併」讓它自己跑完（碰到危險路徑仍會停下來問）。

- **在本機跑，也能送上雲端**：員工用 Claude Code 的子代理，不用另外裝東西；想看到每位員工的畫面，再裝 herdr 用多窗格。
- **裝好就能用，也都能改**：附一份預設配置；角色、模型、測試指令、危險路徑都是 `.dkbo/` 裡的文字檔。
- **不怕忘記**：所有記憶都是小型 markdown，領導失憶可一鍵恢復。整個套件就是一個可攜目錄 `.dkbo/`，複製進任何 git 專案即可用。

- 目前版本：`.dkbo/VERSION`（0.25.0），變更紀錄見 [CHANGELOG.md](CHANGELOG.md)
- Repo：https://github.com/dkbo/dkbo-team
- 首頁顯示的是開發中的 `beta` 分支，可能比裝到的正式版新：正式版的說明看 [`master` 的 README](https://github.com/dkbo/dkbo-team/blob/master/README.md)，還沒發版的改動列在 [changes/](https://github.com/dkbo/dkbo-team/tree/beta/changes)
- 安裝、更新與疑難排解的完整手冊：**[.dkbo/MANUAL.md](.dkbo/MANUAL.md)**

## 適合誰、要花多少

**先講結論：一個對話就做得完的功能，直接用 Claude Code 比較划算。** dkbo 多花的錢，買的是計畫、分工、別人審過，以及可以離開電腦讓它接著做。

自家對照（2027-01-01，dkbo 用當時的正式版，效率版配法、子代理）：同一份需求，一邊交給 dkbo，一邊直接交給沒裝 dkbo 的 Claude Code。兩題都是改一個約 50 檔的舊專案，照同一份清單驗收，沒過的修到全過。

| 題目 | 跑法 | 第一次做完 | 漏幾項 | 修到全過，合計 |
|---|---|---|---|---|
| 特難：部分退貨，加修 4 個只講症狀的 bug（38 項） | dkbo（跑 2 次） | 32 分、11.1 美元 | 3、4 | 48 分、15.2 美元 |
| | 單獨用，Opus medium（2 次） | 6 分、1.6 美元 | 5、5 | 9 分、2.4 美元 |
| | 單獨用，Sonnet medium（2 次） | 4 分、0.7 美元 | 7、7 | 8 分、1.2 美元 |
| 極難：一家店改成多家分店，還要能退回舊版（36 項） | dkbo（1 次） | 44 分、13.7 美元 | 2 | 54 分、15.6 美元 |
| | 單獨用，Opus medium（2 次） | 9 分、2.4 美元 | 3、3 | 12 分、3.1 美元 |
| | 單獨用，Sonnet medium（2 次） | 8 分、1.2 美元 | 5、4 | 14 分、1.8 美元 |

- **時間與花費**：dkbo 合計大約是單獨用 Opus 的 5 倍。時間與花費是平均，花費照 API 價格換算。
- **品質**：dkbo 第一次漏得少一點，但差距只有一兩項，而且都是小缺漏。單獨用 Sonnet 的 4 次裡有 3 次出現要修才能合併的錯，例如退貨介面做錯、已關帳的報表會變；dkbo 和單獨用 Opus 沒有發現這種錯（dkbo 的極難題成品沒留下，關帳那項沒能回頭驗）。
- **這次沒測到的**：要做好幾天、一個對話裝不下的功能，以及整晚連續做很多題。那才是 dkbo 設計要解決的事，但目前沒有數字證明它比較好。
- **樣本很少**：只有兩題、每種 1 到 2 次，同一題重跑 dkbo 的合計就從 11.9 變成 18.5 美元。清單有一部分是看過先前 dkbo 的成品後補的。請當成量級參考，不是精確倍數。

| 你的情況 | 建議 |
|---|---|
| 改一兩行，或一個對話做得完的功能 | 直接用 Claude Code；怕漏就請它另開一個對話審一次 |
| 小改動，但想留紀錄、要有另一位審過才合併 | dkbo 的輕量路線：一人做、一人審，不寫計畫 |
| 功能大到一個對話裝不下、要分工、要你在開工前先看計畫 | 可以試 dkbo，先估一題十幾美元以上 |
| 有一串題目，想離開電腦讓它一題一題做 | 可以試 `/dkbo-auto`，先用幾題小的 |
| 沒有自動測試、在意額度，或看不懂它改了什麼 | 先不要用，更不要開自動合併 |

**只用 Claude Code 就能跑。** Codex、agy 和 herdr 都是選用，不裝也有完整流程。

### 安全試用

1. **先用測試專案**：拿一個可以丟掉的專案或正式專案的複本，要有跑得起來的測試。照下面「快速開始」安裝，再跑 `/dkbo-init`。
2. **先不要自動開工與合併**：`/dkbo-init` 問低風險題目要不要自動時選不要（預設）。任務的結案方式用 `等人`（預設），做完會停下來等你看過再合併。
3. **開一個試用分支再開始**：輕量路線審過、測試綠了就會合併進你目前的本機分支，不會問你，所以不要站在 `main` 上試。沒有你的話它不會推送。
4. **看過再放行**：跑一題小的、一題中的，用 `git diff` 看它改了什麼、讀 `report.md` 裡它替你做的決定，也看一下花了多少額度。
5. **逐步開放**：滿意了才用在正式專案，GitHub 的主分支先設好保護（要 PR、要 CI 綠）。再來才開 `DK_GATE1_AUTO="1"`，最後才說「做到合併」。有登入、金流、刪資料的專案，先把那些路徑寫進 `DK_RISK_PATHS`。

## 快速開始

前置：git ≥ 2.17、jq ≥ 1.5、bash 3.2+（macOS 內建的版本就夠；`flock` 是軟依賴，缺了退化成無鎖寫入）、三種 AI CLI 至少一種（`claude` / `codex` / `agy`；只有 `claude` 就夠）。領導這一側用哪個由 `DK_LEADER_KIND` 決定（預設 `claude`），其餘當員工與第二三意見。目標專案要是乾淨的 git repo。想要一位員工一個視窗，再裝 herdr ≥ 0.9.0 並在它的 pane 裡開 Claude Code（版本由每支 dk-* 與 `install.sh` 實際驗，低於就拒跑，高於已驗證的 0.9.x 會提醒你跑一次整合測試）；沒有就用子代理，不用另外設定（見「派工方式」）。

把下面整段貼給在目標專案根目錄開啟的 Claude Code，會裝最新的正式版：

```bash
git status --porcelain | grep -q . && { echo "工作樹不乾淨，先 commit"; exit 1; }
tmp=$(mktemp -d) && git clone -q --depth 1 --branch master https://github.com/dkbo/dkbo-team.git "$tmp" \
  && (cd "$tmp/.dkbo" && rm -rf tasks decisions.md PROJECT.md settings.env .sessions) \
  && cp -r "$tmp/.dkbo" ./.dkbo && rm -rf "$tmp"
.dkbo/install.sh && git add -A && git commit -m "chore: add dkbo"
.dkbo/bin/dk-whoami   # 預期印出 leader
```

然後執行 `/dkbo-init`：它自動偵測 AI CLI、測試指令與依賴安裝，只問最多三題（測試指令、低風險題目要不要自動開工與合併、做完合到哪個分支），其餘用預設，最後列出來都可以改。要裝指定版本，把 `master` 換成 [tag](https://github.com/dkbo/dkbo-team/tags)。細節、手動安裝與更新方式見 [.dkbo/MANUAL.md](.dkbo/MANUAL.md)。

裝好之後，三種開始方式：

| 你想 | 怎麼說 | 會發生什麼 |
|---|---|---|
| 做一個功能 | `/dkbo-brain` 加上需求 | 領導先給看法；小改動一人做、一人審就合併，大的拆成任務，開工前給你確認 |
| 一次清掉很多小題目 | 「開始自動修 issue」（`/dkbo-auto`） | 一題一題做，審過就合併；要你決定的集中起來一次問 |
| 看現在做到哪 | `.dkbo/bin/dk-resume <任務>`、`.dkbo/bin/dk-queue`、`.dkbo/bin/dk-pending` | 單一任務的進度、佇列排到哪、等你回答的事 |

全部的 skill：

| skill | 做什麼 |
|---|---|
| `/dkbo-brain`、`/dkbo-plan`、`/dkbo-run` | 單一產品的諮詢與雜務／計畫／執行 |
| `/dkbo-auto` | 單一產品的自動佇列 |
| `/dkbo-boss` | （實驗）跨產品的總管：看進度、派工、一次回待決 |
| `/dkbo-verify` | 實跑驗收 dkbo：臨時專案全新安裝，用真的 AI 員工跑一個小任務（花額度） |
| `/dkbo-init`、`/dkbo-add-role` | 初始化專案、加角色 |

## 為什麼需要它

功能大到一個對話裝不下時，單一 agent 容易撞到三個牆：上下文吃緊就開始忘事、沒有第二意見就會自我確認、改到別人的檔就會互相踩。dkbo 用三個機制回應：

- **記憶外置**：任務的全部狀態（brief、process、每位員工的 state 與 report、訊息紀錄）都是檔案。`dk-leader` 起的 claude 領導打 `/clear` 就好，它自己補回進度接著做（其他 session 清掉之後叫 `/dkbo-run`，第一步就是 `dk-resume`）；對話長到 `DK_CTX_WARN`（token，`"0"` 或沒有這個鍵＝不提醒）會提醒你可以清了。員工掛掉用 `--resume` 重派。
- **多模型審查閘**：每一波實作完成，領導派 1 到 3 位 reviewer（可以指定不同 kind）只讀差異包出意見；wave-close 會檢查裁定、每位 dev 的測試段與專案測試指令，缺一不放行。
- **檔案所有權**：brief 裡每個成員可改的檔案 glob 不得重疊，`dk-brief-check` 事前擋、`dk-wave-close` 事後拿 worktree 的**真實 git diff**（含未 commit 與未追蹤）比對；出現本波沒人擁有的檔就不放行。

## 運作方式

```
你 ──對話──▶ 領導（Claude Code）
                │  dk-task-new / dk-leader --run / dk-spawn / dk-review / dk-wave-close / dk-task-close
                ▼
        員工（子代理，或各佔一個 herdr pane；都在任務 worktree 內）
        backend · frontend · qa · reviewer-a(claude) · reviewer-b(codex) …
                │  dk-msg：[DONE] [BUG] [FIXED] [QUESTION] [ESCALATE] …
                ▼
        .dkbo/tasks/<日期-短名>/  brief.md · process.md · state/ · messages.log · report.md
```

**一個任務的生命週期**（以多窗格為例；子代理流程相同，只是不開 tab 與 pane，由同一個對話接著跑）

1. 你叫 `/dkbo-plan`，對它說「開任務 login，顯示名『使用者登入』，需求是…」。
2. 領導先判流程級別（小／中／大，一句話講原因，你可以改）：小改不開任務、直接派雜務（程式改動預設走輕量路線）；大的任務寫 brief 前先追問你最多 5 題。接著寫 `brief.md`：目標、驗收標準（每條附檢查方法）、檔案所有權、共用契約、波次表（每列一位成員，標 S/M/L 難度，只看份量、不決定模型）。`dk-brief-check` 過了才進入審查。接著 `dk-brief-review` 派 2 到 3 位審查員（裝了別的 AI CLI 就用不同 kind）讀需求原文與 brief；領導改完 brief 就請同一位 reviewer 續看（`--recheck`，第 2 輪只複查改過的地方）。第 1 輪必改為 0 就過；有必改時中改完可收尾、大至少審 2 輪（收尾要逐條交代；審途中自行由大改中的仍要 2 輪；佇列任務含已移出佇列的，仍要必改為 0），上限 4 輪、到上限由你決定。過了才把需求原文、brief、裁定摘要、級別與沒有再複審的必改給你確認。這是**關卡①**。
3. 你叫 `/dkbo-run`：`dk-leader <short> --run` 這一刻才把任務「實體化」——依 `DK_REPOS`（多 repo 專案，見 [.dkbo/MANUAL.md](.dkbo/MANUAL.md)）各切一個 worktree、在你叫 `/dkbo-run` 當下所在的 workspace（`HERDR_WORKSPACE_ID`；空時退回 `.task.env` 的 `DK_WORKSPACE`，兩者不同時回寫它）開一個新 tab（label 是 `<產品>・<任務>・<狀態>`，見「取名與遠端控制」），並在它的根 pane 起執行領導交棒，你的 session 空出來可以開下一個任務。每一波：`dk-wave-open` 切出每位成員的 brief 切片，`dk-spawn` 開 pane 並下第一段提示。員工只能改自己所有權內的檔（多 repo 時所有權與 `touched` 帶 `<名>:` 前綴），做完寫 state 與 report，`dk-msg leader "[DONE] …"`。
4. dev DONE 後領導 `dk-review-pack` 打包差異、`dk-review` 派 reviewer；reviewer 與 qa 並行。有 Important 就轉 BUG 給 dev，修必改續用原本那位；同一個 bug 修兩輪沒好就換人。整套測試：設了 `DK_PR_BASE` 的專案交給 PR 的 CI（CI 沒跑整套的照沒設的做）；沒設的，整枝評議後、合併前領導跑一次。
5. 員工碰到選擇題、要動別人的檔、上下文吃緊，一律 `[ESCALATE]`。領導能依 brief 判的就下 `[DECISION]` 並記 ruling；brief 判不了的也由領導自己裁定（記成 `ruling: [自主] …`），**`/dkbo-run` 開跑後不停下來問你**，你睡覺時任務照常跑完。修不好的問題照熔斷器 park 或用最小改法繞過，不讓整個任務卡住。
6. qa DONE 且審查裁定完成，`dk-wave-close`：四道閘 —— 裁定行、每位 dev 的 `## 測試`、`DK_TEST_CMD`、真實 diff 的越界比對 —— 缺一不放行，然後關 pane 並在 worktree 內 commit（`-m` 可指定訊息）。
7. 所有波結束，領導先做整分支評議，再寫 `report.md` 給你拍板，裡面的「自主裁定（待你複核）」列出執行中途替你做的每一個決定；有視覺變更就看 qa 附的截圖。這是**關卡③**。`dk-task-close` 合併回主分支、移除 worktree、INDEX 記 done。關卡①你還要決定結案方式（`等人`、`自動合併`、`自動合併並關 tab`，預設等人）：選了自動，領導寫完報告後改跑 `dk-task-close --auto`，十個條件全部成立才合併，否則退回關卡③並寫明原因（細節見 `.dkbo/MANUAL.md` 的「結案方式」）。

**雜務**：「翻譯 README 成英文」「先修登入頁那個 bug」這類不屬於任務的小事，領導用 `dk-chore` 派一位員工，`--code` 的會在獨立 worktree 分支工作，`dk-chore-close` 先跑完整測試、綠了才合併回來。雜務員工用 `dk-msg leader` 回報，腳本當場記進 log，等領導閒下來再叫醒他，不會漏訊。

**輕量路線**：判成小的程式改動預設走 `dk-chore … --light --files "<預計改的檔>"`：1 位做、1 位審，不寫 brief、不分波。審查必改 0、測試綠了才合併；有必改退回同一位修、同一位複看。碰到 `DK_RISK_PATHS` 就擋下，改走 `/dkbo-plan`。細節見 [.dkbo/MANUAL.md](.dkbo/MANUAL.md) 的「輕量路線」。

**版面**（多窗格）：領導佔 tab 1 左欄，員工填右側 2×2 或 3×2；第 5 位起自動開新 tab，關 pane 後自動均分。`settings.env` 設 `DK_LAYOUT="tabs"` 則不切窗格，每位員工（含 pm、雜務、規劃領導）各開一個 tab，關 pane 時 tab 跟著收。

## 派工方式：多窗格或子代理

領導派員工有兩種方式，任務開了就固定。流程一樣（brief、關卡、審查、結波四道閘、結案）。

- **多窗格**（`panes`，在 herdr 裡的預設）：每位員工一個 herdr pane。
- **子代理**（`subagents`，不在 herdr 裡的預設）：領導用 Claude Code 的 Agent 工具派員工與審查員。全程不需要 herdr。

怎麼選：只用 Claude、不需要看員工畫面，就用子代理；要混用 `codex`、`agy`，或想盯著每位員工，就用多窗格。自家評測（小、中、大、特難各一題，三種模型配置各跑一次）合計，子代理的時間與花費都少約三分之一；多窗格之後修過互等的問題，還沒重測。

設定：`settings.env` 寫專案預設 `DK_WORKERS`：`"auto"`（新安裝的預設，在 herdr 裡用多窗格，不在就用子代理）、`"panes"` 或 `"subagents"`（沒有這個鍵＝`panes`），開任務時可以用旗標蓋掉。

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

細節、派工步驟與查證版本見 [.dkbo/SUBAGENTS.md](.dkbo/SUBAGENTS.md)。

## 角色與 kind

角色檔在 `.dkbo/roles/<角色>.md`，frontmatter 定義 kind，正文是職責與完成定義。`/dkbo-add-role` 可加新角色。

模型只有兩種配法，改 `.dkbo/settings.env` 的 `DK_PROFILE` 就能切換：

| 配法 | 領導與規劃 | 做事 | 審查 |
|---|---|---|---|
| `efficient` 效率版（預設） | Opus medium | Sonnet medium | Opus medium |
| `economy` 經濟版 | Sonnet medium | Sonnet medium | Sonnet medium |

子代理模式的領導是你自己開的對話，設定管不到，用 `/model` 選。這張表只管 claude；角色檔自己寫了 `tiers:` 的照角色檔，單次要換用 `--model`、`--effort`。

| 角色 | 一句職責 |
|---|---|
| pm | 需求釐成可驗證的驗收標準，不寫碼 |
| frontend / backend | 介面 / API 與資料層實作，只改自己所有權內的檔 |
| qa | 依驗收標準驗證、送 BUG，自己不修 |
| it | 環境、依賴、CI、合併衝突修復 |
| reviewer | 只讀差異包出意見（規格合規 / Important / Minor），不改碼 |

kind 是 AI CLI 的旗標對應，在 `.dkbo/kinds/`：`claude`（opus / sonnet）、`codex`（gpt-5.5）、`agy`（gemini）。reviewer 可指定不同 kind 取得真正的第二意見。

## 產品資料夾（一個產品多個 repo）

`dk-ws` 把產品照固定位置放（根目錄 `DK_WS`，預設 `$HOME/ws`）：

```
~/ws/<產品>/          主 repo（小 git 倉）：.dkbo/、README.md、.gitignore
~/ws/<產品>/<repo>/   各自獨立的 repo（前端、後端、相關服務），寫進主 repo 的 .gitignore
```

`dk-ws init shop` 建產品、`dk-ws add shop <來源> --name web` 放 repo。跨 repo 的任務一樣可以選自動合併：全部預檢過、測試全綠才一起合（主 repo 最後），中途失敗停下問人、不自動退回。搬移既有資料夾、更新 dkbo、建遠端紀錄倉都要你親口一句話，`dk-ws` 不刪你的檔案（唯一的例外見下段的 `CLAUDE.md`）。細節見 [.dkbo/MANUAL.md](.dkbo/MANUAL.md) 的「產品資料夾與多倉」。

多 repo 產品（`DK_REPOS` 非空）的產品資料夾只用 `AGENTS.md`，不建 `CLAUDE.md`：Claude Code 在目前資料夾或上層看到 `CLAUDE.md`、`.claude/CLAUDE.md` 或 `CLAUDE.local.md`，預設就不讀 `AGENTS.md`。舊產品 `dk-ws upgrade` 時，只有 `@AGENTS.md` 的 `CLAUDE.md` 會移除，有其他內容的不動、只提醒。單 repo 專案不變。

- 直接讀 `AGENTS.md` 要 Claude Code 2.1.277 以上，更舊的要升級；2.1.281 之前部分環境（如 Bedrock、關閉遙測）仍讀不到。
- 底下 repo 自帶上述任一個檔時，在那裡開的 session 預設讀不到產品層的 `AGENTS.md`。dkbo 員工仍拿得到 dkbo 的規範檔（首段提示指名），但你自己寫在產品層 `AGENTS.md` 的規則他們一樣讀不到。
- 要兩層都讀，或不能移除 `CLAUDE.md`：在 `~/.claude/settings.json` 設下面這段（專案層的忽略；2.1.285 之前外掛 id 是 `agents-md@builtin`）：`{"pluginConfigs":{"cc-plugin-agents-md@builtin":{"options":{"instructionFiles":"claude-md-and-agents-md"}}}}`
- `DK_REPOS` 的名字不能有 `-`，資料夾名可以，例如 `web_admin=web-admin`；這種要手動加進 `DK_REPOS`、`.gitignore`（`/web-admin/`）並補 `DK_TEST_CMD_web_admin`。

## BOSS 層（實驗，一次管多個產品）

**實驗功能，暫停擴充。** 只有同時管好幾個產品才用得到；單一專案一次做很多題用 `/dkbo-auto`。

說一句「開 BOSS」：一個常駐的 claude session 看得到 `ws` 底下所有產品。你只跟它說「做 X」，它拆題、回報、照順序派給各產品，全機同時只跑一個任務（`BOSS_MAX`）；要你決定、停住、全部跑完時才通知你。

從零到第一張單（在 herdr 內、**從 dkbo 原始碼倉執行**，BOSS 用的就是這一份，更新才會用新版）：

1. `dk-ws init shop`、`dk-ws add shop <git 來源> --name web`，到產品裡跑一次 `/dkbo-init`。
2. `dk-boss start`：開 `BOSS` tab。第一次若跳信任或 Remote Control 確認，在那個 pane 按過再跑一次。
3. `dk-boss enroll shop "<你的原話>"`：同意後才派工（會打開該產品的自動過關卡①）。
4. 到 `BOSS` tab 說你要做什麼。

`BOSS_RC="1"`（預設，寫在 `~/ws/.boss/boss.env`）時 BOSS 開 Remote Control，對話內容會存在 Anthropic 伺服器。尚未在真 herdr 上實跑。細節見 [.dkbo/MANUAL.md](.dkbo/MANUAL.md) 的「BOSS 層」。

## 自動佇列

說一句「開始自動修 issue」（`/dkbo-auto`）：領導收 BACKLOG、GitHub issue 或你給的清單，挑原因清楚、範圍小的排進 `dk-queue`，一項合併了才開下一項；要你決定的事集中在 `dk-pending`，一次回完。關卡①要不要在低風險時自動過由 `settings.env` 的 `DK_GATE1_AUTO`（預設 `"0"`，關閉）與 `DK_GATE1_HOLD`（碰到就停下等人的 glob）決定；開始時說「做到合併」，要分好幾波的大題目計畫審過也會自己開工，碰到危險路徑照樣停（可改範圍寫成整個資料夾，也會看裡面現有的檔）。沒有 herdr 也能跑：由你說「開始」的那個對話用子代理一題接一題做，對話關掉就停，開新對話說「接著跑」會接手。細節見 [.dkbo/MANUAL.md](.dkbo/MANUAL.md) 的「自動佇列與待決清單」。

## 推送與 CI

任務合併之後，你說一句要推送，領導跑 `dk-ship push "<你的原話>"`：只推主分支（多 repo 專案一次推整個產品，任一 repo 前置不過就一個都不推），接著在背景等 GitHub 的 CI（零 token），紅了就在待決清單多一項，問你要不要開修復任務。想自己查結果用 `dk-ship ci [<sha>]`。

`gh` 與 `curl` 都是選用：有登入好的 `gh` 就用它查；沒有 `gh` 一樣能推送，公開倉改用 `curl` 查 CI，私有倉則查不到。未登入每小時只能查 60 次，被限流會退避，不當成 CI 紅。退出碼：0 成功／全綠、1 執行失敗、2 用法、權限或前置不過、3 紅或條件不成立、4 不知道（`exit 4` 不代表綠也不代表紅）。細節見 [.dkbo/MANUAL.md](.dkbo/MANUAL.md) 的「推送與等 CI」。

長期分支只收 PR 時（例：`beta`），在 `settings.env` 設 `DK_PR_BASE="beta"`，任務照舊合併在你自己的工作分支上：`dk-ship deliver "<你的原話>"` 把工作分支開 PR 進收件分支、CI 綠了合併、把結果拉回來（`dk-ship sync` 只拉不推）。跑一次 `dk-ship auto-deliver on "<你的原話>"`，之後每個任務結案都自動交付。要有登入好的 `gh`（`gh auth login`）。要公開的內容先過私有字檢查：清單寫在 `settings.local.env` 的 `DK_PRIVATE_WORDS`，誤判用 `--allow <短 sha>` 放行。細節與停下時怎麼處理見 [.dkbo/MANUAL.md](.dkbo/MANUAL.md) 的「PR 交付」。

## 取名與遠端控制

任務 tab 自動顯示 `<產品>・<任務>・<狀態>`（例：計畫中、波1、波1審查、等你決定、已完成），隨進度更新；你手動改過的 tab 不覆蓋。`dk-title` 看目前標題、`dk-title set` 改任務名、`dk-title auto` 恢復自動。產品名是 `settings.env` 的 `DK_PRODUCT`（空＝資料夾名）。

`DK_RC="1"` 時，執行領導的 claude 會開 Remote Control，手機上看得到 `<產品>・<任務>`（需要 claude.ai 登入）。**開著的期間對話內容會存在 Anthropic 伺服器**；單一產品設 `DK_RC="0"` 就關掉，整台機器用 Claude Code 的 `disableRemoteControl`。既有專案升級後沒有這個鍵就是不開。每台機器第一次要先手動打一次 `/rc` 按過確認，否則 lead 啟動會卡在對話框。細節見 [.dkbo/MANUAL.md](.dkbo/MANUAL.md) 的「取名與遠端控制」。

## 在雲端做（選用）

關掉電腦也能繼續：`.dkbo/bin/dk-cloud "<需求>"` 送一件事到 Claude Code 雲端；用 Claude Projects 一個地方管很多件事；用排程任務每晚或有新 issue 就自動做。本機用法不受影響。說明見 [.dkbo/CLOUD.md](.dkbo/CLOUD.md)。

## 指令一覽

全部在 `.dkbo/bin/`，多窗格下全部封裝 herdr（子代理模式不叫 herdr），只有領導會用到；員工只用 `dk-msg`。

| 指令 | 做什麼 |
|---|---|
| `dk-whoami` | 這個 pane 是領導還是員工 |
| `dk-detect` | `/dkbo-init` 用的偵測：AI CLI、測試指令、依賴安裝；只看、不寫檔 |
| `dk-task-new` / `dk-brief-check` | 只建任務目錄（不切 worktree，`/dkbo-run` 交棒時才實體化）；`--workers panes\|subagents` 選派工方式；brief 的機械檢查，並與進行中、計畫中的任務比對所有權重疊（只 WARN／INFO、不擋，熱點由 `DK_HOTSPOTS` 決定） |
| `dk-brief-review` | 開工前派 1 到 3 位 reviewer 審 brief 與需求原文（AI 閘，關卡①前的第二道），`--recheck` 請同一批續看；`--model`／`--effort` 指定審查員的模型 |
| `dk-wave-open N` / `dk-spawn <角色>` | 開一波、切成員切片（`--refresh` 依當下 brief 重產第 N 波所有成員的切片、重算逾時）；開員工 pane 並下提示 |
| `dk-kind [status]` / `dk-kind up <k>` / `dk-kind down <k> [--until YYYY-MM-DDTHH:MM] [--note <文字>]` | 列出熔斷中的 kind 與恢復時間（本專案的，加上同一台機器其他專案登記的帳號層熔斷）；解除一個 kind 的熔斷；從其他來源確認額度耗盡時手動登記（沒給 `--until` 就猜現在＋5 小時） |
| `dk-msg <對象> "[類型] 內文"` | 等對方閒置再送訊息，記進 messages.log；寫給領導的先記再等 |
| `dk-review-pack N` / `dk-review` | 打包差異；派 1 到 3 位 reviewer，人數照 `dk-tier` 的等級；`--model`／`--effort` 可指定 |
| `dk-tier [N]` | 看 diff 判審查等級 small／medium／heavy（程式行數、危險類別）；`--raise heavy "<理由>"` 往上調 |
| `dk-wave-close` | 四道閘後關 pane，並在 worktree 內 commit 這一波 |
| `dk-known-red add`／`list`／`report` | 登記任務開工前就紅的測試（在起點實跑確認），結波與接主分支時只放行這幾條，不算全過，`--auto` 會等人；只認 bats、單 repo |
| `dk-process` / `dk-resume` | 記事件；印恢復包（brief、本波、裁定、未處理訊息，含任務／本波已進行時長與每位員工等了幾分鐘） |
| `dk-timeline` | 只讀 process.md 算整張時間表（任務、計畫、每波的 dev 與審查、結案），結案時由 `dk-task-close` 附進 report.md |
| `dk-metrics [<任務>]`、`dk-metrics --all [<dkbo 目錄>…]` | 只讀任務統計（零 token）：中斷次數（卡審批、額度、逾時、送不到、guard 擋下…）、計畫審查與波審查的輪數、結案方式與自動合併率、各階段耗時，以及每個席次（波×dev 成員）的模型與首次通過結果；`--all` 印跨任務總表、彙總與各 kind／檔位／模型的首次通過率，可再加別的專案的 `.dkbo/` 目錄 |
| `dk-status --json [<任務>]` | 唯讀輸出任務記憶的 JSON 給 dashboard（不帶任務印全部任務摘要，帶任務印單一任務詳情；不呼叫 herdr、不寫任何檔），schema 見 `.dkbo/status-schema.md` |
| `dk-task-close` | 合併回主分支、清 worktree、INDEX 記 done；任務 tab 不自動關（最後一行印 `herdr tab close <id>`，看完 report 自己關）；`--auto` 只在關卡①選了自動合併時由領導跑，不過就 exit 6 退回；`自動合併並關 tab` 會在幾秒後自動關 tab；結案是合併佇列：持 `merge.lock`、主分支有新變動就先 merge 接進任務分支並重跑測試，綠了才合併（衝突 exit 3、接入後測試紅 exit 7，`--no-sync` 跳過） |
| `dk-chore` / `dk-chore-close` | 派與收一件雜務；`--code` 的先測試綠了才合併，`--skip-tests "<原因>"` 可略過；碰到危險類別不合併，你明講放行才用 `--allow-risk`；多 repo 專案用 `--repo <名>` 指定 repo；`--light` 是輕量路線（多一位審查），接著用 `--review`、`--fix` |
| `dk-queue` | 自動佇列：`add` 排入需求檔、`start "<人的原話>"` 起背景執行器（零 token），依序開任務、合併了才開下一項，退回或失敗就停；`remove`、`resume`、`stop` |
| `dk-pending` | 待決清單：要人決定的事集中編號；`answer "1A 3B"` 回選擇題，授權只收人的一句原話（`grant`），`drop` 不同意或撤回 |
| `dk-cloud "<需求>"` | 把一件事送到 Claude Code 雲端做，預設做到開好 PR；`--auto "<人的原話>"` 才會在 CI 全綠後合併；`--dry-run` 只看不送（見 「在雲端做」） |
| `dk-ship` | 合併之後：`push "<人的原話>"` 推主分支並在背景等 CI（多 repo 專案一次推整個產品，`ci`、`fix-request` 用 `<名>:<sha>`）；`ci [<sha>] [--watch]` 查 CI（退出碼 0 綠、3 紅、4 不知道）；`fix-request [<sha>]` 產 CI 修復的需求檔；不帶參數看最近的推送與交付。設了 `DK_PR_BASE` 的專案：`push` 改用 `dk-ship deliver ["<人的原話>"] [--allow <短 sha>]`，另有 `dk-ship sync`、`auto-deliver [on "<人的原話>"｜off]` |
| `dk-ws` | 產品資料夾 `~/ws/<產品>/<repo>`：`init` 建產品、`add <產品> <來源>` 放 repo、不帶參數列出全部、`check` 查問題、`upgrade "<人的原話>"` 更新 dkbo、`remote <產品> "<人的原話>"` 建私有紀錄倉（要 `gh`） |
| `dk-boss` | BOSS 層：`start`／`stop`／`resume`、`status`、`pending`、`answer`、`grant`、`drop`、`order`＋`add`＋`go`、`next`、`remove`、`enroll`／`unenroll`、`run`、`upgrade`（見「BOSS 層」） |
| `dk-verify` | 實跑驗收 dkbo：`setup`、`start "<人的原話>"`、`wait`、`check`、`clean`（見 `/dkbo-verify`） |
| `dk-chore-tidy` | 雜務檔歸位到日期資料夾、`messages.log` 歸檔（沒有雜務在跑時） |
| `dk-watch` | 背景守望：員工卡審批推 `[BLOCKED]`，reviewer 逾時推 `[TIMEOUT]` 並熔斷該 kind（仍在工作的只提醒、不熔斷），dev／qa 閒置太久沒交也推 `[TIMEOUT]`（不熔斷）。`--ensure` 幂等重啟（spawn／wave-open／resume 都會呼叫），`--chores` 是雜務那一側的守望；任務守望每一輪順便更新 tab 標題 |
| `dk-leader` / `dk-version` | 開第二位領導（kind 取 `DK_LEADER_KIND`，模型照 `DK_PROFILE`）；`--run` 實體化任務（依 `DK_REPOS` 切 worktree、在你叫 `/dkbo-run` 當下所在的 workspace 開任務 tab）並交棒給該 tab 根 pane 的執行領導（子代理任務不開 tab，同一個 session 接著跑）；印版本 |
| `dk-title` | `dk-title [<短名>]` 看任務的 tab 與 session 標題、是否被人改過；`set [<短名>] "<新名>"` 改任務名並立刻更新 tab；`auto [<短名>]` 恢復自動 |

## 目錄

```
.dkbo/
  ENTRY.md            唯一入口：dk-whoami 認身分；領導要自己叫 skill 才啟動
  LEADER.md           領導共同規範（硬邊界、settings.env、裁定格式）
  skills/             init、add-role、auto（自動佇列）、boss（BOSS 層）、verify（實跑驗收），與大腦／計畫／執行三篇階段規範（install.sh 會 symlink 進 .claude/skills 與 .agents/skills）
  SUBAGENTS.md        子代理模式（不用 herdr 的派工方式）
  PROTOCOL.md         通訊協定：訊息類型、升報規則、停止條件、state / report 格式
  PROJECT.md          專案事實，≤40 行，init 預填
  settings.env        DK_LEADER_KIND、DK_TEST_CMD、DK_SETUP_CMD、DK_REPOS、DK_REVIEW_KINDS、DK_REVIEW_MIN、DK_PROFILE、DK_REVIEW_TIMEOUT_MIN、DK_TAB1_SLOTS、DK_LAYOUT、DK_WAVE_TIMEOUT_MIN、DK_GUARD_DENY_RE、DK_HOTSPOTS、DK_GATE1_AUTO、DK_GATE1_HOLD、DK_RISK_PATHS、DK_PRODUCT、DK_RC、DK_CTX_WARN、DK_PR_BASE、DK_WORKERS
  settings.local.env  這台主機專用、不進版控的蓋寫（可省略；範本在 templates/）；DK_PRIVATE_WORDS 只能寫在這裡
  roles/  kinds/      角色檔；各 AI CLI 的旗標對應
  hooks/              員工 guard（PreToolUse hook，只掛在 claude 員工）與改編來源的授權檔
  bin/  lib/          dk-* 腳本與共用函式
  templates/          brief、切片、state、report、chore 範本
  tasks/<日期-短名>/  一個任務的全部記憶
  tasks/INDEX.md  tasks/BACKLOG.md  decisions.md   跨任務記憶
tests/                單元（bats，假 herdr）、整合（真 herdr）、smoke（真 agent）、e2e RUNBOOK
changes/              CHANGELOG 小檔：一個任務一個 `changes/<任務資料夾名>.md`，說明見 `changes/README.md`
tools/                本倉自己的工具（不隨 `.dkbo/` 發佈），如 `tools/changelog-release`
example/              給 e2e RUNBOOK 用的最小 Node 專案
```

## 開發與測試

```bash
tests/run.sh                          # 整套單元測試，bats-core 會自動 clone 進 tests/lib；用 tests/stub 的假 herdr
tests/run.sh --jobs "$(nproc)"        # 整套，同時跑多個測試檔（快很多）；最後印彙總，少跑一條也算失敗
tests/run.sh --changed origin/beta    # 精簡：快速檢查加上跟改動有關的測試檔（含未 commit 與未追蹤的）
tests/integration/herdr-real.sh       # 對真 herdr 0.9.0 驗證 stub 假設的 JSON 形狀，零 token
tests/smoke/kind-smoke.sh             # 對真 AI CLI 驗證各 kind 的旗標與提示行為
shellcheck .dkbo/bin/* .dkbo/lib/*.sh .dkbo/install.sh .dkbo/kinds/*.sh .dkbo/hooks/dk-guard .dkbo/hooks/dk-session tools/changelog-release tools/release tools/pr-policy tools/ci-dedupe tests/run.sh   # 目標零警告
```

本倉的 `DK_TEST_CMD` 是 `tests/run.sh --changed origin/beta --jobs 4`：本機結波與結案只跑精簡版；整套由 CI 跑（每個 PR，含到 `beta` 的，以及往正式版那條路）；本倉設了 `DK_PR_BASE`，領導不在本機跑整套（自己想跑就 `tests/run.sh --jobs 4`）。取捨是本機綠燈只代表跟改動有關的測試過了，漏網的要開 PR 才紅；想在本機跑整套就 `tests/run.sh --jobs "$(nproc)"`。CI 分 8 份，照 `tests/durations.tsv` 的秒數分配；要更新秒數跑 `tests/run.sh --jobs "$(nproc)" --record` 再 commit（表裡沒有的檔照條數估，不會漏跑）。

`tests/e2e/RUNBOOK.md` 是人工走一次完整任務的腳本，用 `example/` 當目標專案。所有腳本改動都先寫失敗的 bats 測試再實作。

CHANGELOG 新條目寫進 `changes/<任務資料夾名>.md`（一個任務一個小檔，不再往 `## Unreleased` 加），出版時用 `tools/changelog-release <版本> --tests <N>` 合成一個版本節；文件測試放 `25_docs_<任務短名>.bats`，用 `changes_text` 讀自己的條目。

shellcheck 與單元測試由 [`.github/workflows/ci.yml`](.github/workflows/ci.yml) 執行：shellcheck 每次 push 與 PR 都跑；整套單元測試在每個 PR（含到 `beta` 的）、`release/*`、`hotfix/*`、`master` 與 `v*` tag 跑，其中只有 `master` 與到 `master` 的 PR，在同一份內容已於分支上整套通過時（PR 則是分支那次正在跑也算）不重跑；開發分支可手動執行（版本字串一致性是其中一個 bats 測試，出 beta 前也會單獨跑）；推 `v*` tag 時另驗 tag 等於 `.dkbo/VERSION` 且 CHANGELOG 有該版條目。

## 文件

- [.dkbo/MANUAL.md](.dkbo/MANUAL.md)：安裝、驗證、日常使用、更新、疑難排解
- [.dkbo/SUBAGENTS.md](.dkbo/SUBAGENTS.md)：子代理模式
- [.dkbo/CLOUD.md](.dkbo/CLOUD.md)：在雲端用 dkbo（選用）
- [.dkbo/LEADER.md](.dkbo/LEADER.md) 與 [.dkbo/skills/{brain,plan,run,auto,boss}/SKILL.md](.dkbo/skills)、[.dkbo/PROTOCOL.md](.dkbo/PROTOCOL.md)：領導與員工實際照著做的規範
- 設計文件不進版控（`docs/` 已 gitignore）：定案的結論寫進 `.dkbo/decisions.md`，待實作的寫成任務的 `plan.md`。
