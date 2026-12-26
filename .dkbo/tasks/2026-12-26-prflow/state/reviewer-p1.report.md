# prflow-reviewer-p1 報告（計畫審查，第 1 輪）
標「必改」的共 6 條（M1–M6），其餘是建議。除了 request 與 brief，另以唯讀 grep／git log 核對了幾個前提，出處附在各條。

## 需求覆蓋
| request 的要求 | brief | 判定 |
|---|---|---|
| 任務做完自動開 PR 進 `beta` | AC3、AC7 | 有，但照 AC5 現在的寫法實際上推不出去（M1） |
| GitHub 跑測試，綠了再合 | AC4 | 有，「綠」的定義有洞（M4） |
| 這台和雲端一起開發、互不衝突 | AC2、AC8、AC11 第三條 | 有，主樹上同時 merge 沒有鎖（M6） |
| 這台不用再花半小時跑測試 | AC9 | 有 |
| 任務紀錄要有路進 PR | AC2、AC3 | 有 |
| 私有專案名不再外流 | AC5 | 有 |
| 「一路做到好」 | 結案方式＋process.md 的 ruling | 有；`gh` 未登入、真的開 PR 留給人，已寫在「不做」與 AC12 |

**M1（必改，AC5＋AC2）路徑檢查會擋下每一次交付。**
- `dk-task-close` 在合併前先 commit 一次任務紀錄（`.dkbo/bin/dk-task-close:677`），那時 `.task.env`、`.repos`、切片都還帶家目錄絕對路徑；清成 `~` 的 `dk_scrub_home` 只在最後一次 commit 才跑（`:53`、`:830`）。
- 實查歷史：boss、wsrepo、clearchore、titlerc、shipci、autoq、cifix、minorfix、minorfix3、cigreen、tierstats 的合併前紀錄 commit 都新增了 15–31 行絕對路徑，下一個 commit 才清掉。AC5 查「**每一個** commit 新增的內容」，所以每個任務結案後的 `deliver` 都會 exit 2。
- 執行中的任務不能提早清（`.dkbo/lib/common.sh:209` 的註解：那些路徑還要用），所以也不能只是把 scrub 往前搬。
- 建議改寫，領導擇一寫進 AC5：(a) 絕對路徑只查 `<收件分支>...HEAD` 的最終差異，私有字與 email 仍逐 commit 查，並註明中間 commit 會露出家目錄路徑；(b) 要求結案時合併前的那次 commit 不含未清的路徑，另外講明進行中任務的紀錄 commit 怎麼處理。(a) 改動小；(b) 才真的不外流。

**M2（必改，AC5）被擋下之後沒有出路。** 逐 commit 檢查、又不准改寫歷史或 force push：一旦某個 commit 含命中字，後面再補 commit 也救不回來，工作分支從此永遠交付不了，AC7 每次結案都再建一條待決項。這很容易碰到：
- `git@github.com` 這種遠端網址就符合既有的 email 樣式，本倉 `tests/unit/45_ship.bats` 與 `tests/stub/cli/gh` 都有；這個任務自己的 `56_deliver` 也要放 email 樣本，第一次真的交付就可能被自己的測試擋住。
- 請補三件事：① `git@<主機>:` 形式的遠端網址不算 email；② 誤判時人怎麼放行（例如帶當次原話、只對列出的那幾個 commit 有效，長期同意不涵蓋）；③ 真的外流字時要人做什麼（例如從收件分支另開工作分支，把最終內容重新 commit 成一個），寫進 AC10 與待決項內文。

**M3（必改，AC3）把本倉的 `changes/` 規矩寫死進產品。** `dk-ship` 會裝到所有下游專案，AC3 卻無條件規定「沒有 `changes/` 小檔又動到紀錄以外的檔 → exit 2」。沒有 `changes/` 慣例的專案設了 `DK_PR_BASE` 就永遠不能交付。改寫：只有收件分支上有 `changes/README.md` 時才檢查；沒有的專案跳過檢查，PR 內文只放任務名清單。56_deliver 兩種各一條。

## 驗收標準可驗證性
- AC1、AC2、AC6、AC8、AC9、AC11：可判定。
- AC3、AC5：機制可判定，內容要先修 M1–M3。
- **M4（必改，AC4）「該 head 的所有 workflow run 都完成且全綠」不足以證明測試跑過。** 本倉 `ci.yml` 對所有分支的 push 也觸發，而開發分支的 push 依設計**跳過 bats**；`pull_request` 那一個 run 才真的跑測試與 PR policy。兩者同一個 sha，PR 的 run 晚登記（或因衝突沒產生）時，只看到 push run 就會判綠而自動合併沒測過的內容。現有監看先睡一個間隔（預設 120 秒）只是降低機率，`--interval` 調小就沒了。改寫：「收件分支有 `pull_request` 觸發的 workflow 時，必須看到至少一個 `event=pull_request` 的 run 且全綠；只有 push run 視為還在等，逾時建待決項」，56_deliver 加「只有 push run 綠 → 不合併」。
- AC7（建議）：「不影響退出碼與輸出，只多印一行」自相矛盾，改成「除了多印的那一行，輸出與退出碼不變」。同時請寫明背景行程在最後一次紀錄 commit 之後才開始算要推的 sha，否則 INDEX 的 done 列會漏在這次交付外。
- AC10（建議）：「講清楚」「怎麼處理」不可判定；可列出必含字句（未登入、私有字、衝突、CI 紅、逾時各一句處理方式）交給 `25_docs_prflow` 斷言。
- AC12（建議）：「結案 report.md 寫明…」是領導的事，註明由領導做，免得 dev 誤認。

## 檔案所有權
- 兩人之間沒有重疊。
- **M5（必改，所有權表 backend-ship 列）`tests/helpers.bash` 沒有人擁有，但一定要改。** 測試夾具整份複製本倉的 `.dkbo/settings.env`，只把 `DK_TEST_CMD` 清空。AC1 把本倉設成 `DK_PR_BASE="beta"` 之後，每個夾具都會帶著它：`45_ship` 既有的 `push`／`pr` 測試全部變成 exit 2，結案、雜務、開工的測試也會走新路徑。正解是 helpers 同樣把 `DK_PR_BASE` 清空，否則就得逐檔改既有測試，其中有些檔也沒人擁有。請把 `tests/helpers.bash` 劃給 backend-ship，AC1 加一句「夾具預設 `DK_PR_BASE` 為空」。
- `40_guard.bats` 會直接複製本倉的 `settings.env`，沒人擁有；它只測 guard，預期不受影響，知道就好。
- `dk-boss`、`dk-ws` 不需要改：`dk-boss run` 原樣轉發 `dk-ship` 的參數。`dk-ws` 有一句「之後用 dk-ship push」的提示在這種專案會過時，不急，可記 BACKLOG。
- 獨佔資源：沒有遺漏。

## 波次切法
- 同一波可行：backend-docs 先照契約表寫，等 backend-ship 的 `[DONE]` 再核對，契約都有擁有者，沒有互等。
- **M6（必改，AC2／AC4／AC7／AC8 與共用契約表）主樹上的 merge 要共用既有的鎖。** `sync` 會在主樹 merge 與 commit，而且可能在交付一小時後由背景監看觸發；同時 `dk-task-close`、`dk-chore-close` 也在主樹 merge，它們用 `.sessions/merge.lock` 互斥。brief 只寫了「兩個結案 → 序列化」，沒寫 `sync` 要拿這把鎖。不拿的話，一邊的 `merge --abort` 會丟掉另一邊的 merge。請寫明：`sync` 動主樹的那一段持有 `merge.lock`；等 CI 時不持有；結案起的背景行程不得繼承鎖的 fd；AC8 開工前的 `sync` 只短等，拿不到就照「失敗只警告」走（既有預設會等 30 分鐘）。56_deliver 加一條「鎖被佔用時 sync 不動主樹」。
- 建議：backend-ship 一人扛 9 條 AC，加上 1 核機器約半小時的整套測試，很可能超過 `DK_WAVE_TIMEOUT_MIN=60`。可拆成兩波（波 1：AC1–AC6；波 2：AC7、AC8、AC11 與文件），或至少先記一條 ruling，說明收到 `[TIMEOUT]` 時照常等。

## Minor
- 全域約束說 PR 標題與內文也要過私有字檢查，AC5 只寫 commit 內容與訊息；補進 AC5。工作分支名也會公開（`host/<名字>`），可一併查。
- 主機設定的交互沒定義：`DK_GH="api"`／`"off"` 時 `deliver` 要 exit 2（同 `dk-ship pr`）；`DK_PUSH_MAIN="0"` 擋不擋 `deliver` 要講一句（它不動 `master`，但會動 `beta`）。
- 多 repo 專案寫在「不做」，但沒說設了 `DK_PR_BASE` 會怎樣；建議 AC1 加「多 repo → `deliver`／`sync` exit 2 說明不支援，結案不觸發」。
- AC4「不能合併」：GitHub 剛更新 PR 時 `mergeable` 會短暫是 `UNKNOWN`，應重查，不要直接建待決項。
- AC7：同一個原因反覆失敗（例如一直沒登入 `gh`）時沿用未決的那一條待決項，不要每次結案各建一條。
- backend-docs 擁有 `PROJECT.md` 但沒有 AC 提到它；測試指令改了，請在 AC10 補「同步 `PROJECT.md` 的測試指令行」。

## 測試
不適用: 計畫審查，沒有程式碼可測。只跑了唯讀的 `cat`、`grep`、`git log`、`git show`、`git grep`，沒有跑測試。

## 結論
要改 6 處
