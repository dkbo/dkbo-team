# 員工可選多窗格或子代理 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 <專案根>/.dkbo/tasks/2026-12-27-staff/request.md —— 人講的原話，領導逐字抄下來的
2. brief <專案根>/.dkbo/tasks/2026-12-27-staff/brief.md —— 領導的轉換產物

## 全域約束（全文）
- bash 3.2 相容寫法、shellcheck 全過；錯誤訊息與文件用平實短中文。
- herdr 模式一字不變：既有 bats 不得改斷言（只准因新增鍵／檔而補 fixture），既有輸出、process 行、herdr 呼叫都相同。
- 不改 `dk-queue`、`dk-boss`、`dk-pending`、`dk-ship`、`dk-chore*`、`dk-watch`、權限與 `.claude/settings.json`。
- 新增檔與紀錄不放 email、session 連結、環境編號、家目錄路徑。
- 名詞：設定鍵 `DK_STAFF`（settings.env，`herdr`｜`subagent`，缺＝`herdr`，其他值報錯）；任務凍結值 `DK_TASK_STAFF`（.task.env，缺或空＝`herdr`；讀之前先清掉繼承值，不吃環境變數）；席位＝這個領導的綁定鍵。
- 子代理的事實以官方文件（sub-agents、env-vars、hooks，2026-12-27 查）與本任務實測為準：可再開子代理（預設 3 層，`CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1` 關掉）；完成後用 SendMessage 帶 agentId 續傳、保留它自己的上下文；背景子代理的權限詢問會跳到主 session；子代理沿用主 session 的權限模式；自動壓縮不影響子代理紀錄；`/clear` 會換 session id（文件）；重開同一 session（`--resume`）還能續傳、換了 session 就回 `No transcript found`（實測），所以換 session 後要從 state 重派；子代理的 Bash 拿到跟領導一樣的 `CLAUDE_CODE_SESSION_ID`、`CLAUDECODE=1`，每次 Bash 前綴變數不留存（實測）；紀錄檔在 `~/.claude/projects/*/<session>/subagents/agent-<id>.jsonl`，每則回應有 `.message.model` 與 `.effort`（實測）；Agent 的 `model` 只收別名，`effort` 參數要 Claude Code 2.1.292 以上；`CLAUDE_CODE_EFFORT_LEVEL` 蓋過 effort 參數，`CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` 蓋過 model 參數。

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 <專案根>/.dkbo/tasks/2026-12-27-staff/state/reviewer-p1.report.md，格式固定
## 需求覆蓋
（逐條對照 request：人要的每一件事，brief 有沒有對應的驗收標準？
  漏的列出來，指明 request 的哪一段沒有被接住）
## 驗收標準可驗證性
（逐條 AC：能不能明確判定過或不過？不能的指出來，並給一個可驗證的改寫）
## 檔案所有權
（成員之間有無重疊或遺漏？有沒有哪條 AC 要動的檔沒有任何人擁有？獨佔資源欄有無漏）
## 波次切法
（順序合理嗎？同一波裡有沒有人其實要等另一個人的產出？共用契約有沒有指定擁有者）
## Minor
（其餘建議）
## 結論
一行，只能是 `可以開工` 或 `要改 N 處`（N = 前四段裡你認為**必須**改的條數）

## 完成
state 檔 `status: done`，然後
dk-msg leader "[DONE] brief-review: <可以開工|要改 N 處>，見 report"
