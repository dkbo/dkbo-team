# backend-docs 補文件（波 1 審查返工）
先讀 briefs/backend-flow.fix2.md、briefs/backend-disp.fix2.md（同目錄），等他們 state 變 done 再定稿。
1. SUBAGENTS.md：guard 擋子代理做哪些事；資料夾沒信任時 guard 不跑，這層保護就不在，寫明這個殘留風險（README 三份的限制那一列也各補一句短的）。
2. SUBAGENTS.md 重派段：先停掉舊的子代理再派，否則兩人用同一身分寫同一份 state。run 篇在既有行內加短句，行數上限不變。
3. 主樹警告改成也看 commit 之後，把「只看工作樹」那句改對。
4. changes 小檔的測試條數照最終數字更新。
「端到端尚未驗證」兩處先不動，等波 2。
## 交件
把 state 先改回 working。跑 25_docs_*.bats、04_docs、21_version、35_test_hygiene；report 補「返工」段，state 改 done，再 dk-msg leader "[FIXED] …"。
