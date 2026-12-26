# subworker-reviewer-p2 報告（計畫審查 第 1 輪）
行號指 brief.md。必改的條目標「必改 N」，其餘是建議，不計數。

## 需求覆蓋
| request | brief | 結果 |
|---|---|---|
| 1 專案預設、開任務可改、中途不混用 | AC1、AC2 | ✅ |
| 2 走完整流程、模型紀錄、分檔 | AC4、AC6、AC7、AC8；做不到的列在 AC11 限制 | ✅ |
| 3 只支援 Claude，不默默改用別的 | AC3 | ✅ |
| 4 單一任務不需要 herdr；BOSS、佇列不改 | AC4、AC7、AC8、AC2、全域約束 | ✅ |
| 5 能力限制先查證 | 「子代理的事實」段 | ⚠ 「清上下文後怎麼接回」只接了一半，見必改 1 |
| 6 文件、changes、bats | AC11 與各 AC 的「檢查」 | ✅ |
| 7 真跑一個小任務 | AC12 | ✅ |
| 不做的事、分支與交付 | 全域約束、第 7 行 | ✅ |

**必改 1 — AC8：換了 session 之後，任務綁定怎麼接回沒有寫，而且 `--run` 明寫「不改綁」。**
沒有 herdr 時綁定的鍵是 `cc-$CLAUDE_CODE_SESSION_ID`。人在關卡①之後常會開新的 session 再叫 `/dkbo-run`；新 session 的鍵不同，就沒有綁定。`dk-leader <短名> --run` 靠短名找得到任務、會成功，還印「接著照 run 篇跑」，但下一步 `dk-wave-open`／`dk-spawn` 會死在 `no task bound to this pane`。事實段只寫了 agentId 續不了，沒寫綁定。
建議改寫：
- AC8：子代理任務的 `dk-leader <短名> --run` 把任務綁到目前 session 的鍵（同一個 session 重跑等於沒變）。
- AC8 檢查加一條：用 session A 跑 dk-task-new 到 gate1，換 `CLAUDE_CODE_SESSION_ID` 成 B 跑 `--run`，接著 `dk-wave-open 1` 要成功。
- AC11：寫明換 session（含 /clear 後 session id 變了的情形）先跑 `dk-resume <短名>`，要帶短名，不帶會找不到綁定；再用 `--resume` 重派員工。

## 驗收標準可驗證性
AC1–AC9、AC11、AC12 都能判過或不過。AC10 有一處與 AC8 對不上：

**必改 2 — AC10 對 AC8：guard 只用 `session_id` 找任務，在 herdr 裡開的子代理任務一定找不到。**
AC8 規定鍵是「有 `HERDR_PANE_ID` 就用它」，綁定檔是 `.sessions/<pane id>`。AC10 規定 guard 從 `CLAUDE_PROJECT_DIR` 與輸入的 `session_id` 找任務，等於去找 `.sessions/cc-<session_id>`。裝了 herdr、平常就在裡面工作的人選子代理模式時，這個檔不存在。後果：內建拒絕清單與 `DK_GUARD_DENY_RE` 照擋，但 guard.log 不會寫，`dk-metrics` 的「guard 擋下」恆為 0；而且「找不到照舊失敗放行」讓它沒有聲音。
建議改寫：guard 找綁定的順序與 `dk_session_key` 相同（先 `HERDR_PANE_ID`，沒有才用輸入的 `session_id`）；40_guard.bats 兩種鍵各一條，都要斷言 guard.log 寫出員工名。

## 檔案所有權
成員之間沒有重疊。`dk-review-pack`、`dk-process`、`dk-timeline`、`dk-metrics`、`lib/title.sh`（沒有任務 tab 就直接返回）不用改，沒人擁有沒關係。

**必改 3 — AC9：`install.sh` 多建 `.claude/agents/` 連結，會弄紅沒人擁有、也不准改斷言的 48_ws.bats，而 `dk-ws` 又不准改。**
`dk-ws init` 只把 `.claude/skills/`、`.agents/` 寫進產品的 `.gitignore`，新連結因此被 commit 進產品倉；`dk-ws upgrade` 也只追蹤那兩個資料夾。
實測（暫存目錄的副本，已刪）：
- 只加連結：`tests/run.sh tests/unit/48_ws.bats` 55 過 1 紅，紅在第 1 條（48_ws.bats:52，`refute_grep '^\.claude/'`）。
- 連結之外，`install.sh` 再把 `.claude/agents/dkbo-worker.md` 補進 `.gitignore`：56 條全過，`dk-ws` 不用改。
建議改寫：AC9 加「`install.sh` 把 `.claude/agents/dkbo-worker.md` 補進專案的 `.gitignore`（已有就不重複）」，檢查加「48_ws.bats 不改斷言照樣全過」。這也表示新 clone 要重跑 `install.sh` 才有定義檔，AC3(a) 的錯誤訊息與 AC11 要寫到。

獨佔資源：建議 qa 那列填 `$HOME/.dkbo-verify`。AC12 用的 `project` 資料夾與 `/dkbo-verify` 是同一個，別的 session 同時驗收會互相蓋掉。

## 波次切法
順序合理：波 1 三人的檔切得開，波 2 才真跑。共用契約都有擁有者。沒有必改。
- 波 1 內有兩處等待：backend-disp 等 common.sh 的四支函式，backend-flow 的 59_workers_e2e.bats 等 backend-disp 交件。「做法」段已寫明順序，可行。但兩位都是 L 又前後相接，整波逾時是 60 分鐘，可能中途跳逾時；領導要先有準備，或把 59 移到波 2 由 backend-flow 收尾。
- 59 若抓到 backend-disp 的錯，那位已經交件，要由領導轉 `[BUG]`。

## Minor
- 共用契約 `.panes` 的 tab 欄填 0：`dk-wave-open` 把 tab 0 當成「不算波成員的顧問」跳過（dk-wave-open:19、21），所以子代理任務的「還有人沒關」檢查恆不成立。gate1 另外按名字擋計畫審查員，實害不大。建議在契約寫明這個差別，或讓 dk-wave-open 在子代理任務改看 pane 欄 `subagent`，並在 18_wave_open.bats 加一條。
- AC7 的主樹警告只看「已追蹤」的檔。員工把**新檔**寫錯到主樹時不會警告，而這是起始目錄在主樹時很常見的錯。建議也看未追蹤的檔（排除 `.dkbo/`）。
- AC11 限制清單建議補一條：`hooks/dk-session` 只認 herdr 的 pane，沒有 herdr 就沒有「/clear 後自動補進度」與對話太長提醒。
- AC11 要改的 plan 篇（25 行）與 run 篇（60 行）都已在 04_docs.bats 的行數上限，斷言又不能改；brain 篇剩 3 行、LEADER.md 剩 2 行。請先告訴 backend-docs 要併進既有行，或另放一處再指路。
- AC12 用 `claude -p` 當領導，但事實段沒有寫 `-p` 會不會等背景子代理做完、誰來答權限詢問。建議 qa 先用一個小例子確認，再跑整個流程。
- 級別標 `大`：正確，會改到 `dk-guard`、`dk-wave-close`、`dk-task-close`、`settings.env`，都在 `DK_RISK_PATHS`。

## 測試
計畫審查，沒有實作。唯一跑的是上面必改 3 的 48_ws.bats，兩份暫存副本；本倉的檔沒有動。

## 結論
要改 3 處
