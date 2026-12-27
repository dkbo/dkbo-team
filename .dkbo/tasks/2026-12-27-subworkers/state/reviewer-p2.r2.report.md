# 計畫審查 — subworkers-reviewer-p2（第 2 輪，只複查改過的地方）
第 1 輪我提的 5 處必改都已接住，改法對照現有腳本做得成：
1. install.sh 沒有 herdr → AC5 只警告、版本過低照舊拒絕，擁有者 backend-task，由 59 測；14_install.bats:26 的既有斷言不受影響。
2. AC4 (b)／(c) 矛盾 → 成員角色 kind 改 WARN，審查欄才 FAIL，`--kind claude` 這條出路走得通。
3. 種子檔 → AC1 與 backend-task 可改欄都有。
4. session id 進版控 → C3 改放 `.sessions/sub/<任務>/<agent>`，C6 結案清理，AC9 用 `git log --all -p` 測三條路；C3、C6、AC9 三處一致。
5. 交棒行 → `handoff run-leader pane same-session` 符合 dk-session:136、title.sh:76、dk-boss:93 的比對，不用改那三處。

## 需求覆蓋
無新問題。限制清單補上了不能再開子代理、權限詢問、effort 版本，request 第 4、5 項有接住。

## 驗收標準可驗證性
無必改。
- AC8／C4 的 `dev-done` 新判準與 `dk-watch` 的 `dev_delivered` 對得上；快照（dk-spawn）與重派清除（dk-msg redispatch）都在 backend-dispatch 自己的檔裡，不必改 dk-watch 就能做。
- AC5 兩種環境（有／沒有 HERDR_*）的替身檢查都能判。

## 檔案所有權
無必改。新增的 seed、install.sh、dk-pending、SUBAGENTS.md 都有唯一擁有者，沒有重疊。

## 波次切法
無必改。C1「先交」的範圍已補足；AC13 有執行者與時點；qa 在 dev 全員完成後才派，與 C5 的續傳寫法相容；qa 找到波 1 的錯有修復波出口。

## Minor
- AC11「每個檔、每個限制各一個關鍵句 grep」可能被讀成「每個檔 × 每個限制」，但 run 篇 60/60、plan 篇 25/25、LEADER 28/30 已頂到行數上限，放不下。請寫明：限制逐條只在 `SUBAGENTS.md` 驗；其他各檔只驗有指路句與自己那段的關鍵句。
- 波次表波 1 backend-task 那一列還寫「AC4(a)(b)」，應補 (e)（`dk-leader` 是他的檔，AC4 也寫由 59 測）；install.sh、dk-pending 也可一併點名。
- C1 新加的「沒有綁定任務時安靜回非零」接在 `dk_require_workers` 後面，主詞不明。應是指 `dk_sub_mode`；`dk_require_workers` 沒有綁定時要照舊走 `dk_require_herdr` 並死掉。
- C4 的「記一次」需要一個逐波標記（可沿用 `.blocked/wave-N.devdone`，redispatch 與 `dk-wave-close` 本來就會清它），否則同一人重送 [DONE] 會重複記。

## 結論
可以開工
