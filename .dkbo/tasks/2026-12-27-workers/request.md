# 需求原文
（總管交代，逐字）

需求：dkbo 的「領導派員工」這層要能二選一：(1) 現在的多窗格（herdr 開員工，行為不變，仍是預設）；(2) 子代理模式（領導用 Claude Code 內建子代理當員工與審查員）。做完條件：
1. 專案設定寫預設值，開任務時可以臨時改；一個任務中途不混用。
2. 子代理模式照樣走 dkbo 流程：brief、計畫審查、派工、波審查、整枝評議、report.md、process.md 紀錄與模型紀錄、難度分檔的 model/effort（做不到的項目明說）。
3. 子代理模式只支援 Claude；設定到 codex／agy 的角色要有清楚的處理（擋下或明確說明），不能默默改用別的。
4. 子代理模式下單一任務盡量不需要 herdr；做不到就說明原因。BOSS 與佇列照舊用 herdr，不改。
5. 子代理本身的能力限制（能不能再開子代理、能不能續傳訊、權限詢問、清上下文後怎麼接回）先查官方文件或實測，不要照記憶寫。
6. 文件（README 中英、.dkbo/README.md、相關 skill 篇）與 changes/ 寫清楚怎麼選、差別、限制；每項行為要有 bats 測試。
7. 實際用子代理模式跑一個小任務驗證（暫存專案）；沒跑成要明說。
範圍：.dkbo/、tests/、README*、changes/。
不做：不做 git submodule、不分第二個 repo、不拿掉多窗格、不改 BOSS／佇列、不發版、不改環境或權限。
要選方向選最保守的並記下。公開 repo：commit 與檔案不放 email、session 連結、環境編號或私人資訊。

## 追問
總管已問完，授權開工（全自動）；沒有追問。

## 領導查到的官方文件事實（code.claude.com/docs/en/sub-agents，2026-12-27 查；本機 Claude Code 2.1.358）
- 主對話派的子代理預設在背景跑；完成時主對話收到通知（下一個 turn）。
- 巢狀：預設可再開子代理，主對話以下最多三層；定義檔 `disallowedTools: Agent` 可關掉；環境變數 CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1 也可。
- 續傳：完成後用 SendMessage(to=<agent id>) 叫回，保留完整對話；不需要 agent teams。使用者自己用 x 停掉的不會被叫回。沒開 agent teams 時 Agent 沒有 name 參數可用，要用 agent id。
- 模型：Agent 的 `model` 只收別名（如 opus），優先於定義檔與 CLAUDE_CODE_SUBAGENT_MODEL。effort：Agent 的 `effort` 參數要 2.1.292 以上，優先於定義檔；環境變數 CLAUDE_CODE_EFFORT_LEVEL 蓋過兩者。
- 權限：主對話在 auto／acceptEdits／bypassPermissions 時子代理一律跟主對話同模式，忽略定義檔的 permissionMode；要詢問時會浮到主對話並標明是哪個子代理，可按 Esc 只拒絕那一次。
- hook：設定檔的 PreToolUse 在子代理內也會跑；定義檔 frontmatter 可以帶 hooks，專案層定義檔要該資料夾已被信任才會跑，未信任時子代理照跑、hook 略過。
- 起始資料夾是主對話的 cwd；Bash 裡 cd 不會留到下一次。
- 對話檔在 ~/.claude/projects/<專案>/<session id>/subagents/agent-<id>.jsonl；同一 session 重開（resume）之後可用 agent id 續傳。名稱檢查在 /clear 重置；/clear 之後舊 id 能不能續傳文件沒寫，要實測。
- 撞額度或 API 錯誤：背景子代理標成 failed，主對話收到含錯誤與最後輸出的訊息。
- .claude/agents/ 有檔案監看，改了幾秒內生效；session 開始時該資料夾不存在的話要重開。
