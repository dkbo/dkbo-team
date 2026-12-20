# 計畫審查改成收斂迴圈 — 需求原文

把人講的原話**逐字**抄在下面。不要摘要、不要改寫、不要先做技術轉換 ——
brief 才是轉換的產物，這一份是用來比對「brief 有沒有漏掉人要的東西」的基準。
外部文件（spec、issue、對話紀錄）請把相關段落整段貼進來，不要只留連結：
連結會死，而這個檔案要活到任務歸檔之後還有人讀得懂。

---

（原文從這裡開始）

## 人的原話（2026-12-19～20，依序）

autofinish 任務的計畫審查第一輪回報「要改 4 處」、領導改完 brief 準備過關卡①時，人問：

> brief-review 需不需要加個 brief-review-loop

領導回答需要，並提出做法（見「領導的提案」第一版）。人選擇先對 autofinish 的 brief 重派複看（回「1」）。複看又抓到 4 處，領導改完後自己決定「不再派第三輪」。人問：

> 所以不適合 loop 嗎??

領導承認那個決定與 loop 的精神矛盾，撤回並派出第三位 reviewer，同時修正了設計（見「領導的提案」修正版）。人接著說：

> brief-review-loop 也開一個任務

領導建議等 autofinish 過關卡①再開（這個 pane 綁著 autofinish、兩個任務改同一批檔）。人問：

> 不能另開 session 跑任務嗎?

於是由 `dk-leader` 另開你這位規劃領導。

---

# 外部文件：前一位領導的交接（docs/requests/2026-12-20-brloop-request.md，整段貼上）

## 領導的提案

第一版（節錄）：

現在的流程是：reviewer 出意見、領導改 brief、重跑機械閘、直接給人過關卡①。**領導改完的內容沒有人再看過。** 機械閘只檢查形狀，看不出規則寫得對不對。執行階段的波審查有「修完要複看」，計畫階段卻沒有。

| 項目 | 設計 |
|---|---|
| 觸發條件 | 審查結論是「要改」才觸發；「可以開工」直接過 |
| 誰複看 | 同一位 reviewer（pane 還開著，上下文還在），不另外派人 |
| 看什麼 | 整份 brief 重讀，不是只看改過的段落 |
| 機械擋 | `--gate1` 檢查：最後一次裁定是「要改」的話，之後必須有一條複看的裁定，否則不放行 |

只有領導能改 brief，reviewer 只出意見（不照搬別的工具「reviewer 直接改計畫」的做法），這樣人在關卡①看到的每個修改都有領導的裁定紀錄。不做「用檔案雜湊記錄這一版已審過」。

修正版（人看過、接著說開任務）：

| 項目 | 原本的提案 | 修正後 |
|---|---|---|
| 停止條件 | 複看 2 輪就停 | 某一輪必改為 0 才算通過 |
| 上限 | 2 輪 | 4 輪（防止無限循環） |
| 到上限仍有必改 | 領導逐條裁定 | 停下來給人看每輪的必改數走勢，由人決定 |
| 領導能否提前喊停 | 沒有規定 | 不能，`--gate1` 用機械方式擋 |

最後一條最重要：這次領導就是想提前喊停，而 `--gate1` 沒有擋。

## 依據：兩個任務的實跑

- noprompt（2026-12-19）：計畫審查 1 位，必改 3 處；領導改完沒有複看就過關卡①。
- autofinish（2026-12-19～20）：第一輪 p1 必改 4 處（3 處是自動合併的判定規則寫錯）；領導整段重寫後，第二輪 p2 整份重讀又抓到 4 處。兩輪性質不同：第一輪抓「規則寫錯」，第二輪抓「第一輪的修法在真實資料上仍然不對」（修法本身引出新問題，所以每輪要整份重讀）。第三輪 p3 派出時本文件寫成，結果見 `.dkbo/tasks/2026-12-19-autofinish/process.md` 與 `state/reviewer-p*.report.md`。
- 這次的複看是「重派一位新 reviewer」做的（前一位的 pane 已關），不是同一位續看；兩種做法的取捨請你在 brief 裡裁定並記 ruling。

## 寫 brief 時要知道的事

- **與 autofinish 改同一批檔**：autofinish 會改 `dk-task-new`（`--gate1` 讀 brief 標頭的結案方式、寫 `DK_FINISH`、另記一行 `finish <值>`，`gate1 approved` 行不變）、`skills/plan/SKILL.md` 第 7 步、`05_task_new.bats`、`13_leader.bats`、`28_brief_review.bats`、`templates/brief.md`、`dk-brief-check`。brloop 的 brief 要以 autofinish 合併後的樣子為準來寫（它的 brief 在 `.dkbo/tasks/2026-12-19-autofinish/brief.md`）。**計畫可以現在做，但要等 autofinish 合併進 master 之後才 `/dkbo-run`**；關卡①時把這一點告訴人。
- `process.md` 的 `gate1 approved` 行一個字都不能變（`dk-leader` 整行比對、`dk-timeline` 也認）。現有 verdict 行格式是 `brief-review verdict p1: … / p2: …`，`--gate1` 目前只看最後一條 verdict 有沒有交代每位 reviewer。
- `skills/plan/SKILL.md` 上限 25 行（`04_docs.bats` 守），autofinish 改完後剩不多，補規則要改寫既有句子。
- 這是 dkbo 改自己：brief 全域約束要寫明「成員可改 `.dkbo/` 規則檔」的例外並記 ruling、編輯用 worktree 路徑、領導跑主樹腳本所以新閘在本任務內不生效、取紅不用 `git stash`。可直接參考 autofinish 的全域約束。
- 本倉是 public：文件、測試、CHANGELOG 不寫下游專案名。不升版，併入 CHANGELOG 的 `## Unreleased`。
- 寫所有權前 grep 引用到被改檔的測試檔，也 grep 寫死的計數斷言（`grep -c`、`wc -l`、`-eq <數字>`）。
- 計畫審查只派 claude：codex 0.155.1 啟動會卡在升級提示（人還沒升級），agy 的額度狀態不明。
- 你自己的計畫審查請**照這份需求的 loop 規則手動跑**（某一輪必改為 0 才過關卡①、上限 4 輪），這是它的第一次實跑。

---

# 人的原話（續，2026-12-20，本任務計畫審查進行中）

規劃領導照「每輪派新 reviewer」跑到第 4 輪時，人問：

> 目前這樣 review 一直關掉 tab 再重開 tab 是不是會比 一直在同一個新開的 review tab loop 到好 效率還差

領導回答時間差不多、續看主要省 token、但可能錨定，建議本任務先維持並問要不要改。人回：

> 要改就醫次改好啊
