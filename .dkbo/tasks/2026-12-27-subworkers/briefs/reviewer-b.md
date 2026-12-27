# 員工可選子代理 — 波 整枝評議 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/waves/task.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-task(L) backend-dispatch(L) backend-docs(M) qa(M)

## 全域約束（全文，逐條當硬要求檢查）
- 多窗格模式的行為、輸出、紀錄格式不變：既有 bats 一個字都不改就要全過；真的非改不可就 ESCALATE。既有測試有文件行數上限（run 篇 60 行、plan 篇 25 行、LEADER 30 行），放不下的細節寫進新檔 `.dkbo/SUBAGENTS.md`、篇裡只指路。
- 新測試自己清掉或設定 `CLAUDE_CODE_SESSION_ID`、`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL`、`HERDR_*`，不靠跑的人的環境。
- 純 bash 3.2 相容、不加依賴；shellcheck 乾淨（指令見 `.dkbo/PROJECT.md`）；註解與訊息用繁體中文，只寫必要的。
- 不改 `.dkbo/bin/dk-queue`、`.dkbo/bin/dk-boss`、`.dkbo/lib/boss-seat.sh`、`.dkbo/bin/dk-chore*`、`.dkbo/VERSION`、`CHANGELOG.md`、`.github/`。
- 任何會被 commit 的檔不得有 email、session id 或連結、環境編號、家目錄絕對路徑。
- 測試一律用 `tests/helpers.bash` 的暫存專案，不碰真的 repo、herdr、claude。
- 子代理能力的敘述只准照「查證結果」一節寫，不照記憶。

## 你的分工：專找漏洞與會壞掉的情況
這一波有兩位 reviewer 分開看，驗收標準由另一位逐條核對；你的「規格合規」段寫「由另一位核對」即可。假設這份改動會出事，去找怎麼出事：繞過授權或檢查、沒測過就合併或放行、誤刪或覆蓋資料、兩個行程同時跑、做到一半失敗後的殘留、空值與查詢失敗時被當成通過。每一條寫出觸發步驟與後果。
碰到的危險類別：專案指定路徑（.dkbo/bin/dk-pending 等 4 個檔）、併發與鎖（.dkbo/bin/dk-leader 等 3 個檔）、刪除或覆蓋資料（.dkbo/bin/dk-task-close 等 2 個檔）
## 本任務累積的 Minor
- minor 1: dk-resume 沒登記的成員 stderr 漏 No such file
- minor 1: 子代理模式沒派成時訊息仍叫人 check herdr（review.sh、dk-brief-review）
- minor 1: hooks/dk-session 在 herdr 內 /clear 或對話太長仍呼叫 herdr
- minor 1: 員工忘了 --as 寄給別的員工會被當成領導送的
- minor 1: 員工忘了 --as 跑 --ack 會記成領導的 ACK
- minor 1: dev 送 [FIXED] 時 state 還是 working 沒提示，漏記 dev-done
- minor 1: dk-leader --run 安裝中再跑一次會誤報上次中斷並教人刪 worktree
- minor 1: dk-leader 先寫 DK_WORKTREE 後寫 DK_BASE，斷在中間會誤判已交棒
- minor 1: 沒登記的審查員不擋結波，上一波同名審查員可能蓋掉下一波報告（寫進限制）
- minor 2: SUBAGENTS.md 清對話節「已交件」判準認不出剛指派還沒動手的人，應改成最後一次指派之後有 [DONE]/[FIXED]
- minor 2: SUBAGENTS.md 沒有守望一條「等於停住」說重了

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/state/reviewer-b.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 整枝評議: Important N 條，見 report"`。
