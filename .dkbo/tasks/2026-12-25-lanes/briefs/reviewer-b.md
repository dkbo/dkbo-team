# 流程分級與精簡審查 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-check(M) backend-gate(L) backend-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+，不得使用 bash 4 語法；不新增依賴；shellcheck 零警告（這台沒裝，由 GitHub CI 判，report 寫明沒在本機跑）
危險類別只有 `.dkbo/lib/tier.sh` 與 `DK_RISK_PATHS` 一份（`25_docs_tier.bats` 守）：規則文字與腳本都只引用，不另列一份類別清單；不改 `lib/tier.sh`、`dk-tier`、`dk-chore-close`
沒有 `級別：` 行的 brief 與既有任務紀錄：所有腳本的輸出、退出碼、process 行不變；既有測試不刪、不放寬、不改斷言（例外：斷言的是本任務改掉的規則文字時，由該檔擁有者改，report 逐條列出舊斷言與新斷言）
`dk-task-new --gate1 --auto` 與 `dk-task-close --auto` 的放行條件一條都不變鬆：佇列與 BOSS 派的題不論級別、不論 `--gate1` 有沒有帶 `--auto`，仍要最後一個有效輪必改為 0（人授權的 `--over-cap` 照舊）
grill 只參考概念，文字自己寫，不複製、不安裝 Matt Pocock 的 skill
行數上限照舊：`LEADER.md` ≤30、plan 篇 ≤25、brain 篇 ≤40、run 篇 ≤60；規則越短越好，能刪就刪
文案是繁體中文；本倉是 public，不寫下游專案名
不改 `.dkbo/VERSION`、`CHANGELOG.md`、`tests/helpers.bash`、`tests/stub/`；條目寫進 `changes/2026-12-25-lanes.md`（格式見 `changes/README.md`）；成員與執行領導不推任何東西；結案合回 `claude/lanes-run`，推送與開 PR 到 `beta` 由協助使用者的 session 用 `gh api` 做，不用 `dk-ship`（`pr` 會被 `DK_PR_BASE` 擋下，`deliver` 在這台沒驗證過）
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用）
測試：過程只跑自己的相關檔；交件前跑一次「測試閘」那條指令，不在這台跑整套（原因見 request.md 的環境事實）
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`

## 你的分工：專找漏洞與會壞掉的情況
這一波有兩位 reviewer 分開看，驗收標準由另一位逐條核對；你的「規格合規」段寫「由另一位核對」即可。假設這份改動會出事，去找怎麼出事：繞過授權或檢查、沒測過就合併或放行、誤刪或覆蓋資料、兩個行程同時跑、做到一半失敗後的殘留、空值與查詢失敗時被當成通過。每一條寫出觸發步驟與後果。
碰到的危險類別：無
## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-25-lanes/state/reviewer-b.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
