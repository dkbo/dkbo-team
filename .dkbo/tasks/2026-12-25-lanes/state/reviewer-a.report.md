# reviewer-a 報告（波 1，逐條核對驗收；第 2 次，複看修正後的差異包）
結論：Important 0 條。上次的 Minor M1–M5 都修對了，這次沒有新增。改過的 AC5、AC6 符合，三份 README 的敘述與實作一致。
差異包是 07:53 重打的 `waves/1.diff`；下面的 `file:line` 都以修正後的檔為準。

## 規格合規
- ✅ AC1 級別：`.dkbo/bin/dk-brief-check:211-227`、取值 `.dkbo/lib/brief.sh:25-33`、範本 `.dkbo/templates/brief.md:5`。測試 `tests/unit/16_brief_check.bats:512-552`（四個合法值、非法值與空值、三種不合的 FAIL／WARN、舊 brief）、`tests/unit/15_brief_lib.bats:113-131`。
- ✅ AC2 檢查方法：`.dkbo/bin/dk-brief-check:239-248`、範本 `.dkbo/templates/brief.md:13-14`。測試 `tests/unit/16_brief_check.bats:553-585`，缺 0 條、缺 2 條、空白、舊 brief 四種都有。
- ✅ AC3 統計：`.dkbo/bin/dk-metrics:99`（解析）、`:375`（單一任務）、`:416`（三行彙總）、`:481-482`（併入、未分級）；新變數 `S_flow` 與審查等級的 `S_level` 分開。測試 `tests/unit/41_metrics.bats:730-795`。
- ✅ AC4 快照：`.dkbo/bin/dk-brief-review:43-46`，兩條開輪路徑都在派工前呼叫。測試 `tests/unit/28_brief_review.bats:425-440`。
- ✅ AC5 窄版（新版）：五個條件在 `.dkbo/bin/dk-brief-review:68-76`，「不是佇列任務」改認 `dk_brief_queued`（`.dkbo/lib/review.sh:213-216`）；切片在 `:77-92`，`DIFF` 仍是最後一個鍵；新要求的級別審法在 `:90` 於 render 之後插入，標的是現在的級別。測試 `tests/unit/28_brief_review.bats:441-494`：窄版、其餘六種、格式段逐字比對，加上級別那一句（`:451`）與移出佇列後仍整份重讀（`:456`）。
- ✅ AC6 收尾（新版）：`.dkbo/bin/dk-task-new:86-108`、`:168-174`，`.dkbo/lib/review.sh:213-246`。新增的三點都有：(1) 現在標 `中` 而唯一有效輪的快照是大、沒有級別行或快照不在，要 2 個有效輪（`dk-task-new:89-96`；`中（人指定）` 與快照本來就是中的照舊 1 輪）；(2) 照抄 `<怎麼處理>` 不算交代（`review.sh:222`）；(3) 建任務時佇列目錄在，就在 `.task.env` 記 `DK_QUEUED="1"`（`dk-task-new:256`），移出佇列後仍不收尾。`dk_env_set` 只改同名的鍵，記號不會被後續改寫洗掉。測試 `tests/unit/05_task_new.bats:414-487`、`tests/unit/44_queue.bats:330-343`；後者真的跑 `dk-queue remove`，並拿掉記號對照。
- ✅ AC7 級別凍結：合法性 `.dkbo/bin/dk-task-new:161-167`（在任何 process 行之前），記行 `:214`（在 gate1-auto、over-cap、gate1 approved 之前）。測試 `tests/unit/05_task_new.bats:488-509`、`tests/unit/44_queue.bats:344`。
- ✅ AC8 reviewer 看級別：`.dkbo/bin/dk-brief-review:61-67`，render 之後插入，第 1 輪範本沒動。測試 `tests/unit/28_brief_review.bats:495-515`。
- ✅ AC9 端到端：`tests/unit/05_task_new.bats:510`；base 上的紅附在 backend-gate 的 report（我沒有重跑這個取紅）。
- ✅ AC10 分級規則：`.dkbo/LEADER.md:12-16`、`:10`（不跳轉的例外）；`.dkbo/skills/plan/SKILL.md:3`、`:10`；`.dkbo/skills/brain/SKILL.md:13-16`，危險類別沿用既有的 `:25`。測試 `tests/unit/25_docs_lanes.bats:23-59`；`25_docs_clearchore.bats` 的六個詞已改到 `LEADER.md` 驗，其餘斷言沒動。
- ✅ AC11 grill：`.dkbo/skills/plan/SKILL.md:12`，九點都在。測試 `tests/unit/25_docs_lanes.bats:60-69`。
- ✅ AC12 審查規則：`.dkbo/skills/plan/SKILL.md:16`、`:17`、`:24`。測試 `tests/unit/25_docs_lanes.bats:70-83`；`25_docs_policy.bats` 沒改。
- ✅ AC13：三檔合計 18075 bytes（≤18089）；行數 28／37／25。
- ✅ AC14 說明文件：`.dkbo/README.md:134-136`、`:138`、`:143`、`:197`，`README.md:35`，`README.en.md:35`，`changes/2026-12-25-lanes.md`。測試行 +73 與各檔 `@test` 的實際增數相符（23＋2＋10＋12＋16＋6＋4）。
- ✅ AC15 測試閘：修正後我在暫存 clone 跑到 exit 0、622 條全綠；backend-gate、backend-docs 修正後的 report 也都是 exit 0、622 條。最後以結波那次為準。
- — AC16：結波後看 PR 的 CI，不在本審查範圍。

README 與實作逐點對過（`.dkbo/README.md:135-136`、`README.md:35`、`README.en.md:35`、`changes/2026-12-25-lanes.md:3`）：有效輪數、自行由大改中要 2 輪、`中（人指定）` 例外、快照三種情況、逐條交代、照抄範例不算、`dk-brief-check` 沒有 FAIL、佇列記號與移出後仍算，全部相符。頂層 README 是簡寫，沒有說錯。

全域約束：23 個改動檔都在三位的所有權內；`tier.sh`、`dk-tier`、`dk-chore-close`、`dk-task-close`、`VERSION`、`CHANGELOG.md`、`helpers.bash`、`tests/stub/` 都沒動；既有測試只有 `25_docs_clearchore.bats` 改斷言，屬於允許的例外，report 有列新舊。沒看到 bash 4 語法（只讀碼判斷，這台是 bash 5.2）。shellcheck 沒在本機跑，由 CI 判。

## Important
無。

## Minor
先前累積的 Minor：切片那一段是空的，沒有東西要判。

上次的五條都修對了，沒有剩下必須在 merge 前改的：
- M1 已修 `.dkbo/LEADER.md:7`：補回「任務結束前」，與 `.dkbo/bin/dk-task-close:67` 一致。
- M2 已修 `.dkbo/README.md:135`：改成「有必改時至少審 2 輪」。
- M3 已修 `.dkbo/skills/plan/SKILL.md:16`：補上「新的一輪照同一套規則」。原句是「照樣要收斂」，現在多了收尾，新寫法才對。
- M4 已修 `.dkbo/skills/plan/SKILL.md:16`：改成「審查沒過時不關 reviewer 的 pane」。
- M5 已修 `.dkbo/skills/brain/SKILL.md:31`：補回「雜務本身沒事」，並加上先救出成果再 `--abandon`。

這次為了省字又刪了兩處，都不是規則：plan 篇第 7 步「只給 brief，人看不出…」是理由，要交給人的東西沒少；第 2 步 `--from` 那句只是縮短。

## 刪減核對（領導 [TASK] 追加）
逐條比對 `defbed5` 與現在的三個檔，「仍有效的規則被刪」只有 M1、M3、M5，三條都已補回。下表的判定是第一次審時寫的。

| 刪掉的 | 判定 |
|---|---|
| `LEADER.md` 的 `settings.env` 逐鍵清單 | 可刪：12 個鍵在 `.dkbo/settings.env` 都有註解，`.dkbo/README.md` 也都提到。下游舊安裝的 `settings.env` 可能沒有註解，要查 README（backend-docs 已寫在疑慮） |
| `LEADER.md` 三階段表格併成一段 | 可刪：叫法、職責、規範路徑都還在 |
| `LEADER.md`「任務結束前」 | **不該刪**，見 M1 |
| `LEADER.md` ruling 的「只影響本任務者只記 process」 | 可刪：留下的「影響其他任務的另複製一行」已含這個意思 |
| `LEADER.md` 的 exact／guess 標記 | 可刪：`dk-kind` 列表自己會標 `(guess)`，不影響怎麼做 |
| brain 篇的回話理由、漏收的例子、`dk-chore-tidy` 細節 | 可刪：先等閒、看 `messages.log`、沒雜務在跑才歸檔，三個動作都還在 |
| brain 篇的三選一與「照建議就直接做」 | AC10 要求拿掉；撞到在線成員時仍會問併入或延後 |
| brain 篇 `[BLOCKED]` 的守望說明 | 可刪：動作（切過去按審批）還在 |
| brain 篇 `git clean` 的「雜務本身沒事」 | 建議補回，見 M5 |
| plan 篇第 1 步的 `.task.env` 欄位與理由 | 可刪：腳本行為，不是領導要做的事 |
| plan 篇第 2 步「不摘要、不改寫」「連結會死」 | 可刪：「逐字」還在，`templates/request.md` 開頭也完整寫著 |
| plan 篇第 3 步的占位 glob 理由 | 可刪：禁令與 `—` 的寫法還在，`dk-brief-check` 的 FAIL 訊息會講原因 |
| plan 篇第 3 步拆人的「接口能寫進共用契約」 | 可刪：`dk-brief-check:195`、`:207` 的 WARN 會講；同角色要有契約那句還在 |
| plan 篇第 4 步的 WARN 長列舉 | 可刪：三種情況與處理方式都還在 |
| plan 篇第 5 步的別名說明、「早記省不了時間」 | 可刪：等全員、先補派、不先記 skipped 都還在 |
| plan 篇第 6 步「新的一輪照樣要收斂」 | 建議補回，見 M3 |
| plan 篇第 6 步「你不得自己判斷夠了」 | 可刪：收尾條件由 `--gate1` 守，到上限的訊息（`.dkbo/lib/review.sh:252`）仍寫著 |
| plan 篇「決定不做」的說明 | 可刪：指令還在 |

## 測試
### 紅
不適用: 審查波，不寫測試。這次修正的紅採用 backend-gate（5 條）與 backend-docs（2 條）report 的紀錄，沒有重跑。
### 綠
都在 `/tmp` 的暫存目錄跑，沒有寫進 worktree；跑完後 23 個檔與 worktree 逐一相同。
- 測試閘（修正後）：`git clone` worktree、疊上 23 個改動檔，跑 brief「## 測試閘」的 `ls … | xargs -P4 … tests/run.sh {}`（沒跑前面的 `tests/run.sh --version`）
  → exit 0；30 個檔共 622 條，ok 622（含 skip 11）、not ok 0。
- 位元組與行數：`cat .dkbo/LEADER.md .dkbo/skills/{brain,plan}/SKILL.md | wc -c` → 18075；行數 28／37／25。
- 第一次審時跑的（修正後沒有重跑）：29 份既有 brief 的 `dk-brief-check` 新舊輸出與退出碼逐字相同；`dk-metrics --all` 只差本任務的進行中時長。這兩支腳本之後沒有再改。
- 沒驗的：shellcheck（這台沒裝）、bash 3.2 與 macOS 的 awk（這台是 bash 5.2、mawk）、整套測試（交給 PR 的 CI）。
