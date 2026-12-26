# backend-flow（波 2 修復）
原文與重現：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-b.report.md 的 Important 1。先寫會紅的測試再改，只改這件事。
1. dk-guard 的 SUB_RULES：dk-resume 從放行改成「只准 -」（不帶名字照常）。沒有 agent_id 時判定不變。
2. dk-resume 自己也擋（資料夾沒信任時 guard 不跑）：DK_AGENT 非空、且呼叫者自己的任務（DK_TASK_DIR）是子代理模式時，帶名字只看不綁，stderr 印一句；不寫 .sessions、不起守望、不動任何檔。領導（DK_AGENT 空）與多窗格員工的行為一字不變，要有對照測試。
3. 測試：40（guard）、10（帶派工檔那段環境變數跑 dk-resume other，之後領導的綁定不變，HERDR_PANE_ID 有、沒有各一）。
## 交件
跑 10、40、37、35、59（LC_ALL=C.UTF-8；互不相依，可同時跑）；37 要有 shellcheck（目錄見 $DK_TASK_DIR/process.md 的說明，沒有就回報）。report 開「波 2」段含 ## 測試，state 改 done，回 [DONE]，並 dk-msg 告訴 backend-docs 最終行為。
