# subworker-qa 報告（波 2）
**AC12：跑成。** 沒有要修的程式 bug；有 4 處文件／測試要跟著實測改，另有 2 條觀察。

受測 commit 974a5f4（dkbo 0.23.0），Claude Code 2.1.358，2026-12-26。原始紀錄在 `$HOME/.dkbo-verify/evidence/`，臨時專案 `project`（真跑）、`project2`（抽驗）留著。

## 做了什麼
- 乾淨環境 `clean.sh`：拿掉 `HERDR_*`、`DK_*`、`CLAUDECODE`、`CLAUDE_CODE_SESSION_ID`，另拿掉外層 session 的連線變數與 GitHub／GCP 憑證；PATH 換成沒有 herdr 的鏡像，rm 保護留著。權限模式只用 `auto` 與 `acceptEdits`。臨時專案沒有 remote。
- 信任：`~/.claude.json` 裡臨時專案路徑本來就是已信任，我沒有改。
- 小例子 3 次、全流程 1 次（一次就成）、腳本抽驗 3 支。

## 測試
不適用: 這一波是驗收，沒有寫程式，所以沒有紅綠。整套測試照 qa.run.md 沒有重跑。

### 小例子（AC12 前置；p1、p2、p3 的 `.jsonl`）
| 問題 | 實測 |
|---|---|
| `claude -p` 會不會等背景子代理 | 會。領導結束 turn 後行程不退出，子代理做完就叫醒它續跑，全部做完才 exit 0 |
| SendMessage 收不收 agentId | 收，做完停下的也續得了，記得原本的提示 |
| TaskStop 收不收 agentId | 收：`Successfully stopped task: …`、`task_type: local_agent`。執行中的 Bash 也一起停：`echo start; sleep 25; echo end` 跑到一半停掉，再過 28 秒以上仍只有 `start` |
| 權限詢問 | `-p` 沒有人可答：`acceptEdits` 下子代理的 `bash check.sh`、`python3 -c` 直接被拒（`Permission to use Bash has been denied`），不會停著等。`auto` 下全流程沒有權限拒絕 |

所以無人值守的 `claude -p` 領導要用 `auto`；只給 `acceptEdits` 員工連測試都跑不了。互動 session 的詢問畫面這次沒測。

### AC1–AC12
| AC | 結果 | 證據（真環境：真的 claude、沒有 herdr） |
|---|---|---|
| AC1 | ✅ | `--workers foo`、設定 `bogus` 都 exit 1、任務資料夾 0；凍結 `DK_TASK_WORKERS="subagents"`、process `workers subagents`；改回設定後任務仍是 subagents（20-spot1） |
| AC2 | ✅ 部分實測 | 佇列任務明寫 subagents → exit 1（21-spot2）。「專案預設 subagents 仍用 panes」要 herdr，這次沒測，靠單元測試 |
| AC3 | ✅ | (a) 沒有定義檔、`CLAUDECODE` 沒設、假的 2.1.291 → 各 exit 1 並說怎麼補；(b) 角色是 codex、`--kind codex` → exit 1，`.panes` 0 列、沒多 spawn 行；(c) `dk-brief-review`、`dk-review` 名單含 codex → exit 1、一位都沒派；(d) `dk-brief-check` 印兩條 WARN（21-spot2） |
| AC4 | ✅ | 印的參數照抄就派得出去（真跑 3 位）；`.panes` 六欄；`CLAUDE_CODE_EFFORT_LEVEL` 有設 → 警告並記 `model-override` |
| AC5 | ✅ | qa 派工檔有「等領導續傳訊」、「送來 [DONE]」0 次；用檔裡的 export 跑 `dk-whoami` 得 `employee qa t1-qa`；真員工照檔送出 `[DONE]` |
| AC6 | ✅ | 員工互傳、state 沒 done、沒帶身分 → 各 exit 2；兩位 dev 同時交件只記一條 `dev-done`，並提醒續傳訊叫 qa；領導→員工印 `to` 與內文，沒記 id 時說明怎麼補 |
| AC7 | ✅ 部分實測 | 開波到結波走完；`dk-watch` 印「子代理模式不用守望」exit 0；主樹改檔、新增檔、開波前就髒的檔三種都列出並記 `main-drift`；`--recheck` 在名單上印續傳訊。`--recheck` 派替補、`dk-review --task`、多 repo 沒實測，靠單元測試 |
| AC8 | ✅ | session A 過 gate1、B `--run`（重跑冪等）並開波、C `dk-resume t1` 後結波與結案；結案後 `cc-*` 全清；`dk-status --json` 有 `"workers":"subagents"`。真跑也是計畫、執行兩個不同 session。`--abandon`、`merge-close` 沒實測 |
| AC9 | ✅ | 沒 herdr：警告後 exit 0；重跑冪等；`.gitignore` 只有一條；新 clone 沒有連結，重跑 install.sh 就補上（01-install、20-spot1） |
| AC10 | ✅ | hook 真的載入：帶與不帶環境變數的 `dk-pending answer 9Z` 都擋，`dk-pending list` 放行，沒帶身分的 `dk-msg` 擋。真跑的 guard.log：`2026-12-26T22:03 greet-backend dk-pending answer`（有員工名） |
| AC11 | ✅ | 跟實測對照，沒有寫錯的句子；4 處過時見「疑慮」 |
| AC12 | ✅ 跑成 | 見下 |

單元測試（只跑相關 4 檔）：
```
tests/run.sh tests/unit/25_docs_subworker.bats → ok 17、not ok 0
tests/run.sh tests/unit/40_guard.bats → ok 45、not ok 0
tests/run.sh tests/unit/47_session_hook.bats → ok 29、not ok 0
tests/run.sh tests/unit/59_workers_e2e.bats → ok 1、not ok 0
```

### AC12 真跑
```
clean.sh claude -p "$(cat full-plan.prompt)" --model opus --effort medium --permission-mode auto --output-format stream-json --verbose   → exit 0（22:01:23–22:02:40Z）
clean.sh claude -p "$(cat full-run.prompt)"  （同樣參數，新的 session）                                                       → exit 0（22:02:40–22:04:33Z）
```
- 人的決定（級別、關卡①同意、結案方式自動合併）是我事先寫在提示裡的，不是跑到一半有人答。
- 一位計畫審查、一位 backend、一位波審查；`dk-task-close --auto` 合併成 1540053。沒用 `--force`，沒改 `.dkbo/` 的程式。
- 主分支有 `greet.sh` 與 `check.sh` 的新比對；`bash check.sh` rc 0，`bash greet.sh "a b"` 印 `hello, a b`；worktree 已移除。
- 指定與實際（子代理紀錄裡每一則回應的 model／effort）：

| 員工 | process 的 model 行 | 實際 |
|---|---|---|
| greet-reviewer-p1 | opus/medium | opus、medium |
| greet-backend | sonnet/high | sonnet、high |
| greet-reviewer-a | opus/high | opus、high |

- 這個任務只有一位 dev、沒有 qa，所以「dev-done 後續傳訊叫 qa」沒有在真跑裡走到；只各別驗過提醒文字（AC6）與 SendMessage 續傳（小例子）。
- codex 角色擋下：在 `project2` 直接跑腳本驗的（AC3），沒有另開一個 `claude -p` 領導。

process.md 全文（agent-id 的值以 `<id>` 代替）：
```
2026-12-26T22:01 task-new greet
2026-12-26T22:01 workers subagents
2026-12-26T22:01 ruling: 級別定為中（人指定） — 人的原話「級別中（人指定）」 — 若錯代價：流程比需要的重或輕一些
2026-12-26T22:01 spawn greet-reviewer-p1 (claude L) isolated override-kind
2026-12-26T22:01 model - greet-reviewer-p1 review claude L opus/medium
2026-12-26T22:01 brief-review spawned greet-reviewer-p1(claude)
2026-12-26T22:01 brief-review round 1 p1
2026-12-26T22:01 agent-id greet-reviewer-p1 <id>
2026-12-26T22:02 brief-review verdict p1: 可以開工
2026-12-26T22:02 pane-close greet-reviewer-p1
2026-12-26T22:02 ruling: 併入 p1 的 Minor 兩條（guard 沒被擋時也抄輸出；AC5 補 greet.sh 不存在時回 0），空字串參數不另訂 — 需求沒提空字串，不擴張 — 若錯代價：空字串的輸出由實作者決定
2026-12-26T22:02 level 中（人指定）
2026-12-26T22:02 gate1 approved
2026-12-26T22:02 finish merge
2026-12-26T22:02 materialize repos main
2026-12-26T22:02 handoff run-leader subagents
2026-12-26T22:02 wave-open 1 repo main base 1b1e967
2026-12-26T22:02 wave-open 1 base 1b1e967 members backend(M)
2026-12-26T22:02 spawn greet-backend (claude M) override-kind
2026-12-26T22:02 model 1 greet-backend dev claude M sonnet/high
2026-12-26T22:02 agent-id greet-backend <id>
2026-12-26T22:03 dev-done wave 1 (1: backend)
2026-12-26T22:03 tier 1 small lines 12 files 2: 程式 130 行以內，沒碰到危險類別；危險類別：無
2026-12-26T22:03 spawn greet-reviewer-a (claude L) isolated override-kind override-effort high
2026-12-26T22:03 model 1 greet-reviewer-a review claude L opus/high
2026-12-26T22:03 review 1 spawned greet-reviewer-a(claude)
2026-12-26T22:03 agent-id greet-reviewer-a <id>
2026-12-26T22:04 review 1 verdict a: ok
2026-12-26T22:04 minor 1: 三個比對串在同一行，失敗時沒有訊息指出哪條錯 check.sh:5
2026-12-26T22:04 minor 1: 紅是用空的 greet.sh 取的，沒單獨證明 "a b" 比對會紅 check.sh:5
2026-12-26T22:04 minor 1: 空字串參數印 hello, world，需求未規定 greet.sh:4
2026-12-26T22:04 ruling: [自主] 三條 Minor 都不修 — 實測：審查員在暫存目錄重跑，只錯 "a b" 時 check.sh 回 1，第二條已補上證明；失敗訊息沿用原檔寫法、空字串需求未規定 — 若錯代價：測試紅時要手動查是哪一條；空字串行為要改時動一行
2026-12-26T22:04 review task skipped: 單波，波 1 審查即整枝評議
2026-12-26T22:04 review-covered 1
2026-12-26T22:04 wave-close 1 tests ok (bash check.sh) 2 agents closed
2026-12-26T22:04 wave 1 耗時 2m（dev 1m、審查 1m）
2026-12-26T22:04 commit c17a905 wave 1
2026-12-26T22:04 task-close merged 1540053
```

## 自我審查
- worktree 沒有改動；背景行程都已結束。
- 結波第一次被擋是我的假 report 證據不足，補足就過，是閘的正常行為。

## 疑慮
要改的文件（請 backend-docs）：
1. `.dkbo/SUBAGENTS.md:10`「端到端實跑：尚未驗證」→ 2026-12-26 用 2.1.358 跑成（單波、一位 dev、沒有 qa）。
2. `.dkbo/SUBAGENTS.md:88`、`:113` 的 TaskStop「未實測」→ 已實測，收 agentId，執行中的 Bash 也一起停。
3. `changes/2026-12-26-subworker.md:6`「尚未驗證」→ 同 1。
4. `tests/unit/25_docs_subworker.bats:168-172` 斷言 TaskStop 每行都要有「未實測」，改文件時要一起改，否則會紅。

建議補一句（`.dkbo/SUBAGENTS.md:95` 附近）：`claude -p` 沒有人答權限詢問，會直接拒絕；無人值守用 `auto`。

觀察（不擋交件）：
- 換 session 後還沒 `dk-resume` 就跑 `dk-wave-close`，訊息是 `not running inside herdr (HERDR_ENV!=1)`，沒提示 `dk-resume <短名>`。照契約（找不到綁定就照舊檢查 herdr）這是預期行為，但會誤導沒裝 herdr 的人。重現：`project2` 用新的 session id 跑 `dk-wave-close`。建議記 BACKLOG。
- `dkbo-worker` 的提示沒有指到派工檔時，會回「沒有派工檔」就結束，照定義檔設計。

## 複看 backend-docs 的文件修改（波 2）
- 「疑慮」4 處都改了，內容與實測相符，範圍（單波、一位 dev、沒有 qa）有寫明；`claude -p` 與 `dk-resume` 兩句也補了。改動只有它擁有的 3 檔。
- `tests/run.sh tests/unit/25_docs_subworker.bats` 重跑：19 條全 ok。
- Minor：`.dkbo/SUBAGENTS.md:96`「`acceptEdits` 下員工連 `bash` 都跑不了」寫得比實測寬。實測只有 `bash check.sh`、帶環境變數的 `dk-version`、`python3 -c` 三條被拒，沒測唯讀指令。建議改成「連 `bash check.sh` 這類跑測試的指令都被拒」。
