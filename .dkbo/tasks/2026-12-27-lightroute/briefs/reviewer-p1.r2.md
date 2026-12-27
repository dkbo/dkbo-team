# 輕量路線與流程調整 — 計畫審查第 2 輪（只複查改過的地方）
第 1 輪你提了意見，領導已照那些意見改過 brief。這一輪**只複查改過的地方**，不必整份重讀。
你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、不派工、不寫程式。
意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（依序）
1. 讀最下面的 diff：第 1 輪你讀的那一份 brief → 現在的 brief。
2. 到現在的 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/brief.md 讀改過的段落，以及**引用到**改過內容的段落（驗收標準、檔案所有權、
   共用契約、波次表常互相引用）：改了一處，別處有沒有跟著對不上？
   要對照人的原話時看需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/request.md。
3. 讀第 1 輪的報告，**逐條核對**每一條必改有沒有真的解決。沒解決的、修法引出新問題的，
   都寫進下面前四段裡對應的那一段，並算進必改：
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/state/reviewer-p1.report.md
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/state/reviewer-p2.report.md

## 全域約束（全文）
- bash 3.2＋，awk／sed／date／mktemp 用 GNU 與 BSD 都吃的寫法（`tests/unit/24_portability.bats`）；shellcheck 乾淨（`37_shellcheck.bats`）。
- 不改：`.github/**`、`.dkbo/settings.env`（含 `DK_WORKERS`、`DK_RISK_PATHS`）、`.dkbo/hooks/dk-guard`、`.dkbo/lib/tier.sh`、`.dkbo/kinds/claude.sh`、BOSS（`dk-boss`、`lib/boss-seat.sh`、`skills/boss`）與佇列（`dk-queue`、`skills/auto`）的行為。
- 既有測試不刪、不 skip、不放寬；只准把寫死的舊值換成新值。沒帶新旗標時，既有指令的輸出與行為一字不變（例外：AC10 的超時提醒走 stderr）。
- 訊息與文件用繁體中文、白話、短句；不放 email、session 連結、環境編號、家目錄路徑。
- 員工只跑跟自己改動有關的測試檔（`tests/run.sh tests/unit/<檔>`），不跑整套、不跑 `--changed`。worktree 要用的 bats-core 領導已先放好，不要自己下載。
- 三位共用一個 worktree，不 commit、不 stash；commit 由領導在結波之前分項做（跨項的文件自成一個 commit）。
- 三位成員與審查員一律 `--model opus --effort low`（領導派工時帶旗標；難度欄照實填 L）。
- 既有行數上限不放寬：run 篇 ≤60 行、plan ≤25、brain ≤40、LEADER ≤30、init ≤22；要加的內容併進既有的行，細節放 README／SUBAGENTS.md。
- 新 hook 不進 CI 的 shellcheck 清單（那要改 `.github/**`，不做）：`37_shellcheck.bats` 的共用清單不動，改在 `62_subagents_gap.bats` 單獨對它跑 shellcheck；列進遺留。

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/state/reviewer-p1.r2.report.md，格式固定
（以這裡的路徑為準，每一輪各寫一份、不覆寫上一輪的。各段只寫跟改過的地方有關的，沒有就寫「無」）
## 需求覆蓋
（逐條對照 request：人要的每一件事，brief 有沒有對應的驗收標準？
  漏的列出來，指明 request 的哪一段沒有被接住）
## 驗收標準可驗證性
（逐條 AC：能不能明確判定過或不過？不能的指出來，並給一個可驗證的改寫）
## 檔案所有權
（成員之間有無重疊或遺漏？有沒有哪條 AC 要動的檔沒有任何人擁有？獨佔資源欄有無漏）
## 波次切法
（順序合理嗎？同一波裡有沒有人其實要等另一個人的產出？共用契約有沒有指定擁有者）
## Minor
（其餘建議）
## 結論
一行，只能是 `可以開工` 或 `要改 N 處`（N = 前四段裡你認為**必須**改的條數）

## 開始與完成
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/state/reviewer-p1.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"

## 改了什麼（diff）
``````diff
--- brief（第 1 輪）
+++ brief（現在）
@@ -14,43 +14,51 @@
 - 既有測試不刪、不 skip、不放寬；只准把寫死的舊值換成新值。沒帶新旗標時，既有指令的輸出與行為一字不變（例外：AC10 的超時提醒走 stderr）。
 - 訊息與文件用繁體中文、白話、短句；不放 email、session 連結、環境編號、家目錄路徑。
 - 員工只跑跟自己改動有關的測試檔（`tests/run.sh tests/unit/<檔>`），不跑整套、不跑 `--changed`。worktree 要用的 bats-core 領導已先放好，不要自己下載。
-- 三位共用一個 worktree，不 commit、不 stash；commit 由領導分項做。
+- 三位共用一個 worktree，不 commit、不 stash；commit 由領導在結波之前分項做（跨項的文件自成一個 commit）。
+- 三位成員與審查員一律 `--model opus --effort low`（領導派工時帶旗標；難度欄照實填 L）。
+- 既有行數上限不放寬：run 篇 ≤60 行、plan ≤25、brain ≤40、LEADER ≤30、init ≤22；要加的內容併進既有的行，細節放 README／SUBAGENTS.md。
+- 新 hook 不進 CI 的 shellcheck 清單（那要改 `.github/**`，不做）：`37_shellcheck.bats` 的共用清單不動，改在 `62_subagents_gap.bats` 單獨對它跑 shellcheck；列進遺留。
 
 ## 驗收標準
 輕量路線（第 1 項）
 - [ ] AC1 `dk-chore <角色> "<交代>" --light --files "<預計要改的檔或 glob…>"` 派出 1 位做的人，等同 `--code` 再加審查閘；預設 `sonnet/medium`，`--model`／`--effort` 可改做的人，`--review-model`／`--review-effort` 可改審的人（kind 不是 claude 時預設用該 kind 的 S 檔值，或自己指定）。不建任務、不寫 brief。沒帶 `--files`、`DK_TEST_CMD`（多 repo 用該 repo 的）是空的、角色是 reviewer，都 exit 1 且什麼都不留（檢查：`61_light.bats` 看 herdr／派工參數與殘留檔）
+- [ ] AC1b 旗標互斥與來源：`--light` 不能跟 `--tier`、`--cwd` 併用（exit 1）；跟 `--code` 併用視為同一件事。測試指令空不空用收尾同一個來源判（只認專案那份設定）。起點就紅的測試照擋，訊息叫人改走完整流程（檢查：`61_light.bats`）
 - [ ] AC2 兩種模式都走得完整條：`--workers panes|subagents`，沒帶就用 `DK_WORKERS`。子代理模式沒有 herdr、`HERDR_ENV` 沒設也能從派工、審查、退修、複看走到收尾，印 Agent 工具參數與 SendMessage 的 `to`／內文；只收 claude（檢查：`61_light.bats` 兩種模式各一條走完整條；子代理那條的 PATH 沒有 herdr）
 - [ ] AC3 `dk-chore --review <agent>`：做的人在最後一次指派之後回過 `[DONE]`、worktree 乾淨、分支有 commit 才派審查；差異包綁定當下的 commit。第一次派新人，之後叫同一位複看；換人只有 `--handoff "<原因>"`（檢查：`61_light.bats` 各前置不過都 exit 1、不派人；第二輪沿用同一位）
 - [ ] AC4 `dk-chore --fix <agent> "<一句>"` 把必改或測試失敗退回同一位做的人，之後要有新的 `[DONE]` 才能再審；換人只有 `--handoff "<原因>"`（檢查：`61_light.bats` 沒有新 DONE 時 `--review` 被擋）
 - [ ] AC5 輕量雜務的 `dk-chore-close` 只有全部成立才合併：這一輪審查的人在派審之後回了 `[DONE]`；報告結論是「必改 0」而且跟必改清單條數一致；要合併的 commit 就是審過的那個（腳本自己乾淨接進主分支的合併 commit 除外）；測試真的跑過而且綠。任一不成立都 exit 非 0，不合併、不關人、不刪 worktree（檢查：`61_light.bats` 逐條：沒審過、報告沒寫完、還有必改、結論與清單不符、審後又 commit、沿用上一輪的報告、同名的上一件雜務留下的報告與 DONE、測試紅、測試指令空的、`--skip-tests`、分支沒有 commit、記錄檔不見）
-- [ ] AC6 `DK_RISK_PATHS`：開頭 `--files` 命中就 exit 1、不開 worktree；`--review` 與收尾都用真實差異再判一次，命中就擋，並說改走完整流程（`/dkbo-plan`）。輕量雜務的專案指定路徑帶 `--allow-risk` 也不放行；其他危險類別照現有程式雜務的規矩（檢查：`61_light.bats` 三個時點各一條，加「開頭沒報、做到一半才碰」與「`--allow-risk` 也擋」）
+- [ ] AC6 `DK_RISK_PATHS`：開頭 `--files` 命中就 exit 1、不開 worktree：glob 先對該 repo 已追蹤的檔展開，任一檔命中就算；原字串也直接比；危險樣式與 glob 可能重疊而判不出來時當命中（如 `.dkbo/bin/*`、`.dkbo/**` 要被擋）。邏輯寫在 `lib/light.sh`，不動 `lib/tier.sh`。實際改到 `--files` 以外的檔只提醒並記進紀錄。`--review` 與收尾都用真實差異再判一次，命中就擋，並說改走完整流程（`/dkbo-plan`）。輕量雜務的專案指定路徑帶 `--allow-risk` 也不放行；其他危險類別照現有程式雜務的規矩（檢查：`61_light.bats` 三個時點各一條、寬 glob 一條，加「開頭沒報、做到一半才碰」與「`--allow-risk` 也擋」）
 - [ ] AC7 員工（帶 `DK_AGENT` 或 `DK_CHORE_FILE`）不能跑 `--light`、`--review`、`--fix`，也不能收尾輕量雜務（檢查：`61_light.bats`）
+- [ ] AC7b 子代理模式不在人還在跑時動他的工作目錄：`dk-chore-close`（含 `--abandon`）與 `--review`／`--fix` 的 `--handoff`，對要收掉的人（收尾是做的人與審的人）各問一次 `dk_sub_stopped`；沒有正面證據就印要先 `TaskStop` 的 id、exit 1、什麼都不動，領導停掉後帶 `--stopped` 重跑（檢查：`61_light.bats` 有標記、沒標記、帶 `--stopped` 各一條）
 - [ ] AC8 收尾與 `--abandon` 都在雜務檔留一段機器寫的紀錄：誰做、誰審、各自的 kind 與模型/effort、有沒有換人、每輪必改數、測試結果、最後結果；INDEX 備註有「輕量」與必改數（檢查：`61_light.bats` 比對內容）。不帶新旗標的雜務（程式與非程式）行為與輸出不變（檢查：既有 `11_chore.bats` 一條不改全綠）
 子代理缺口（第 4 項）
-- [ ] AC9 `dk-review` 與 `dk-brief-review` 都收 `--model M`、`--effort E`，兩種模式都傳到實際派工，process 的 `model` 行是指定值；值不合法就一位都不派；`dk-brief-review --recheck` 續看同一位時不能換模型，印警告、只用在替補（檢查：`20_review.bats`、`28_brief_review.bats` 新增）
+- [ ] AC9 `dk-review` 與 `dk-brief-review` 都收 `--model M`、`--effort E`，兩種模式都傳到實際派工，process 的 `model` 行是指定值；對名單裡每個 kind 都要合法，有一個不合法就一位都不派；`dk-brief-review --recheck` 續看同一位時不能換模型，印警告、只用在替補（檢查：`20_review.bats`、`28_brief_review.bats` 新增）
 - [ ] AC10 子代理任務裡，領導跑會載入任務的 `dk-*` 時，stderr 印出跑超過門檻還沒交件的人與分鐘數（審查類用 `DK_REVIEW_TIMEOUT_MIN`，其他用 `DK_WAVE_TIMEOUT_MIN`，0 關閉）；從最後一次指派算起；一次指令只印一次、不影響 stdout 與 exit code；員工、已交件的人、多窗格任務都不印（檢查：`62_subagents_gap.bats`）。輕量雜務的子代理超時，在領導跑 `dk-chore`／`dk-chore-close` 時同樣提醒（檢查：`61_light.bats`）
-- [ ] AC11 「已結束」要有正面證據才算：員工定義檔掛一支新的 hook，子代理停下時留下以 agentId 為名的標記，之後它再有任何工具呼叫就清掉；而且本輪已交件（領導之後又指派就不算）。兩項都成立時 `dk-wave-close`／`dk-spawn --resume` 不再叫人先 `TaskStop`；任一查不出（沒 agent-id、hook 沒跑、標記壞掉、又被指派、還有背景工作在跑）都照舊要求先停（檢查：`62_subagents_gap.bats` 每種情況一條）
+- [ ] AC11 「已結束」要有正面證據才算：員工定義檔掛一支新的 hook，子代理停下時留下以 agentId 為名的標記，之後它再有任何工具呼叫就清掉；而且本輪已交件（領導之後又指派就不算）。兩項都成立時 `dk-wave-close`／`dk-spawn --resume` 不再叫人先 `TaskStop`；任一查不出（沒 agent-id、hook 沒跑、標記壞掉、又被指派、還有背景工作在跑）都照舊要求先停（檢查：`62_subagents_gap.bats` 每種情況一條，輸入照官方文件的欄位；另由領導在拋棄式專案用真的 Agent 工具實測「跑著沒標記、停下有標記、續傳訊後用工具標記清掉」，結果與版本寫進 SUBAGENTS.md，測不到就寫明沒實測）
 其他
 - [ ] AC12 `roles/backend.md`、`roles/frontend.md` 的 M 是 `opus/low`，S、L 與其他角色不動；`roles/README.md` 的表一致；`dkbo-init` 與 `dkbo-add-role` 寫明 dev 角色（backend、frontend 這類寫程式的）M 建議 `opus/low`，其餘照 `KIND_DEFAULT_TIERS`；`kinds/claude.sh` 沒動（檢查：`25_docs_tierstats.bats` 或同類檔比對角色檔與表）
-- [ ] AC13 run、brain、plan 篇中適用的地方、`roles/backend.md`／`frontend.md`／`reviewer.md`、`PROTOCOL.md` 寫明：修必改、補漏續用原本那位，只有他卡住或上下文快滿才換；員工只跑相關測試，整套只在收尾（整枝評議後、合併前）跑一次。互相矛盾的舊句子一起改；既有「同一 bug 第二輪換腦袋」的規則保留並說清兩者關係（檢查：`25_docs_lightroute.bats` 比對關鍵句，並確認舊句子不在）
-- [ ] AC14 `tests/run.sh --parallel [N]`（預設 4）：先確認 bats-core 在（沒有就先下載一次，失敗就 exit 非 0），再同時跑 N 份；stdout 是一份合法 TAP（`1..總數`、編號重排、紅的帶原本的說明行），最後在 stderr 印通過數、紅的清單、沒跑完的份；有紅、任一份 exit 非 0 而沒有紅、計畫數與實際條數不符、缺檔都 exit 非 0；可以跟 `--changed` 併用；原有用法不變（檢查：`54_shard.bats` 用假的 bats 模擬：全綠、有紅、中途斷掉、下載只發生一次）
+- [ ] AC13 run、brain、plan 篇中適用的地方、`roles/backend.md`／`frontend.md`／`reviewer.md`、`PROTOCOL.md` 寫明：修必改、補漏續用原本那位，只有他卡住或上下文快滿才換；員工只跑相關測試檔、不跑整套；結波照舊由 `dk-wave-close` 跑 `DK_TEST_CMD`（建議設成精簡版）；整枝評議裁定後、合併前由領導跑一次整套（本倉 `tests/run.sh --parallel`），紅了不合併、退給原本那位。切片沒寫「測試閘」時的預設文字（`lib/brief.sh`）與 `templates/brief.md` 改成同一個意思：只跑跟改動相關的，`DK_TEST_CMD` 由結波跑。互相矛盾的舊句子一起改；既有「同一 bug 第二輪換腦袋」的規則保留並說清兩者關係（檢查：`25_docs_lightroute.bats` 比對關鍵句，並確認舊句子不在；`15_brief_lib.bats`、`18_wave_open.bats` 只更新期望值）
+- [ ] AC14 `tests/run.sh --parallel [N]`（預設 4）：先確認 bats-core 在（沒有就先下載一次，失敗就 exit 非 0），再同時跑 N 份；stdout 是一份合法 TAP（`1..總數`、編號重排、紅的帶原本的說明行），最後在 stderr 印通過數、紅的清單、沒跑完的份；有紅、任一份 exit 非 0 而沒有紅、計畫數與實際條數不符、缺檔都 exit 非 0；可以跟 `--changed` 併用，跟 `--shard`／`--list` 併用 exit 2；原有用法不變（檢查：`54_shard.bats` 用假的 bats 模擬：全綠、有紅、中途斷掉、下載只發生一次）
 - [ ] AC15 `CLOUD.md`：雲端任務預設用子代理模式與兩個原因、本機預設仍是多窗格、交代範本多一行、「雲端未驗證」換成這次驗證到的程度（檢查：`25_docs_cloudchief.bats` 或 `25_docs_lightroute.bats`；`settings.env` 沒動）
 - [ ] AC16 `fill_timeline` 在 gawk、mawk、original-awk、busybox awk 都把多行表填進「## 時間」、其他段不動、結案不中斷；同檔其他用 `awk -v` 帶可能多行或含反斜線的值也一併看過（檢查：`12_task_close.bats` 對每個裝得到的 awk 各跑一次，沒裝的 skip 並寫明；容器已裝 original-awk 與 busybox）
+- [ ] AC17a 什麼時候走輕量：`LEADER.md`「流程級別」與 brain 篇寫明：判成小的程式改動預設走 `--light`，先講一句級別與原因就直接派、不問人；不帶 `--light` 的 `--code` 只留給一兩行、改錯也看得出來的雜事（錯字、改數字、照指定內容貼上），或人指定不用審；碰到 `DK_RISK_PATHS` 改走 `/dkbo-plan`。舊的「判成小就派 `--code`」不在（檢查：`61_light.bats` 比對 brain 與 LEADER 的關鍵句）
 - [ ] AC17 文件：`README.md`、`README.en.md`、`.dkbo/README.md`、`SUBAGENTS.md`、`LEADER.md`、brain／run／plan 篇講到輕量路線與第 4 項的行為與限制；`changes/2026-12-27-lightroute.md` 照 `changes/README.md` 的格式（檢查：`25_docs_lightroute.bats`、既有 `25_docs_*`、`04_docs.bats`、`42_changelog_release.bats`）
 
 ## 檔案所有權
 | 成員 | 可改 | 只讀 | 獨佔資源 |
 |---|---|---|---|
-| backend-light | .dkbo/bin/dk-chore, .dkbo/bin/dk-chore-close, .dkbo/bin/dk-chore-tidy, .dkbo/bin/dk-msg, .dkbo/bin/dk-watch, .dkbo/lib/light.sh, .dkbo/templates/light-*.md, .dkbo/templates/chore.md, .dkbo/skills/brain/SKILL.md, .dkbo/LEADER.md, tests/unit/61_light.bats, tests/unit/11_chore.bats, tests/unit/06_msg.bats | .dkbo/lib/workers.sh, .dkbo/lib/tier.sh | — |
-| backend-subs | .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/bin/dk-spawn, .dkbo/bin/dk-wave-close, .dkbo/lib/review.sh, .dkbo/lib/workers.sh, .dkbo/lib/common.sh, .dkbo/agents/**, .dkbo/hooks/dk-subagent-mark, .dkbo/install.sh, .dkbo/SUBAGENTS.md, tests/unit/62_subagents_gap.bats, tests/unit/20_review.bats, tests/unit/28_brief_review.bats, tests/unit/08_wave_close.bats, tests/unit/14_install.bats, tests/unit/37_shellcheck.bats, tests/unit/59_workers_e2e.bats, tests/unit/25_docs_subworker.bats | .dkbo/hooks/dk-guard | — |
-| backend-misc | .dkbo/roles/backend.md, .dkbo/roles/frontend.md, .dkbo/roles/reviewer.md, .dkbo/roles/README.md, .dkbo/PROTOCOL.md, .dkbo/CLOUD.md, .dkbo/README.md, .dkbo/PROJECT.md, README.md, README.en.md, .dkbo/skills/run/SKILL.md, .dkbo/skills/plan/SKILL.md, .dkbo/skills/init/SKILL.md, .dkbo/skills/add-role/SKILL.md, .dkbo/bin/dk-task-close, tests/run.sh, changes/2026-12-27-lightroute.md, tests/unit/12_task_close.bats, tests/unit/54_shard.bats, tests/unit/25_docs_lightroute.bats, tests/unit/25_docs_cloudchief.bats, tests/unit/25_docs_tierstats.bats, tests/unit/25_docs_policy.bats, tests/unit/25_docs_lanes.bats, tests/unit/07_spawn.bats, tests/unit/10_resume.bats, tests/unit/41_metrics.bats, tests/unit/04_docs.bats | .dkbo/bin/** | — |
+| backend-light | .dkbo/bin/dk-chore, .dkbo/bin/dk-chore-close, .dkbo/bin/dk-chore-tidy, .dkbo/bin/dk-msg, .dkbo/bin/dk-watch, .dkbo/lib/light.sh, .dkbo/templates/light-*.md, .dkbo/templates/chore.md, .dkbo/skills/brain/SKILL.md, .dkbo/LEADER.md, tests/unit/25_docs_clearchore.bats, tests/unit/09_watch.bats, tests/unit/61_light.bats, tests/unit/11_chore.bats, tests/unit/06_msg.bats | .dkbo/lib/workers.sh, .dkbo/lib/tier.sh | — |
+| backend-subs | .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/bin/dk-spawn, .dkbo/bin/dk-wave-close, .dkbo/lib/review.sh, .dkbo/lib/workers.sh, .dkbo/lib/common.sh, .dkbo/agents/**, .dkbo/hooks/dk-subagent-mark, .dkbo/install.sh, .dkbo/SUBAGENTS.md, tests/unit/62_subagents_gap.bats, tests/unit/20_review.bats, tests/unit/28_brief_review.bats, tests/unit/08_wave_close.bats, tests/unit/14_install.bats, tests/unit/59_workers_e2e.bats, tests/unit/25_docs_subworker.bats | .dkbo/hooks/dk-guard | — |
+| backend-misc | .dkbo/roles/backend.md, .dkbo/roles/frontend.md, .dkbo/roles/reviewer.md, .dkbo/roles/README.md, .dkbo/PROTOCOL.md, .dkbo/CLOUD.md, .dkbo/README.md, .dkbo/PROJECT.md, README.md, README.en.md, .dkbo/skills/run/SKILL.md, .dkbo/skills/plan/SKILL.md, .dkbo/skills/init/SKILL.md, .dkbo/skills/add-role/SKILL.md, .dkbo/bin/dk-task-close, tests/run.sh, .dkbo/lib/brief.sh, .dkbo/templates/brief.md, tests/unit/15_brief_lib.bats, tests/unit/18_wave_open.bats, changes/2026-12-27-lightroute.md, tests/unit/12_task_close.bats, tests/unit/54_shard.bats, tests/unit/25_docs_lightroute.bats, tests/unit/25_docs_cloudchief.bats, tests/unit/25_docs_tierstats.bats, tests/unit/25_docs_policy.bats, tests/unit/25_docs_lanes.bats, tests/unit/07_spawn.bats, tests/unit/10_resume.bats, tests/unit/41_metrics.bats, tests/unit/04_docs.bats | .dkbo/bin/** | — |
 
 ## 共用契約
 | 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
 |---|---|---|---|---|
-| 輕量指令列 | backend-light | backend-misc, backend-subs | `dk-chore <角色> "<交代>" --light --files "…" [--workers panes\|subagents] [--kind K] [--model M] [--effort E] [--review-kind K] [--review-model M] [--review-effort E] [--repo 名]`；`dk-chore --review <agent> [--handoff "原因"]`；`dk-chore --fix <agent> "一句" [--handoff "原因"]`；`dk-chore --agent-id <agent 或審查員名> <id>`（子代理派出後記 id）；`dk-chore-close <agent> [--abandon]`。審查員名是 `<agent>-rv` | 動它要先 ESCALATE |
+| 輕量指令列 | backend-light | backend-misc, backend-subs | `dk-chore <角色> "<交代>" --light --files "…" [--workers panes\|subagents] [--kind K] [--model M] [--effort E] [--review-kind K] [--review-model M] [--review-effort E] [--repo 名]`；`dk-chore --review <agent> [--handoff "原因"]`；`dk-chore --fix <agent> "一句" [--handoff "原因"]`；`dk-chore --agent-id <agent 或審查員名> <id>`（子代理派出後記 id）；`dk-chore-close <agent> [--abandon] [--stopped]`，`--handoff` 也收 `--stopped`。審查員名是 `<agent>-rv` | 動它要先 ESCALATE |
 | 審查報告 | backend-light | backend-misc | 報告有唯一一段 `## 結論`，第一個非空行是 `必改 N 條`；另有 `## 必改` 一段，頂層 `- ` 條數等於 N | 動它要先 ESCALATE |
 | 子代理停下標記 | backend-subs | backend-light | `lib/workers.sh` 的 `dk_sub_stopped <agentId>`：回 0＝有正面證據它停著；其他一律非 0。標記檔在 `$DK_ROOT/.sessions/subagents/<agentId>`（gitignore 內），由 hook `hooks/dk-subagent-mark` 寫與清 | 動它要先 ESCALATE |
+| 超時提醒 | backend-subs | backend-light | `lib/workers.sh` 的 `dk_overdue_line <agent> <起算 epoch> <上限分鐘>`：超過就印一行到 stderr，兩邊文字一致；上限 0 不印 | 動它要先 ESCALATE |
+| brain 篇的模式句 | backend-light | backend-subs | 「雜務固定用多窗格，輕量雜務（`--light`）除外」——保留既有斷言的字串 | 動它要先 ESCALATE |
 | 平行跑整套 | backend-misc | backend-light, backend-subs | `tests/run.sh --parallel [N]` | 動它要先 ESCALATE |
 
 ## 做法（各人先讀自己的段）
@@ -61,9 +69,9 @@
 ## 波次表
 | 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
 |---|---|---|---|---|---|---|
-| 1 | 實作 | backend-light | 第 1 項：AC1–AC8 與 AC10 的輕量那半、LEADER 與 brain 篇的輕量路線 | L | 61、11、06、09、37、24 綠 | kinds: claude claude |
-| 1 | 實作 | backend-subs | 第 4 項：AC9–AC11、SUBAGENTS.md | L | 62、20、28、08、59、14、37、24 綠 | |
-| 1 | 實作 | backend-misc | 第 2、3、5、6 項與共用文件：AC12–AC17 | L | 54、12、25_docs 全部、04、07、10、41、42 綠 | |
+| 1 | 實作 | backend-light | 第 1 項：AC1–AC8 與 AC10 的輕量那半、LEADER 與 brain 篇的輕量路線 | L | 61、11、06、09、37、24、04、25_docs_subworker、25_docs_clearchore、25_docs_lanes、25_docs_wsrepo 綠 | kinds: claude claude |
+| 1 | 實作 | backend-subs | 第 4 項：AC9–AC11、SUBAGENTS.md | L | 62、20、28、08、59、14、37、24、25_docs_subworker 綠 | |
+| 1 | 實作 | backend-misc | 第 2、3、5、6 項與共用文件：AC12–AC17 | L | 54、12、25_docs 全部、04、07、10、15、18、41、42 綠；light、subs 都交件後由領導續傳訊再核對一次文件的指令名與旗標 | |
 
 ## 測試閘
-    tests/run.sh tests/unit/<自己動到或「完成條件」列出的檔>
+員工跑單檔：`tests/run.sh tests/unit/<自己動到或「完成條件」列出的檔>`。結波實際跑的是 `DK_TEST_CMD`，因為動到 `tests/run.sh` 會等於整套，由領導分 4 份同時跑，這就是收尾那一次。
``````
