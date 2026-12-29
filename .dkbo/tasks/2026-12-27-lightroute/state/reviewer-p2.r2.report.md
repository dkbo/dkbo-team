# lightroute-reviewer-p2 計畫審查報告（第 2 輪，只複查改過的地方）

## 需求覆蓋
沒有必改。第 1 輪的必改逐條核對，9 處都解決了：

| 第 1 輪必改 | 現在的 brief | 判定 |
|---|---|---|
| p1-1、p2-1 判成小走哪條 | AC17a：預設 `--light`，寫明 `--code` 留給誰，舊句子要不在 | ✅ |
| p1-2 寬 glob 繞過第一關 | AC6：先展開再比、原字串也比、判不出來當命中，並有測試 | ✅ |
| p1-3 人還在跑就收尾 | AC7b 加 `--stopped`，指令列契約同步 | ✅ |
| p1-4、p2-2 整套由誰跑、切片說反話 | AC13 寫明誰跑、用什麼指令、紅了怎麼辦；`lib/brief.sh`、`templates/brief.md` 與兩個測試檔歸 misc | ✅ |
| p2-3 AC11 沒有實測 | AC11：領導用真的 Agent 工具實測，測不到就寫明 | ✅ |
| p2-4 新 hook 與 shellcheck 清單 | 全域約束：共用清單不動，改在 62 單獨掃，列進遺留 | ✅ |
| p2-5 brain 篇舊句被釘住 | 契約定了新句子（含原字串），light 的完成條件加了 25_docs_subworker 等檔 | ✅ |

## 驗收標準可驗證性
沒有必改。改過的 AC1b、AC6、AC7b、AC9、AC11、AC13、AC14、AC17a 都能明確判過或不過。

## 檔案所有權
沒有必改。新增的檔都有人擁有，成員之間沒有重疊。`37_shellcheck.bats` 已移出所有權，跟全域約束一致。

## 波次切法
沒有必改。「超時提醒」與「brain 篇的模式句」都有擁有者；misc 等 light、subs 交件後再核對一次，已寫進完成條件。

## Minor
1. 「## 測試閘」寫結波的整套「由領導分 4 份同時跑」，但結波是 `dk-wave-close` 自己跑 `DK_TEST_CMD`，值是 `tests/run.sh --changed origin/beta`，一份依序跑，`settings.env` 又不能改。照現況會變成結波跑一次、領導分 4 份再跑一次。
   - 開波前先決定哪一次算收尾那次，記 ruling。
   - 想在 `settings.local.env` 把 `DK_TEST_CMD` 換成 `--parallel` 要小心：`dk-known-red add` 會在任務起點跑同一條指令，起點的 `tests/run.sh` 還沒有 `--parallel`，登記會做不成。
2. AC17a 把「一兩行、改錯也看得出來的雜事」留給沒審查的 `--code`。這是領導加的，request 沒寫。方向合理，建議記 ruling，並在 PR 內文告訴使用者。
3. AC7 沒列 `--agent-id` 與 `--stopped`。員工若能記 id，就能影響「停了沒」的判斷。建議一起擋。
4. 波次表 light 列寫「AC1–AC8」、misc 列寫「AC12–AC17」，AC17a 看起來像歸 misc，但它要改的 brain、LEADER 與檢查檔 61 都是 light 的。建議 light 列明寫 AC17a。

## 測試
不適用：計畫審查，沒有程式可測。只跑唯讀查詢，沒有改業務檔。Minor 1 是讀 `settings.env`、`tests/run.sh`、`dk-known-red` 得出的，沒有實跑。

## 結論
可以開工
