# workers-qa 報告（波 2）
## 做了什麼
### 逐條判定
「手動」＝在 scratchpad 新專案（e1dffd7 的 `.dkbo/`、無 herdr）直接跑指令看輸出；波 2 的產品腳本與 e1dffd7 相同。

| AC | 判定 | 證據 |
|---|---|---|
| AC1 | ✅ | 59 檔兩條；手動：設定 `foo` → exit 1、印出值、沒建任務 |
| AC2 | ✅ | 59 檔；手動：`.task.env` 與 process.md 的 `workers subagents` |
| AC3 | ✅ | 59 檔三條；手動：改設定加環境變數後仍是子代理模式，既有任務給 `--workers`（含 `--gate1`）被拒 |
| AC4 | ✅ | 59 檔一條（沒有手動跑） |
| AC5 | ✅ | 61 檔 1/1；AC15 實跑也走完（單波，整枝評議照規則略過，那一步只有 bats 證據） |
| AC6 | ✅ | 59 檔；手動：換 id 後不帶短名 exit 1，帶短名成功，之後不帶也成功；真 `/clear` 後 session id 確實會變 |
| AC7 | ✅ | 59 檔（冪等、失敗還原、中斷重做）；AC15 實跑 |
| AC8 | ✅ | 60 檔；手動：別名擋下、effort 警告、`--bind`、`--resume` 先印 TaskStop |
| AC9 | ✅ | 59、60 檔各來源；手動：`--kind codex` 與設定的 `DK_LEADER_KIND` |
| AC10 | ✅ | 60 檔；手動：沒綁 id 擋下、待轉與 `--relay`、沒綁的留在清單 |
| AC11 | ✅ | 59、60 檔；手動：`dk-watch --ensure`、`dk-resume` 看板；實跑結案後沒有 `.workers` |
| AC12 | ✅ | 59、60 檔；手動：`env -i` 跑 guard 擋 push 與自訂樣式、`git check-ignore`；真子代理內 guard 有擋 |
| AC13 | ✅ | 60 檔兩條（沒有手動跑） |
| AC14 | ✅ | 25_docs_workers 8/8；逐段讀過 diff，AC14 列的項目都有寫，實測與本報告一致，沒測的標了「未驗證」；CLI 範例與手動探測的輸出相符 |
| AC15 | ✅ | 下面；巢狀的預設行為與權限詢問未測 |
| AC16 | ✅（整套是波 1 版） | 引用領導的整套結果，差集見「測試」；波 2 只改文件與測試，另跑 38 個相關檔沒有新紅。波 2 的最終整套由領導結波時跑 |


### AC15 實跑（2026-12-27，Claude Code 2.1.358）
- 環境：scratchpad 下全新 git 專案，裝 wave 1 提交 e1dffd7 的 `.dkbo/`；互動式 claude（opus/low、auto）啟動前拿掉所有 `HERDR_*`、`DK_*`，PATH 找不到 herdr。
- 任務 greet：1 波、backend＋qa、計畫審查 1 輪、波審查 1 位，跑到 `task-close merged`，主分支 `test.sh` exit 0。
- 領導由 qa 用一段提示起頭，關卡①與自動合併的同意寫在提示裡。
- 四個子代理的對話檔與 process.md 對照：

| 員工 | process.md `model` 行 | 對話檔 model／effort | agentType |
|---|---|---|---|
| greet-reviewer-p1 | opus/medium | claude-opus-5-6／low | dkbo-worker |
| greet-backend | opus/low | claude-opus-5-6／low | dkbo-worker |
| greet-qa | opus/low | claude-opus-5-6／low | dkbo-worker |
| greet-reviewer-a | opus/low | claude-opus-5-6／low | dkbo-worker |

reviewer-p1 的 effort 不一致：`dk-brief-review` 沒有 `--effort`，領導依「一律 low」手動改了呼叫，並記了 ruling。

process.md（節錄，略去 ruling 與 tier 行）：
```
2026-12-27T10:35 task-new greet
2026-12-27T10:35 workers subagents
2026-12-27T10:36 spawn greet-reviewer-p1 (claude L) isolated override-kind
2026-12-27T10:36 model - greet-reviewer-p1 review claude L opus/medium
2026-12-27T10:36 brief-review verdict p1: 可以開工
2026-12-27T10:36 gate1 approved
2026-12-27T10:36 handoff run-leader subagents
2026-12-27T10:36 wave-open 1 base 50da0b6 members backend(S) qa(S)
2026-12-27T10:36 model 1 greet-backend dev claude S opus/low
2026-12-27T10:37 model 1 greet-qa review claude S opus/low
2026-12-27T10:37 dev-done wave 1 (1: backend)
2026-12-27T10:37 model 1 greet-reviewer-a review claude L opus/low
2026-12-27T10:38 review 1 verdict a: ok
2026-12-27T10:38 wave-close 1 tests ok (bash test.sh) 3 agents closed
2026-12-27T10:38 commit 6dadaf6 wave 1
2026-12-27T10:38 task-close merged 3b0d7d6
```

### AC15 各項實測
| 項目 | 結果 |
|---|---|
| 再開子代理（general-purpose、dkbo-worker） | 兩者都說自己沒有 Agent 工具（沒有實際呼叫）。**本機環境設了 `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1`**，所以這只證明該變數有效；一般預設能不能巢狀、dkbo-worker 的 `disallowedTools` 單獨有沒有效，都**未驗證** |
| 完成後 SendMessage | 可以續傳，記得先前內容 |
| 對還在跑的子代理 SendMessage | 可以；排隊，在它下一個工具回合送達 |
| 用 agent id TaskStop | 可以，回 `Successfully stopped task` |
| 停了之後 SendMessage | 可以續傳，記得先前內容 |
| `/clear` 後 `CLAUDE_CODE_SESSION_ID` | 會變 |
| `/clear` 後舊 agent id | 續不了：`No transcript found for agent ID`（完成的、停掉過的各試一個） |
| dk-guard 在子代理內 | dkbo-worker 的 `git stash push` 被 `dkbo guard:` 擋下；general-purpose 沒擋；沒有產生 guard.log |
| 權限詢問 | **沒測**：只獲准用 auto 模式起 claude，過程沒有出現詢問 |
| 信任詢問 | 游標預設在「No, exit」，直接按 Enter 會離開；要先按 Down |
| Agent 的 `run_in_background` | `/clear` 後那次領導說工具沒有這個欄位，沒傳也照樣背景執行 |

### 實跑觀察（未判定）
- backend 給 qa 的 `[DONE]` 進了待轉，領導沒跑 `dk-msg --relay`，結波時才提示並清掉。當時裝的是波 1 版本，還沒有 `skills/run/subagents.md`。
## 測試
`tests/run.sh tests/unit/<檔>.bats`：59_workers_core 37/37、60_workers_disp 30/30、61_workers_e2e 1/1，都 exit 0。
波 2 改完文件後：25_docs_workers 8/8、21_version 6/6、04_docs 10/10、25_docs_policy 28/28；另 34 檔（其餘 25_docs_*、提到這些文件的測試、37_shellcheck）705 過、2 紅，兩條都在起點清單（09_watch 的「AC18: 中文命中行」「AC5: 三個上限」）。

AC16 紅測試清單（領導跑的整套；起點 04a619a 9 條，波 1 結波時分支 8 條）：
- AC18: 中文命中行（>160 bytes）截斷不切半個字元，hit: 與訊息皆合法 UTF-8
- AC1: pushurl 是同一個倉的另一種寫法（https、ssh、scp）→ 放行
- AC5: HUP 只寫 signal 行，行程照跑（nohup 語意）
- AC5: 三個上限——hit: 最多 5 行、每行截 160 字、[LIMIT] 訊息 ≤200 字
- dk-task-close 兩條都收，訂閱器不會變成沒人管的常駐行程
- dk-task-close 刪 worktree 前收掉綁在它上面的 listen 行程
- dk-wave-close 收掉綁在本任務 worktree 上的 listen 行程並記 reap；主樹的不動
- dk-wave-open 收掉綁在本專案已刪除 worktree 上的孤兒（明文路徑與 scratchpad 編碼兩種），現存 worktree 的不動
- queue AC3: 沒有 flock → stderr 警告、記 merge-lock unavailable、照舊合併

分支有、起點沒有：0 條。起點有、分支沒有：AC5: HUP 只寫 signal 行，行程照跑（nohup 語意）（產品沒有針對它修，當成不穩定的測試）。

既有測試只改了 23_leader_kind 的鍵數（20→21）與 helpers.bash；禁改檔對 04a619a 沒有差異。
互動式實跑：`claude --model opus --effort low --permission-mode auto` → task-close merged；合併後 `bash test.sh` exit 0。
## 自我審查
- 沒改 worktree 任何檔；探測都在 scratchpad。自己開的 tab 已關。
- AC15 實跑用的是波 1 版 `.dkbo/`，波 2 沒改產品腳本；新的 `skills/run/subagents.md` 沒有再用真的領導跑過。
- AC4、AC13 只有 bats 證據。
## 疑慮
Minor，不擋結波：
- `.dkbo/skills/run/subagents.md`：實測有一次 Agent 工具沒有 `run_in_background` 欄位（不傳也在背景跑），文件只說逐欄照抄，可補一句「沒有這個欄位就略過」。
- `dk-brief-review` 沒有 `--effort`，要指定 effort 只能改角色檔檔位；領導手改呼叫會讓 process.md 與實際不符（實跑就發生了）。
- `.dkbo/PROJECT.md` 的測試清單漏了 61_workers_e2e。
未測：預設環境的巢狀、權限詢問（領導裁示寫未驗證）。
