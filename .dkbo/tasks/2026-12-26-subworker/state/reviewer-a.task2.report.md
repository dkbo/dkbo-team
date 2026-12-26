Important 0 條

# subworker-reviewer-a 報告（整枝評議第 2 輪複看，兼波 2 最終複看）
只看增量 `waves/2.r1-r2.diff`（7 檔），對照更新後的 brief。分工是核對 AC8、AC10 新條文、`dk-resume` 其他人行為不變、文件與測試條數。

## 規格合規
- ✅ AC8 新條文（子代理跑 `dk-resume <短名>` 只看不改綁定）：`.dkbo/bin/dk-resume:12`。
  - 新測試 `tests/unit/10_resume.bats` 三條，有、沒有 `HERDR_PANE_ID` 都測，並比對 `.dkbo` 整包檔案沒有變。
  - 我另外試了看別題、看已結案的、看自己，綁定都不動；看別題時對方任務的檔與 `.sessions` 也都沒變。
- ✅ AC8 新條文的 guard 部分（只准不帶名字的 `dk-resume`）：`.dkbo/hooks/dk-guard:198`。`tests/unit/40_guard.bats` 測了五種帶名字的寫法都擋、四種不帶名字的都放行、沒有 `agent_id` 時照舊放行。
- ✅ AC10：分類表仍涵蓋 `bin/` 每一支（40 的核對測試過）。
- ✅ 其他人的行為不變，輸出、退出碼、綁定都相同：
  - 多窗格：領導、員工、只有 `DK_AGENT` 的雜務，各配六種參數，共 18 組，與基底 c6764e3 的 `dk-resume` 比。
  - 子代理模式的領導（`DK_AGENT` 空）：五種參數，與第 1 輪版 974a5f4 比。
- ✅ AC11 文件：`.dkbo/SUBAGENTS.md:105` 與實作相符，也寫明腳本那一層要帶著派工檔的 `DK_*` 才有效。
- ✅ 測試條數：changes 小檔的 +117 與逐檔 `@test` 增量全部相符。
- ✅ 上一輪累積 Minor 18（「未實測」）：已改成只查含 `TaskStop` 的行。
- ✅ 所有權：7 檔都是波 2 的 backend-flow 或 backend-docs 的。不准改的檔沒有 diff；新增行沒有 email、session 連結、本機帳號路徑。

## Important
無。

## Minor
無新的。
已知殘留：資料夾沒信任，子代理又沒帶派工檔的環境變數時，`dk-resume <短名>` 仍會改掉領導的綁定。腳本分不出兩者，backend-flow 已自報，文件的寫法也沒有說過頭。

## 測試
都在 `/tmp` 的副本跑，跑完比過與 worktree 內容一致；沒有動 worktree，也沒有跑整套。
### 紅
程式與文件換回 974a5f4、測試用新的（`git archive` 到獨立目錄）：
    tests/run.sh tests/unit/10_resume.bats tests/unit/40_guard.bats tests/unit/25_docs_subworker.bats -f 'subworker review|只能跑不帶名字'
    not ok 4 條（10 兩條、40 一條、25 一條）；10 的對照那條照預期是 ok
### 綠
    tests/run.sh 04_docs、10_resume、21_version、35_test_hygiene、37_shellcheck、40_guard、47_session_hook、59_workers_e2e、全部 25_docs_*
    311 條：not ok 0、skip 10
- 25_docs_* 第一次合在一起跑，碰到我設的 280 秒上限被中斷；分四份重跑，176 條全過，上面算的是重跑的結果。
- 自寫的探測 3 條最後都過。第 3 條先紅過兩次，都是探測自己寫錯（綁定初值沒設、把資料夾拿去 cksum），不是程式的問題。

## 自我審查
- reviewer-b 的重現與「還有沒有別的放行指令會寫到領導的綁定」由另一位看，我沒有做。
- AC12 真跑是在這次修改之前做的，這兩處改動沒有用真的子代理再跑過。

## 疑慮
- 第 1 輪提的仍然成立：波 1 是 forced 結波，`dk-task-close --auto` 會退回。
