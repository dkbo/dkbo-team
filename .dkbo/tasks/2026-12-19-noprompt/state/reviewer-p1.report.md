# reviewer-p1 計畫審查報告（消除審批停頓）

## 做了什麼
讀 request.md、brief.md、process.md；為了驗證可行性，唯讀查了 dk-watch（chore_tick、handle_block、agent_kind）、dk-chore 的雜務記錄檔欄位、install.sh、37_shellcheck／24_portability 的檔案集合、CHANGELOG Unreleased、PROTOCOL／run SKILL 行數。沒有改任何檔。

## 需求覆蓋
- 需求 1（修正 PROTOCOL 過期的 acceptEdits、正面指示、scratchpad 不用清、`rm -r <寫明的路徑>`、不用萬用字元與 `$(...)`）→ AC7 ✅。`grep -rl acceptEdits .dkbo` 只命中 PROTOCOL.md 與 kinds/claude.sh（後者是正確的解說註解），沒有其他過期處。
- 需求 2（claude 員工的 PreToolUse hook、擋已知會跳審批的樣式並附替代做法、`--settings` 只掛員工、不影響人自己的 Claude Code、比對要比上游嚴謹、附 MIT LICENSE 與版權聲明）→ AC1／AC2／AC3／AC4／AC5 ✅。實跑紀錄的 5 次停頓（`rm -f $S/*.png`、`rm out/*`、`rm $O/*.png`、`rm -r "$(cat …)"`、`rm -r $(cat datadir)`）都落在 AC1 ⑥，AC2 的拒絕清單也逐字收了其中三例。
- 需求 3（dk-watch 對審批先不通知 leader，倒數結束仍卡才通知）→ AC6 大致接住，但**有一處偏離（必須改 1）**：
  - request「## 人點頭的那一項」第 3 點的條件是「看到 claude 的審批畫面**有自動拒絕倒數時**」才先不通知。brief AC6（brief.md:31）改成「claude kind 的所有審批（畫面命中或 herdr 回 blocked）一律先等 150 秒」，沒有判斷倒數。唯讀查過 `kinds/claude.sh` 的 `KIND_BLOCK_RE`：裡面沒有任何倒數字樣，所以現有守望確實分不出「有倒數」與「沒倒數（會永遠等人）」兩種審批。後果：沒有倒數的審批，leader 會晚 150 秒才收到。
  - 改法二選一：(a) AC6 加條件，只在畫面同時命中倒數字樣時才套寬限（要有人先取得倒數畫面的原文，寫進 `kinds/claude.sh` 的新變數；但全域約束只准新增 `KIND_BLOCK_GRACE_SEC` 一個 kinds 變數，所以也要一起改）；(b) 維持一律寬限，但在 brief「目標」或 process.md 記一條 ruling，說明為什麼不判倒數（倒數原文沒收錄、5/5 都有倒數、最壞只晚 150 秒），讓結案時看得出這是有意的取捨，不是漏掉。建議 (b)，成本最低。
- 「leader 也不會被叫醒」→ AC8 寫明被 guard 擋下的指令不會產生 `[BLOCKED]` ✅。
- 「不影響你自己的 Claude Code」→ AC4 的 `dk-leader` 不接、目標寫「領導不掛 hook」✅。

## 驗收標準可驗證性
- AC1 ✅ 可判：拒絕訊息格式、exit 碼、八類清單都寫死了。
- AC2 **必須改 2**：失敗放行那句寫「…`settings.env` 讀不到時 exit 0」（brief.md:27），跟 AC3（brief.md:28）「`DK_ROOT` 沒設就略過這一條」互相打架。照 AC2 字面，`settings.env` 讀不到時**整個 guard** 都放行，內建的八類也不擋；照 AC3 只略過 `DK_GUARD_DENY_RE` 一條。兩種實作都說得通，測試會照實作者的理解寫，reviewer 也沒有依據判過或不過。建議改寫成：「`settings.env` 讀不到或 `DK_ROOT` 沒設：只略過 `DK_GUARD_DENY_RE`，內建清單照常判；stdin 不是 JSON、沒有 `.tool_input.command`、沒有 jq：exit 0」，並在 `40_guard.bats` 加一條「`DK_ROOT` 指向不存在的目錄時 `git push` 仍被拒」。
- AC3 ✅（兩條測試寫明了）。
- AC4 ✅；「13/23 不改且仍綠」靠 `dk-leader` 不在任何人的可改欄來保證，可以接受。
- AC5 ✅。
- AC6 **必須改 3**（同時也是所有權缺口，見下段）：「雜務（`--chores`）三條路行為一致」、「雜務模式的 claude 員工同樣有寬限」在現有程式上判不出 kind：
  - `dk-watch` 的 `agent_kind`（dk-watch:125）只從 `$dir/process.md` 的 `spawn <agent> (<kind> …)` 行取 kind，雜務沒有 process.md；
  - 雜務記錄檔 `.sessions/chores/<agent>` 由 `dk-chore`（dk-chore:70–75）寫，欄位只有 file／instr／branch／workspace／pane／leader，**沒有 kind**；
  - `chore_tick`（dk-watch:221）也只看 herdr 狀態、不讀畫面。
  - 所以 backend-watch 只動 dk-watch 做不到雜務的寬限，而 dk-chore 屬於 backend-wire。另外「寬限內恢復記 process 一行 `block self-cleared`」在雜務模式沒有 process.md 可寫。
  - 改法：(1) AC4 或 AC6 加一句：`dk-chore` 在記錄檔多寫一行 `kind=<kind>`，`11_chore` 斷言一條；(2) 共用契約表加一列「雜務記錄檔 kind 行」：擁有者 backend-wire、消費者 backend-watch，形狀 `kind=<kind>`，缺這一行視為寬限 0（舊記錄檔照舊）；backend-watch 的測試在 `chore_rec` 夾具自己寫這一行，不等 backend-wire 交件；(3) 寫明雜務模式的 `block self-cleared` 寫到哪裡（建議 `.sessions/chores.watch.log` 或 `_chores/messages.log`），或者明說雜務模式不記。
- AC7 ✅（`grep -c acceptEdits` 為 0、≤120 行；PROTOCOL 現在 76 行，空間夠）。
- AC8 ✅（run SKILL 現在 58 行，「不加行」可以判；有補斷言）。
- AC9 ✅；「若有列 settings 鍵或授權資訊就同步，沒有就不動」可判。
- AC10 ✅。

## 檔案所有權
- 四人的可改欄沒有重疊；`.dkbo/hooks/` 底下 dk-guard／LICENSE 劃給 backend-guard、settings JSON 劃給 backend-wire，分得清楚。
- 缺口：見 AC6／必須改 3：雜務模式要寬限，就得改 `dk-chore` 的記錄檔，但這件事沒寫進 backend-wire 的工作，也沒有契約列。
- `37_shellcheck`（backend-guard）的集合是 `.dkbo/bin/* .dkbo/lib/*.sh .dkbo/install.sh .dkbo/kinds/*.sh tests/run.sh`，加 `.dkbo/hooks/dk-guard` 沒問題。`24_portability` 是 `grep -r` 掃整個 DK_ROOT，新目錄自然涵蓋，不用改。
- `install.sh` 只做 chmod，不複製檔案（.dkbo 靠 clone／rsync 整包搬），所以 `hooks/` 不需要另外列進安裝清單 ✅。
- 獨佔資源全為 `—`：四人都只跑 bats＋herdr stub，不碰 port／db，合理 ✅。

## 波次切法
- 單波四人並行合理：guard／wire／watch 之間只靠契約表接，各自用夾具不等人；backend-docs 等三則 `[DONE]` 才填測試條數，已寫進全域約束與完成條件 ✅。
- 契約四列都有擁有者 ✅；缺「雜務記錄檔 kind 行」一列（併入必須改 3）。
- 提醒：backend-docs 也是 dev，它的 `[DONE]` 計入聚合；它要等另外三位，所以這一波的長度由最慢的 backend-guard（L）決定，process.md 已有 ruling 接受 ✅。

## Minor
- brief.md:31（AC6）要求 `kinds/claude.sh` 的註解寫依據（5 次實跑），AC9 的 CHANGELOG 也會寫依據；request.md 帶了下游專案名與 agent 名（三個專案名，以及下游專案 A／B 的某位員工的名字）。本倉是 public，慣例是出貨碼／tests／CHANGELOG 用「下游專案 A／B」。建議全域約束加一句「註解、測試、CHANGELOG 不寫下游專案名與其員工名，用『下游專案 A／B』」。目前沒有測試會擋這件事。
- AC1 ④ 擋了 `git checkout -- <路徑>`，但沒擋同樣會丟掉工作區修改的 `git restore <路徑>`（不帶 `--staged`）；AC2 只放行 `git restore --staged a.txt`。建議補進 ④，或在疑慮裡列成已知缺口。
- AC2 切段沒提 `&`（背景）、`(…)` 子殼、`{ …; }`；`(cd x && git push)` 會漏。建議跟 `xargs rm`／`eval` 一樣寫進「## 疑慮」的已知缺口清單。
- 2026-10-04 那兩次是 `kill`＋`rm` 的組合。PROTOCOL 本來就禁止 kill 行程，`kill` 也可能是跳審批的那一半，不過不在需求清單裡；可以留給下一個任務。
- dk-spawn／dk-chore 用不加引號的 `$args` 拼參數（dk-spawn:144），`DK_ROOT` 路徑含空白時 `--settings <路徑>` 會被切斷；既有的 `--add-dir` 也有同樣的問題，算既有限制，建議 report 提一句就好。
- `KIND_BLOCK_GRACE_SEC=150` 對上 Claude Code 最長觀察約 2 分鐘的倒數，只留 30 秒餘裕；如果某次倒數剛好接近 120 秒，加上輪詢間隔就可能先送 `[BLOCKED]`。可以接受，記在 CHANGELOG 的「尚未實跑驗證」裡就好。

## 結論
要改 3 處

## 測試
計畫審查，沒有程式可跑。執行過的唯讀指令：`grep -rl acceptEdits`、`grep -n` 掃 dk-watch／dk-chore／dk-spawn／install.sh／37_shellcheck／24_portability、`wc -l` PROTOCOL／run SKILL、`grep -c` 檢查 claude.sh 的 BLOCK_RE 有沒有倒數字樣（0）。沒有寫入任何檔。

## 自我審查
三處必須改都附了 brief 行號與程式位置。必須改 3 是讀 dk-watch:125、221 與 dk-chore:70–75 實證的，不是推測。必須改 1 是需求措辭和 brief 的落差；選 (b) 只需要記一條 ruling。

## 疑慮
只有我一位做計畫審查（p2 codex 沒起來）：沒有第二個腦袋交叉比對。
