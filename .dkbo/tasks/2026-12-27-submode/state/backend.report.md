# submode-backend 報告（波 1）
## 做了什麼
AC1–AC8 與對應 bats。panes 路徑只多 `.task.env` 的 `DK_STAFF` 鍵。
- 新檔：`bin/dk-sub`（id／done）、`lib/submode.sh`（主樹快照）、`lib/state.sh`（從 dk-msg 搬出的 state 格式檢查）、`tests/unit/58_submode.bats`（15 條）。
- `lib/common.sh`：子代理判斷、綁定（`.sessions/subagent`）、`dk_require_herdr_task`、kind 檢查、讀 `.task.env` 前 unset `DK_STAFF`。
- dk-task-new／leader／spawn／msg／wave-open／wave-close／task-close／resume／watch／review／brief-review／brief-check 加子代理分支；`settings.env` 加 `DK_STAFF_MODE="panes"`。
- `tests/unit/23_leader_kind.bats`：settings.env 鍵數 20 改 21。
## 波 1 審查退回（[BUG]）
根因與修法：
1. `dk-sub done` 只看 `status: done`，沒有比對任何快照。現在比 `.blocked/<agent>.spawn`（dk-spawn 寫；子代理分支的 [TASK]／[BUG] 重寫），沒變就拒。
2. dev-done 只被 wave-open／spawn 作廢，退回不作廢舊 sub-done。dk-msg 對 dev 的 [TASK]／[BUG] 記 `reassign <agent>`，dk-sub 視為作廢。
3. `--run` 用「.repos 在」當已完成，但 .repos 在切 worktree 之前就寫了。改成 DK_WORKTREE、DK_BASE 都有才算；否則照 .repos 接上（補切、切回分支、重跑鉤子）。
4. 派工單那句固定寫死，沒分就地做。DK_WORKTREE＝專案根時換一句。
5. kind 檢查只在 dk-spawn 看當下那一位。dk-wave-open（寫東西前）與 dk-brief-check 檢查本波全員角色檔。
Minor：pm（worktree:false）記 tab 0；「只一個」檢查加 flock（`.sessions/subagent.lock`）；子代理 [BUG] 也印 rework 提示；非 claude 錯誤訊息改寫。
我改了一條自己先前的測試：AC4 那條在 `dk-brief-review` 前把 qa 角色檔改回 claude（新的 brief-check 會先擋）。
限制：沒有 flock 的機器不上鎖；worktree 檢出到一半被砍掉的狀況不自動修（git 失敗時印指令）；員工重交時 state 內容一字不差會被拒。

## 測試
### 紅
指令：`git archive 04a619a` 解到 scratchpad，放入新測試檔後 `tests/run.sh tests/unit/58_submode.bats`
輸出：`not ok 4 AC2 沒有 herdr 走完整串 … dk: not running inside herdr (HERDR_ENV!=1)`；12 條印出的結果裡除第 3 條（舊任務行為，本來就該過）全部 not ok（輸出只取前 60 行，13–15 未列）。
### 綠
指令：`tests/run.sh tests/unit/58_submode.bats`
輸出：`ok 1` … `ok 15`，全部通過。
相關檔指令：`tests/run.sh tests/unit/{00,01,04,05,06,07,08,09,10,12,13,14,16,18,20,23,24,27,28,29,30,33,34,35,36_process,36_fixture,44,46,49,52,55}*.bats`（實際逐檔列名）
輸出：1056 條中 4 條 not ok：364、366、527、745。745 是鍵數斷言，改成 21 後 23_leader_kind.bats 重跑通過。
- 364、366（09／26 的 dk-watch 中文截斷）：在 04a619a 上同樣 not ok。
- 527（12_task_close「沒有 flock」，exit 127）：在 04a619a 上同樣 not ok。
指令（返修紅，修之前的工作樹）：`tests/run.sh tests/unit/58_submode.bats -f 返修`
輸出：`not ok 1 返修1 …` 到 `not ok 7 返修 minor：「只一個子代理任務」在鎖內檢查`，7 條全紅。
指令（返修綠）：`tests/run.sh tests/unit/58_submode.bats`
輸出：`1..22`，全部 ok。
指令：`tests/run.sh tests/unit/{01,04,05,06,07,10,13,15,16,18,20,23,27,28,29,30,33,44,49,58,32,45,56_deliver}… tests/unit/25_docs_*.bats`
輸出：`1..974`，973 ok；`not ok 693 AC1: pushurl 是同一個倉的另一種寫法`（45_ship，git proxy 403；04a619a 上同樣紅，baseline-red.txt 也有）。
## 自我審查
- 主樹快照只看主 repo（brief 寫「主樹」）；多 repo 的其他 repo 主工作樹不比，`.gitignore` 掉的檔也看不到。
- `DK_STAFF` 用附加寫入 `.task.env`（同 `DK_QUEUED`），沒改範本。
- `DK_STAFF_MODE` 沒有開放 `settings.local.env` 覆蓋。
- 子代理任務重複 `dk-spawn` 同一人且沒帶 `--resume` 會被拒（panes 由 herdr 擋）。
## 疑慮
- shellcheck 本機沒裝，沒跑。
- 全套我沒跑（依派工指示）。
- 364、366、527 對應起點清單 `baseline-red.txt` 的 394、396、660；沒有清單外的紅燈（限本次跑的檔）。
- 文件（AC9）、changes、實跑（AC10）不在本波。

## 波 2（文件）
## 做了什麼
AC9：README.md／README.en.md／.dkbo/README.md 加「員工怎麼派」（Staffing）節（怎麼選、差別、限制、官方文件出處），兩份 README 指令表加 `dk-sub`、設定鍵清單加 `DK_STAFF_MODE`；run 篇加「子代理模式」六步與第 0 步例外；plan、init、LEADER、PROTOCOL 補派法；`changes/2026-12-27-submode.md`；新檔 `59_submode_docs.bats`（7 條）。
官方文件我實際抓了 sub-agents 頁核對（三層、SendMessage 續傳、權限詢問、cwd、/clear 未載明、逐次 effort 需 v2.1.292 起）。版號只寫進 init 篇，README 不寫（21_version 會把它當 dkbo 版號）。
## 測試
### 紅
指令：改任何文件前 `tests/run.sh tests/unit/59_submode_docs.bats`
輸出：`1..7`，7 條全 not ok（例：`缺 DK_STAFF_MODE`、`缺 dk-leader <short> --run`、`缺 feat(`）。
### 綠
指令：`tests/run.sh tests/unit/59_submode_docs.bats tests/unit/25_docs_*.bats tests/unit/04_docs.bats tests/unit/21_version.bats tests/unit/42_changelog_release.bats tests/unit/55_slim_records.bats`
輸出：`1..207`，207 ok、0 not ok，exit 0。
## 自我審查
- `install.sh` 仍要求本機有 herdr，所以文件寫「跑任務不呼叫 herdr、安裝仍檢查」，沒寫成完全不需要 herdr。
- run 篇的子代理步驟照腳本輸出寫，沒有實跑驗證（AC10 不在本波）。
## 疑慮
- 全套與 shellcheck 沒跑（依派工）。

## 波 2 返修（reviewer-c）
## 做了什麼
根因：(1) 只看了腳本執行路徑，沒把 `install.sh` 的 herdr 檢查算進「怎麼選」；(2) 返工回覆 `[FIXED]` 沒寫進子代理的三處回覆清單。
- README 兩份與 .dkbo/README.md：寫明安裝仍要裝好 herdr（不必在 pane 內跑）、改「怎麼選」、前置需求註明只限 panes、dk-pending／dk-ship 通知沒有 herdr 時不推。install.sh 沒改。
- run 篇、PROTOCOL、`lib/prompt.sh` 派工單那一句補 `[FIXED]`；run 篇補 qa 重驗。plan 篇補 reviewer 只有 claude、1 位起。
## 測試
### 紅
指令：修文件前的工作樹複本放入新版 59 bats，跑 `tests/run.sh tests/unit/59_submode_docs.bats`
輸出：`not ok 7 …安裝仍要 herdr…`、`not ok 8 …[FIXED]…`、`not ok 9`（測試條數 +31）。
### 綠
指令：`tests/run.sh tests/unit/59_submode_docs.bats tests/unit/25_docs_*.bats tests/unit/04_docs.bats tests/unit/58_submode.bats tests/unit/21_version.bats`
輸出：`1..203`，203 ok，exit 0。
