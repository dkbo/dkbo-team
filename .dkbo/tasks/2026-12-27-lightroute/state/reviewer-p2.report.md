# lightroute-reviewer-p2 計畫審查報告（第 1 輪）

除了 request 與 brief，我只讀查了幾個既有檔，用來核對所有權與「既有測試不放寬」做不做得到。下面標【必改】的共 5 處。

## 需求覆蓋
| request | brief | 判定 |
|---|---|---|
| 1 輕量路線：預設模型、退修、複看、不能收尾的情況、危險檔、兩種模式、紀錄、舊雜務不變 | AC1–AC8 | ✅ |
| 1「誰決定：領導判成小就直接走，並告訴使用者級別與原因」 | 沒有 AC，只有波次表 light 列提到「LEADER 與 brain 篇的輕量路線」 | ❌ 必改 1 |
| 2 dev 的 M 檔 opus/low | AC12 | ✅ |
| 3 續用原本那位、少跑整套、分 4 份跑 | AC13、AC14 | 部分，見必改 2 |
| 4 審查指定模型、超時提醒、已結束不用再停 | AC9–AC11 | 部分，見必改 3 |
| 5 CLOUD.md | AC15 | ✅ |
| 6 fill_timeline | AC16 | ✅ |
| 文件、changes | AC17 | ✅ |

- 【必改 1】**判成小之後走哪一條，沒有驗收標準。** 現在 brain 篇寫「判成小 → 直接派 `dk-chore <角色> --code`」（沒有審查）。加了 `--light` 之後，brief 沒說小的程式改動預設改走 `--light`，也沒說 `--code` 還留給什麼情況。照現有 AC 做完，指令有了，領導卻可能照舊走沒審查的那條。
  建議加一條 AC：「brain 篇與 LEADER.md 寫明：判成小的程式改動預設用 `dk-chore … --light`，直接派、不問人，並告訴使用者級別與原因；`--code` 不帶 `--light` 何時還能用寫一句；碰到 `DK_RISK_PATHS` 改走 `/dkbo-plan`（檢查：文件測試比對關鍵句，舊的『判成小就派 `--code`』不在）」。

## 驗收標準可驗證性
- 【必改 2】**AC13「整套只在收尾跑一次」跟實際機制對不上，也沒說誰用什麼指令跑。**
  - `dk-wave-close` 每次結波都跑 `DK_TEST_CMD`。很多專案的 `DK_TEST_CMD` 就是整套，文件寫「只跑一次」會是假的。
  - `dk-task-close` 只在主分支有新 commit、接進來之後才重跑測試；主分支沒動就不會跑。所以「整枝評議後、合併前」那一次沒有腳本保證，要靠領導。
  - brief 的「## 測試閘」只有員工的單檔指令，也沒寫本任務收尾那次整套怎麼跑。
  - 建議改寫：「員工只跑相關測試檔；結波照舊由 `dk-wave-close` 跑 `DK_TEST_CMD`；整枝評議裁定後、合併前由領導跑一次整套（本倉是 `tests/run.sh --parallel 4`），紅了不合併」。run 篇的結案段要有這一步，文件測試比對它。
- 【必改 3】**AC11 只用 bats 驗，證明不了 hook 真的會跑。** bats 餵的是自己編的 JSON。定義檔的 `Stop` 會不會變成 SubagentStop、輸入有沒有 `agent_id`、續傳訊後標記會不會清掉，都是 Claude Code 的行為。
  - process 13:55 的裁定寫明，這個 session 的 Agent 工具找不到 `dkbo-worker`，員工改用背景 `claude -p --agent`。所以本任務自己的派工過程不會順便驗到這一條。
  - 需求特別要核對的正是「會不會把還在跑的當成結束」。
  - 建議加：「在拋棄式專案用真的 Agent 工具各實測一次：跑著（沒有標記）、停下（有標記）、續傳訊後再用工具（標記清掉），結果與版本寫進 SUBAGENTS.md；測不到就明寫未實測」。並指定誰做（subs，或領導代跑）。
- AC6：`--files` 收 glob，但沒說 glob 對 glob 怎麼算命中。例如 `--files ".dkbo/bin/*"`，危險清單寫的是 `.dkbo/bin/dk-chore-close`，直接比字串不會中。後面兩個時點用真實差異會擋住，不是漏洞，所以列 Minor 1。
- 其餘 AC（1–5、7–10、12、14–17）都能明確判過或不過。AC5 的逐條清單涵蓋了 request 點名的「沒審過、還有必改、測試紅、碰到危險檔」。

## 檔案所有權
三位成員的可改檔沒有重疊。獨佔資源沒有漏。
- 【必改 4】**新 hook 進不了 shellcheck 清單，AC11 與全域約束互相卡住。** `37_shellcheck.bats` 有一條比對：它的檔案清單要跟 `.github/workflows/ci.yml` 完全相同，另一條要跟 `README.md`、`README.en.md` 相同。把 `.dkbo/hooks/dk-subagent-mark` 加進清單，就要改 `.github/**`（禁止），不改就紅；不加，新 hook 沒人檢查，「shellcheck 乾淨」不成立。
  建議寫死做法：不動 `37_shellcheck.bats` 的共用清單，改在 `62_subagents_gap.bats` 單獨對這支 hook 跑 shellcheck（沒裝就 skip，同既有寫法），並在報告遺留寫「CI 的 shellcheck job 沒掃它，要人另外同意改 ci.yml」。
- 【必改 5】**brain 篇的舊句子被別人的測試釘住。** `25_docs_subworker.bats` 要求 brain 篇有「雜務固定用多窗格」。輕量雜務可以用子代理後這句就不對了，brain 篇歸 light，測試檔歸 subs，兩邊都沒被告知；light 的完成條件也沒有任何 `25_docs_*`，他改完不會發現紅。
  建議：在共用契約定下新句子（例如「雜務固定用多窗格，輕量雜務（`--light`）除外」，這樣舊斷言照過、也不算放寬），並在 light 的完成條件加 `25_docs_subworker`、`25_docs_clearchore`、`25_docs_lanes`、`04`。

## 波次切法
- 一波三人可行：light 用到的 `dk_sub_stopped` 有契約、有擁有者，可以先照介面寫。沒有必改。
- misc 的文件要「對照 light、subs 當時的實作」，但三位同時跑，misc 做完時另外兩位可能還在改。建議改成 light、subs 都交件後，由領導續傳訊叫 misc 再核對一次指令名與旗標。
- 級別標 `大` 正確：會改到 `dk-chore-close`、`dk-wave-close`、`dk-task-close`，都在 `DK_RISK_PATHS`。

## Minor
1. AC6 補一句 glob 怎麼判：建議把 `--files` 的 glob 對 repo 現有檔展開後逐檔比，再加上字面比對；判不出來當命中。另外寫明實際改到 `--files` 以外的檔時要不要擋（建議只提醒並記錄，因為危險檔另有真實差異把關）。
2. 模型沒寫進 brief：request 要求所有員工與審查員一律 opus/low，用旗標指定。波次表三位都是難度 L，照檔位會派成 opus/medium。process 的裁定只講審查員。建議在波次表或做法寫一句「三位都帶 `--model opus --effort low`」。只有一波時 `dk-review` 預設會拉到 high effort，也要帶 `--effort low`。
3. 行數上限：既有測試規定 run 篇 ≤60 行（現在 60）、plan 篇 ≤25（現在 25）、brain ≤40（現在 38）、LEADER ≤30（現在 28）、init ≤22（現在 21）。不能放寬，所以只能併進既有的行。先告訴 light 與 misc，免得寫完才返工。
4. AC10 的超時提醒由 subs（任務）與 light（輕量雜務）各做一半，契約表沒有共用函式。建議指定 subs 在 `lib/workers.sh` 提供一支算「超過幾分鐘」與印字的函式，兩邊文字才會一致。
5. 「每項分開 commit」：`dk-wave-close` 會把剩下的改動一次 commit，而 `SUBAGENTS.md`、README、brain 篇、`changes/` 同時含好幾項。建議先講好跨項的檔歸哪個 commit（例如文件自成一個），領導在結波前分好。
6. 「## 測試閘」是帶 `<…>` 的範本句，員工切片會原樣照抄，而 brief 範本要求它跟實際跑的一致。建議寫明「員工跑單檔；結波實際跑的是 `DK_TEST_CMD`」。
7. AC1 檢查 `DK_TEST_CMD` 是不是空的，要跟收尾用同一個來源（收尾不認 `settings.local.env` 換過的指令），否則開頭放行、收尾才擋。

## 測試
不適用：計畫審查，沒有程式可測。只跑了唯讀查詢（cat、grep、wc、git log），沒有跑測試，也沒有改任何業務檔。必改 4、5 是讀 `37_shellcheck.bats` 與 `25_docs_subworker.bats` 的斷言得出的，沒有實際改檔重現。

## 結論
要改 5 處
