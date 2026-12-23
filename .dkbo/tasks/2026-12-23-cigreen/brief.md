# CI 修綠
來源：人的口頭需求   需求原文：request.md
分支：dk/cigreen   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併並關 tab   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
讓 GitHub Actions 的 `shellcheck` 與 `bats` 兩個 job 回到綠：修掉 shellcheck 0.12.0 的 12 條警告（11 條是真的競態，修程式；1 條誤報，加註解），CI 的檔案清單補齊並由測試守住，順手修一條 `LC_ALL=C` 下會紅的測試。
不做：鎖定 CI 的 shellcheck 版本、全域關閉 SC2337、改任何腳本的對外行為或訊息、push、升版。

## 全域約束
bash 3.2+，不得使用 bash 4 語法；不新增依賴、bin、skill、settings 鍵、環境變數
SC2337 一律改寫程式（here-string 或 `case`），不得用 disable 註解壓掉，也不得改 `.dkbo/.shellcheckrc`；改寫不得改變成立與不成立的條件，包括輸入是空字串、上游指令失敗、上游沒有輸出三種情形
shellcheck 0.12.0（在 PATH）零警告；舊版無法在本機驗，以註解同時保留舊代碼 SC2317 與新代碼 SC2329 為準
既有測試語意不變：不刪、不放寬；否定斷言用 tests/helpers.bash 的 refute_grep 或 refute，不得寫 `! cmd`
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-23-cigreen.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核，完整測試一次要十幾分鐘：過程只跑相關測試檔，完整測試只在交件前跑一次

## 驗收標準
- [ ] AC1 （SC2337）request.md 列的 11 處都改寫成沒有「管線接 `grep -q`」的寫法，判準是 shellcheck 0.12.0 的 SC2337 為 0，另用 grep 掃過 `.dkbo/bin/*`、`.dkbo/lib/*.sh`、`.dkbo/kinds/*.sh`、`.dkbo/install.sh`、`.dkbo/hooks/dk-guard`、`tools/changelog-release`、`tests/run.sh`，掃描指令與逐條排除理由寫進 report。行為不變：report 逐處寫出改前改後在「命中、不命中、上游沒有輸出（含空字串）、上游指令失敗」四種情形的結果（上游只是 `printf`／`echo` 變數的，最後一種寫不適用）；注意 here-string 會替空內容補一個換行、也會吞掉上游的回傳值；特別是 `dk-spawn:96`（上游是函式加 `sed`，查不到成員時不得讓 `set -e` 中止）、`dk-task-close:321`（`report.md` 不存在時照舊印提醒而不中止）、`dk-watch:19`（行程不存在回非零）、`dk-watch:136`（樣式與內容原樣，不分大小寫）
- [ ] AC2 （SC2329）`dk-msg` 的 `queue_leave` 前的註解改成 `# shellcheck disable=SC2317,SC2329` 並保留原因；其他檔不加任何 disable
- [ ] AC3 （CI 清單）`.github/workflows/ci.yml` 的 shellcheck 指令補上 `.dkbo/hooks/dk-guard`、`tools/changelog-release`、`tests/run.sh`，與 `37_shellcheck.bats` 的 `sc_targets` 同一個集合。`37_shellcheck` 新增一條測試守住兩邊一致：從 ci.yml 取出 `run: shellcheck ` 開頭且不是 `--version` 的那一行，在 `$REPO_ROOT` 展開它的 glob，與 `sc_targets` 兩邊各自用 `LC_ALL=C sort` 排序後逐行相同；這條只讀檔，沒裝 shellcheck 也要跑（不受該檔 `setup` 的 skip 影響，做法自選，但既有三條的 skip 行為不變）。對舊的 ci.yml 這條是紅的
- [ ] AC4 （locale）`25_docs_policy.bats` 的全形括號配對斷言（`o=${line//[^（]/}` 那段）改成不受 locale 影響、語意相同；`LC_ALL=C tests/run.sh tests/unit/25_docs_policy.bats` 與 `LC_ALL=C.UTF-8` 都綠。同檔若有其他只在 `LC_ALL=C` 紅的斷言，同類寫法就一起修；不同類的紅 `[ESCALATE]`
- [ ] AC5 `.dkbo/tasks/BACKLOG.md` 刪掉已修的兩列：parallel 整枝評議 Minor 5（ci.yml 清單）、brloop 整枝評議第 2 輪 Minor 2（全形括號斷言），其他列一字不動。`changes/2026-12-23-cigreen.md`：`- fix(ci): …` 一條、`- test: …` 一條、`- 測試：+<M>（37_shellcheck <M>）` 一條填實際值，格式照 `changes/README.md`
- [ ] AC6 `shellcheck`（0.12.0）對 `sc_targets` 的檔案集合零警告；`tests/run.sh` 全綠且 `37_shellcheck` 沒有 skip；report「## 測試」附改前的紅（shellcheck 12 條、AC3 新測試、AC4 在 `LC_ALL=C` 的紅）與改後的綠。只能宣稱「本機仿 CI 是綠的」：CI 是否轉綠要等 push 後確認，report 不得寫成 CI 已修好

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | .dkbo/bin/dk-brief-review, .dkbo/bin/dk-spawn, .dkbo/bin/dk-task-close, .dkbo/bin/dk-task-new, .dkbo/bin/dk-watch, .dkbo/bin/dk-msg, .github/workflows/ci.yml, tests/unit/37_shellcheck.bats, tests/unit/25_docs_policy.bats, .dkbo/tasks/BACKLOG.md, changes/2026-12-23-cigreen.md | .dkbo/lib/**, .dkbo/kinds/**, .dkbo/hooks/**, tools/**, changes/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | 修 12 條警告、CI 清單與守門測試、locale 斷言、BACKLOG 與小檔（AC1–AC6） | M | AC1–AC6 過 | 預設 |
