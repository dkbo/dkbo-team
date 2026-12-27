# 輕量路線與流程調整 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-light(L) backend-subs(L) backend-misc(L)

## 全域約束（全文，逐條當硬要求檢查）
- bash 3.2＋，awk／sed／date／mktemp 用 GNU 與 BSD 都吃的寫法（`tests/unit/24_portability.bats`）；shellcheck 乾淨（`37_shellcheck.bats`）。
- 不改：`.github/**`、`.dkbo/settings.env`（含 `DK_WORKERS`、`DK_RISK_PATHS`）、`.dkbo/hooks/dk-guard`、`.dkbo/lib/tier.sh`、`.dkbo/kinds/claude.sh`、BOSS（`dk-boss`、`lib/boss-seat.sh`、`skills/boss`）與佇列（`dk-queue`、`skills/auto`）的行為。
- 既有測試不刪、不 skip、不放寬；只准把寫死的舊值換成新值。沒帶新旗標時，既有指令的輸出與行為一字不變（例外：AC10 的超時提醒走 stderr、AC11 不再叫人先停、AC13 的切片預設文字）。
- 訊息與文件用繁體中文、白話、短句；不放 email、session 連結、環境編號、家目錄路徑。
- 員工只跑跟自己改動有關的測試檔（`tests/run.sh tests/unit/<檔>`），不跑整套、不跑 `--changed`。worktree 要用的 bats-core 領導已先放好，不要自己下載。
- 三位共用一個 worktree，不 commit、不 stash；commit 由領導在結波之前分項做（跨項的文件自成一個 commit）。
- 三位成員與審查員一律 `--model opus --effort low`（領導派工時帶旗標；難度欄照實填 L）。
- 既有行數上限不放寬：run 篇 ≤60 行、plan ≤25、brain ≤40、LEADER ≤30、init ≤22；要加的內容併進既有的行，細節放 README／SUBAGENTS.md。
- 新 hook 不進 CI 的 shellcheck 清單（那要改 `.github/**`，不做）：`37_shellcheck.bats` 的共用清單不動，改在 `62_subagents_gap.bats` 單獨對它跑 shellcheck；列進遺留。

## 你的分工：專找漏洞與會壞掉的情況
這一波有兩位 reviewer 分開看，驗收標準由另一位逐條核對；你的「規格合規」段寫「由另一位核對」即可。假設這份改動會出事，去找怎麼出事：繞過授權或檢查、沒測過就合併或放行、誤刪或覆蓋資料、兩個行程同時跑、做到一半失敗後的殘留、空值與查詢失敗時被當成通過。每一條寫出觸發步驟與後果。
碰到的危險類別：專案指定路徑（.dkbo/bin/dk-chore-close 等 2 個檔）、刪除或覆蓋資料（.dkbo/bin/dk-chore 等 2 個檔）
## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-lightroute/state/reviewer-b.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
