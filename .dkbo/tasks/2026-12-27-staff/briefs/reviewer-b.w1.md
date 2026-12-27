# dkbo 員工模式二選一 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 <專案根>/.dkbo/tasks/2026-12-27-staff/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief <專案根>/.dkbo/tasks/2026-12-27-staff/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-core、backend-dispatch（報告在 <專案根>/.dkbo/tasks/2026-12-27-staff/state/*.report.md）

## 全域約束（全文，逐條當硬要求檢查）
- bash 3.2 相容寫法、shellcheck 全過；錯誤訊息與文件用平實短中文。
- herdr 模式一字不變：既有 bats 不得改斷言（只准因新增鍵／檔而補 fixture），既有輸出、process 行、herdr 呼叫都相同。
- 測試不受跑的地方影響：`tests/helpers.bash` 先清掉 `CLAUDECODE`、`CLAUDE_CODE_*`。
- 不改 `dk-queue`、`dk-boss`、`dk-pending`、`dk-ship`、`dk-chore*`、`dk-watch`、權限與 `.claude/settings.json`。
- 新增檔與紀錄不放 email、session 連結、環境編號、家目錄路徑。
- 名詞：設定鍵 `DK_STAFF`（settings.env，`herdr`｜`subagent`，缺＝`herdr`，其他值報錯）；任務凍結值 `DK_TASK_STAFF`（.task.env，缺或空＝`herdr`；讀之前先清掉繼承值，不吃環境變數）；席位＝這個領導的綁定鍵。
- 子代理的事實以官方文件（sub-agents、env-vars、hooks，2026-12-27 查）與本任務實測為準：可再開子代理（預設 3 層，`CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1` 關掉）；完成後用 SendMessage 帶 agentId 續傳、保留它自己的上下文；背景子代理的權限詢問會跳到主 session；子代理沿用主 session 的權限模式；自動壓縮不影響子代理紀錄；`/clear` 會換 session id（文件）；重開同一 session（`--resume`）還能續傳、換了 session 就回 `No transcript found`（實測），所以換 session 後要從 state 重派；子代理的 Bash 拿到跟領導一樣的 `CLAUDE_CODE_SESSION_ID`、`CLAUDECODE=1`，每次 Bash 前綴變數不留存（實測）；紀錄檔在 `~/.claude/projects/*/<session>/subagents/agent-<id>.jsonl`，每則回應有 `.message.model` 與 `.effort`（實測）；Agent 的 `model` 只收別名，`effort` 參數要 Claude Code 2.1.292 以上；`CLAUDE_CODE_EFFORT_LEVEL` 蓋過 effort 參數，`CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` 蓋過 model 參數。

## 分工
分工 b：找漏洞。打壞它：並行與鎖、失敗路徑、換 session／resume／重派、--as 冒名與隔離、鎖內 set -e、空值與奇怪名字、中途改設定、子代理模式下仍誤叫 herdr 的路徑、結案清理會不會誤刪、測試是否會假綠（斷言沒真的檢查到）。

## 本任務累積的 Minor
（無）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 <專案根>/.dkbo/tasks/2026-12-27-staff/waves/1.review-b.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。

## 本次環境（沒有 herdr）
不能跑 dk-msg：完成後直接用最後回覆回報一行結論＋Important 清單。state 檔 <專案根>/.dkbo/tasks/2026-12-27-staff/state/reviewer-b.md。改動在 <專案根>/.worktrees/staff（只讀）；要動手試就複製到 <暫存>/rev-b/ 再跑，不要在原地跑，也不要跑整套測試（領導已在跑），單一指令盡量一分鐘內。不要看 origin 上其他分支或 PR。
