# 波 2 真跑須知（qa）
受測的是 worktree 裡的 .dkbo（已 commit）。你環境裡的 DK_ROOT 指向主樹的舊版，只用來跟領導通訊，不要拿它當受測對象。
## 界線
- 只在 $HOME/.dkbo-verify 底下建臨時專案；已有內容先看清楚，不是 dkbo-verify 留下的就別動、先回報。不動主樹、worktree 與別人的檔。
- 巢狀的 claude -p 用乾淨環境：拿掉所有 HERDR_*、DK_*、CLAUDE_CODE_SESSION_ID、CLAUDECODE（讓它自己設），PATH 拿掉 herdr 所在目錄（或用一個沒有 herdr 的 PATH），不拿掉 rm 保護。
- 權限模式只用 auto 或 acceptEdits；不用 bypassPermissions，也不用 --dangerously-skip-permissions。被權限或安全檢查擋下就照實記、換合規的做法或停下回報，不繞過。
- 資料夾信任：先查 ~/.claude.json 裡臨時專案是不是已信任。沒有就不要自己改，照實記「guard 未跑」並回報。
- 臨時專案不設 remote、不推送。會被擋的測試指令只挑擋不住也無害的（例如在臨時專案裡跑 dk-pending answer 9Z）。
- 會花額度：小任務要真的小（一個 bash 函式加一條測試，一位 backend、一位 reviewer）。每種實驗先用最小例子，失敗兩次就停下來判斷，不一直重跑。
## 順序
1. 小例子：claude -p 會不會等背景子代理做完才結束、權限詢問怎麼出現、SendMessage 與 TaskStop 收不收 agentId（TaskStop 的依據目前只有工具說明）。
2. 全流程：全新 install.sh → dk-task-new --workers subagents → brief-review → gate1 → dk-leader --run → 開波、派工、審查、結波 → dk-task-close 合併。長指令放背景，輸出存檔。
3. 核對：process.md 的 spawn、model、agent-id、dev-done、verdict、合併；程式真的在主分支；子代理紀錄裡實際的 model 與指定的一致；guard.log 有員工名。
4. 另開一次派 codex 角色，確認擋下且沒寫 .panes。
5. 抽驗 AC1–AC11：挑單元測試用替身、真環境可能不同的（AC3(a)、AC5 環境變數、AC8 換 session、AC9 沒 herdr 的安裝、AC10 真的載入 hook）。整套測試領導跑過兩次，不要再跑。
## 報告
- 每條 AC 附指令、版本與輸出節錄；明寫「跑成」或「沒跑成」，沒跑成就寫卡在哪。
- 不放 email、session 連結與編號、token。原始紀錄留在 $HOME/.dkbo-verify/evidence/，不要刪。
- 臨時專案留著給領導看，背景行程交件前收掉。
- 文件跟實測不符的句子列出來（檔:行），由待命的 backend-docs 改。發現程式問題寫重現步驟，[BUG] 送 leader，由我派人。
