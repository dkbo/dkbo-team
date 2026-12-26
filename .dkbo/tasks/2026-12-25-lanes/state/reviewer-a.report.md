# reviewer-a 報告（波 1，逐條核對驗收）
結論：Important 0 條。Minor 5 條，其中 M1 建議 merge 前改（把一條規則刪成了相反的意思）。

## 規格合規
- ✅ AC1 級別：`.dkbo/bin/dk-brief-check:211-227`、取值 `.dkbo/lib/brief.sh:25-33`、範本 `.dkbo/templates/brief.md:5`。測試 `tests/unit/16_brief_check.bats:512-552`（四個合法值、非法值與空值、三種不合的 FAIL／WARN、舊 brief）、`tests/unit/15_brief_lib.bats:113-131`。
- ✅ AC2 檢查方法：`.dkbo/bin/dk-brief-check:239-248`、範本 `.dkbo/templates/brief.md:13-14`。測試 `tests/unit/16_brief_check.bats:553-585`，缺 0 條、缺 2 條、空白、舊 brief 四種都有。
- ✅ AC3 統計：`.dkbo/bin/dk-metrics:99`（解析）、`:375`（單一任務）、`:416`（三行彙總）、`:481-482`（併入、未分級）；新變數 `S_flow` 與審查等級的 `S_level` 分開。測試 `tests/unit/41_metrics.bats:730-795`。
- ✅ AC4 快照：`.dkbo/bin/dk-brief-review:43-46`，兩條開輪路徑都在派工前呼叫。測試 `tests/unit/28_brief_review.bats:425-440`。
- ✅ AC5 窄版：五個條件在 `.dkbo/bin/dk-brief-review:68-75`，切片在 `:77-91`，`DIFF` 是最後一個鍵；範本 `.dkbo/templates/brief-reviewer-diff.md`。測試 `tests/unit/28_brief_review.bats:441-485`：窄版一條、其餘六種各一條、格式段與第 1 輪範本逐字比對。
- ✅ AC6 收尾：`.dkbo/bin/dk-task-new:86-102`、`:162-168`；`.dkbo/lib/review.sh:213-241`。佇列任務看 `dk_queue_dir`，不論帶不帶 `--auto` 都不收尾；`--over-cap` 照舊判。測試 `tests/unit/05_task_new.bats:413-468`（brief 列的九種都有）、`tests/unit/44_queue.bats:329-337`（兩條）。
- ✅ AC7 級別凍結：合法性 `.dkbo/bin/dk-task-new:155-161`（在任何 process 行之前），記行 `:208`（在 gate1-auto、over-cap、gate1 approved 之前）。測試 `tests/unit/05_task_new.bats:469-490`、`tests/unit/44_queue.bats:338`。
- ✅ AC8 reviewer 看級別：`.dkbo/bin/dk-brief-review:61-67`，render 之後插入，第 1 輪範本沒動。測試 `tests/unit/28_brief_review.bats:486-506`。
- ✅ AC9 端到端：`tests/unit/05_task_new.bats:491`；base 上的紅附在 backend-gate 的 report（我沒有重跑這個取紅）。
- ✅ AC10 分級規則：`.dkbo/LEADER.md:12-16`、`:10`（不跳轉的例外）；`.dkbo/skills/plan/SKILL.md:3`、`:10`；`.dkbo/skills/brain/SKILL.md:13-16`，危險類別沿用既有的 `:25`。測試 `tests/unit/25_docs_lanes.bats:23-59`；`25_docs_clearchore.bats` 的六個詞已改到 `LEADER.md` 驗，其餘斷言沒動。
- ✅ AC11 grill：`.dkbo/skills/plan/SKILL.md:12`，九點都在。測試 `tests/unit/25_docs_lanes.bats:60-69`。
- ✅ AC12 審查規則：`.dkbo/skills/plan/SKILL.md:16`、`:17`、`:24`。測試 `tests/unit/25_docs_lanes.bats:70-83`；`25_docs_policy.bats` 沒改。
- ✅ AC13：三檔合計 18038 bytes（≤18089）；行數 28／37／25。
- ✅ AC14 說明文件：`.dkbo/README.md:134-136`、`:138`、`:143`、`:197`，`README.md:35`，`README.en.md:35`，`changes/2026-12-25-lanes.md`。測試行 +65 與各檔 `@test` 的實際增數相符（20＋2＋10＋10＋14＋6＋3）。
- ✅ AC15 測試閘：我在暫存 clone 跑到 exit 0、614 條全綠。backend-gate 自己那次是 exit 123，紅的一條屬於 backend-docs 當時還沒寫完的檔，現在已綠；backend-check、backend-docs 的 report 都是 exit 0。最後以結波那次為準。
- — AC16：結波後看 PR 的 CI，不在本審查範圍。

全域約束：23 個改動檔都在三位的所有權內；`tier.sh`、`dk-tier`、`dk-chore-close`、`dk-task-close`、`VERSION`、`CHANGELOG.md`、`helpers.bash`、`tests/stub/` 都沒動；既有測試只有 `25_docs_clearchore.bats` 改斷言，屬於允許的例外，report 有列新舊。沒看到 bash 4 語法（只讀碼判斷，這台是 bash 5.2）。shellcheck 沒在本機跑，由 CI 判。

## Important
無。

## Minor
先前累積的 Minor：切片那一段是空的，沒有東西要判。

- M1（**建議 merge 前改**）`.dkbo/LEADER.md:7`：原文「任務結束前你不用手動關那個 tab」被縮成「那個 tab 不用手動關」。結案之後是要人自己關的（`.dkbo/bin/dk-task-close:67` 會印 `herdr tab close`，`.dkbo/README.md:342` 也這樣寫），只有 `merge-close` 會自動關。補回「任務結束前」是 15 bytes，三檔合計 18053，仍在上限內。
- M2 `.dkbo/README.md:135`：「大：…至少審 2 輪」寫成無條件，跟 `:136` 與 plan 篇的「第 1 輪必改為 0 就過」對不上，腳本也是照後者放行。建議改成「有必改時至少審 2 輪」。
- M3 `.dkbo/skills/plan/SKILL.md:16`：「動到必改等級的內容要再 `--recheck` 一輪（已收斂也放行）」少了原本的「新的一輪照樣要收斂」。`--gate1` 仍會擋，`.dkbo/README.md:136` 也還寫著，所以不會放錯，只是領導要被擋了才知道。
- M4 `.dkbo/skills/plan/SKILL.md:16`：「過關前不關 reviewer 的 pane」的「過關」容易讀成關卡①，而 `--gate1` 在 pane 還開著時會擋（`.dkbo/bin/dk-task-new:133`）。後面那句「過了…就逐個 `dk-wave-close`」有講清楚；改成「審查過了之前」就不會誤讀。
- M5 `.dkbo/skills/brain/SKILL.md:31`：`git clean -xdf` 那條刪掉了「雜務本身（pane、worktree、branch）沒事」，只剩 `--abandon`（會清掉分支、不 merge）。領導看不出員工的成果其實還在，可以先救出來再放棄。

## 刪減核對（領導 [TASK] 追加）
逐條比對 `defbed5` 與現在的三個檔，「仍有效的規則被刪」只有 M1、M3、M5；M1 是唯一變成錯的。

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

M1、M3、M5 都補回去約多 96 bytes，會超過 AC13 剩下的 51 bytes；只補 M1 放得下，另兩條要再從別處省字。

## 測試
### 紅
不適用: 審查波，不寫測試。AC9 在 base 上的紅採用 backend-gate report 的紀錄，沒有重跑。
### 綠
都在 `/tmp` 的暫存目錄跑，沒有寫進 worktree；跑完後 23 個檔與 worktree 逐一相同。
- 測試閘：`git clone` worktree、疊上 23 個改動檔，跑 brief「## 測試閘」的 `ls … | xargs -P4 … tests/run.sh {}`（沒跑前面的 `tests/run.sh --version`）
  → exit 0；30 個檔共 614 條，ok 614（含 skip 11）、not ok 0。
- 舊紀錄不變：`defbed5` 與現在的 `.dkbo` 各放一份，對 29 份既有 brief 跑 `dk-brief-check`
  → 輸出與退出碼逐字相同。
- `dk-metrics --all` 新舊比對（先把專案名統一）
  → 只差本任務那一列的進行中時長（898m／900m，兩次執行的時間差），其餘相同。
- 位元組與行數：`cat .dkbo/LEADER.md .dkbo/skills/{brain,plan}/SKILL.md | wc -c` → 18038；行數 28／37／25。
- 沒驗的：shellcheck（這台沒裝）、bash 3.2 與 macOS 的 awk（這台是 bash 5.2、mawk）、整套測試（交給 PR 的 CI）。
