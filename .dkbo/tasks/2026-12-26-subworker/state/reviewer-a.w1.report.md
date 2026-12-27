# subworker-reviewer-a 報告（波 1）
分工：照驗收標準逐條核對。行號是 worktree 現況（審查時 58 個檔，與差異包同一組）。

## 規格合規
- ✅ AC1 選擇與凍結：`.dkbo/bin/dk-task-new:254-258`（驗值、旗標蓋過設定）、`.dkbo/templates/task.env:11`（凍結）、`.dkbo/lib/common.sh:135`（先 unset 再讀）；測試 `tests/unit/05_task_new.bats`、`01_common.bats` 的 subworker 各條。
- ✅ AC2 佇列固定 panes：`dk-task-new:259-263`；05 有兩種情形（印一行、明寫旗標 exit 1）。
- ✅ AC3 只支援 Claude：(a) `dk-task-new:264-278`；(b) `.dkbo/bin/dk-spawn` 的 kind 檢查在寫任何東西之前；(c) `.dkbo/lib/workers.sh` 的 `dk_workers_kinds_ok`，由 `lib/review.sh` 與 `dk-brief-review`（--recheck 也先擋）呼叫；(d) `dk-brief-check` 的 WARN 段。05、07、20、28、16 都有測試；(b)(c) 有斷言沒寫 `.panes`、沒有 spawned 行。
- ✅ AC4 派工：`dk-spawn:131-136` 起的子代理分支、`workers.sh` 的 `dk_agent_call`、`dk_model_override_note`；07 四條，含沒有 herdr。
- ✅ AC5 派工檔自足：`.dkbo/lib/prompt.sh` 的 `dk__prompt_parts`／`dk_dispatch_prompt`；07 四條，含照檔內環境變數真跑 dk-whoami 與 dk-msg。多窗格首段提示：我拿 base 與現在的 `dk_first_prompt` 用四組參數比對，輸出逐字相同。
- ✅ AC6 通訊：`.dkbo/bin/dk-msg` 的子代理分支、`sub_dev_done`、`dk_dev_done_note`；06 十條，含同時交件只記一次、返工後再記一次。提醒叫 qa 有一個漏提醒的空窗，見 Minor 1。
- ✅ AC7 波與審查：`dk-wave-open:22-28,94-96`、`dk-wave-close` 的 main-drift 段、`dk-watch` 開頭的提早離開；08、09、18、20、28 都有測試，主樹三種檔（改檔、新增檔、開波前就髒）與多 repo 都有。
- ✅ AC8 任務頭尾：`common.sh` 的 `dk_session_key`、`dk-leader:120-129,203-209`、`dk-resume`、`dk-task-close` 的 cleanup、`dk-status:100`；10、13 的雙 session、12、38、`59_workers_e2e.bats` 都在。條文列的項目都成立；條文沒列到的 `/clear` 自動補進度有錯，見 Important 1。
- ✅ AC9 安裝：`.dkbo/install.sh:9-14,25-34`；14 三條。48_ws 斷言沒改。
- ✅ AC10 guard：`.dkbo/agents/dkbo-worker.md`、`.dkbo/hooks/dk-guard` 的 `_sub_who`；40 兩種鍵各一條，都斷言 guard.log 有員工名。真的 Claude Code 會不會載入定義檔的 hook，要等波 2。
- ✅ AC11 文件：三份 README 的一節（怎麼選、對照表、限制）、`SUBAGENTS.md`、LEADER、PROTOCOL、四篇 skill、CLOUD、ENTRY、status-schema、changes；25_docs_subworker 十條。限制逐項對過 brief，沒有缺；changes 的 +75 與括號內加總相符。
- （波 2）AC12 不在本波。
- ✅ 共用契約：`dk_task_env`、`dk_subagents`、`dk_require_host`、`dk_session_key`、`.panes` 六欄、`agent-id` 行、`dk_agent_id`、定義檔路徑與 name 都照形狀。
- ✅ 全域約束：不改的六支腳本、CHANGELOG、VERSION 都沒有 diff；既有測試被改的斷言只有 brief 准的三處（21、23、38），另有 `tests/helpers.bash` 夾具；新增行沒有 email、session 連結、本機帳號路徑；沒有越界檔。

## Important
1. `.dkbo/hooks/dk-session:136`（本波沒人擁有的檔）：子代理任務交棒後，領導會被告知錯的角色。
   - 原因：這裡用 `handoff run-leader pane ` 判斷「已交棒」，而子代理任務記的是 `handoff run-leader subagents`（`dk-leader:125`），所以永遠判成還沒交棒。
   - 觸發：在 herdr 裡用 dk-leader 起的領導（帶 SessionStart hook）開子代理任務，`--run` 之後 `/clear`、壓縮或接回 session。
   - 實測：在暫存副本送 `source=compact`，輸出「你是任務 … 的規劃領導…先讀 …/skills/plan/SKILL.md」，應為執行領導與 run 篇。
   - 後果：波跑到一半的領導被指去讀計畫篇；同一份輸出後面的 dk-resume 又說執行規範是 run 篇，互相矛盾。沒有 herdr 時這個 hook 不動作，不受影響。
   - 建議：判斷式改成 `handoff run-leader (pane |subagents$)`，補一條測試。要先在 brief 補這個檔與它的測試檔的所有權。

## Minor
1. `.dkbo/lib/workers.sh:147`：`dk_waiting_qa` 用 `round_done` 判 qa 交了沒，只看 `.redispatch` 快照，不看 `.spawn`。qa 的 state 還留著上一波的 `status: done`、這一波還沒改寫時，dev 交齊就不會提醒「續傳訊叫 qa 開始」。實測重現。qa 一開工就會改寫 state，空窗很短，所以列 Minor；修法是同時比對 `.blocked/<agent>.spawn`。
2. `.dkbo/bin/dk-pending:65` 與 `notify_leader`：`dk-pending add` 在子代理任務仍會叫 `herdr notification`（在 herdr 裡實測有叫）；沒有 herdr 時 `answer` 會在 process.md 記 `undelivered leader-<短名> [DECISION]`（實測），dk-metrics 的「送不到」會多算。決定本身有寫進 process。`dk-ship:793` 的 `tell_leader` 讀碼看是同一個寫法，沒有實測。
3. `.dkbo/bin/dk-wave-open:14`：子代理任務沒實體化時，訊息仍說「切 worktree、開 tab 並交棒」。
4. `.dkbo/bin/dk-brief-review:152`：一位都沒派出時仍說 `check herdr`；`lib/review.sh` 的同一句已分模式，這裡漏了。
5. 測試：06、07、18、20、28 的「不叫 herdr」斷言都在 `no_herdr` 之後查假 herdr 的紀錄，假 herdr 那時已不在 PATH，紀錄必然是空的，抓不到回歸。我另外在假 herdr 還在時跑過開波、派工、傳訊、打包、審查、`--agent`、dk-resume，紀錄確實是空的，所以現況沒錯，只是少一條會紅的測試（`tests/unit/07_spawn.bats:535` 等）。
6. `.dkbo/bin/dk-leader`：子代理任務的 `--run` 收下 `--kind`／`--model`／`--effort` 卻不用，也沒提示（dev 已自報）。

## 測試
都在 `/tmp` 的副本跑（審後比對過 `bin/`、`lib/` 與 worktree 一致），沒有動 worktree。
- 18 個測試檔用 `-f 'subworker|沒有 herdr：'` 過濾：75 條，沒有 not ok。
- 37_shellcheck（用領導給的 shellcheck）：8/8，沒有 skip。
- 14_install、21_version、25_docs_subworker 整檔：45 條 ok，沒有 not ok（1 條因本機沒有 rsync 而 skip）。
- 48_ws：56 條。整檔那次在 110 秒逾時前跑完 53 條都過，剩下的另外單獨跑，也過。
- 自寫的探測 4 條（在假 herdr 下走流程、dk-session 角色、dk-pending、qa 舊 state），結果寫在上面各條。
- 沒有跑整套測試，也沒有起真的子代理。
