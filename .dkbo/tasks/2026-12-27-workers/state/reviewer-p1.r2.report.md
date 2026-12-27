# workers-reviewer-p1 報告（計畫審查第 2 輪）
第 1 輪的 8 處必改全部解決，修法沒有引出新的必改。

| 第 1 輪 | 現在 | 判定 |
|---|---|---|
| M1 多窗格不變沒驗收 | 新增 AC16：兩邊跑整套比差集，領導與 qa 各核對一次 | ✅ |
| M2 舊子代理沒人停 | AC8 重派先印 `TaskStop`；AC11 `--agent` 對未 done 的員工也印；AC15 實測停了能否續傳 | ✅ |
| M3 model 非別名 | AC8：exit 非 0、列別名、不記 `spawn`／`model` | ✅ |
| M4 AC15 與員工規則衝突 | AC15 寫明授權範圍、終端、信任詢問、收尾與通過證據；獨佔資源補 `herdr-claude` | ✅ |
| M5 guard 少 `DK_*` | AC12：從自己的路徑找 settings.env，`env -i` 測；AC14 寫明 guard.log 不記 | ✅ |
| M6 `.gitignore` | 劃給 backend-core；AC12 兩層忽略，用 `git check-ignore` 測 | ✅ |
| M7 波 2 沒人修 bug | backend-core 待命、backend-disp 在波 2 | ✅ |
| M8 端到端測試等同波產出 | AC5 移到波 2，波 1 那列明寫不寫它 | ✅ |

## 需求覆蓋
無
## 驗收標準可驗證性
無
## 檔案所有權
無
## 波次切法
無
## Minor
1. AC15「對話檔的 model 與 process.md 的 `model` 行一致」：process.md 記的是別名（`opus/low`），對話檔可能是完整型號。建議寫明「別名對得上同一系列就算一致」。
2. 波次表波 2 的 qa 列仍寫「四項實測」，AC15 現在列的不只四項。建議改成「AC15 列的各項實測」。
3. AC8、AC11 的 `TaskStop(task_id="<agent id>")` 不在 request 的事實段，波 1 就會寫進程式。AC15 只測「TaskStop 後能不能續傳」，建議加上「用 agent id 真的停得掉」；測出不行就由波 2 的 backend-disp 改。
4. AC16 前面多一個空行，建議刪掉，與其他 AC 連在一起。

## 測試
不適用：計畫審查沒有程式可測。只跑了唯讀的 `dk-brief-check`：沒有 FAIL，只剩無主測試檔的 WARN（已有裁定，並由 AC16 接住）。

## 結論
可以開工
