# lightroute-reviewer-p1 報告（計畫審查）

標【必改 n】的共 4 處；其餘是建議。

## 需求覆蓋
| request | 對應 | 判定 |
|---|---|---|
| 1 一位做、一位審，不寫 brief、不分波 | AC1、AC2 | ✅ |
| 1 預設 sonnet/medium，可臨時改 | AC1 | ✅ |
| 1 必改退回同一位、同一位複看；沒審過／有必改／測試沒過不能收尾 | AC3–AC5 | ✅ |
| 1 領導判成小就直接走，並告訴使用者級別與原因 | 只有 AC17 一句「講到輕量路線」 | ❌【必改 1】 |
| 1 碰 DK_RISK_PATHS 要擋，開頭與收尾都擋 | AC6 | ⚠ 開頭那關有洞【必改 2】 |
| 1 兩種模式都能用、留紀錄、現有雜務不變 | AC2、AC8 | ⚠ 子代理收尾時人還在跑，沒寫怎麼辦【必改 3】 |
| 2 M 檔 opus/low | AC12 | ✅ |
| 3 續用原本那位 | AC13 | ✅ |
| 3 員工只跑相關測試、整套只在收尾跑一次 | AC13 | ❌ 只改文件，產生切片的程式會說反話【必改 4】 |
| 3 整套分 4 份同時跑 | AC14 | ✅ |
| 4 指定審查模型／effort、超時提醒、已結束不用再停 | AC9–AC11 | ✅ |
| 5 CLOUD.md | AC15 | ✅ |
| 6 fill_timeline | AC16 | ✅ |
| 文件、changes/ | AC17 | ✅ |

【必改 1】AC17／波次表 backend-light 列：沒有驗收「什麼時候走輕量」。
- `skills/brain/SKILL.md:15` 現在寫判成小就派 `dk-chore <角色> --code`。計畫沒說這句要不要換成 `--light`，兩條路並存時領導不知道選哪條，新路線可能做好了卻沒人走。
- 建議在 AC17 加：「`LEADER.md`「流程級別」與 brain 篇寫明：判成小的程式改動預設走 `--light`，先講一句級別與原因就派；`--code` 不加 `--light` 只在哪些情況用；碰 `DK_RISK_PATHS` 改走 `/dkbo-plan`（檢查：`25_docs_lightroute.bats` 比對這幾句）」。`--code` 還留給誰用由領導定並記 ruling。

## 驗收標準可驗證性
AC2、AC3、AC4、AC7、AC8、AC12、AC14、AC15、AC16 能明確判過或不過。要改的：

【必改 2】AC6「開頭 `--files` 命中就 exit 1」：`--files` 可以是 glob，但現成的比對判不出 glob。
- 實測（唯讀，呼叫 `lib/tier.sh` 的 `dk_risk_path`，`DK_RISK_PATHS` 設成 `.dkbo/bin/dk-task-close tools/**`）：`.dkbo/bin/dk-task-close` 命中；`.dkbo/bin/*` 與 `.dkbo/**` **都不命中**。
- 所以報得越寬越容易過第一關。後兩關仍會擋，不會合併進去，但人要做完才被退，違反「碰到就擋下」。
- 改寫：「`--files` 的 glob 先對該 repo 已追蹤的檔展開，任一個命中 `DK_RISK_PATHS` 就 exit 1；原字串本身也比一次（給還沒建立的檔）；兩個 glob 可能重疊而判不出來時當命中。檢查：`--files '.dkbo/bin/*'` 這種寬 glob 被擋一條」。`lib/tier.sh` 不能改，邏輯要寫在 `lib/light.sh`。

【必改 3】AC5／AC8 與共用契約「子代理停下標記」：契約寫 backend-light 是 `dk_sub_stopped` 的消費者，但沒有任何 AC 說它拿來做什麼。
- 多窗格收尾會關 pane；子代理模式腳本停不了人。現有收尾接著就刪 worktree，做的人或審的人還在跑時會在被刪的目錄裡繼續動。`--abandon` 最容易發生，`--handoff` 則會變成兩位用同一個身分。
- 改寫（加進 AC5 或新增一條）：「子代理模式下，`dk-chore-close`（含 `--abandon`）與 `--fix`／`--review --handoff`，對做的人與審的人各問一次 `dk_sub_stopped`；沒有正面證據就印要先 `TaskStop` 的 id，並且在領導確認之前不刪 worktree、不派替補。檢查：`61_light.bats` 有標記、沒標記各一條」。領導怎麼確認（例如一個旗標）要一併寫進「輕量指令列」契約。

【必改 4】AC13「整套只在收尾（整枝評議後、合併前）跑一次」：沒說誰跑、跑哪條指令、紅了怎麼辦，而且跟程式現況相反。
- `lib/brief.sh:94-95`：brief 沒寫「## 測試閘」時，員工切片會印「交件前在 worktree 跑這一條（DK_TEST_CMD）」。一般專案的 `DK_TEST_CMD` 就是整套，等於叫每位員工跑整套。`templates/brief.md:6` 也這樣講。這兩個檔**沒有任何人擁有**。
- `dk-wave-close` 每波都跑 `DK_TEST_CMD`（`PROTOCOL.md:36` 也寫著），`dk-task-close` 只在接主分支後才重跑。只加一句「整套只跑一次」，文件會跟實際行為矛盾。
- 改寫：(a) 寫明「員工不跑整套；結波的閘仍跑 `DK_TEST_CMD`，建議設成精簡版；整套由領導在整枝評議後、合併前跑一次，指令是什麼、紅了退給誰」；(b) 切片預設文字改成「只跑跟改動相關的測試，`DK_TEST_CMD` 由結波跑」，檢查用 `15_brief_lib.bats`／`18_wave_open.bats` 的對應條目；(c) 所有權補上，見下段。
- 若領導判定 (b) 屬於「既有輸出一字不變」而不改，也要記 ruling，並在 AC13 寫明這個落差。

其他可驗證性建議（不算必改）：
- AC9「值不合法」：多窗格名單可以混 kind（claude codex），一個 `--model` 套到哪幾位沒寫。建議寫明「對名單裡每個 kind 都要合法，否則一位都不派」。
- AC11：bats 只能餵假的 hook 輸入；欄位名若跟實際不同，測試照綠，功能則永遠退回「要先停」（方向安全，但等於沒做）。建議加「實跑一次並記下結果，做不到就在 SUBAGENTS.md 寫明沒實測」。process 13:55 的裁定說這個 session 的 Agent 工具叫不到 `dkbo-worker`，多半只能寫「沒實測」；AC15 的「驗證到的程度」同樣要照這個事實寫。
- AC11：領導不經 `dk-msg`、直接用 `SendMessage` 續傳時，在對方第一次呼叫工具之前標記還在，也查不到「又被指派」。建議列進 SUBAGENTS.md 的限制。

## 檔案所有權
- 成員之間沒有重疊。獨佔資源欄寫「—」合理：沒有共用服務，bats-core 已先放好。
- 遺漏（併入【必改 4】，不另計）：`.dkbo/lib/brief.sh`、`.dkbo/templates/brief.md`，以及對應測試 `tests/unit/15_brief_lib.bats`、`tests/unit/18_wave_open.bats`。建議給 backend-misc。
- 跨人測試（建議先講好）：`25_docs_subworker.bats:93` 斷言 brain 篇有「雜務固定用多窗格」。brain 篇是 light 的，這個測試檔是 subs 的；light 一改就紅，要由 subs 換期望值。
- `25_docs_clearchore.bats`、`25_docs_wsrepo.bats` 也斷言 brain 篇的內容，沒有人擁有。原句保留就不用動；要動照 process 13:52 的裁定升報。

## 波次切法
- 一波三人可行：交會點都有契約，也都有指定擁有者。light 用到 subs 的 `dk_sub_stopped`，但簽名與回傳值已寫死，可以先用替身測，不必等。
- 審查欄 `claude claude` 兩位，跟「大」相稱。級別標「大」正確：會改 `dk-chore-close`、`dk-wave-close`、`dk-task-close`，都在 `DK_RISK_PATHS`。
- misc 的文件要對照 light、subs 的實作核對，但三人同時跑，misc 可能先做完，那時核對的是半成品。建議完成條件加「light、subs 都 done 之後，由領導續傳訊叫 misc 再核對一次」，剛好也是「續用原本那位」。

## Minor
- 每項分開 commit（request 開頭）：全域約束只寫「commit 由領導分項做」。`dk-wave-close` 會自己 `git add -A` 併成一個 commit（`dk-wave-close:281`），所以領導要在結波**之前**分好；`skills/run/SKILL.md`、README 會同時含好幾項的改動，要拆段。建議把這個順序寫進約束。
- 員工一律 opus/low（request「做法」段）：波次表三位都是 L，L 檔預設是 opus/medium，brief 沒寫要帶 `--effort low`。process 的裁定只講審查員，建議在波次表或約束補一句。
- AC1：沒寫 `--light` 跟 `--tier`、`--cwd`、`--code` 同時給時怎麼辦，建議寫明擋下或忽略。
- AC5：起點就紅的測試在輕量路線沒有出路（`dk-known-red` 是給任務用的），雲端容器這類環境會一直收不了尾。建議寫明「照擋，改走完整流程」，免得員工自行放寬。
- AC6：實際改到的檔超出 `--files` 時沒說要不要提醒，建議至少印一行警告並寫進紀錄。
- AC14：沒寫 `--parallel` 跟 `--shard`、`--list` 併用時怎麼辦，建議 exit 2。
- brain 篇有 ≤40 行的測試上限（`25_docs_wsrepo.bats:147` 等），輕量路線的細節宜放別處、brain 只留指路。

## 測試
不適用：計畫審查，沒有改程式。只做唯讀查證：讀上面列出的檔，並呼叫 `dk_risk_path` 比對四個路徑。沒有跑任何 bats。

## 結論
要改 4 處
