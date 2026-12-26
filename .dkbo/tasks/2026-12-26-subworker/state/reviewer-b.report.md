Important 1 條

# reviewer-b 報告（波 task，整枝評議，專找漏洞）
## 規格合規
由另一位核對。

## Important
1. **子代理跑 `dk-resume <別的任務>`，會靜靜把領導改綁到那個任務** — `.dkbo/bin/dk-resume:12`；放行在 `.dkbo/hooks/dk-guard` 的 `SUB_RULES`（`放行 dk-resume`）
   - 觸發：同一個專案有兩個未結案的任務，而且員工或 reviewer 拿 `dk-resume <另一個短名>` 去看那個任務。帶了派工檔的環境變數也一樣。照正常流程，沒有哪一步會叫員工這樣做，所以機率低。
   - 原因：`dk-resume` 帶名字就寫 `.sessions/<鍵>`。多窗格的員工寫的是自己 pane 的鍵；子代理與領導共用 session（在 herdr 裡則共用 pane），寫到的是領導的鍵。
   - 後果：領導沒收到任何提示，之後的 `dk-*` 都打到另一個任務，包括 `dk-wave-close`、`dk-task-close`。`--abandon` 會強制刪 worktree 與分支，救不回未 commit 的東西。
   - 已重現：領導綁 `login`，子代理跑 `dk-resume other`，guard exit 0、腳本 exit 0。領導接著跑 `dk-task-close --abandon`，被放棄的是 `other`，`login` 還開著。在 herdr 裡當領導時，綁定同樣被改掉（只驗到綁定）。
   - 建議：`SUB_RULES` 改成 `只准 dk-resume -`（不帶名字的照常可用）。資料夾沒信任時 guard 不跑，所以 `dk-resume` 自己也要擋：子代理任務裡 `DK_AGENT` 非空又帶名字，就只看不綁。`.dkbo/SUBAGENTS.md:105` 的「其他照常，例如 `dk-resume`」一起改，40、10 各補一條測試。

## Minor
累積的 18 條：**沒有一條必須在合併前修**。以現在的程式碼逐條看過（標「已修」的是讀碼確認，沒有逐條重跑）：
1. 共用 `.sessions/none`：可留，BACKLOG。結案時已會清掉。
2. 主樹警告不記 HEAD：已修（`dk_main_commits`）。
3. `--agent` 移出名單後不再記 `dev-done`：可留，BACKLOG。只影響時間表與提醒。
4. 訊息寫「開 tab 並交棒」：已修。
5. `dk_waiting_qa` 不看 `.spawn`：已修。
6. `dk-pending` 仍叫 herdr、記 undelivered：可留，BACKLOG。檔不在本任務所有權內。
7. 一位都沒派出仍說 check herdr：已修。
8. 不叫 herdr 的斷言抓不到回歸：已修。`tests/unit/07_spawn.bats:598` 起另有一條，假 herdr 在 PATH、`HERDR_*` 都在時查一次都沒叫（這條我沒跑）。
9. `--run` 收下 `--kind` 等不提示：已修，會印「已忽略」。
10. `sub_clear` 無聲刪掉 ignored 檔：已修，改名成 `.kept-N` 留著。
11. `sub_clear` 不核對分支：已修（worktree 還在的情形；不在的見第 16 條）。
12. 常駐程式拿著鎖：可留。訊息已教人用 `fuser` 找。
13. `nice`、`setsid`、前置重導向：已修；其餘寫法列在 guard 檔頭。
14. TaskStop 未實測：已修，波 2 實測過。
15. here-string 被當成 heredoc：可留，BACKLOG。基底就有。
16. worktree 不在時只比登記路徑：可留，BACKLOG。
17. `acceptEdits` 寫得太寬：已修，改成「連 `bash check.sh` 這類跑測試的指令都被拒」。
18. 測試禁止整份文件出現「未實測」（`tests/unit/25_docs_subworker.bats:169`）：可留。之後要標別的未實測事項時，再改成只查 TaskStop 那行。

這次新增：
1. `.dkbo/install.sh:29-36`、`.dkbo/bin/dk-ws:482-494`：`dk-ws upgrade` 失敗時說「已還原」，卻留下斷掉的連結 `.claude/agents/dkbo-worker.md`，`git status` 多一行 `?? .claude/`。
   - 已重現：`install.sh` 跑完後讓 commit 失敗。排除原因再升級就恢復正常，不丟資料。
   - 原因是還原只認 `skills` 的連結。`dk-ws` 是本任務明定不改的檔，建議記 BACKLOG。

## 測試
- 沒有跑整套測試。只跑了 `tests/run.sh tests/unit/25_docs_subworker.bats`（工作樹現況，含未 commit 的三個檔）：19 條全 ok。
- 重現都在 mktemp 夾具裡跑，腳本在 `/tmp/rvb/task/`；沒有改 worktree、主樹或它們的 git 狀態。沒有起真的子代理。
- 多 repo（3 個 repo）、兩波、含 qa、`dk-review --task`、`--auto` 合併：從開任務走到結案都成功，全程沒叫 herdr。寫錯地方的檔兩個 repo 都有列出來。員工的動作由腳本代打；這段 qa 真跑時沒測到。夾具的級別與波數不合，`dk-brief-check` 有 1 條 FAIL，計畫審查用 skipped 帶過。
- `dk-ws upgrade` 成功的情形：`agents/`、連結、`.gitignore` 都到位。
- 開題後還沒交棒就 `--abandon`：exit 0，綁定有清。
- `changes/` 寫的測試條數 +112 與各檔分項，跟 `@test` 的實際增量相符。
- 差異包掃過 email、session 連結、家目錄路徑、完整模型識別碼：沒有。`dk-boss`、`dk-queue`、`dk-chore`、`dk-chore-close`、`dk-ws`、`boss-seat.sh`、`CHANGELOG.md`、`VERSION` 都沒動。
