# 流程分級與精簡審查
來源：人的口頭需求   需求原文：request.md
分支：dk/lanes   worktree：（/dkbo-run 交棒時建立）
結案方式：等人   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
領導先把請求判成小／中／大，用一句話講級別與原因，人可以改；小走雜務，中走精簡計畫，大先追問（grill）再走完整計畫。
計畫審查預設 1 輪，第 2 輪只複查改過的地方，第 3 輪預設不做，計畫改動很大時由領導自己再開；每條驗收標準都寫檢查方法。
不做：結波前實際操作驗證、定期自動維護、新報表、改波審查與自動合併的條件、替佇列與 BOSS 派的題放寬任何閘。

## 名詞
- **流程級別**（brief 標頭鍵仍是 `級別：`，以下簡稱級別）：開工前判，決定計畫流程走多深。跟 `dk-tier` 的**審查等級**（small／medium／heavy，程式寫完後照 diff 判、決定派幾位程式審查）是兩件事，互不換算；給人看的輸出與說明文件一律寫「流程級別」。
- **級別值**：brief 標頭的 `級別：` 那一行，值只有 `中`、`大`、`中（人指定）`、`大（人指定）`。小不開任務，沒有 brief。沒有這一行＝舊任務，所有腳本行為與現在逐字相同。
- **有效輪**：至少一位 reviewer 交出結論的一輪（現有定義，`dk_brief_tally`）；全員 skipped 的不算。
- **收尾**：最後一個有效輪仍有必改時，領導改完 brief、逐條交代，不再開一輪就過關卡①。

## 全域約束
bash 3.2+，不得使用 bash 4 語法；不新增依賴；shellcheck 零警告（這台沒裝，由 GitHub CI 判，report 寫明沒在本機跑）
危險類別只有 `.dkbo/lib/tier.sh` 與 `DK_RISK_PATHS` 一份（`25_docs_tier.bats` 守）：規則文字與腳本都只引用，不另列一份類別清單；不改 `lib/tier.sh`、`dk-tier`、`dk-chore-close`
沒有 `級別：` 行的 brief 與既有任務紀錄：所有腳本的輸出、退出碼、process 行不變；既有測試不刪、不放寬、不改斷言（例外：斷言的是本任務改掉的規則文字時，由該檔擁有者改，report 逐條列出舊斷言與新斷言）
`dk-task-new --gate1 --auto` 與 `dk-task-close --auto` 的放行條件一條都不變鬆：佇列與 BOSS 派的題不論級別、不論 `--gate1` 有沒有帶 `--auto`，仍要最後一個有效輪必改為 0（人授權的 `--over-cap` 照舊）
grill 只參考概念，文字自己寫，不複製、不安裝 Matt Pocock 的 skill
行數上限照舊：`LEADER.md` ≤30、plan 篇 ≤25、brain 篇 ≤40、run 篇 ≤60；規則越短越好，能刪就刪
文案是繁體中文；本倉是 public，不寫下游專案名
不改 `.dkbo/VERSION`、`CHANGELOG.md`、`tests/helpers.bash`、`tests/stub/`；條目寫進 `changes/2026-12-25-lanes.md`（格式見 `changes/README.md`）；成員與執行領導不推任何東西；結案合回 `claude/lanes-run`，推送與開 PR 到 `beta` 由協助使用者的 session 用 `gh api` 做，不用 `dk-ship`（`pr` 會被 `DK_PR_BASE` 擋下，`deliver` 在這台沒驗證過）
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用）
測試：過程只跑自己的相關檔；交件前跑一次「測試閘」那條指令，不在這台跑整套（原因見 request.md 的環境事實）
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`

## 測試閘（人在關卡①同意）
`dk-wave-close` 在這台跑下面這一條，寫在不進版控的 `.dkbo/settings.local.env`（`DK_TEST_CMD`），`settings.env` 不動。沒用 `beta` 的預設 `tests/run.sh --changed origin/beta`：這次的改動會選到 51 個檔，其中有未改動就紅的（這台容器造成，如 `11_chore`），所以退回人先前同意的 18 組。其餘交給 PR 的 CI。
```
tests/run.sh --version && ls tests/unit/{04,05,10,15,16,18,24,25,28,29,30,35,36,37,41,44,46,47}_*.bats | LC_ALL=C.UTF-8 xargs -P4 -I{} tests/run.sh {}
```

## 驗收標準
- [ ] AC1 （級別，backend-check）`dk-brief-check`：`級別：` 的值不在四個合法值內（含空值）→ FAIL 並列出四個值；`中` 而波次表超過 1 波、成員超過 3 位或任一列難度是 L → FAIL，訊息寫明哪一條不合、改成 `大`；`中（人指定）` 同樣情況只 WARN；沒有這一行 → 輸出不變。`templates/brief.md` 標頭有 `級別：大` 與合法值說明（預設取高的一級）（檢查：`16_brief_check.bats` 四個合法值、非法值、三種不合的 FAIL 與 WARN、舊 brief 各至少一條，`15_brief_lib.bats` 測取值）
- [ ] AC2 （檢查方法，backend-check）有 `級別：` 行的 brief，每條驗收標準的同一行都要有「檢查：」加非空內容，缺的 → FAIL 並逐條點出是第幾條；沒有 `級別：` 行的不檢查。範本的 AC 範例改成帶檢查方法的寫法，附「能用數字就用數字」（檢查：`16_brief_check.bats` 缺 0 條、缺 2 條、「檢查：」後空白、舊 brief 共 4 種情況各一條）
- [ ] AC3 （統計，backend-check）`dk-metrics <任務>` 的「計畫審查」段在有 `level` 行時多印一行 `流程級別：<值>`（既有的「審查等級」輸出不動；程式裡已有 `level`／`S_level` 指審查等級，新變數另取名，不得共用）；`dk-metrics --all` 的彙總對 中、大、未分級 各印一行 `流程級別 <級>：N 個任務，計畫審查有效輪平均 M`（M 取 1 位小數，沒有有效輪的任務不進平均、全無則 `—`；「人指定」併入該級；沒有 `level` 行算未分級）；收尾的任務輪數與走勢照實算，不多算一輪；沒有任何 `level` 行時不印這三行、輸出不變（檢查：`41_metrics.bats` 用暫存任務驗混合三級的數字、收尾任務的輪數、全無 `level` 行時輸出不變、同時有 `tier` 與 `level` 行時兩者各自算對）
- [ ] AC4 （快照，backend-gate）`dk-brief-review` 每開一輪存 `briefs/brief.r<N>.md`＝該輪 reviewer 讀的 brief：該輪已有 round 行時不覆寫，還沒有就覆寫（檢查：`28_brief_review.bats` 驗第 1 輪、第 2 輪、輪內補派不覆寫、派工失敗後重跑會更新）
- [ ] AC5 （第 2 輪只複查改過的地方，backend-gate）有 `級別：` 行、不是佇列任務、前面恰好 1 個有效輪、這位續看的人在那一輪交過結論、那一輪的快照存在，五條都成立才拿到窄版切片：附那一輪快照到現在的 diff，附 AC8 那一句級別審法，要他讀 diff、改過的段落、引用到改過內容的段落，並逐條核對前一輪必改有沒有真的解決；報告的「結論」格式與現在相同。其餘（替補、已有 2 個以上有效輪、第 1 輪全員 skipped、佇列任務、沒有 `級別：` 行、快照不在）照舊用整份重讀的切片；提醒：`dk_render` 依序逐鍵取代，diff 那個鍵放最後一個傳，免得 diff 裡的 `{{…}}` 又被換掉（檢查：`28_brief_review.bats` 窄版一條、其餘六種各一條，窄版驗 diff 內容真的在切片裡、結論格式與第 1 輪範本逐字相同）
- [ ] AC6 （收尾，backend-gate）`dk-task-new <short> --gate1` 在最後一個有效輪必改 K>0 時，下列三條都成立就放行，任一不成立就 exit 1、列出不成立的條件與下一步：(1) `中` 至少 1 個有效輪、`大` 至少 2 個有效輪（各含人指定）；現在標 `中`（不含人指定）而唯一有效輪的快照級別是大、沒有級別行或快照不在，也要 2 個；(2) process 在該輪 verdict 之後有（照抄範例的 `<怎麼處理>` 不算交代） `brief-review settled <N>: …`，每位 reviewer 的必改逐條錨定交代 `<別名>#1:` 到 `<別名>#k:`（可分多行；自由文字裡提到的不算）；(3) 腳本自己跑一次 `dk-brief-check` 沒有 FAIL（收尾之後沒有下一輪會替它跑）。放行時把 settled 各條印到 stdout。沒有 `級別：` 行，或是佇列任務（`dk_queue_dir` 存在，或建任務時在 `.task.env` 留了佇列記號；移出佇列後仍算，不論帶不帶 `--auto`），不接受收尾，照現在的規則。帶 `--over-cap` 的照現在的規則判，不看收尾；到上限而三條都成立時，不帶 `--over-cap` 也能收尾（檢查：`05_task_new.bats` 中第 1 輪過、大第 1 輪擋、大第 2 輪過、大第 1 輪 skipped 而第 2 輪有必改擋、少交代一條擋、錨定不對擋、舊 brief 擋、verdict 之前寫的 settled 擋、`dk-brief-check` 有 FAIL 擋，各一條；`44_queue.bats` 加兩條：佇列任務有完整 settled，跑 `--gate1` 與 `--gate1 --auto` 都不放行，各一條）
- [ ] AC7 （級別凍結，backend-gate）`--gate1` 放行時記一行 `level <標頭的值>`（在 `gate1-auto`、`brief-review over-cap`、`gate1 approved` 各行之前，這三種行的既有相鄰順序不變），沒有 `級別：` 行就不記；值不合法 → 在記任何行之前 exit 1。之後改 brief 不影響統計（檢查：`05_task_new.bats` 驗四個值、非法值時 process 行數不變、舊 brief 沒有該行）
- [ ] AC8 （reviewer 看級別，backend-gate）第 1 輪計畫審查切片在有 `級別：` 行時多一句：預計會改到 `dk-tier` 的危險類別或 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。沒有 `級別：` 行時切片不變；提醒：`28_brief_review.bats` 把第 1 輪切片跟用固定鍵 render 的範本逐字比，這一句要在 render 之後由腳本插入，不要在範本加新占位符（檢查：`28_brief_review.bats` 中、中（人指定）、沒有這一行各一條）
- [ ] AC9 （端到端，backend-gate）一條測試走完：`級別：中` 的任務，第 1 輪報告必改 2 處 → 記 verdict → `--gate1` 被擋 → 改 brief 並記 settled → `--gate1` 過，process 有 `level 中` 與 `gate1 approved`（檢查：該測試綠，且在 base 上會紅，紀錄附 report）
- [ ] AC10 （分級規則，backend-docs）`LEADER.md` 有唯一一份判斷規則，內容照下面「級別的判斷規則」，brain、plan 只引用不重寫；`25_docs_clearchore.bats` 對 brain 篇驗的「原因清楚、同一模組、三處以內、guard、授權、合併這類安全閘」六個詞改到 `LEADER.md` 驗（最後一個拆成「安全閘」與「合併」分開驗），其餘斷言不動。plan 篇寫明中的簡短計畫：不 grill、1 波、審 1 輪、驗收標準以 8 條為度，只有一位成員時共用契約只留表頭，不寫名詞與做法段。plan 篇另寫：先判級、一句話告訴人級別與原因；判成小就不開任務、改照 brain 篇派雜務（首段提示已指定跑 `dk-task-new` 的至少是中；`LEADER.md` 的「不互相自動跳轉」與 plan 篇開頭的「不派工」同步補上這個例外）；人改級別時標頭寫「（人指定）」並記一條帶人原話的 `ruling:`。brain 篇：判成小、沒撞在線成員的檔時，講一句就直接派雜務，不再列選項等人選；雜務做完被 `dk-chore-close` 判出危險類別時照 brain 篇現有那一條（改開任務，人親口放行才 `--allow-risk`），不另訂規則（檢查：`25_docs_lanes.bats` 驗三檔各自的關鍵句，且「拿不準選高一級」這句在三檔裡只出現在 `LEADER.md`；`LEADER.md` 的規則提到 `dk-tier` 與 `DK_RISK_PATHS`）
- [ ] AC11 （grill，backend-docs）plan 篇寫明：只有大、寫 brief 之前做；查程式碼就知道的不問；一次一題並附建議答案；最多 5 題；需求清楚就不問；人說「照建議」就停問、剩下的照建議；一定要弄清楚怎樣算做好、怎麼檢查；問題與人的回答逐字寫進 `request.md` 的 `## 追問` 段，標明哪句是領導問的；佇列與 BOSS 派的題不問（檢查：`25_docs_lanes.bats` 對以上 9 點各驗一個關鍵句）
- [ ] AC12 （審查規則，backend-docs）plan 篇第 5、6 步寫明：第 1 輪必改為 0 就過，有必改時中改完可收尾、大至少審 2 輪；第 2 輪只複查改過的地方；計畫改動很大時領導自己再開一輪（規範文字，不由腳本判；附一句依據：改了目標、級別、成員、波次表或共用契約，或驗收標準大幅增刪）；`settled` 的寫法照共用契約；不採納的必改另記 `ruling:`；「佇列任務」段寫明仍審到必改為 0；第 7 步交給人看的內容加上級別（審查途中改過就寫明從哪級改成哪級）與「修好了但沒有再複審」的必改清單，由人決定要不要再審（檢查：`25_docs_lanes.bats` 驗關鍵句，`25_docs_policy.bats` 舊斷言除規則已改者外不動）
- [ ] AC13 （越短越好，backend-docs）`LEADER.md`、brain 篇、plan 篇三檔合計 ≤18089 bytes（接上 beta 之後、本任務開工前的大小），行數上限照舊；做不到就 ESCALATE 附差多少；提醒：plan 篇與 `LEADER.md` 有些字句被 `25_docs_autoq`、`25_docs_parallel`、`28_brief_review.bats` 等別人的檔釘住，刪字時保留（檢查：`cat .dkbo/LEADER.md .dkbo/skills/{brain,plan}/SKILL.md | wc -c`，數字寫進 report）
- [ ] AC14 （說明文件，backend-docs）三份 README 的計畫審查與開任務段落照新規則改寫，`.dkbo/README.md` 寫明舊任務不受影響，流程級別與審查等級差在哪（一句），以及 `dk-metrics` 的「未分級」含舊任務和還沒過關卡①的任務；`changes/2026-12-25-lanes.md` 有 `- feat(plan): …` 條目與一條測試行（另兩位把各檔新增條數寫進自己的 report，並用 `dk-msg` 通知 backend-docs，由他最後補齊）；`.dkbo/README.md` 雜務段的「派一位員工或給你三選一」與另抄的一份「原因清楚、同一模組、三處以內」也要改，後者改成指向 `LEADER.md`（檢查：`25_docs_lanes.bats` 用 `changes_text` 驗條目，三份 README 各驗一個關鍵句）
- [ ] AC15 （測試閘，每位成員）「測試閘」那條指令 exit 0；紅的若只屬於同波夥伴還沒寫完的檔，寫進 report，以結波那次為準（檢查：指令與結果寫進各自 report 的「## 測試」）
- [ ] AC16 （結波後，領導與人，不由成員或波審查判）到 `beta` 的 PR，GitHub CI 全綠（檢查：PR 頁面的 checks）

## 級別的判斷規則（AC10 的內容）
由上往下，第一個符合的就是；拿不準選高一級。
1. **大**：預計會改到 `dk-tier` 算危險的東西（`lib/tier.sh` 的通用類別或 `DK_RISK_PATHS`），或時序（守望、背景送訊）、安全閘（guard、授權、關卡、審查）、合併；或要 2 波以上、超過 3 位成員、有難度 L 的工作；或需求本身還有方向要人選。
2. **小**：原因清楚、同一模組、改動三處以內，而且不碰第 1 條任何一項（碰到危險類別的雜務 `dk-chore-close` 不會合併，等於白做）。
3. **中**：其餘——單一功能、1 波做得完、風險低。

腳本守的：值合法、`中` 的三個數量條件、檢查方法、收尾條件、佇列照舊。靠領導判、由計畫審查員複核的：時序、權限、合併這類風險。

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-check | .dkbo/lib/brief.sh, .dkbo/bin/dk-brief-check, .dkbo/bin/dk-metrics, .dkbo/templates/brief.md, tests/unit/15_brief_lib.bats, tests/unit/16_brief_check.bats, tests/unit/41_metrics.bats | .dkbo/**, tests/** | — |
| backend-gate | .dkbo/lib/review.sh, .dkbo/bin/dk-brief-review, .dkbo/bin/dk-task-new, .dkbo/templates/brief-reviewer-plan.md, .dkbo/templates/brief-reviewer-recheck.md, .dkbo/templates/brief-reviewer-diff.md, tests/unit/05_task_new.bats, tests/unit/28_brief_review.bats, tests/unit/44_queue.bats | .dkbo/**, tests/** | — |
| backend-docs | .dkbo/LEADER.md, .dkbo/skills/plan/SKILL.md, .dkbo/skills/brain/SKILL.md, .dkbo/README.md, README.md, README.en.md, tests/unit/04_docs.bats, tests/unit/25_docs_policy.bats, tests/unit/25_docs_clearchore.bats, tests/unit/25_docs_lanes.bats, changes/2026-12-25-lanes.md | .dkbo/**, tests/**, changes/** | — |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| 級別標頭 | backend-check | backend-gate, backend-docs | 標頭一行 `級別：<值>   （說明）`，值為 中、大、中（人指定）、大（人指定）；`dk_brief_level <brief>` 印值：沒有這一行印空、回 1，有就回 0（空值印空），合法與否由呼叫端判；切法同 `dk_brief_finish`。先交這支函式再做其他 | 動它要先 ESCALATE |
| level 行 | backend-gate | backend-check, backend-docs | process 整行 `<時間> level <值>`，值同上；同一任務多條取最後一條 | 動它要先 ESCALATE |
| settled 行 | backend-gate | backend-check, backend-docs | process 整行 `<時間> brief-review settled <N>: <別名>#<i>: <怎麼處理> / <別名>#<j>: …`；`dk_brief_events` 給它自己的類型，不算一輪、不改任何一輪的必改數 | 動它要先 ESCALATE |
| 檢查方法 | backend-check | backend-docs | AC 同一行內 `（檢查：<方法>）` | 動它要先 ESCALATE |

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-check | 級別與檢查方法的機械檢查、統計（AC1–AC3） | M | AC1–AC3、AC15 過 | 預設 |
| 1 | 實作 | backend-gate | 快照、窄版複查、收尾、級別凍結、審查切片（AC4–AC9） | L | AC4–AC9、AC15 過 | |
| 1 | 實作 | backend-docs | 規則文字與說明文件（AC10–AC14） | M | AC10–AC14、AC15 過 | |
