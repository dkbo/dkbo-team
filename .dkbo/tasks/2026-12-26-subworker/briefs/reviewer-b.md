# 員工可選子代理 — 波 task 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/waves/task.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：

## 全域約束（全文，逐條當硬要求檢查）
- 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
- 多窗格路徑的行為、輸出與紀錄格式一字不變：既有測試的斷言不改（只有四個例外：21_version 的 Claude Code 版號放行清單加 2.1.292、AC9 的「沒裝 herdr」、23_leader_kind 之類數設定鍵個數的斷言、38_status 任務摘要的鍵清單）。
- 不改 dk-boss、dk-queue、dk-chore、dk-chore-close、dk-ws、lib/boss-seat.sh；佇列（含 BOSS 派的）與雜務固定用多窗格。
- bash 3.2+、不加新依賴（jq、git 既有）；shellcheck 要過（tests/unit/37_shellcheck.bats）。
- 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、本機帳號資訊。
- 不升版號、不改 CHANGELOG.md；只附 changes/2026-12-26-subworker.md（格式見 changes/README.md）。
- 文件只寫下面「子代理的事實」有列的能力與限制，標明查證版本；沒列的不寫成事實。
- 名詞：`panes`＝多窗格、`subagents`＝子代理模式。繁體中文文件照本倉口吻，短句。
- 切片沒帶到兩段必讀內容：動手前先讀 `$DK_TASK_DIR/brief.md` 的「子代理的事實」與「做法（給成員）」兩段，與本約束同等效力。

## 你的分工：專找漏洞與會壞掉的情況
這一波有兩位 reviewer 分開看，驗收標準由另一位逐條核對；你的「規格合規」段寫「由另一位核對」即可。假設這份改動會出事，去找怎麼出事：繞過授權或檢查、沒測過就合併或放行、誤刪或覆蓋資料、兩個行程同時跑、做到一半失敗後的殘留、空值與查詢失敗時被當成通過。每一條寫出觸發步驟與後果。
碰到的危險類別：專案指定路徑（.dkbo/bin/dk-task-close 等 4 個檔）、登入與權限（.dkbo/hooks/dk-guard 等 2 個檔）、刪除或覆蓋資料（.dkbo/bin/dk-leader 等 3 個檔）、併發與鎖（.dkbo/bin/dk-leader 等 3 個檔）
## 本任務累積的 Minor
- minor 1: 拿不到 pane 與 session id 時任務共用 .sessions/none，後開的蓋掉前一個綁定 .dkbo/lib/common.sh:120
- minor 1: 主樹警告不記 HEAD，直接 commit 進主樹的檔列不出 .dkbo/lib/workers.sh:165
- minor 1: 已交件的 dev 被 --agent 移出名單後，本波不再記 dev-done（未實測） .dkbo/lib/workers.sh:122
- minor 1: 訊息寫「開 tab 並交棒」，子代理任務不開 tab .dkbo/bin/dk-wave-open:14
- minor 1: dk_waiting_qa 不看 .spawn，上一波的 done 會讓叫 qa 的提醒漏掉 .dkbo/lib/workers.sh:147
- minor 1: dk-pending 在子代理任務仍叫 herdr notification、answer 記 undelivered .dkbo/bin/dk-pending:65
- minor 1: 一位都沒派出時仍說 check herdr .dkbo/bin/dk-brief-review:152
- minor 1: 不叫 herdr 的斷言在 no_herdr 之後查，抓不到回歸 tests/unit/07_spawn.bats:535
- minor 1: --run 收下 --kind/--model/--effort 不用也不提示 .dkbo/bin/dk-leader:120
- minor 1: sub_clear 會無聲刪掉半成品 worktree 裡被 gitignore 的檔（實測） .dkbo/bin/dk-leader:142
- minor 1: sub_clear 不核對 worktree 是不是 dk/<短名> 分支，可能收到人自己的（實測） .dkbo/bin/dk-leader:142
- minor 1: 依賴鉤子留下的常駐程式會一直拿著 --run 的鎖（實測） .dkbo/bin/dk-leader:180
- minor 1: nice、setsid、前置重導向等寫法 guard 擋不到（實測） .dkbo/hooks/dk-guard:172
- minor 1: 文件寫 TaskStop 停子代理，依據只有工具說明、未實測；波 2 驗 .dkbo/SUBAGENTS.md:84
- minor 1: here-string（<<<）被當成 heredoc，後面幾行都不檢查；基底就有、多窗格也一樣 .dkbo/hooks/dk-guard:498
- minor 1: sub_clear 在 worktree 不在時只比登記路徑、不看分支，極端情況會丟 index（實測） .dkbo/bin/dk-leader:172
- minor 2: 「acceptEdits 下員工連 bash 都跑不了」寫得比實測寬 .dkbo/SUBAGENTS.md:96
- minor 2: 測試禁止整份 SUBAGENTS.md 出現「未實測」，以後照實標別的事項會紅 tests/unit/25_docs_subworker.bats:169

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-b.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 task: Important N 條，見 report"`。
