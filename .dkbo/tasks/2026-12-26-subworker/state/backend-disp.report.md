# backend-disp 報告（波 1）
## 做了什麼
- AC3(b)(c)：`dk-spawn` 擋非 claude 的角色與 `--kind`；`dk-review`、`dk-brief-review`（含 `--recheck --kinds`）名單有非 claude 就整張擋下，一位都不派。
- AC4、AC5：`dk-spawn` 子代理模式寫派工檔 `briefs/<state 名>.dispatch.md`、名單列、spawn／model 行與快照，stderr 印 Agent 工具參數。首段提示與派工檔共用 `lib/prompt.sh` 的 `dk__prompt_parts`。已在名單上的人沒加 `--resume`／`--handoff` 就擋，不會多一列。
- AC6：`dk-msg` 子代理路徑。dev 交齊的判定從 `dk-watch` 搬到新檔 `lib/workers.sh` 的 `dk_dev_done_note`，兩種模式共用一份；子代理模式另上鎖，並把「波次表有、還沒派」的 dev 算成沒交。
- AC7：`dk-wave-open`、`dk-wave-close`、`dk-watch`；主樹髒檔快照存 `.blocked/wave-N.main`，結波時警告，並記 `main-drift N: …`。
- AC10：`dk-guard` 從 CLAUDE_PROJECT_DIR、綁定檔與 agent-id 行找回專案、任務與員工名。
- 契約的補充（形狀沒變）：`dk_agent_id_stale` 分辨最後一條 agent-id 是不是重派前的；這時 `dk-msg` 不印舊 id。
## 測試
### 紅
    tests/run.sh tests/unit/07_spawn.bats -f subworker
    not ok 1–7；訊息「dk: not running inside herdr (HERDR_ENV!=1)」
    tests/run.sh tests/unit/06_msg.bats -f subworker
    not ok 1–9（第 10 條是「雜務照舊要 herdr」的對照，本來就綠）
    tests/run.sh tests/unit/09_watch.bats -f subworker
    not ok 1
    tests/run.sh tests/unit/{08_wave_close,18_wave_open,20_review,28_brief_review}.bats -f subworker（四檔分開跑）
    not ok 4／2／2／2 條，全紅
    tests/run.sh tests/unit/40_guard.bats
    not ok 35、36（37、38 是失敗放行與雜務的對照，本來就綠）
    [BUG] 41_metrics（backend-flow 回報）：
    tests/run.sh tests/unit/41_metrics.bats
    not ok 2、3、4、5 …；`metrics highfix; [ "$status" -eq 0 ]' failed
### 綠
    LC_ALL=C.UTF-8 tests/run.sh --changed origin/beta（--shard 1/4 到 4/4 同時跑）
    2004/2053 ok，49 條紅：41_metrics 42 條（跑的是修好前的版本）、12「沒有 flock」、45 pushurl、26「兩條都收」、39_procs 三條、21_version 一條
    補修 review.sh 與 dk-wave-open 之後，重跑所有提到 review.sh、dk-wave-open、dk-metrics、dk-review、dk-brief-review 的測試檔：
    872/875 ok，41_metrics 全綠；紅的只有 39_procs 三條
    tests/run.sh tests/unit/21_version.bats（backend-docs 修好後）
    6/6 ok
    補修 fix1（dk-wave-open 的 SC2013，改成 while read）之後：
    PATH="$PATH:<shellcheck 0.12.0 的 bin>" tests/run.sh tests/unit/37_shellcheck.bats
    8/8 ok，沒有 skip，零警告
    tests/run.sh tests/unit/18_wave_open.bats
    28/28 ok
## 自我審查
- 多窗格：既有測試的斷言沒改；首段提示的內容逐字不變。
- 08 的一條新測試原本在波中改主樹的 settings.env，被主樹警告正確抓到，改成開波前就寫好。
- 41_metrics 根因：`lib/review.sh` 用 `$DK_ROOT/lib` 載 workers.sh，而 `dk-metrics` 會帶別的專案的 DK_ROOT 進來，那裡沒有 lib/。改成從 review.sh 自己的目錄載。
- 26_watch_events「dk-task-close 兩條都收」：排除是這次改壞的。負載高時單獨跑，base 0/6、現在 0/6 都紅；測試等行程結束的迴圈沒有 sleep，像是時序問題，沒有再深究。
- 39_procs 三條「收掉綁在…」：base 同樣紅，屬本機環境，根因沒查。
- 21_version「every dkbo version string」：base 綠、現在紅，README.md 的 `2.1.292` 被當成 dkbo 版號。README 不歸我，已用 [BUG] 轉給 backend-docs，他修好後重跑全綠。
## 疑慮
- 補修 fix1 是在完整測試閘跑到一半時改的，閘裡有一部分測試讀到的是改之前的 dk-wave-open；review.sh 的修正也是。改後重跑了受影響的測試檔，沒有再整套重跑一次。
- 閘裡 12_task_close「沒有 flock」與 45_ship「pushurl 是同一個倉」兩條紅：開工前的 base 單獨跑同樣紅。前者 exit 127（指令找不到），根因沒查；後者是測試連到 github.com 被這台的 git proxy 擋（403）。
- 09_watch 有兩條（AC18 中文截斷、AC5 三個上限）在沒設 UTF-8 locale 的 shell 會紅；開工前的 base 同樣紅，設 `LC_ALL=C.UTF-8` 就綠。閘用後者跑。
- 主樹警告只看工作樹：子代理若直接在主樹 commit，看不到。
- 沒有用真的子代理跑過，那是波 2 的 AC12。
## 返工（fix2，波 1 審查）
1. 重要：`dk-guard` 看輸入有沒有 `agent_id`。有就擋領導才能跑的 `dk-*`（絕對路徑、`bash <路徑>`、前面有 export 或 cd 都算），`dk-msg` 沒有在同一條指令給 DK_AGENT 也擋。沒有 `agent_id` 時判定不變。
   根因：子代理跟領導共用環境，「DK_AGENT 是空的」分不出是領導還是忘了帶身分的員工。
2. 重要：重派、`dk-wave-close --agent`、`--force` 都印「先用 TaskStop 停掉舊的 <id>，確認停了再派」；沒有 id 就改說沒有記錄。process 改記 `resume <agent>: replaced subagent <id>`。
   根因：多窗格換人會關掉舊 pane，子代理模式只改了名單，沒有對應的停人步驟。
3. 主樹快照多記 HEAD；新 commit 動到的檔另列一段警告，process 記 `main-commits N: …`。原本「波中 commit 的檔不列」那條自己寫的斷言因此拿掉。
4. `dk_waiting_qa` 也比對 `.spawn` 快照。
5. 兩處文字分模式。
6. 補「假 herdr 還在 PATH」的測試。
### 紅
    LC_ALL=C.UTF-8 tests/run.sh tests/unit/<06、07、08、18、28、40>_*.bats -f 'subworker fix2'（各檔分開跑）
    06 紅 1、07 紅 1、08 紅 2、18 紅 1、28 紅 1、40 紅 2（例：「沒擋：dk-pending answer 1A」「沒擋：dk-msg leader …」）
    40 第 3 條（不誤擋、沒有 agent_id 不變）是對照，本來就綠
    第 6 項現況本來就對，改用突變證明：副本裡分別拿掉 dk-spawn、dk-wave-close、dk-msg 的子代理判斷
    三次都 not ok（例：「pane close subagent」「agent wait login-backend …」），還原後 ok
### 綠
    同一組指令改用 -f subworker
    06 11/11、07 9/9、08 6/6、18 3/3、28 3/3、40 7/7
    整檔重跑 06、07、08、18、20、28、40、59（分 4 份同時跑）：375/375 ok
    PATH="$PATH:<shellcheck 的 bin>" tests/run.sh tests/unit/37_shellcheck.bats：8/8 ok，沒有 skip
    照返工單只跑受影響的檔，沒有跑整套
### 疑慮
- guard 不處理 `$( … )` 與括號開頭的子殼，這是它原本就寫明的限制；子代理把領導指令包在裡面就擋不到。資料夾沒信任時 guard 也不跑。
- `dk-process` 依領導指示不擋。
## 補修（guard 名單補 dk-review、dk-brief-review）
### 紅
    tests/run.sh tests/unit/40_guard.bats -f 'subworker fix2'
    not ok 1；「沒擋：dk-review --task」
### 綠
    40_guard 整檔：42/42 ok（含 dk-process、dk-review-pack 不誤擋的斷言）
    37_shellcheck：8/8 ok，沒有 skip
## 返工 2（fix3，波 1 第 2 輪複看）
- `dk-guard` 的名單改成一張分類表 `SUB_RULES`（擋／只准／不准／身分／放行），`.dkbo/bin/` 的 31 支全部列在上面；補了 dk-boss、dk-ws、dk-verify、dk-chore*、dk-kind、dk-title。不在表上的名字照舊放行。
- 新測試核對分類表與 `.dkbo/bin/` 一一對應，新腳本沒分類就紅。
- `nice`、`setsid`、重導向（寫在前面或參數中間）只在有 `agent_id` 時認得，沒有時判定不變。三種擋不到的寫法寫進檔頭。
- 根因：名單是人手列的，沒有東西核對它跟 `.dkbo/bin/` 一致，漏了不會有人知道。
### 紅
    tests/run.sh tests/unit/40_guard.bats -f 'subworker fix3'
    not ok 1–3（「沒擋：dk-boss answer x」「沒擋：nice dk-ship push x」、找不到 SUB_RULES）
    副本裡加一支 dk-brandnew 再跑「恰好一次」那條：not ok，差異列出 dk-brandnew
### 綠
    40_guard 整檔 45/45、35_test_hygiene 5/5、37_shellcheck 8/8（沒有 skip）
### 疑慮
- `dk-boss` 不帶子指令、`dk-ws help` 這類只會印用法的寫法也會被擋（照「其餘擋」）。
