# 雲端總管說明與派工測試指令
來源：人的口頭需求   需求原文：request.md
分支：dk/cloudchief   worktree：（交棒時切）
結案方式：等人   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）
級別：中   （中｜大｜中（人指定）｜大（人指定）；預設取高的一級）

## 目標（≤3 行）
員工切片一定寫明交件前跑哪一條測試指令。
新增 Claude 雲端總管說明，README 只加一小段與連結。

## 全域約束
bash 3.2+，不得使用 bash 4 語法；不新增依賴；shellcheck 零警告（用 /tmp/claude-0/s/932565319500/scratchpad/sc/bin/shellcheck 跑自己改的腳本）
測試：過程只跑自己的相關檔；交件前跑一次下面「測試閘」那條指令，不跑 `tests/run.sh --changed origin/beta` 也不跑整套（這台約 35 分鐘，整套交給 PR 的 CI）。改到 `lib/brief.sh`、`lib/repos.sh`、`templates/brief.md` 的人先單獨跑 `15_brief_lib`、`16_brief_check`、`49_multirepo_close`
既有測試不刪、不放寬、不改斷言；不改 `tests/helpers.bash`、`tests/stub/`、`tests/run.sh`、`.dkbo/VERSION`、`CHANGELOG.md`
文案是繁體中文、簡短白話；本倉是 public：不寫 email、環境 ID、session 連結、下游專案名
不做：git 倉傳遞層、通知指令、subagent 模式、換 BOSS 機制。順手發現的別的問題寫進 report，不改
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`；不推任何東西。需求原文在主樹 `/home/user/dkbo-team/.dkbo/tasks/2026-12-26-cloudchief/request.md`，只讀

## 測試閘
成員交件前在自己的 worktree 跑這一條；`dk-wave-close` 跑的也是它（寫在不進版控的 `.dkbo/settings.local.env`）。未改動的程式上 4 路並行約 80 秒、全綠。
```
tests/run.sh --version && ls tests/unit/{04,18,24,29,33,35,52,55}_*.bats tests/unit/25_docs_*.bats | LC_ALL=C.UTF-8 xargs -P4 -I{} tests/run.sh {}
```

## 驗收標準
- [ ] AC1 （backend）brief 有 `## 測試閘`（標題後可接其他字，如 `## 測試閘（人同意）`）且內文非空白 → 每位成員的切片有 `## 測試閘` 段，內容與 brief 該段逐字相同（檢查：`18_wave_open.bats` 兩種標題各驗一次，內文含反引號與 `&`、`\|`）
- [ ] AC2 （backend）沒有該段或該段只有空白 → 切片的 `## 測試閘` 段印實際生效的 `DK_TEST_CMD`；有 `settings.local.env` 覆寫時印覆寫後的值，並註明來自這台的 `settings.local.env`（檢查：`18_wave_open.bats` 無段、空白段、有覆寫 3 種情況各一條）
- [ ] AC3 （backend）多 repo 時逐 repo 一行：名字、鍵名、指令；沒設的寫明該 repo 沒有測試指令，不退回主 repo 的指令；`DK_TEST_CMD_<名>` 被 `settings.local.env` 覆寫的也印覆寫值並註明來源（檢查：`18_wave_open.bats` 主 repo 有設、一個被本機覆寫、一個沒設）
- [ ] AC4 （backend）生效值是空字串 → 寫明「沒有設定測試指令、結波不跑測試」，並要成員自己跑相關測試寫進 report 的 `## 測試`；`brief-member.md` 的每個佔位符都有被換掉（檢查：`18_wave_open.bats` 用內文不含 `{{` 的 fixture，有段、無段、空字串三種切片 `grep -c "{{"` 都是 0）
- [ ] AC5 （backend）`--refresh` 重產的切片反映改過的測試閘段；`dk-wave-open` 的輸出、退出碼、process 行不變（檢查：`18_wave_open.bats` 一條，加既有 17 條全過）
- [ ] AC6 （backend）`templates/brief.md` 讓領導知道可以加 `## 測試閘` 段、不加會用什麼、段裡要逐字寫出指令、結波實際跑的是 `DK_TEST_CMD` 所以兩者要一致，但新任務預設不會帶出一個非空的測試閘段；`.dkbo/README.md` 補一句，另加一行連到 `CLOUD.md`；`BACKLOG.md` 刪掉「切片沒收 brief 的測試閘段」那一列；`changes/2026-12-26-cloudchief.md` 有 `- fix(run):`、`- docs(cloud):` 與一條測試行（檢查：從範本 render 的 brief 用 `dk_brief_section` 取測試閘為空；grep 範本提示含「逐字」與 `DK_TEST_CMD`；`grep -c 測試閘段 .dkbo/tasks/BACKLOG.md` 為 0）
- [ ] AC7 （backend-docs）`.dkbo/CLOUD.md` 依序有：限制（第一段，含只支援 Claude Code 雲端、本地仍支援 Claude／Codex／agy、其他工具走 PR）、三種角色、流程、授權界線、已知限制、環境設定、交代範本，request.md 的 A 每一點都找得到（檢查：reviewer 逐點對照；`25_docs_cloudchief.bats` 驗 7 段順序）
- [ ] AC8 （backend-docs）沒做過的事都標「未驗證」，產品介面的說法都對得上 request.md 的「寫說明用的事實」並附官方文件連結；不含 email、`env_`、`session_`（檢查：reviewer 逐句對照；`25_docs_cloudchief.bats` 驗 `grep -cE "[[:alnum:]._-]+@[[:alnum:]-]+\.|env_|session_" .dkbo/CLOUD.md` 為 0）
- [ ] AC9 （backend-docs）環境設定附可複製的 setup script，repo 資料夾名用一個變數、只需改一處；script 用暫存 HOME 實跑過一次才寫已驗證，新機器上完整跑沒做過就標未驗證；環境設定另寫三件事：從哪裡建環境並貼 script、網路等級（Limited 加允許套件管理器）、開 session 後先在背景起 `herdr server` 再 `herdr workspace create`；交代範本是一個 code block，含需求、範圍、不做、分支、停下來的條件、開工要等人在那台親口說、結束後做什麼（檢查：把 script 抽出跑 `bash -n` 與 shellcheck 零警告；`25_docs_cloudchief.bats` 在環境設定段 grep `herdr server`、`herdr workspace create`、`Limited`；範本 7 項 grep）
- [ ] AC10 （backend-docs）`README.md`、`README.en.md` 各只加一小段（≤4 行）與連結到 `.dkbo/CLOUD.md`（英文版註明是中文說明），並列進文件清單（檢查：`25_docs_cloudchief.bats` 驗連結；`git diff --stat` 兩檔各 ≤8 行）
- [ ] AC11 （每位成員）測試閘那條指令 exit 0；紅的若只屬於同波夥伴還沒寫完的檔，寫進 report，以結波那次為準（檢查：指令與結果寫進各自 report 的「## 測試」）

## 檔案所有權
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | .dkbo/bin/dk-wave-open, .dkbo/lib/brief.sh, .dkbo/lib/repos.sh, .dkbo/templates/brief-member.md, .dkbo/templates/brief.md, .dkbo/README.md, .dkbo/tasks/BACKLOG.md, tests/unit/18_wave_open.bats, changes/2026-12-26-cloudchief.md | .dkbo/lib/common.sh | — |
| backend-docs | .dkbo/CLOUD.md, README.md, README.en.md, tests/unit/25_docs_cloudchief.bats | .dkbo/README.md | — |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| changes 小檔的文件條目 | backend | backend-docs | backend 寫 `- docs(cloud): 新增 Claude 雲端總管說明（.dkbo/CLOUD.md）`；測試行寫 `- 測試：+<M>（18_wave_open <a>、25_docs_cloudchief <b>）`，b 由 backend-docs 完成時用 dk-msg 告訴 backend，之後條數再變要重報 | 動它要先 ESCALATE |

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | 切片帶測試閘（AC1–AC6） | M | AC1–AC6、AC11 過 | 預設 |
| 1 | 實作 | backend-docs | 雲端總管說明與 README（AC7–AC10） | M | AC7–AC11 過 | |
