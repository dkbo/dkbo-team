# backend-disp 返工（波 1 第 2 輪複看）
原文與重現：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-b.r2.report.md（Important 1、Minor 4）。先寫會紅的測試再改。
1. 【重要】dk-guard 對子代理（輸入有 agent_id）的名單再補：
   - dk-boss（status、pending 放行，其餘擋，含 answer、grant、drop、order、add、go、next、remove、start、stop、resume）
   - dk-ws（不帶參數、list、check 放行，其餘擋）
   - dk-verify、dk-chore、dk-chore-close、dk-chore-tidy 全擋
   - dk-kind up｜down、dk-title set｜auto 擋，查詢放行
2. 【重要】加一條測試守住：.dkbo/bin/ 每一支 dk-* 都要被明確分類成「擋」「看子指令」或「放行」；有新腳本沒分類就紅。分類只寫一處，guard 執行時遇到不認識的名字照舊放行。
3. 【次要】nice、setsid、前置重導向（2>&1 dk-ship …）也要認得；. <路徑>、變數當指令、bash -o pipefail <路徑> 寫進檔頭的已知限制即可。沒有 agent_id 時既有判定不變。
名單定稿後用 dk-msg 告訴 backend-docs。
## 交件
state 先改回 working。只跑 40、37、35；LC_ALL=C.UTF-8。report 補「返工 2」段，state 改 done，再回 [FIXED]。
