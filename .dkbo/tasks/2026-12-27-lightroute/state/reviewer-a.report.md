# lightroute-reviewer-a 報告（波 1）
審的是 15:10 打包的 `waves/1.diff`，行號也以那份快照為準。審查期間 light、subs 又改了 `dk-chore`、`dk-chore-close`、`light.sh`、`dk-spawn`、`SUBAGENTS.md`、61、62，這些新改動我沒有審；只確認了下面的 Important 1 在 15:35 的工作樹上仍在。

## 規格合規
20 條：19 條 ✅，1 條 ❌（AC1b）。

- ✅ AC1 派工、預設模型、前置擋：`dk-chore:55-72`、`light.sh:272-279`；測試 61「AC1」四條
- ❌ AC1b 旗標互斥、`--code` 併用、起點紅的訊息都有做到。**「測試指令只認專案那份設定」在多 repo 不成立**，見 Important 1
- ✅ AC2 兩種模式走完整條：`light.sh:322-377`、`dk-msg:6-11`；測試 61「AC2」三條，子代理那條確認沒叫過 herdr
- ✅ AC3 審查前置、差異包綁 commit、續用同一位：`light.sh:387-434`；測試 61「AC3」兩條
- ✅ AC4 退修後要有新的 `[DONE]`：`light.sh:436-452`；測試 61「AC4」
- ✅ AC5 收尾核對：`light.sh:208-227`、`dk-chore-close:102-112,204,226,238-240,291-294`；列出的 11 種情況都有測試
- ✅ AC6 三個時點都查、`--allow-risk` 不放行、寬 glob 擋：`light.sh:116-204`；測試 61「AC6」四條
- ✅ AC7 員工不能跑：`light.sh:45-47`、`dk-chore-close:23,43`；測試 61「AC7」
- ✅ AC7b 停了沒的兩項判準：`light.sh:228-245`；測試 61「AC7b」三條。領導 15:29 已另派人補這支的空窗，那個修正我沒看
- ✅ AC8 機器紀錄與 INDEX 備註：`light.sh:258-269`、`dk-chore-close:338-355`；`11_chore.bats` 沒改而且全綠
- ✅ AC9 審查指定模型：`review.sh` 的 `dk_review_spec_check`、`dk-review`、`dk-brief-review`；測試 20、28 各三條
- ✅ AC10 超時提醒：`common.sh` 的 `dk__overdue`、`workers.sh` 的 `dk_overdue_*`、`light.sh:246-257`；測試 62 與 61「AC10」
- ✅ AC11 停下標記與已結束判準：`hooks/dk-subagent-mark`、`workers.sh` 的 `dk_sub_stopped`／`dk_worker_ended`；測試 62。真 Agent 工具的實測是領導做的，我只核對 SUBAGENTS.md 有寫結果與版本
- ✅ AC12 角色檔、表、init、add-role 一致，`kinds/` 沒動；測試 25_docs_lightroute
- ✅ AC13 續用原本那位、員工不跑整套、領導合併前跑一次整套；切片預設文字已改（`brief.sh`）；測試 25_docs_lightroute、18
- ✅ AC14 `tests/run.sh --parallel`；測試 54 五條（假的 bats）
- ✅ AC15 `CLOUD.md`；`settings.env` 沒動；測試 25_docs_lightroute、25_docs_cloudchief
- ✅ AC16 自由文字改走 `ENVIRON`；mawk、original-awk、busybox 綠，gawk 沒裝所以 skip。剩下的 `awk -v row=` 是單行值
- ✅ AC17a LEADER 與 brain 篇；測試 61「AC17a」
- ✅ AC17 三份 README、SUBAGENTS、各篇、`changes/`；測試 25_docs_lightroute、04、42

共用契約六條都對得上。全域約束：不准改的檔都沒動；行數 run 60、plan 25、brain 40、LEADER 28、init 21，都沒超過；沒有刪測試（25_docs_policy 一條因規則改變而改名、改斷言）；差異裡沒找到 email、session 連結、家目錄路徑；改到的檔都在所有權內。

## Important
1. `.dkbo/bin/dk-chore:67-69`、`.dkbo/bin/dk-chore-close:228,236-240`（根因在 `.dkbo/lib/common.sh:202-230`）— **多 repo 專案，只寫在 `settings.local.env` 的測試指令會被當成專案設定，輕量雜務照樣派得出，也合併得了。**
   - 重現：`settings.env` 沒有 `DK_TEST_CMD_shared`，`settings.local.env` 寫 `DK_TEST_CMD_shared="echo LOCALONLY"`，跑 `dk-chore frontend fix --light --files x.txt --repo shared`。應該 exit 1，實際 exit 0；審過之後 `dk-chore-close` 直接合併，紀錄寫「測試：綠（echo LOCALONLY）」。快照與 15:35 的工作樹都重現得出來。
   - 原因：兩支腳本都先跑過一次 `dk_settings`，已經把本機那條載入並 export。之後 `dk_settings --project-tests` 只是「不再讀本機那條」，沒有清掉舊值；`DK_TEST_CMD` 每次會重設成空，`DK_TEST_CMD_<名>` 不會。
   - 違反 AC1b「只認專案那份設定」與 AC1「該 repo 的測試指令是空的就 exit 1」。後果是用某一台自己的指令當合併的閘。
   - 建議：`dk_settings` 重載前先清掉 `DK_TEST_CMD_*`，並補一條多 repo 的測試（`61_light.bats:70` 那條只測單 repo）。不帶 `--light` 的 `--code --repo` 走同一段程式，看起來是原本就有的同一個洞，我沒有另外重現。

## Minor
1. `.dkbo/bin/dk-chore-close:14` — usage 沒列 `--stopped`，檔頭註解有。
2. `.dkbo/README.md:263`、`.dkbo/bin/dk-chore-close:5` — 還寫「雜務沒有審查」，輕量雜務有一位審；brain 篇同一句已改成「雜務不自動合併」。
3. `.dkbo/skills/brain/SKILL.md:23` — 說 `dk-chore-close`「先跑完整測試」，實際跑的是 `DK_TEST_CMD`，而 AC13 建議它設成精簡版，用詞會讓人以為是整套。
4. `tests/unit/25_docs_lightroute.bats:65` — 註解寫「Agent 工具那一段沒在雲端測到」，但 `CLOUD.md` 現在寫已驗證，註解過時。
5. `.dkbo/bin/dk-chore-close:285` — 多窗格的輕量雜務記錄檔不見時，`--abandon` 查不到 `rpane`，審查員的 pane 不會關。目前工作樹看起來已經在補，我沒有驗。

## 測試
在 `/tmp` 的副本跑，沒有動共用 worktree。副本與 `waves/1.diff` 套在 d918d56 上的結果逐檔比對過，內容相同。
- 相關的 34 個檔逐檔跑（06、07、08、11、12、14、15、18、20、24、28、37、42、54、59、61、62、04、25_docs 全部）：911 條 ok（含 skip），1 條紅。紅的是 `12_task_close.bats`「queue AC3: 沒有 flock → stderr 警告、記 merge-lock unavailable、照舊合併」，已在本任務的已知紅名單裡，我沒有另外在起點重跑。
- 整套沒有結果：`tests/run.sh --parallel 4` 跑到我設的 580 秒上限被中止，不能當成綠。09_watch、10_resume、41_metrics 等不在上面清單的檔，我沒有測。
- Important 1 用自己寫的一條 bats 重現，跑在快照副本與 15:35 的工作樹副本各一次。
- 暫存副本留在 `/tmp/rva.*`，沒有刪。
