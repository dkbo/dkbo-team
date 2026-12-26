# backend-check 報告（波 1）
## 做了什麼
- 契約（先交）：`lib/brief.sh` 加 `dk_brief_level`，與 `dk_brief_finish` 共用 `dk__brief_head`，切法一致。已通知 backend-gate、backend-docs。
- AC1：`dk-brief-check` 檢查級別值；`中` 超過 1 波／波次表成員超過 3 位／有難度 L 各一條 FAIL 並寫「改成 大」，`中（人指定）` 只 WARN；`大` 不查數量。`templates/brief.md` 標頭加 `級別：大` 與四個合法值。
- AC2：有 `級別：` 行時，每條 `- [ ]` 同一行要有非空的「檢查：」，缺的逐條 FAIL。範本 AC 改成 `- [ ] AC1 （檢查：）` 加一行說明與範例（沒填就 FAIL）。
- AC3：`dk-metrics` 單一任務多印 `流程級別：<值>`；`--all` 彙總在有任何 `level` 行時多印三行。新變數 `S_flow`／`g_flows`，沒碰 `S_level`。
## 測試
新增 18 條：`15_brief_lib` +2、`16_brief_check` +10、`41_metrics` +6（已通知 backend-docs）。
### 紅
實作前，指令與失敗輸出：
`tests/run.sh tests/unit/15_brief_lib.bats`
`not ok 17 lanes AC1: dk_brief_level 取標頭的級別`（`dk_brief_level` exit 127）
`tests/run.sh tests/unit/15_brief_lib.bats tests/unit/16_brief_check.bats`
`not ok 18 lanes AC1: templates/brief.md 標頭預設 級別：大…`；16 的非法值、中三種 FAIL、人指定 WARN、AC2 缺 2 條、空白、範本共 6 條 not ok
`tests/run.sh tests/unit/41_metrics.bats`
`not ok 38`、`39`、`40`、`41`、`43`（沒有「流程級別」輸出）
其餘新條目斷言的是「行為不變」（合法值照過、舊 brief、缺 0 條、全無 level 行），實作前就綠。
### 綠
`tests/run.sh tests/unit/15_brief_lib.bats tests/unit/16_brief_check.bats` → `1..86`，沒有 not ok
`tests/run.sh tests/unit/41_metrics.bats` → `1..43`，沒有 not ok
### 測試閘（AC15）
brief「## 測試閘」那條（`settings.local.env` 的 `DK_TEST_CMD`，18 組）：rc=0，ok=613、not ok=0、skip=11。跑的當下 worktree 含同波夥伴未 commit 的改動，以結波那次為準。
shellcheck：這台沒裝，沒在本機跑，由 GitHub CI 判。
### 閘外的紅
我先誤跑了 `tests/run.sh --changed origin/beta`（切片沒收「## 測試閘」段）：1355 條有 5 條紅，`09_watch` 2、`11_chore` 2、`26_watch_events` 1。用 `git archive HEAD` 解到暫存目錄只跑這三檔，同樣 5 條紅（中文訊息 ≤200 字兩條、rollback、沒有 flock、訂閱器收尾），所以不是本波改動造成。
### 舊紀錄不變
新舊版（`HEAD`）各放獨立目錄、帶主樹任務紀錄副本比對：29 份舊 brief 的 `dk-brief-check` 輸出與退出碼全同；`dk-metrics --all` 與 30 個任務的單一輸出全同。
## 自我審查
- 既有測試沒刪沒改，三個測試檔只在檔尾追加。
- 第一次比對把 `DK_ROOT` 指到主樹，新腳本配到舊 lib（`dk_brief_level: command not found`），是比對方法錯，重做後 0 差異。
- 改到的檔都在所有權內。
## 疑慮
- 「成員超過 3 位」我按**波次表**裡不重複的成員算，不是所有權表。
- 「第幾條」是 `- [ ]` 行的順位，不是行內的 AC 編號。
- AC2 取該行最後一個「檢查：」；半形 `檢查:` 不認，會 FAIL 並印出正確寫法。
- `--all` 裡沒有 `process.md` 的任務算「未分級」。
- 給領導：`dk-wave-open` 的切片寫「跑一次測試閘那條指令」但沒收那一段，成員容易像我一樣拿錯指令。
