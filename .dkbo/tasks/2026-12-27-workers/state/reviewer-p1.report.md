# workers-reviewer-p1 報告（計畫審查）
標「必改」的共 8 處，編號 M1–M8。除了 request 與 brief，另外讀了相關腳本核對；沒有實測子代理行為。

## 需求覆蓋
| request | 對應 | 判定 |
|---|---|---|
| 1 二選一、多窗格行為不變仍預設 | AC1、AC2；「行為不變」沒有 AC | 缺 M1 |
| 1 開任務可臨時改、中途不混用（做完條件 1） | AC2、AC3 | ✅ |
| 2 流程、紀錄、檔位照走 | AC5、AC7、AC8、AC10、AC11、AC13 | 缺 M2、M3 |
| 3 只支援 Claude | AC9 | ✅（領導自己不是 claude 的情況見 Minor 1） |
| 4 盡量不需要 herdr；BOSS／佇列不改 | AC4、AC5、全域約束 | ✅ |
| 5 能力限制先查或實測 | request 官方事實段、AC15 | ✅（見 Minor 3） |
| 6 文件、changes、bats | AC14 與各 AC 的檢查法 | ✅ |
| 7 實跑小任務 | AC15 | 有，但照現在的規則做不了，見 M4 |

- **M1（必改）「多窗格行為不變」沒有驗收標準，也沒有人會跑到能證明它的測試。** 它是需求第 1 條，在 brief 只是「全域約束」第 2 點。「測試閘」段關掉了結波測試，員工只跑所有權內的測試檔。`dk-brief-check` 列出48 個引用到被改腳本、卻沒人擁有的測試檔（17_layout、26_watch_events、27_qa_gate、30_isolation、33_repos、34_kind_down、44_queue、46_title、49_multirepo_close、50_boss、56_deliver…），照現在的計畫沒有任何人會跑。process.md 已裁定這些檔「紅了就是改壞」，但沒寫誰去發現它紅。
  改寫：加一條 AC「整套 `tests/run.sh` 在起點 04a619a 的乾淨副本與本分支各跑一次，本分支沒有新增的紅（檢查：qa report 附兩邊的紅測試清單與差集）」，波 2 的 qa 負責；波 1 結波前領導也核對一次更好。
- **M2（必改）換人、重派、收工時，還在跑的舊子代理沒有人停。** 多窗格的 `dk-spawn --resume` 與收工會關 pane，舊員工就停了。子代理模式沒有 pane，AC8（`--resume/--handoff`）、AC11（`--agent`、結波）都沒提舊子代理：它會繼續改同一個 worktree，跟新員工互相覆蓋，或在結波比對之後又寫檔。
  改寫：AC8、AC11 加「該員工已綁 id 時，先印出要領導照做的停止呼叫（帶該 id），再印新的 Agent 呼叫；結波與 `--agent` 對 state 不是 done 的員工也印（檢查：bats 比對輸出）」。用哪個工具停、停了之後還能不能續傳，request 的事實段沒有，要列進 AC15 的實測。

## 驗收標準可驗證性
AC1–AC7、AC9–AC11、AC13 寫得出過或不過。要改的：
- **M3（必改）AC8 沒定義 model 不是別名時怎麼辦。** request 事實段寫明 Agent 的 `model` 只收別名；`--model` 與角色檔 `tiers` 可以寫完整型號。照現在的 AC 會印出一個不能用的呼叫，process.md 卻已經記了 `model …`，紀錄與實際不符。
  改寫：「解析出的 model 不是 Agent 收的別名時 exit 非 0，不記 `spawn`／`model`，訊息列出可用別名（檢查：bats，`--model` 與角色檔各一條）」。
- **M4（必改）AC15 跟員工規則衝突，也沒寫怎麼跑。** PROTOCOL.md「規則」段禁止員工「使用 subagent、自行開 pane 或啟動其他 agent」，而 AC15 要 qa 起一個互動式 claude 並讓它派子代理。守規則的 qa 會停下 ESCALATE。qa 的「獨佔資源」寫 `—`，額度與終端也沒交代。
  改寫：brief 明寫這次授權 qa 起這一個 claude（僅限暫存專案、opus/low）、用什麼終端開、資料夾信任詢問怎麼過、結束後只關自己起的行程；或改由領導跑、qa 核對證據。同時寫清楚哪些證據算過：process.md 有合併結案行、每個子代理對話檔的 model 與 `model` 行一致。
- **M5（必改）AC12 的 guard 在子代理裡會少一半功能，AC 測不出來。** `dk-guard` 靠環境變數 `DK_ROOT` 讀 `DK_GUARD_DENY_RE`，靠 `DK_TASK_DIR`、`DK_AGENT` 寫 guard.log。多窗格由 pane 帶入；子代理的 hook 拿不到包裝腳本設的變數。結果是專案自訂的拒絕樣式默默失效，`dk-metrics` 的 guard 次數恆為 0（依程式與契約推論，未實測）。
  改寫：加「沒有 `DK_*` 環境變數時，`dk-guard` 從自己的路徑找到 settings.env，`DK_GUARD_DENY_RE` 照樣擋（檢查：40_guard.bats 用 `env -i` 類環境跑）；guard.log 記不到就在 AC14 的限制段寫明」。

## 檔案所有權
成員之間沒有重疊；AC1–AC15 要動的腳本都有人擁有。
- **M6（必改）`.gitignore` 沒有人擁有，`.workers/` 不進版控也沒有 AC。** 「執行檔案」契約寫 `.workers/`「不進版控」，但現在只有 `.git/info/exclude`（只在這台機器有效）擋著；`dk_commit_memory` 會 `git add` 整個任務資料夾，使用者的專案在結案前提交紀錄時，就會把提示全文與包裝腳本（含本機絕對路徑）提交進去，牴觸公開 repo 那條約束。另外本倉的 `.gitignore` 要忽略自裝產物 `.claude/agents/`，理由同已列的 `.claude/skills/`。
  改寫：`.gitignore` 劃給 backend-core；AC12 加「`install.sh` 冪等地把 `.dkbo/tasks/*/.workers/` 加進 `.gitignore`（檢查：14_install.bats 用 `git check-ignore`）」。已安裝、沒重跑 install.sh 的專案也要顧到，例如由 dk-spawn 在 `.workers/` 內放一個內容為 `*` 的 `.gitignore`。
- 獨佔資源：只有 qa 的實跑要補，已算在 M4。

## 波次切法
- **M7（必改）波 2 沒有人能修 qa 找到的程式 bug。** 波次表波 2 只有 backend-doc 與 qa，但 qa 要驗 AC1–AC15，其中 AC1–AC13 的檔屬於 backend-core 與 backend-disp。他們不在波 2，結波的所有權比對會擋下他們的修改。
  改寫：波 2 加兩列型態 `待命` 的 backend-core 與 backend-disp（「只修 qa 回報的 BUG」，plan 篇第 3 步有這個寫法）。
- **M8（必改）波 1 的端到端測試要等同波另一人的產出。** backend-disp 的 AC5（61_workers_e2e.bats）要跑過 dk-task-new、`dk-leader --run`、dk-task-close，全是 backend-core 同波才寫的；波次表只叫 backend-core 先定稿 `lib/workers.sh`。backend-disp 的完成條件是「自己的測試過」，所以它會卡著等，或拿半成品測出假紅。
  改寫（擇一，建議前者）：61_workers_e2e.bats 與 AC5 移到波 2，由一位 backend-disp 以 `實作` 做（那它就不列待命，另負責修 bug）；或留在波 1，明寫順序「backend-core 完成 AC2、AC6、AC7、AC11 後 dk-msg 通知，backend-disp 最後才寫 AC5」。
- 其他順序合理：文件放在程式之後；qa 的四項實測可先做，再交給 backend-doc。共用契約每列都有擁有者。

## Minor
1. AC6／AC9：領導本身不是 claude（`DK_LEADER_KIND="codex"`，或在 herdr 裡用 codex 開任務）時，有 `HERDR_PANE_ID` 就會通過綁定，之後拿到一個它不能執行的 Agent 呼叫。建議 `dk-task-new --workers subagents` 一併擋下或警告。
2. AC8／AC14：Agent 的 `effort` 參數要 2.1.292 以上，`CLAUDE_CODE_EFFORT_LEVEL` 會蓋過它（request 事實段）。AC14 的限制清單沒列最低版本與這個變數；建議補上，dk-spawn 看到該變數有值就警告。
3. 「全域約束」最後一點要求能力只寫有來源的。AC6 用的 `CLAUDE_CODE_SESSION_ID` 在 Bash 可讀、/clear 後會換，事實段沒有；對還在跑的子代理送 SendMessage 會怎樣也沒有。建議併進 AC15 的實測。
4. AC10 `--relay`：印出就清空，領導還沒照送就 /clear 會漏送；收件人沒綁 id 時也沒說。建議沒綁 id 的留在清單，並提示可從 messages.log 找回。
5. 「Agent 呼叫的輸出」契約：員工若照 roles／PROTOCOL 的寫法直接跑 `$DK_ROOT/bin/dk-msg`，沒有 `DK_ROLE`，會被當成領導發訊。提示已要求用包裝腳本；建議再加一條 bats 或 PROTOCOL 說明。
6. AC14：session 開始時 `.claude/agents/` 不存在就要重開（request 事實段）。剛跑完 install.sh 正好是這個情況，建議列入限制清單與 init 篇。
7. AC12：資料夾未信任時 frontmatter 的 hook 會略過、子代理照跑（request 事實段），建議列入 AC14 限制清單。
8. backend-disp 擁有 dk-metrics、backend-core 擁有 dk-status，但沒有 AC 或波次列說要改什麼。寫明，或拿掉。
9. 標頭 `結案方式：等人`，request 的「追問」段寫「授權開工（全自動）」。關卡①確認一下是不是刻意的。
10. 級別標 `大`，與會動到 dk-wave-close、dk-task-close、dk-guard、settings.env（都在 `DK_RISK_PATHS`）相符，沒問題。

## 測試
不適用：計畫審查沒有程式可測。只跑過唯讀的 `dk-brief-check`（沒有 FAIL，只有無主測試檔的 WARN），以及 grep、sed 與 `git check-ignore`。

## 結論
要改 8 處
