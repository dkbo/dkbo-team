# lightroute-backend-subs 報告（波 1）
## 做了什麼
- AC9：`dk-review`、`dk-brief-review` 收 `--model`、`--effort`，傳到 `dk-spawn`，model 行記指定值。派人之前由 `lib/review.sh` 的 `dk_review_spec_check` 對每個 kind 驗一次，有一個不合法就一位都不派、不留紀錄。`--recheck` 續看的人印警告不換，替補才用；替補的值在送續看之前就驗。
- AC10：`dk_task_env` 載入子代理任務時叫 `dk__overdue`（common.sh）→ `dk_overdue_report`、`dk_overdue_line`（workers.sh）。同一次指令靠 `DK_OVERDUE_DONE` 只印一次。
- AC11：新 hook `hooks/dk-subagent-mark`，定義檔的 `PreToolUse *` 與 `Stop` 都掛它；`dk_sub_stopped`、`dk_worker_ended`（workers.sh）。`dk_stop_old_note` 在確定已結束時不印，`dk-wave-close` 因此一行都不用改；`dk-spawn` 在改名單與快照之前先判。`install.sh` 補 chmod。
- `SUBAGENTS.md`：新增「已結束的判準」「超時提醒」「輕量雜務」三節，審查指定模型寫在「派工」，舊句子一起改。

## 測試
### 紅
實作之前跑 `tests/run.sh tests/unit/62_subagents_gap.bats`：19 條紅 18 條（唯一綠的是「壞標記不算」，函式不存在也會回非 0）
not ok 1 AC11 hook：停下留標記、再用任何工具就清掉；不輸出、exit 0
not ok 19 AC10 dk_overdue_line：剛好到上限不印、過了才印；0、空、不是數字都安靜回 0
AC9 的測試是實作之後補取紅：`git archive d918d56` 解到暫存目錄，放進新測試，跑 `tests/run.sh tests/unit/20_review.bats tests/unit/28_brief_review.bats`
not ok 28 lightroute AC9: --model／--effort 傳到派工，model 行是指定值；兩種模式都一樣（dk: unknown flag --model）
### 綠
`tests/run.sh tests/unit/{62_subagents_gap,08_wave_close,25_docs_subworker,59_workers_e2e,24_portability}.bats`
1..96，96 條 ok（62 是 19 條；其中掃新 hook 的 shellcheck 那一段 skip）
`tests/run.sh tests/unit/{20_review,28_brief_review,14_install}.bats`
1..133，132 條 ok；紅的 1 條在 14_install（見下），改好後單跑 14_install：1..30，30 條 ok
`tests/run.sh tests/unit/37_shellcheck.bats`
沒有紅，但要 shellcheck 的 3 條 skip（這台沒裝）
另外跑了會用到共用函式庫的 `{07_spawn,06_msg,01_common,10_resume}`：1..218，217 條 ok；紅的 1 條是 07_spawn 的「--model 只換模型」，那時 misc 正在改角色檔與這條測試，之後重跑 07_spawn 72 條全 ok
14_install 那條紅的根因：測試把定義檔的所有 command 抓出來串著跑，以前只有 guard 一條，多了新 hook 之後 exit code 變成最後一條的。改成只取 dk-guard 那條，斷言沒放寬
整套沒跑（照全域約束）
第二輪（補實測結果）：`tests/run.sh tests/unit/25_docs_subworker.bats tests/unit/62_subagents_gap.bats` → 1..40，40 條 ok。
第三輪（shellcheck）：`shellcheck -f gcc .dkbo/bin/* .dkbo/lib/*.sh .dkbo/install.sh .dkbo/hooks/dk-subagent-mark`
改之前 common.sh 148（SC2119）、202（SC2120）；改之後整條指令零輸出。根因：common.sh 裡第一次出現不帶參數的 `dk_settings` 呼叫。移到 workers.sh 的 `dk_overdue_report` 裡叫，`dk_settings` 沒動
`tests/run.sh tests/unit/62_subagents_gap.bats` → 1..19，19 條 ok，沒有 skip（含掃新 hook）
第四輪（reviewer-b Minor 1）：先加兩條測試再改，`tests/run.sh tests/unit/62_subagents_gap.bats`
紅：not ok 12「還沒交件時領導又傳話…」、not ok 13「重派的那位還沒交件時領導又傳話…」，都是 said_stop 失敗（沒叫人先停）
綠：`tests/run.sh tests/unit/62_subagents_gap.bats tests/unit/25_docs_subworker.bats` → 1..42，42 條 ok；`shellcheck -f gcc .dkbo/lib/workers.sh .dkbo/bin/dk-spawn` 零輸出。其他測試檔這輪沒重跑
第五輪（reviewer-a Important 1）：62 先加三條多 repo 測試再改
紅：not ok 22（--light 照樣派出）、not ok 23（--code --repo 收尾跑了本機那條，證實舊洞也在）、not ok 24（舊的 DK_TEST_CMD_* 沒清）
綠：`tests/run.sh tests/unit/<檔>` 逐檔跑：62 24 條、11_chore 103、52_settings_local 6、33_repos 25、49_multirepo_close 33、25_docs_wsrepo 19，全 ok；`shellcheck -f gcc .dkbo/bin/* .dkbo/lib/*.sh` 零輸出
## 自我審查
- 官方文件寫明 `background_tasks`、`session_crons` 是整個 session 的，不是那位子代理的。所以只忽略 type 是 `subagent` 的，其他任何一項都不留標記。代價：領導自己開著背景指令時，會照舊被要求先停人。
- 「已交件」比 AC 字面多要求一件：領導最後一次傳話（含 DECISION、ANSWER）之後他回過 `[DONE]`／`[FIXED]`。只看 `.redispatch` 快照會漏掉 `[DECISION]`。
- 超時的「審查類」只算 reviewer（同 `dk-watch` 的認法）；qa 用 `DK_WAVE_TIMEOUT_MIN`。顧問與沒被指派過的待命成員不提醒。
- `dk-process` 平常不載入任務，所以不提醒（照 AC10「會載入任務的」）。
- AC9 驗的是「實際會派的名單」：已熔斷而跳過的 kind 不驗。
- `25_docs_subworker.bats` 有一條期望字串跟著 misc 改過的 CLOUD.md 換：「可以不裝 herdr」→「不用裝 herdr」，意思沒變。
- reviewer-b Minor 1 根因：`dk_worker_ended` 只看「最後一次傳話之後有沒有 [DONE]」，沒看傳話當下他是不是還有一件沒交，於是把第一件的 [DONE] 算成第二件的。「標記要比傳話新」關不掉：他是傳話之後才停下，標記本來就比較新。改成這一任期間只要在他還沒交件時傳過話，就一直當還在跑，重派才重算；`dk-spawn` 派人時把 messages.log 當下的行數記在 `.blocked/<agent>.since`，前一位的來往不算。代價：員工中途問過問題、領導回答過的，之後會多叫人停一次。
- reviewer-a Important 1 根因：`dk_settings` 只重設列得出名字的鍵，`DK_TEST_CMD_<名>` 是動態鍵不在內。同一支腳本先跑過一次不帶旗標的，本機那條就已載入並 export；之後 `--project-tests` 只是不再讀，舊值還在。改成帶 `--project-tests` 時先 unset 所有 `DK_TEST_CMD_*` 再載，不帶旗標的行為沒變。
- `DK_SETUP_CMD_*` 沒動：既有程式與註解的 `--project-tests` 只排除測試指令，依賴鉤子本來就准用本機那條（單 repo 的 `DK_SETUP_CMD` 也一樣），所以不是同一個問題。
## 疑慮
- shellcheck 後來裝上，已驗到零警告（見「測試」第三輪）。新 hook 不在 CI 的 shellcheck 清單裡，CI 只會經由 62 掃到它。
- AC11 的 Agent 工具實測由領導做完（2026-12-27，2.1.358），結果照領導給的寫進 SUBAGENTS.md。沒實測到的只剩「自己開著背景指令就停下」。
- 改過定義檔，要開新 session 才確定載入。
- 輕量雜務的 `dk_light_stopped`（lib/light.sh，不是我的檔）自己判交件，沒有用 `dk_worker_ended`；同一種空窗在那邊有沒有，我沒驗。
- 沿伸：合併前跑的依賴鉤子可以來自 `settings.local.env`（單、多 repo 都是，原本就這樣）。要不要也只認專案那份是規則問題，我沒改。
