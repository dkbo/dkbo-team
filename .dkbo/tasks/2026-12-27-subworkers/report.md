# 員工可選子代理 結案
結果：完成，不合併、不開 PR（比較實驗）　分支：claude/cmp-big-b（任務分支 dk/subworkers 已併入）　波數：3（實作、文件與驗收、修復）

## 完成
- 員工有兩種開法：`panes`（多窗格，預設不變）與 `subagents`（領導用 Claude Code 內建子代理）。`settings.env` 的 `DK_WORKERS` 寫預設，`dk-task-new --workers` 單次蓋過，建立時凍結進任務，途中改設定不影響。
- 子代理模式照走 brief、計畫審查、關卡、派工、波審查、結波四道閘、整枝評議、process 與模型紀錄。單一任務不需要 herdr。
- `dk-spawn` 產派工單、`--agent-id` 登記；`dk-msg --as` 給員工回報；`dk-resume` 逐位印怎麼接回；`dk-leader --run` 同一個 session 接著跑。
- 只支援 Claude：設定列了 codex／agy 會警告，真的派到就擋下，不會自動換。
- 結波多擋「派出或最後一次指派之後還沒交件」與「沒登記」的人。
- 文件：新增 `.dkbo/SUBAGENTS.md`，其餘各檔加指路句；`changes/2026-12-27-subworkers.md`。測試 +83 條。

## 需求逐條
| 需求 | 結果 | 依據 |
|---|---|---|
| 1 預設值、單次蓋過、不混用 | 做到 | 59、61 第 8、9 條 |
| 2 照走流程與紀錄 | 做到；effort 要 Claude Code 2.1.292 以上，沒有就記 `effort-unapplied` | 60、61、下方實跑 |
| 3 只支援 Claude，不默默換 | 做到 | 59、60 的 AC4 |
| 4 單一任務不需要 herdr | 做到；例外寫在 SUBAGENTS.md（雜務、佇列、BOSS、第二位領導、dk-verify、dk-ship 桌面通知） | 61 第 1–5 條，herdr 替身零次呼叫 |
| 5 先查文件或實測 | 做到；一項沒有答案：`/clear` 後舊子代理能不能續傳，文件沒保證、也沒實測，所以一律重派 | brief「查證結果」 |
| 6 文件、changes、每項行為有測試 | 做到 | 25、42、59、60、61 |
| 7 實跑小任務 | 做到，跑到本機合併 | 下方步驟表 |

## 驗證
### 實跑（暫存專案、真的子代理、雲端 session）
題目：`greet.sh` 加 `--shout`。一波、兩位成員。這台裝了 herdr 但沒啟動。

| 步驟 | 結果 |
|---|---|
| 安裝、`DK_WORKERS="subagents"`、`dk-task-new` | 過 |
| 計畫審查 1 位，派工單 → Agent 工具 → 登記 → `[DONE]` | 過 |
| `dk-resume` 印同一個 session 的續傳方式 | 過 |
| 關卡① | 第一次被擋：領導的裁定行格式寫錯，改對後過 |
| `dk-leader --run` 切 worktree、同一個 session 接著開波 | 過 |
| 派 backend、交件，process 記 `dev-done` | 過 |
| `dk-msg` 加 SendMessage 續傳一次返工，員工記得前文並回 `[FIXED]` | 過 |
| 返工途中故意結波 | 照設計擋下（還沒交件、沒登記、沒裁定） |
| qa 與波審查各 1 位 | 過，Important 0 |
| 結波、commit、`dk-task-close` 合併 | 過，測試全綠，worktree、分支、綁定都收掉 |

跑的是波 1 的程式。文件那時還沒寫，波 3 的修正之後沒有再實跑一次，由測試守住。沒驗到：換 session 接回、push 與 PR、多 repo 的真子代理。「herdr 零次呼叫」的證據是測試替身，不是這次實跑。

### 整套測試
@@SUITE@@

shellcheck（PROJECT.md 那組檔案）零告警。

### 審查抓到的必改
| 關卡 | 必改 |
|---|---|
| 計畫審查 | 8 |
| 波 1 | 4（含複看新增 1） |
| 波 2 | 1，另有 qa 的 `[BUG]` 1 |
| 整枝評議 | 3 |
| 波 3 | 0 |

共 16 條審查必改，全部修好並複看過。

## 未完成 / 遺留
- 沒停掉的舊子代理會冒充下一波同名的成員，沒登記的審查員也可能蓋掉同名報告；dkbo 分不出來，文件要求先用 TaskStop。
- `dk-resume` 對已交件的人照樣印重派，文件寫明不用照做；可以改成印別的字。
- 員工忘了 `--as`：寄給別的員工會被當成領導送的，跑 `--ack` 會記成領導的。首段提示只教正確寫法。
- dev 送 `[FIXED]` 時 state 還是 working 不會提示，只漏耗時統計。
- 領導在 herdr 裡用子代理時，`hooks/dk-session` 在 `/clear` 與對話太長時仍會呼叫 herdr。
- 子代理任務裡 `dk-msg` 送不到雜務員工。
- 交棒多窗格任務時會刪掉呼叫者 pane 的綁定，即使綁的是別的任務；會明白報錯，`dk-resume` 就接回。
- `dk-pending` 答覆與 `dk-ship` 通知叫不醒子代理任務的領導，只留紀錄。

## 自主裁定（待你複核）
完整一條不漏的在 `process.md`（搜 `ruling:`）。影響最大的：
1. 子代理模式用任務層級凍結；佇列（含 BOSS 派的）與雜務一律多窗格。錯了：那些地方要用子代理得另做。
2. 本台不起 herdr，`dk-task-new`、`dk-leader`、`dk-spawn`、`dk-msg`、`dk-review`、`dk-wave-close`、`dk-task-close` 改手寫紀錄，閘由領導手動核對。錯了：機械閘漏掉的靠審查補。
3. 所有子代理用 opus（使用者指定），effort 照檔位。
4. 找不到 herdr 時 `install.sh` 只警告、照裝。錯了：多窗格使用者要到開任務才被擋。
5. 結波閘比照交件快照，不做「每次派工一個記號」。錯了：分不出新舊兩位同名員工。
6. 換綁任務只提醒、不擋。錯了：看到提醒仍不切回去，裁定會記到別的任務。
7. 准許既有測試 `23_leader_kind.bats` 的鍵數 20 改 21。

## 重要決策
- 細節全放 `.dkbo/SUBAGENTS.md`，其他篇只指路，既有的行數上限不動。
- session 編號只落在不進版控的 `.dkbo/.sessions/`。

## 給下次的話（≤3 行）
- 跨腳本的洞（背景通知、重派、一個 session 帶兩個任務）要到整枝評議才抓得到，逐波審看不出來。
- 本機整套約 2000 條，單線太慢，拆 4 份並行；容器會重啟，長測試要能從斷點續跑。

## 時間
（dk-timeline，含容器中斷與等整套測試的時間）
@@TIME@@
