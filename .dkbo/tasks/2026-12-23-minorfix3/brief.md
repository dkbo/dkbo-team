# BACKLOG 小修第三批
來源：人的口頭需求   需求原文：request.md
分支：dk/minorfix3   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併並關 tab   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
修掉 request.md 列的五條已知小問題：`dk-metrics` 一個比對沒錨緊、`dk-watch` 審批自解重複記行、結案方式的解析寫了兩份、計畫複看的替補拿到錯的報告路徑、herdr 還原的員工 pane 沒有環境變數卻沒人發現。
不做：自動重派或自動修復還原的 pane（只提示）、放寬自動合併的條件、改任何 process 行格式、push、升版。

## 全域約束
bash 3.2+，不得使用 bash 4 語法；`flock` 是軟依賴，缺了要照舊能跑；不新增依賴、bin、skill、settings 鍵、環境變數、`.task.env` 鍵
shellcheck 0.12.0 零警告（`37_shellcheck.bats` 守，本機已裝）；不得寫「管線接 `grep -q`」
既有測試語意不變：不刪、不放寬，只允許新增斷言或隨行為改期望值；否定斷言用 refute_grep 或 refute，不得寫 `! cmd`；`dk-resume` 的輸出 ≤150 行上限照舊
process.md、messages.log 的行格式一個都不改；使用者看得到的既有訊息逐字不變，除非 AC 明寫
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-23-minorfix3.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本與文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`；測試只用 `tests/stub` 的假 herdr，不碰真 herdr（AC5 指定的那一個唯讀查詢除外）
這台機器只有 1 核，完整測試一次要十幾分鐘：過程只跑相關測試檔，完整測試只在交件前跑一次

## 驗收標準
- [ ] AC1 （錨緊）`dk-metrics` 的 `testred` 第一個樣式改成 `tests failed` 之後要接空白與左括號，repo 名以 `failed` 開頭而全綠的多 repo 結波行不再判成紅。`41_metrics` 補一條（例：`wave-close 1 tests failedjobs ok (t.sh) api ok (t.sh) 2 agents closed`），既有測試紅的各條照過
- [ ] AC2 （自解不重複記）`dk-watch` 的 `task_block_clear`：輪詢與訂閱兩個行程同時對同一個標記執行時，`block self-cleared` 只記一行、標記只清一次；沒有 `flock` 時照舊能清標記、記一行。做法須保證「判斷、認領、記行」只有一方成立（用 `mv` 原子認領到自己專屬的暫存名，不靠 `flock`）；認領後不得把通知過的標記誤記成自解，與 `handle_block` 的 `echo notified >>` 交錯時也不得留下首行是 `notified` 的標記。`09_watch` 或 `26_watch_events` 補可重複重現的並行測試：用 PATH 裡的替身指令（例如會 sleep 的 `rm`／`mv`）把「記行到清標記」的窗口撐開，讓舊碼必紅，不靠迴圈碰運氣；雜務那條路（`tick` 裡寫 messages.log 的）若有同樣的雙寫者就一起修，只有單一寫者就在 report 寫明
- [ ] AC3 （結案方式收成一份）`lib/brief.sh` 新增 `dk_brief_finish <BRIEF>`：印標頭「結案方式：」的值（取法與現在完全相同：第一個 `## ` 之前、冒號後到三個連續空白或行尾、去頭尾空白），沒有那一行時印空並回非零，有那一行但值是空的時印空並回 0。`dk-brief-check` 與 `dk-task-new --gate1` 都改用它，各自的合法值判斷、訊息、沒有那行時視為等人的行為都不變；互相提醒「改這裡要一起改」的註解刪掉。`15_brief_lib` 補單元測試（三個合法值、帶行尾說明、沒有那行、空值、那行在第一個 `## ` 之後）
- [ ] AC4 （複看替補的報告路徑）`dk-brief-review --recheck` 在第 N 輪（N≥2）派的替補，以及第 N 輪的輪內補派，`dk-spawn` 首段提示裡的報告檔路徑要等於 `dk_brief_report` 對該輪給的 `.r<N>.report.md`，與切片一致；第 1 輪與波審查、一般員工的首段提示逐字不變。做法：`dk-spawn` 新增 `--report <絕對路徑>`（路徑須在 `<任務資料夾>/state/` 底下，否則 die），由 `dk_review_spawn` 傳入（它一次派多位，傳的是輪次 N，逐位用 `dk_brief_report` 取路徑；空值就不帶 `--report`）；新參數加在既有參數之後，既有呼叫不受影響。既有 `spawn …` 與 `model …` 行不變（`--report` 不寫進 notes）。`.dkbo/templates/brief-reviewer-recheck.md` 那句「不是第 1 輪那份、也不是首段提示裡的路徑」改成對續看與替補都成立的說法（以這裡的路徑為準，每一輪各寫一份、不覆寫上一輪的），`28_brief_review` 斷言切片不再含「也不是首段提示裡的路徑」。`28_brief_review` 與 `07_spawn` 補測試
- [ ] AC5 （還原的 pane 看得出來）`dk-resume` 的「## 在線員工」段之後，對 `.panes` 裡每一位員工用 `herdr pane process-info --pane <pane>` 取 `shell_pid`，讀 `/proc/<shell_pid>/environ`：讀得到而沒有 `DK_AGENT=` → 印一行 `⚠ <agent>：pane 沒有 DK_AGENT 環境變數（多半是 herdr 重啟後還原的），dk-msg 與 guard 都不會動 —— <怎麼重派>`。`dk-spawn --resume` 不會沿用原本的派工參數，所以「怎麼重派」分三種：①reviewer 以外的員工：`dk-spawn <角色> [<別名>] --resume --kind <k> --tier <T> --model <m> --effort <e>`，後四個取自 process.md 該 agent 最後一條 `model` 行（一律全帶，照貼即得同一組合），角色取自 `roles/` 裡存在的最長相符名；沒有 `model` 行（舊任務）就只印到 `--resume`，行尾加 `（原本帶過 --kind／--tier 等參數的要一起補）`；②計畫審查的 reviewer（別名 `p<數字>`）：`先 dk-wave-close --agent <agent>，再 dk-brief-review 補派（該輪已裁定則 --recheck）`；③其他 reviewer：`先 dk-wave-close --agent <agent>，再 dk-review <波號> 補派`（沒有開著的波就寫 `dk-review --task`）。檢查在 render 之前只做一次，結果放變數，不隨 render 重跑。任何一步拿不到（herdr 失敗、沒有 `/proc`、讀不到檔、沒有 pid）就不印、不報錯、不影響退出碼。`dk-resume` 仍是唯讀。先在真環境唯讀確認前提：成員在自己的 pane 跑一次 `process-info`，看自己的 `shell_pid` 的 environ 有 `DK_AGENT=`，結果寫進 report；前提不成立就改用成立的行程並 `[ESCALATE]` 說明。`10_resume` 補：有 `DK_AGENT`、沒有、查不到三種，沒有的那種涵蓋 dev（有與沒有 `model` 行）、計畫 reviewer、波 reviewer，且 reviewer 那兩種不含 `dk-spawn reviewer`（`/proc` 的路徑在測試裡用真的背景行程造，不新增環境變數開關）；`tests/stub/herdr` 需要支援這個子指令就補上。`.dkbo/README.md` 的疑難排解補一列。report 疑慮段註明限制：靠 `.panes` 記的 pane id，還原後 id 若變了就查不到、不會印
- [ ] AC6 `.dkbo/tasks/BACKLOG.md` 刪掉 request.md 貼的四列（minorfix 那條不在 BACKLOG），其他列一字不動；`changes/2026-12-23-minorfix3.md` 照 `changes/README.md` 的格式寫 `fix(…)`、`refactor(…)` 或 `docs(…)`、`test:` 條目與一條 `- 測試：+<M>（…）` 實際值
- [ ] AC7 `tests/run.sh` 全綠且 `37_shellcheck` 沒有 skip；report「## 測試」附 AC1–AC5 新測試對舊碼的紅與改後的綠；舊碼本來就綠的防退化斷言註明即可，不要求紅

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | .dkbo/bin/dk-metrics, .dkbo/bin/dk-watch, .dkbo/bin/dk-brief-check, .dkbo/bin/dk-task-new, .dkbo/bin/dk-brief-review, .dkbo/bin/dk-spawn, .dkbo/bin/dk-resume, .dkbo/lib/brief.sh, .dkbo/lib/review.sh, .dkbo/README.md, .dkbo/templates/brief-reviewer-recheck.md, tests/stub/herdr, tests/stub/responses/**, tests/unit/05_task_new.bats, tests/unit/07_spawn.bats, tests/unit/09_watch.bats, tests/unit/10_resume.bats, tests/unit/15_brief_lib.bats, tests/unit/16_brief_check.bats, tests/unit/26_watch_events.bats, tests/unit/28_brief_review.bats, tests/unit/41_metrics.bats, .dkbo/tasks/BACKLOG.md, changes/2026-12-23-minorfix3.md | .dkbo/**, changes/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | 五條小修與對應測試、文件、BACKLOG、小檔（AC1–AC7） | M | AC1–AC7 過 | 預設 |
