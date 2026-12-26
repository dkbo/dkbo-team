# CI 去重複 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：it(L)

## 全域約束（全文，逐條當硬要求檢查）
保守優先：錯殺（多跑一次）可以，誤放（沒跑過卻跳過）不行；master 一定要有效證據，唯一例外是 PR 可因分支那次正在跑而跳過（使用者看過提案同意）。判斷腳本自己壞掉、逾時、沒輸出、輸出看不懂，結果都是照跑整套，不會讓 job 紅，也不會讓 publish 被 skip
不減少測試內容、不改 `tests/run.sh`、`tests/helpers.bash`、`tests/stub/`、`publish.yml`、`prepare-release.yml`、`.dkbo/VERSION`、`CHANGELOG.md`；不改分片方式
既有測試不刪、不放寬；只有斷言的正是 ci.yml 本次改掉的結構時可改（37 的步驟抽取輔助函式、54 的「if 只有一個」），改完要守得一樣嚴，report 逐條列新舊
bash 3.2+ 語法、只用 runner 內建的 gh、jq、git、timeout；shellcheck 零警告（執行檔 `/tmp/claude-0/s/228657440337/scratchpad/sc/bin/shellcheck`，把它的目錄放進 PATH，37 才不會跳過）
workflow 裡不把可由外人控制的字串（分支名等）直接插進 `run:`，一律走 env
GitHub 上真的跳過要等下次發正式版，標「未驗證」，不要寫成已驗證；本倉 public，不寫 email、session 連結
文案是繁體中文、簡短白話。例外：本任務的成員可以修改 `.dkbo/` 以外劃給自己的檔；工作最後由主樹的 `claude/ci-dedupe` 開 PR 到 beta，由領導交付；成員不推任何東西、不呼叫會寫入 GitHub 的 API

## 你的分工：專找漏洞與會壞掉的情況
這一波有兩位 reviewer 分開看，驗收標準由另一位逐條核對；你的「規格合規」段寫「由另一位核對」即可。假設這份改動會出事，去找怎麼出事：繞過授權或檢查、沒測過就合併或放行、誤刪或覆蓋資料、兩個行程同時跑、做到一半失敗後的殘留、空值與查詢失敗時被當成通過。每一條寫出觸發步驟與後果。
碰到的危險類別：專案指定路徑（.github/workflows/ci.yml 等 2 個檔）、CI 設定（.github/workflows/ci.yml）、登入與權限（.github/workflows/ci.yml）、密鑰（.github/workflows/ci.yml 等 2 個檔）
## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/state/reviewer-b.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
