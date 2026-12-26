# lanes-reviewer-b 報告（波 1，找漏洞）
## 規格合規
由另一位（reviewer-a）逐條核對。這裡只記下面兩條 Important 碰到的約束與 AC。

## Important
1. **佇列／BOSS 派的題只要離開佇列，就能帶著未複審的必改過關卡①，沒有人的原話也會走到自動合併**：`.dkbo/bin/dk-task-new:164-166`
   - 「是不是佇列任務」只看 `dk_queue_dir` 這個目錄在不在。`dk-queue remove` 允許移除 `held`、`stopped` 的項目（`.dkbo/bin/dk-queue:254-264`），任務、分支都不動；`dk-boss remove` 對已送進產品佇列的題也會呼叫它；`.sessions/` 不進版控，`git clean -xdf` 也會清掉。
   - 已重現（暫存副本，真的跑 `dk-queue remove`）：佇列任務、`級別：中`、`結案方式：自動合併並關 tab`、4 個有效輪都有必改 → `--gate1 --auto` exit 6 停下、建待決項 → 記 `settled 4` → `dk-queue remove login` → `dk-task-new login --gate1` **exit 0**，記 `gate1 approved`、`finish merge-close`。待決項沒有人回。`stopped` 且只審 1 輪的項目也一樣。
   - 同樣步驟在 base（defbed5）最後一步 exit 1，要求 `--over-cap "<人的原話>"`。所以這是本波放寬的，違反全域約束「佇列與 BOSS 派的題不論級別、不論帶不帶 `--auto`，仍要必改為 0」。
   - 前提：規劃領導（或接手的 session）沒照 plan 篇，跑了不帶 `--auto` 的 `--gate1`。AC6 要腳本擋的正是這種情況。
   - `tests/unit/44_queue.bats:329` 把「離開佇列就收得了尾」寫成預期行為，修的時候要一起改。
   - 建議：建任務時若佇列目錄存在，就在任務資料夾留一個持久記號（`.task.env` 的鍵或 process 一行），收尾與窄版複查都改認它。若領導認為人移出佇列後就算人的任務，請記 ruling。
2. **審到一半把 `大` 改成 `中`，「大至少 2 個有效輪」就失效，而且沒有任何一處會攔或留下記錄**：`.dkbo/bin/dk-task-new:88`、`.dkbo/bin/dk-brief-review:71`、`.dkbo/templates/brief-reviewer-diff.md`
   - 已重現：`級別：大`、第 1 輪必改 3 → 標頭改成 `中` → 記 `settled 1` → `--gate1` exit 0，process 只有 `level 中`，看不出審的時候是大。原本沒有 `級別：` 行的 brief，審完再補一行 `級別：中`，同樣能收尾。
   - 改走 `--recheck` 也攔不到：續看的人拿到窄版切片，diff 看得到 `-級別：大`／`+級別：中`，但切片沒有「該是大卻標中算必改」那一句（AC8 只加在第 1 輪）。第 1 輪審的是大，所以標中這件事從頭到尾沒有人審過。
   - 後果：最該審兩輪的任務只審一輪；`dk-metrics --all` 也把它算進「中」。
   - 給領導裁定：這不違反 AC 字面，人也裁定過「改動大小不由腳本判」，目前靠 plan 篇第 7 步告訴人級別改過。但這裡只要比一個值，不必判斷大小。建議：該有效輪的快照 `briefs/brief.r<N>.md` 級別是大、或沒有級別行，而現在是 `中` 時不准收尾（`中（人指定）` 放行），並在窄版切片也加上 AC8 那一句。

## Minor
累積的 Minor：切片寫明逐波審查不 triage，本波沒有要判的。
- `.dkbo/bin/dk-task-new:164`：`dk-brief-check` 只在收尾時跑。`中` 第 1 輪必改 0 之後再加第 2 波與難度 L，`dk-brief-check` 會 FAIL，但 `--gate1` exit 0 並凍結 `level 中`（已重現）。跟舊行為一致，不是回歸；有級別行時一律跑一次就能補上。
- `.dkbo/lib/review.sh:216`：照抄擋下訊息的範例 `p1#1: <怎麼處理> / …`、brief 一字未改，也能收尾（已重現）。可以拒收 `<怎麼處理>`，並在 brief 與該輪快照相同時印提醒。
- `.dkbo/lib/brief.sh:33`：標頭誤寫成半形 `級別:中` 會被當成舊 brief，波數、難度、檢查方法全部不查且不提醒（已重現，`dk-brief-check` 印 OK）。方向偏嚴（不能收尾），但檢查會無聲失效，建議 WARN。
- `.dkbo/bin/dk-brief-check:244`：內文出現「檢查：」就算有寫方法，例如「dk-brief-check 的檢查：缺級別就 FAIL」會過（已重現）。
- `.dkbo/bin/dk-brief-review:147-150`：派工已記 `spawned`、還沒記 `round` 就被中斷（例如工具逾時），改過 brief 再跑會覆寫第 1 輪快照（用刪掉 round 行模擬重現）。先派出的人讀的是舊版，第 2 輪的 diff 會少掉中間那段。

查過、沒找到問題的：verdict 之後補記 verdict 會讓舊 settled 失效；遲交的報告會讓必改數上升、重新擋下；`p1#1` 與 `p11#1` 不會混淆；diff 裡的 `{{…}}` 不會被換掉；快照與切片檔名不衝突；`level`、`settled` 行不影響佇列、BOSS、標題對 process 的解析。

## 測試
都在 `/tmp` 的副本跑，worktree 沒有改動。
### 紅
不適用: 審查不寫產品測試。重現用的臨時測試結果寫在上面各條；Important 1 在 base 副本跑過同一份做對照。
### 綠
- 本波新增的程式測試用 `tests/run.sh --filter 'lanes…' <檔>` 分片跑：`05_task_new`、`16_brief_check`、`28_brief_review`、`41_metrics`、`44_queue` 跑到的都 ok，0 條 not ok；`28` 的「窄版範本格式段」與「快照不在」兩條不在篩選內，沒跑。`15_brief_lib` 整檔 18 條 ok。
- 先前六檔整檔並行跑，除 `15` 外都在 110 秒被我設的時限砍掉，跑到的部分沒有紅。**完整測試閘我沒有跑**，以 backend-check 的 rc=0 與結波那次為準。
- shellcheck 沒跑（這台沒裝）。bash 3.2 只用讀的，這台是 5.2。

## 自我審查
- 兩條 Important 都實際重現；第 2 條要不要修取決於領導怎麼解讀人的裁定，已寫明。
## 疑慮
- 暫存目錄 `/tmp/lanes-rb.SJq4`、`/tmp/lanes-rbb.7NrU` 與 `/tmp/lanes-rb.*.out` 留著沒清：清理指令被 guard 擋下。
