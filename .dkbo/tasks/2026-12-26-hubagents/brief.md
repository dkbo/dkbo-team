# 產品層改用 AGENTS.md
來源：人的口頭需求   需求原文：request.md
分支：dk/hubagents   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）
級別：大   （中｜大｜中（人指定）｜大（人指定）；預設取高的一級）
（交件前要跑的測試可以另開一段 `## 測試閘`，指令逐字寫出，員工切片會原樣照抄。不加這段，切片印這台生效的 `DK_TEST_CMD`。結波實際跑的是 `DK_TEST_CMD`（多 repo 時主 repo 以外是 `DK_TEST_CMD_<名>`），寫了這段就要跟實際跑的一致）

交付：本機自動合併進工作分支 claude/hub-agents-md，由雲端 session 推分支、開 PR 到 beta，CI 全綠才合併。CI 紅、有修不好的重要問題、要選方向、被安全檢查擋下就停下問人。執行領導不推送、不開 PR。

## 目標（≤3 行）
多 repo 產品的產品資料夾只留 AGENTS.md，讓 Claude Code 在底下的 repo 同時讀得到產品層與 repo 自己的規則；
單 repo 專案行為不變，使用者寫的內容一律不刪。

## 全域約束
- 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔（含 skills/init/SKILL.md）；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
- bash 3.2+；不加新依賴（jq、git 既有）。shellcheck 要過（tests/unit/37_shellcheck.bats）。
- 絕不新增、修改、刪除底下任何 repo 的 AGENTS.md／CLAUDE.md／.claude/**。
- 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、使用者真實的產品或 repo 名稱。
- 不升版號、不改 CHANGELOG.md；只附 changes/2026-12-26-hubagents.md（格式見 changes/README.md）。
- 「多 repo」的定義只有一個：該資料夾 .dkbo/settings.env 的 DK_REPOS 去掉空白後非空（hub=. 單獨一項也算）。
- 「只有 @AGENTS.md」：是一般檔（不是 symlink），忽略行尾 CR／空白與空行後恰好一行 `@AGENTS.md`。
- 追加（領導裁定）：修 tests/unit/11_chore.bats 兩條在 base 上就紅的測試，讓結波測試閘能過。只改測試，不改 dk-chore／dk-chore-close，不改 DK_TEST_CMD。
  - 「記錄檔寫不進去時 rollback」：`chmod 555` 對 root 無效。優先換成 root 也擋得住、走同一條 rollback 路徑的做法；做不到才在 uid 0 時 skip 並寫原因。
  - 「沒有 flock」：保留原 PATH 各段的順序，只把含 flock 的那幾段換成「少了 flock 的連結資料夾」，其他段原樣保留。PATH 前段的 rm 保護腳本要照常生效，不得拿掉、繞過或改指向真的 rm。

## 官方規則（https://code.claude.com/docs/en/memory.md 的 AGENTS.md 段，2026-12-26 領導讀過）
- 會擋住 AGENTS.md 的：目前目錄或任一上層的 CLAUDE.md、.claude/CLAUDE.md、CLAUDE.local.md。~/.claude/CLAUDE.md 與管理者層的不算。
- 直接讀 AGENTS.md 要 2.1.277 以上；更舊的版本只讀 CLAUDE.md，任何設定都沒用。
- 設定不是 settings.json 的頂層鍵，是：`{"pluginConfigs":{"cc-plugin-agents-md@builtin":{"options":{"instructionFiles":"claude-md-and-agents-md"}}}}`；
  只認 ~/.claude/settings.json、--settings 與管理者設定（專案層的忽略）；2.1.285 之前外掛 id 是 `agents-md@builtin`。
  需求 6 寫「舊版或不能移除」：照上面的事實寫，舊到不支援直讀的版本要升級，不能寫成設定就行。

## 驗收標準
- [ ] AC1 多 repo 時 install.sh 不建立也不附加 CLAUDE.md，AGENTS.md 入口行照舊，連跑兩次一樣（檢查：tests/unit/14_install.bats 驗檔案不存在與 cksum）
- [ ] AC2 `dk-ws init` 建出的產品沒有 CLAUDE.md（工作樹與第一個 commit 都沒有）；之後重跑 install.sh 與 dk-ws upgrade 都不長回來（檢查：tests/unit/48_ws.bats）
- [ ] AC3 多 repo 且 CLAUDE.md 只有 @AGENTS.md：install.sh 移除它並印一行說明；`dk-ws upgrade` 的輸出看得到那一行、移除進升級 commit、工作樹乾淨；升級失敗時 CLAUDE.md 原樣還原；CLAUDE.md 已進版控而有未 commit 的改動（含只 staged）時不刪、只提醒；手動重跑 install.sh 移除已進版控的檔時，那一行提醒要自己 commit（措辭寫成 upgrade 轉印時也成立：「手動執行的話，請自己 commit 這個刪除」；檢查：48_ws.bats 四條）
- [ ] AC4 多 repo 且 CLAUDE.md 有其他內容，或是 symlink：檔案一個位元不變，install.sh 與 dk-ws upgrade 印一行提醒請使用者自己處理，提醒要給出路（內容併進 AGENTS.md 後自己刪掉它，或改使用者層設定，見 .dkbo/README.md）（檢查：14_install.bats 與 48_ws.bats 驗 cksum／readlink 與輸出）
- [ ] AC5 DK_REPOS 空的專案行為不變：照舊建立或附加 @AGENTS.md、symlink 略過（檢查：14_install.bats 既有測試不改斷言就過）
- [ ] AC6 init／add／upgrade／check 前後，底下 repo 的 AGENTS.md 與 CLAUDE.md 內容不變、沒有的不會生出來；repo 自帶 CLAUDE.md 時，dk-spawn 給員工的首段提示仍指名主樹 .dkbo 的角色檔、PROTOCOL.md、PROJECT.md 絕對路徑，不靠入口檔（檢查：48_ws.bats cksum＋首段提示斷言）
- [ ] AC7 `dk-ws check` 對多 repo 產品：產品資料夾或總目錄 $DK_WS 有 CLAUDE.md、.claude/CLAUDE.md、CLAUDE.local.md 就各列一行（寫出完整路徑與原因），exit 3；使用者層的 ~/.claude/CLAUDE.md（總目錄恰好是 HOME 時）不列；使用者層 settings.json 已設 claude-md-and-agents-md（兩個外掛 id 任一）時這些檔不擋、不列；DK_REPOS 空的產品不列；settings.json 不存在或不是合法 JSON 當成沒設（檢查：48_ws.bats 每種一斷言，HOME 用暫存目錄）
- [ ] AC8 手動把資料夾 web-admin 以 `web_admin=web-admin` 寫進 DK_REPOS、`/web-admin/` 寫進 .gitignore、補 DK_TEST_CMD_web_admin 後，`dk-ws check` 印「沒有問題」exit 0（檢查：48_ws.bats）
- [ ] AC9 README.md、README.en.md、.dkbo/README.md 寫明：多 repo 產品只用 AGENTS.md；直讀需 2.1.277 以上（2.1.281 之前部分環境如 Bedrock、關閉遙測仍讀不到）；底下 repo 自帶 CLAUDE.md（或 .claude/CLAUDE.md、CLAUDE.local.md）時，在那裡開的 session 預設讀不到產品層 AGENTS.md，dkbo 員工不受影響（首段提示指名規範檔），要兩層都讀就設 claude-md-and-agents-md；舊版要升級、不能移除 CLAUDE.md 時的設定（含上面的完整 JSON 位置）；`web_admin=web-admin` 手動加法。.dkbo/README.md 的安裝步驟、驗證段與 .dkbo/skills/init/SKILL.md 第 3b 步不再叫多 repo 產品建 CLAUDE.md（init 在單 repo 轉成多 repo 時重跑 install.sh 收掉只有 @AGENTS.md 的那個）（檢查：新檔 tests/unit/25_docs_hubagents.bats，含 changes_text）
- [ ] AC10 用 `claude -p` 實測。條件：臨時目錄不在 /tmp、也不在本倉底下，從它到 / 的每一層都沒有 CLAUDE.md、.claude/CLAUDE.md、CLAUDE.local.md（~/.claude/CLAUDE.md 除外）；記下使用者層 instructionFiles 的值（要是沒設）；執行時禁用讀檔與 Bash 類工具、提示詞不含標記詞、unset 繼承的 CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD 與 CLAUDE_ADDITIONAL_DIRECTORIES。產品層用本次的 dk-ws init 實際產出，工作目錄在底下的 repo。三組：(a) 產品層＋repo 都只有 AGENTS.md → 兩個標記詞都要出現（不成立就是不過；(b) 若出現 repo 標記詞，代表環境不能證明 (a)，查使用者層設定與上層目錄後重測）；(b) 對照組：產品層補回只有 @AGENTS.md 的 CLAUDE.md → repo 的標記詞不得出現，結果照實記錄；(c) repo 另有自己的 CLAUDE.md → 照實記錄讀到什麼（檢查：qa report 附指令、claude 版本與原始輸出；做不到就寫明沒測與原因）

## 檔案所有權
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | .dkbo/install.sh, .dkbo/bin/dk-ws, .dkbo/skills/init/SKILL.md, README.md, README.en.md, .dkbo/README.md, tests/unit/**, changes/2026-12-26-hubagents.md | tests/**, .dkbo/** |  |
| qa | — | .dkbo/**, tests/** |  |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| install.sh 的 CLAUDE.md 訊息 | backend | qa | 移除或保留時各印一行、以 `install.sh: ` 開頭且含 `CLAUDE.md`；dk-ws upgrade 靠這個前綴轉印 | 動它要先 ESCALATE |

## 做法（給成員）
- install.sh：在 seed settings.env 之後讀 `.dkbo/settings.env` 的 DK_REPOS（乾淨子 shell、先 unset DK_REPOS，不吃繼承值；--target 時讀目標的）。
- cmd_init 目前先跑 install.sh 才寫 DK_REPOS：要改成 install 之前就把 settings.env 備好並寫入 DK_PRODUCT、DK_REPOS，不能靠「先建再刪」。
- upgrade_one 把 install 輸出存檔且只在失敗時印：成功時要把那一行轉印到該產品底下。F3 的還原已含 CLAUDE.md，刪除情形要有測試。
- check 的列檔邏輯只在 DK_REPOS 非空時跑；不寫任何檔（既有 AC6「check 全程不寫檔」照舊）。
- 不新增 dk-ws 子指令、不放寬 DK_REPO_NAME_RE 或 dk-ws add。

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | AC1–AC9：先寫會紅的測試再實作、文件、changes 小檔 | M | 相關測試檔與 shellcheck 過 | 預設 |
| 1 | 驗收 | qa | 逐條驗 AC1–AC9；AC10 用真的 claude -p 實測 | M | report 逐條附證據 |  |
