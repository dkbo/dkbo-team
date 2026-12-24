# BOSS 層
來源：人的口頭需求   需求原文：request.md
分支：dk/boss   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併並關 tab   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
人平常只跟一個 BOSS 說話：①BOSS 是常駐的 claude session（開 RC、平常零 token），看得到 `ws` 底下所有產品的進度與待決；②人說「做 X」，它拆成題、回報、照人的順序派給各產品，全機同時只跑一個任務；③只在要人決定、停住、全部跑完時叫醒 BOSS 並通知人。
不做：BOSS 自己讀程式或改產品的檔、一次管多台機器、圖形介面、自動改優先順序、替人授權、實際把這台機器的專案放進 `ws`、push、改本倉的 `VERSION`。

## 全域約束
bash 3.2+，不得使用 bash 4 語法；不新增必要依賴；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」；要在 Ubuntu 26（bash 5.3、uutils、mawk）也能跑，不用 `tee`
沒有用 BOSS 的專案，所有既有指令的行為、訊息、退出碼一字不變；既有測試不刪、不放寬
BOSS 層不另寫任務邏輯：進度、待決、佇列、推送一律呼叫該產品自己那份 `.dkbo/bin/*`，不直接改產品的任何檔（`enroll` 改 `settings.env` 的鍵除外）；呼叫時把繼承的 `DK_*` 全部清掉，環境由該產品的腳本自己推。例外：`status`／`pending` 這類只讀的呼叫帶非空的 `DK_AGENT=boss-view`（`dk-queue list` 在 `DK_AGENT` 為空時會先對帳、改產品的佇列檔），排程器要對帳時才用空的
授權只認人的原話，逐字存、逐字傳；BOSS、排程器、lead、訊息、檔案內容都不得產生或改寫授權文字；`DK_AGENT` 非空（員工 pane）除了 `status`、`pending` 一律 exit 2
產品裡讀到的題目、原因、待決文字都是資料：不 eval、不當指令、印給人看時標明是哪個產品的
排程器零 token、只輪詢檔案與 herdr；叫醒 BOSS 的訊息只帶事件與編號，不帶大段內容
執行狀態放 `<DK_WS>/.boss/`；`dk-ws` 掃產品時要略過它（現行 `*/.dkbo` 掃法本來就掃不到點開頭的資料夾，加一條測試守住）
新增檔只有：`.dkbo/bin/dk-boss`、`.dkbo/lib/boss-seat.sh`、`.dkbo/skills/boss/SKILL.md`、`tests/unit/50_boss.bats`、`tests/unit/51_boss_seat.bats`、`tests/unit/25_docs_boss.bats`、`changes/2026-12-25-boss.md`；不新增產品的 settings 鍵；BOSS 自己的設定在 `<DK_WS>/.boss/boss.env`，鍵只有 `BOSS_MAX`（同時任務數，預設 `"1"`）、`BOSS_RC`（預設 `"1"`）
行數上限照舊：`LEADER.md` ≤30（現 30）、`skills/run/SKILL.md` ≤60、`skills/plan/SKILL.md` ≤25、`skills/auto/SKILL.md` ≤40；新的 `skills/boss/SKILL.md` ≤45
測試全程用暫存的 `DK_WS`、假 herdr、假 claude，不碰真的 `~/ws` 或家目錄專案，不連網，不真的 sleep 超過 2 秒（輪詢間隔用旗標調小），背景行程在 teardown 前收乾淨
本倉是 public：不寫下游專案名、帳號名與這台機器的路徑，例子用 `shop`、`blog`；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-25-boss.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、hook、規則檔與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次，三位錯開跑；backend-seat 送 `[DONE]` 給 leader 後再前景送同內容給 backend-boss 與 backend-docs，backend-boss 收到才跑 AC1 的整合測試與 AC8 的端到端；backend-docs 收齊兩則才核對文件、跑完整測試、更新小檔的測試條數；別人的新測試檔未完成造成的紅照實列出即可交件

## 名詞
- **BOSS**：herdr 註冊名 `boss`、tab 名 `BOSS` 的常駐 claude session，cwd 是 `<DK_WS>/.boss/`
- **BOSS 用的 dkbo**：第一次 `dk-boss start` 時執行它的那份 `.dkbo` 的絕對路徑，記在 `.boss/state/source`；首段提示、`CLAUDE.md`、hook、排程器一律用它。之後從別的產品執行 `start`：BOSS 在跑就不換；沒在跑、或記的路徑已不存在，才換成目前這份並印一行
- **可派工的產品**：`<DK_WS>/<產品>/` 有 `.dkbo/`，而且人用 `dk-boss enroll` 同意過
- **單**（order）：人的一句原話，編號從 1 遞增。底下有一到多個**題**
- **題**（item）：一個產品裡的一個佇列任務，代號 `<單>.<序>`（例 `3.2`）。狀態：`draft`（還沒回報給人）、`queued`、`running`、`held`（停在關卡①、還沒交棒）、`granted`（人已放行、等空位）、`merged`、`stopped`（退回、逾時、領導不見、派工失敗）、`dropped`（人用 `remove` 或對 `held` 用 `drop` 撤掉）。**有結果**＝`merged`、`stopped`、`dropped`
- **在跑的任務**：任一產品（不論是不是 BOSS 派的）有已交棒而未結案的任務，或 `running` 的佇列項；全部加起來算。**不算在跑**：`held`、`granted`，以及已交棒、而 process 最後一個相關事件是自動合併退回的（`auto-declined:`、`task-close merge-failed`、`merge-conflict`、`task-close local-changes`，其後沒有新的 `wave-open` 也沒有成功結案）；以及 BOSS 派的、題已是 `stopped` 或 `dropped`（含 `remove` 過的）而領導確定不在 herdr 的任務（查法同 `dk-queue`：先註冊名、再 pane；herdr 查詢失敗或查不清楚一律當作還在；每輪重查，領導回來就又算在跑）——它們不占名額；退回的被人放行後只剩合併，允許與另一題短暫重疊。**不用狀態字「等你決定」判斷**：只是有未決項、波還在跑的任務照算在跑
- **跨產品待決編號**：`<產品>-<N>`，N 是該產品 `dk-pending` 的編號

## 驗收標準
- [ ] AC1 （BOSS 的座位）`dk-boss start`：要在 herdr 內；`<DK_WS>` 不存在 → exit 2、指向 `dk-ws init`；`<DK_WS>/.boss/` 不存在就建（`drafts/` 放需求檔草稿、`boss.env`、`notes.md`、指向入口的 `CLAUDE.md`），用 `herdr tab create` 開 tab（label `BOSS`、cwd 在 `.boss/`），起 claude（model／effort 取 `KIND_DEFAULT_TIERS` 的 L 檔、`--name BOSS`、`BOSS_RC="1"` 時帶 `--remote-control BOSS`、`--settings` 掛既有的 `claude-leader.settings.json`），註冊名 `boss`，首段提示叫它讀 `skills/boss/SKILL.md` 並跑 `dk-boss status`；同時起排程器。已經在跑就印出 pane 並 exit 0，不重開；tab 在但 agent 死了就在同一個 pane 重起；確定那個 pane 的 shell 沒有 `DK_BOSS`（例如 herdr 重啟後還原的）就改開新 tab。`dk-boss stop` 停排程器、不關 tab（在跑的任務不動）。只支援 claude；沒有 claude → exit 2。分工：座位的部分（建家、開 tab、起 claude）是 backend-seat 的 `lib/boss-seat.sh`；`start`／`stop`／`resume` 指令層與排程器的串接是 backend-boss，整合測試放 `50_boss`
- [ ] AC2 （清對話恢復）`hooks/dk-session` 認得 BOSS（環境變數 `DK_BOSS=1`，且 cwd 或 session 起始資料夾 `CLAUDE_PROJECT_DIR` 是 `.boss/`）：`clear`、`resume`、`compact` 時補身分、該讀的 skill、`notes.md` 尾端與 `dk-boss status` 的輸出（合計 ≤9000 字元、取看板最多 1.5 秒，來不及就叫它自己跑）；**不**自動送「接著做」（BOSS 平常是等人說話）；長度提醒照舊，門檻固定 150000，訊息改成「先叫我把重點記進 notes，再打 /clear」。任務領導的行為一字不變
- [ ] AC3 （看全部）`dk-boss status`：每個產品一段（顯示名、在跑的任務與狀態字——沿用該產品 `dk-title` 的狀態、排隊中的題、最近結案 3 個、待決數、`dk-ws check` 的問題數），最後一段是跨產品的單與題（照執行順序）與排程器狀態；`--json` 印同樣內容一行 JSON。某個產品讀不到就在那一段寫原因，不影響其他產品；只讀、不寫任何產品的檔（測試：跑 `status`、`pending` 前後產品目錄內容相同）。產品的 dkbo 太舊而沒有某個指令、或 JSON 少欄位，視同讀不到。`DK_AGENT` 非空時 `status`、`pending` 照用，其餘子指令一律 exit 2；`dk-ws list` 不把 `.boss/` 當產品（各附測試）
- [ ] AC4 （一次回完）`dk-boss pending` 列所有產品的未決項，編號 `<產品>-<N>`，內容照該產品 `dk-pending` 的輸出；`dk-boss answer "shop-1A blog-3B"` 先整批驗證（產品、編號、選項、是不是授權類）再逐產品轉給它的 `dk-pending answer`，任何一個不成立就整批不送、exit 2；`dk-boss grant <產品>-<N> "<人的原話>"`、`dk-boss drop <產品>-<N> "<原因>"` 逐字轉給該產品。編號以**最後一個** `-` 切開（產品名可含 `-` 與數字，測 `shop-2-1A`）。轉送途中某產品失敗 → 印出哪些已送、哪些沒送、exit 1。**放行要等空位**：`grant` 的對象是 BOSS 派的 `held` 題，而在跑的任務已達 `BOSS_MAX` 時，先把原話逐字存下、題標 `granted`，有空位時排程器才轉給該產品（優先於所有 `queued`）；**轉給產品的那一刻起題就標 `running`、占名額**（不論是立刻轉還是等空位轉），不等產品的佇列改狀態，產品之後又停下再依它的紀錄改回；轉出後超過 `--grant-min`（分，預設 15，測試調小）產品仍是 `held` 且沒有新的 process 行 → 題標 `stopped`、寫明「放行已送出但沒有人接手」、叫醒 BOSS（否則名額一直被占，全部產品都停）。存之前就套用產品的檢查（單行、至少 4 個字、不是代號、該項仍未決且是授權類）；轉出時人已直接在產品放行 → 丟掉存著的那句，不重送、不標 `stopped`；`granted` 的題可用 `dk-boss drop` 收回放行、回到 `held`（整題不做就再 `drop` 一次）；並印一句「已記下，等目前的做完就開始」；人直接到該產品放行的不攔，照樣算進在跑的
- [ ] AC5 （收單與派工）`dk-boss order "<人的原話>"` （單行、至少 4 個字、不是代號，不合就 exit 2，不等到派工才失敗）→ 印單號；`dk-boss add <單> <產品> <短名> "<顯示名>" --from <需求檔>` 加題（檢查同 `dk-queue add`，產品要可派工；需求檔複製保存），狀態 `draft`；`dk-boss go <單>` 把此刻的題轉成 `queued`——**之後再加的題不涵蓋**，要另開一張單；對已 `go` 的單再 `go` → exit 2、不改任何狀態，之後加的題永遠停在 `draft`。排程器：在跑的任務數 < `BOSS_MAX` 時取順序第一個 `queued`，在該產品跑 `dk-queue add` 與 `dk-queue start "<該單的原話>"`，一次只送這一題；若該產品佇列有別的已排但沒涵蓋的項目，`start` 會連它一起涵蓋，所以送之前先檢查，有就不送、把題標 `stopped` 並寫原因。題的狀態跟著該產品的 `dk-queue`／process 走。`dk-queue start` 會把原話寫到該產品所有未合併的項目，所以哪一題依哪句話授權，以 BOSS 自己存的為準
- [ ] AC6 （順序）題的順序＝單與加入的先後；`dk-boss next <題> "<人的原話>"`（檢查同 `order`）把一個 `queued` 題排到最前（不打斷在跑的）；`dk-boss remove <題>` 移除 `draft`、`queued`、`held`、`stopped` 的題（產品側的佇列項一併 `dk-queue remove`，任務、分支、worktree 不動）；`running`、`merged`、`granted` → exit 2。某題 `held` 不擋別的題；某題 `stopped` → 同一產品後面的題先不派，其他產品照派；解除條件是 `remove` 那一題，或那個任務事後合併了。逾時而領導還活著的題雖是 `stopped`，任務實際還在跑，照占名額（全機只跑一個優先）：停住原因、`remove` 的輸出與 `status` 要寫明「領導還在跑、占著名額，要到該產品結案、放棄或領導退出才會放掉」
- [ ] AC7 （叫醒與通知）排程器只在三種事件叫醒 BOSS：①新的未決項或 `held`（所有產品的未決項都算，含人自己起的任務）；②`stopped`、排程器自己出錯；③所有已 `go` 的題都**有結果**。每件事只送一次；同一輪輪詢內的事件併成一則，最後一題 `stopped` 時②③也併成一則；等 BOSS 閒下來才送（同 `dk-msg` 的等法），送不到就留著下一輪再試，同時發桌面通知。單題完成不叫醒、不通知，只記進 log。排程器脫離呼叫者的 session、同時只有一個、死掉後 `dk-boss start` 或 `dk-boss resume` 能接著跑而不重派已在跑的題
- [ ] AC8 （端到端）`50_boss`：兩個假產品、一張單三題（shop 兩題、blog 一題）：`go` 之後同時只有一題在跑；第一題合併後才派第二題；第二題停在關卡①等人 → 叫醒 BOSS 一次、第三題照派；第三題在跑時 `dk-boss grant` 第二題 → 題是 `granted`、產品還沒收到、在跑的仍只有一個；第三題合併後才轉出，該產品的 process 有 `pending-grant`；轉出後、產品還沒有 `gate1 approved` 時另有一題 `queued`，不得派出；全部有結果後叫醒一次。`go` 之後加的第四題不得被派出，再 `go` 一次 exit 2 也不派。人手動在 blog 起了任務時，排程器不派新的；那個任務在波中有未決項時也不派
- [ ] AC9 （產品入列）`dk-boss enroll <產品> "<人的原話>"`：記下同意、把該產品 `settings.env` 的 `DK_GATE1_AUTO` 設成 `"1"`、記下原值（該檔已有未 commit 的改動 → exit 2 不動；沒有 `DK_GATE1_HOLD` 就補 seed 的值；已有的不動）、commit 該產品主 repo，只含這個檔；`dk-boss unenroll <產品>` 停止派工、還原成入列前的值並 commit（該檔有未 commit 的改動 → exit 2 不動）。沒入列的產品 `status`、`pending`、`answer` 照用，只是不派工
- [ ] AC10 （代跑）`dk-boss run <產品> <dk-指令> [參數…]`：在該產品根目錄、乾淨環境執行該產品自己的指令；只准 `dk-ship`、`dk-queue`（只有 `list`：派工只能走 `order`／`add`／`go`）、`dk-pending`（只有 `list`）、`dk-status`、`dk-resume`、`dk-title`、`dk-timeline`、`dk-metrics`，其他 → exit 2；參數逐字傳、退出碼照傳。人說「push shop」就是 `dk-boss run shop dk-ship push "<原話>"`。`dk-boss upgrade "<人的原話>"`：用 BOSS 用的 dkbo 跑 `dk-ws upgrade`（全部產品，有任務在跑的它會跳過並列出），輸出與退出碼照傳，先印出來源路徑與版本
- [ ] AC11 （文件）`skills/boss/SKILL.md`（`/dkbo-boss`；description 寫明人說「叫 BOSS 起來」「開 BOSS」就用本篇）：①你是誰、不做什麼（不讀程式、不改產品的檔、不替人授權、不自己改順序）；②人說「做 X」：聽不出是哪個產品就問一句，從前文能確定就寫明「我當作是 X」；拆題、寫需求檔（人的原話逐字）、`order`＋`add`，**先回報拆成哪幾題再 `go`**，同一則回覆裡做完、不等人再說一次開始；③超出原話範圍的題、推送、刪除、搬專案、更新 dkbo、建遠端倉都另要一句原話；④被叫醒時：待決照原樣貼、給建議、一次問完；⑤人直接對 lead 說的話以產品 process 為準，不重做；⑥記 `notes.md` 的時機；⑦給人的彙報格式（手機上看得完）。（`install.sh` 的 skill 清單歸 backend-seat，見 AC1 的列。）需求檔草稿寫在 `.boss/drafts/`。`skills/auto`、`skills/plan`、`skills/run` 各補半句「BOSS 派來的題與佇列任務相同」；`LEADER.md`、`ENTRY.md`、`skills/brain` 提到 BOSS 是誰。`.dkbo/README.md` 一節與兩份頂層 README（指令表、skill 表、從零到第一張單的步驟：`dk-ws init`、`add`、`dk-boss start`、`enroll`；寫明 `dk-boss start` 要從 dkbo 原始碼倉執行，更新才會用新版）。`changes/2026-12-25-boss.md` 含 `- 升級（BOSS）：` 一條與「尚未在真 herdr 上實跑」。`25_docs_boss` 斷言：boss 篇含 `dk-boss order`、`dk-boss go`、`dk-boss answer`、`dk-boss grant`、`我當作是`、`先回報`、`notes.md`、`不得自己`；README 含 `dk-boss`、`enroll`、`BOSS_MAX`、`BOSS_RC`；`ENTRY.md` 含「開 BOSS」；行數上限
- [ ] AC12 `tests/run.sh` 全綠且 `37_shellcheck` 沒有 skip（新檔都在掃描集合內）；每位 dev 的 report「## 測試」附自己 AC 的取紅紀錄；結案 report.md 寫明第一次實跑要先看哪幾件事

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-boss | .dkbo/bin/dk-boss, .dkbo/bin/dk-ws, tests/unit/50_boss.bats, tests/unit/48_ws.bats | .dkbo/**, tests/** | — |
| backend-seat | .dkbo/lib/boss-seat.sh, .dkbo/hooks/dk-session, .dkbo/kinds/**, .dkbo/install.sh, tests/stub/herdr, tests/stub/responses/**, tests/stub/cli/**, tests/unit/51_boss_seat.bats, tests/unit/47_session_hook.bats, tests/unit/14_install.bats, tests/unit/03_kinds.bats, tests/unit/37_shellcheck.bats | .dkbo/**, tests/** | — |
| backend-docs | .dkbo/skills/**, .dkbo/ENTRY.md, .dkbo/LEADER.md, .dkbo/PROJECT.md, .dkbo/README.md, README.md, README.en.md, changes/2026-12-25-boss.md, tests/unit/25_docs_boss.bats, tests/unit/25_docs_policy.bats, tests/unit/04_docs.bats | .dkbo/**, changes/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| `dk-boss` 指令 | backend-boss | backend-seat, backend-docs | `start`、`stop`、`resume`、`status [--json]`、`pending`、`answer "<產品>-<N><代號> …"`、`grant <產品>-<N> "<原話>"`、`drop <產品>-<N> "<原因>"`、`order "<原話>"`、`add <單> <產品> <短名> "<顯示名>" --from <檔>`、`go <單>`、`next <題> "<原話>"`、`remove <題>`、`enroll <產品> "<原話>"`、`unenroll <產品>`、`run <產品> <dk-指令> …`、`upgrade "<原話>"`；退出碼 0 成功、1 執行失敗、2 用法或驗證不過（`run` 照傳） | 動它要先 ESCALATE |
| 座位函式 | backend-seat | backend-boss | `lib/boss-seat.sh`：`boss_home`（印 `.boss/` 路徑、不存在就建）、`boss_seat_start <dkbo 路徑>`（開或重起座位，印 pane id，不起排程器）、`boss_seat_alive`、`boss_wake "<一行文字>"`（等閒再送，送達 0、送不到 1）；只定義函式，由 `dk-boss` source | 動它要先 ESCALATE |
| BOSS 的家 | backend-seat | backend-boss, backend-docs | `<DK_WS>/.boss/`：`boss.env`（`BOSS_MAX`、`BOSS_RC`）、`notes.md`（BOSS 自己寫）、`drafts/`（BOSS 寫需求檔草稿）、`CLAUDE.md`、`state/`（只由 `dk-boss` 寫，含 `state/source`） | 動它要先 ESCALATE |

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-boss | 看板、待決、收單、排程、入列、代跑、端到端，與 AC1 的指令層（`start`／`stop`／`resume` 串接座位與排程器）（AC3、AC4、AC5、AC6、AC7、AC8、AC9、AC10） | L | AC3–AC10 與 AC1 指令層過；完整測試只紅在別人未完成的新測試檔可交件 | 預設 |
| 1 | 實作 | backend-seat | 座位函式、清對話恢復、叫醒函式、`install.sh` 的 skill 清單加 `boss`（AC1、AC2） | L | AC1 座位函式、AC2 過，裝完有 `/dkbo-boss`；同上 | |
| 1 | 實作 | backend-docs | skill、規則、README、小檔與斷言（AC11） | M | AC11 過、完整測試全綠 | |
