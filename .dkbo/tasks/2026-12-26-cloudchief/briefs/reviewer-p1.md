# 雲端總管說明與派工測試指令 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cloudchief/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cloudchief/brief.md —— 領導的轉換產物

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；不新增依賴；shellcheck 零警告（用 /tmp/claude-0/s/932565319500/scratchpad/sc/bin/shellcheck 跑自己改的腳本）
測試：過程只跑自己的相關檔；交件前跑一次下面「測試閘」那條指令，不跑 `tests/run.sh --changed origin/beta` 也不跑整套（這台約 35 分鐘，整套交給 PR 的 CI）。指令：`tests/run.sh tests/unit/04_docs.bats tests/unit/18_wave_open.bats tests/unit/24_portability.bats tests/unit/25_docs_*.bats tests/unit/29_constraints.bats tests/unit/33_repos.bats tests/unit/35_test_hygiene.bats tests/unit/52_settings_local.bats tests/unit/55_slim_records.bats`
既有測試不刪、不放寬、不改斷言；不改 `tests/helpers.bash`、`tests/stub/`、`tests/run.sh`、`.dkbo/VERSION`、`CHANGELOG.md`
文案是繁體中文、簡短白話；本倉是 public：不寫 email、環境 ID、session 連結、下游專案名
不做：git 倉傳遞層、通知指令、subagent 模式、換 BOSS 機制。順手發現的別的問題寫進 report，不改
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`；不推任何東西

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `中`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cloudchief/state/reviewer-p1.report.md，格式固定
## 需求覆蓋
（逐條對照 request：人要的每一件事，brief 有沒有對應的驗收標準？
  漏的列出來，指明 request 的哪一段沒有被接住）
## 驗收標準可驗證性
（逐條 AC：能不能明確判定過或不過？不能的指出來，並給一個可驗證的改寫）
## 檔案所有權
（成員之間有無重疊或遺漏？有沒有哪條 AC 要動的檔沒有任何人擁有？獨佔資源欄有無漏）
## 波次切法
（順序合理嗎？同一波裡有沒有人其實要等另一個人的產出？共用契約有沒有指定擁有者）
## Minor
（其餘建議）
## 結論
一行，只能是 `可以開工` 或 `要改 N 處`（N = 前四段裡你認為**必須**改的條數）

## 完成
state 檔 `status: done`，然後
dk-msg leader "[DONE] brief-review: <可以開工|要改 N 處>，見 report"
