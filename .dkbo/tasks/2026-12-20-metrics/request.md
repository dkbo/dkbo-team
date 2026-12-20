# dk-metrics 任務統計 — 需求原文

把人講的原話**逐字**抄在下面。不要摘要、不要改寫、不要先做技術轉換 ——
brief 才是轉換的產物，這一份是用來比對「brief 有沒有漏掉人要的東西」的基準。
外部文件（spec、issue、對話紀錄）請把相關段落整段貼進來，不要只留連結：
連結會死，而這個檔案要活到任務歸檔之後還有人讀得懂。

---

（原文從這裡開始）
autofinish 交棒去跑波之後，人問：

> 還有甚麼沒做的可以平行做的

領導列出候選（見下一節）並建議先開 `dk-metrics` 的計畫，人回：

> ok 開 dk-metrics 的計畫

關卡①之後，前一位領導轉來人的更正（2026-12-20），人的原話：

> 一次只能跑一個任務?? ，不能多個並跑這樣也太沒效率了吧

---

# 外部文件：docs/requests/2026-12-20-metrics-request.md（其餘各節整段照貼；該檔被 gitignore、只在主樹）

## 領導的提案（人看過後同意的那一段，原文）

只做計畫、不跑波，等前兩個合併後接著跑。先前列過的候選裡，我建議的優先順序：

1. **起跑前體檢**：開波前檢查各 CLI 能不能起來、額度、埠。實跑統計裡額度相關的中斷約 28 次、卡升級提示也屬這類，是目前最大的時間損失來源。
2. **`dk-metrics`**：從 process 紀錄算出每個任務的中斷次數、審查輪數、各階段耗時。autofinish 的自動合併條件之後要「依實跑數據放寬」，需要這個才有數據。
3. **額度備援**：某個 kind 撞額度時自動換另一個 kind 重派。

這三個我建議先做 2，因為它是唯讀的新指令，跟其他任務重疊最少，而且前兩個任務的成效都要靠它來驗。

## 背景：它要回答哪些問題

這幾個問題是前幾個任務留下、目前只能人工翻 process.md 回答的。它們是領導整理的，不是人逐條講的；brief 要涵蓋哪些由你判斷並記 ruling，關卡①請人確認範圍。

- **任務有沒有一次跑到完**（人先前的目標原話：「執行任務可以一次跑到完，而不是中途有某些agent 都要停在需要核可」）：每個任務的 `[BLOCKED]`、`block self-cleared`、`[LIMIT]`、`[TIMEOUT]`、`undelivered`、`watch died`、`herdr-degraded` 各幾次。先前人工統計過一次（本倉加兩個下游專案共 26 個任務：卡審批 6、額度相關約 28、逾時相關約 47），這支指令要能重現這種統計。
- **noprompt 有沒有效**：guard 擋下幾次、審批自解幾次、仍推出 `[BLOCKED]` 幾次。先查清楚 guard 擋下時有沒有留下可數的紀錄（`.dkbo/hooks/dk-guard`、`dk-watch`）；沒有的話，要不要補紀錄點是範圍問題，記 ruling。
- **autofinish 的條件該不該放寬**：`auto-declined:` 的每一種原因各出現幾次、選了自動合併的任務有幾成真的自動合併。行的格式見 `.dkbo/tasks/2026-12-19-autofinish/brief.md` 的 AC3、AC4。
- **計畫審查收斂得多快**：每個任務 `brief-review verdict` 幾輪、每輪必改數。格式見 `.dkbo/tasks/2026-12-20-brloop/brief.md`。
- **審查與修復**：每波審查幾輪、Important 幾條、`review-drift` 幾次、wave-close 測試紅幾次、`ruling: [自主]` 幾條、修復波幾個。
- **時間**：各階段耗時 `dk-timeline` 已經會算，能重用就重用，不要重寫一份。
- **跨任務彙總**：單一任務一份、全部任務一張表；跨專案怎麼彙總（下游專案的 `.dkbo/tasks/` 在別的倉）由你定範圍。

## 寫 brief 時要知道的事

- **排隊**（2026-12-20 更正）：可並跑；合併時 CHANGELOG、README、文件測試預期有機械式衝突，照 run SKILL 處理。metrics 與 autofinish、brloop 只重疊 `CHANGELOG.md`、`README.md` 的指令表與文件測試（各加各的幾行），過關卡①後可以直接 `/dkbo-run`。brief 要以那兩個任務合併後的 process 行格式為準（讀它們的 brief）。
  - 更正前原文：autofinish 正在跑波、brloop 已過關卡①等 autofinish 合併。三個任務都會改 `README.md`、`CHANGELOG.md`、`04_docs.bats`、`25_docs_policy.bats`，所以 metrics 只做計畫，**等 brloop 合併進 master 之後才 `/dkbo-run`**；關卡①時告訴人。brief 要以那兩個任務合併後的 process 行格式為準（讀它們的 brief）。
- **唯讀**：指令只讀 process.md 等紀錄、零 token、不寫任務檔（比照 `dk-timeline`）。歷史任務的行格式不一致是常態：先 `grep -rhoE` 掃 `.dkbo/tasks/*/process.md` 的真實寫法再定比對規則，比對一律錨定行首的時間欄之後（autofinish 的計畫審查因為沒錨定被抓到誤判）。
- dkbo 改自己：全域約束寫明「成員可改 `.dkbo/` 規則檔」的例外並記 ruling、編輯用 worktree 路徑、領導跑主樹腳本所以新指令在本任務內不在主樹生效、取紅不用 `git stash`。可參考 autofinish 的全域約束。
- 本倉是 public：文件、測試、CHANGELOG、任務紀錄不寫下游專案名與其員工名，用「下游專案 A／B」。不升版，併入 CHANGELOG 的 `## Unreleased`。
- 寫所有權前 grep 引用到被改檔的測試檔，也 grep 寫死的計數斷言（指令數、settings 鍵數、`wc -l`、`-eq <數字>`）；測試不寫死未來日期。新增 `bin/` 指令通常會動到 `install.sh`、README 的指令表與相關計數測試。
- 計畫審查只派 claude（codex 0.155.1 啟動卡升級提示、agy 額度不明）。照收斂規則跑：某一輪必改為 0 才過關卡①、上限 4 輪；**同一位 reviewer 續看**（改完用 `dk-msg <reviewer> "[TASK] 複看…整份重讀"`，不要每輪關 pane 派新人），收斂後才關 pane。
- 走到關卡①就停下來等人，不要自己 `--gate1`。
