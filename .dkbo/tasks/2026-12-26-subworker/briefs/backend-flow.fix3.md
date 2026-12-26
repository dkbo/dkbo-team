# backend-flow 返工（波 1 第 2 輪複看，全是次要但都在刪檔的程式裡）
原文與重現：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-b.r2.report.md（Minor 1–3）。先寫會紅的測試再改 .dkbo/bin/dk-leader 的 sub_clear 與鎖。
1. 收半成品前也看被 gitignore 的檔：不能無聲刪掉。把整個 worktree 改名留著、印出留在哪裡，然後重切（依賴鉤子的 node_modules 也在裡面，所以有 ignored 檔時一律改名，不逐檔判斷）；沒有 ignored 檔才照現在收掉。改名後 git worktree 的登記要處理乾淨，留下來的資料夾不能擋住下一次重切。
2. 收之前確認那個 worktree 的 HEAD 是 refs/heads/dk/<短名>；不是就報錯、什麼都不動。
3. 鎖被佔時，訊息加一句怎麼找出是誰拿著（例：fuser <鎖檔>）。
## 交件
state 先改回 working。只跑 13、59、37、35；LC_ALL=C.UTF-8。report 補「返工 2」段，state 改 done，再回 [FIXED]，並告訴 backend-docs。
