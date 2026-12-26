# 產品層改用 AGENTS.md 結案
結果：merged f4fdf8b   分支：dk/hubagents   波數：1
摘要：merged f4fdf8b・自主裁定 7 條・遺留 8 條
## 完成
- 多 repo 產品的產品資料夾只建 `AGENTS.md`；`dk-ws init`、`dk-ws upgrade`、手動重跑 `install.sh` 都不建 `CLAUDE.md`。
- 既有產品升級時移除只有 `@AGENTS.md` 的 `CLAUDE.md` 並印一行；有其他內容、symlink、有未 commit 改動、git 查不到狀態、`settings.env` 有語法錯誤時都不刪，只提醒。
- 單 repo 專案行為不變。底下 repo 的 `AGENTS.md`、`CLAUDE.md` 不新增也不修改。
- `dk-ws check` 列出產品資料夾與總目錄裡擋住 `AGENTS.md` 的檔；使用者層已設兩種都讀時不列。
- 三份 README 與 `dkbo-init` 第 3b 步寫明版本需求（2.1.277 以上）、舊版做法、`web_admin=web-admin` 手動加法。
- 追加：修好 `tests/unit/11_chore.bats` 兩條在改動前就紅的測試（只改測試）。
## 未完成 / 遺留
- repo 自帶 `CLAUDE.md` 時，員工仍拿得到 dkbo 的規範，但讀不到你寫在產品層 `AGENTS.md` 的規矩；要兩層都讀得設 `claude-md-and-agents-md`（文件已寫明）。
- `check` 不查總目錄更上層的 `CLAUDE.md`，例如總目錄是 `~/ws` 時的 `~/CLAUDE.md`：它會說沒有問題，但 `AGENTS.md` 讀不到（Minor 3，已重現；文件已寫明，記 BACKLOG）。
- `check` 不認 `CLAUDE_CONFIG_DIR` 換掉的使用者層設定位置（Minor 7；Claude Code 是否照該資料夾讀沒有實測；文件已寫明）。
- 沒有 `HOME` 又沒設 `DK_WS` 時 `dk-ws check` 仍會中止（改動前就如此，記 BACKLOG）。
- 版號沒升，同版號的產品跑 `upgrade` 會略過、不移除舊 `CLAUDE.md`；下次發版後才會生效（`check` 會列出來）。
- `settings.env` 引號錯成語法仍合法、把 `DK_REPOS` 吞掉時抓不到，會被當成單 repo。
- 多 repo 且 `CLAUDE.md` 是你自己的內容、沒引入 `AGENTS.md` 時，不再幫它附加引入行，在產品層開的 Claude session 讀不到 dkbo 入口行；只印提醒。
- 主 repo 本身是程式、`DK_REPOS` 指向兄弟資料夾的專案也算多 repo；Claude Code 低於 2.1.277 的人移除後讀不到入口行，要升級。
## 驗證
- 測試閘（結波時跑）：821 條，0 失敗（其中 11 條 skip）。
- 兩位審查員三輪，最後都是 Important 0、沒有新的 Minor；qa 逐條驗 AC1–AC10，重驗後全過。
- 實測（Claude Code 2.1.358，`claude -p`，使用者層沒設 `instructionFiles`）：產品層與 repo 都只有 `AGENTS.md` 時兩層都讀到；產品層補回只有 `@AGENTS.md` 的 `CLAUDE.md` 時兩層都沒讀到；repo 另有 `CLAUDE.md` 時只讀到 repo 的 `CLAUDE.md`，加上文件寫的設定後三個都讀到。
- 沒測：低於 2.1.281 的版本、Bedrock 等環境、互動模式按過引入同意的情形。實測在最後幾處邊角修復之前做的，修復沒有改到正常路徑的產出。
## 自主裁定（待你複核）
- 執行領導用 sonnet/high 而不是 claude L 檔 — 使用者要測 Sonnet 當領導 — 裁定品質較差，由波審查（L 檔）把關
- 不重派 backend — 閒置提示是在等背景的 DK_TEST_CMD，行程仍在前進（跑了 11 分鐘，在第 33／41 檔附近） — 若測試其實掛住，最晚到整波逾時才發現
- 由 backend 修 11_chore 兩條 base 上就紅的測試，不用 --force、不改 DK_TEST_CMD — 兩條是本機環境造成（root；rm 保護腳本被測試連進沒有下一個 rm 的 PATH），已在 base 乾淨副本重現 — 任務多改一個測試檔；若修法削弱覆蓋，由波審查抓
- 修 b 的 Important（git 查不到狀態時不刪 CLAUDE.md）與 minor 1、2、4、5、6，minor 7 與 minor 3 只補文件，全部在波 1 內一輪修完再複看 — 違反 AC3 或便宜且實測會出錯 — 多一輪修復與複看
- check 不往總目錄的上層查 — 需求 5 只寫產品層或總目錄、AC7 照此；缺口為實測（reviewer-b 重現），補文件並記 BACKLOG — 總目錄上層有 CLAUDE.md 的人 check 會說沒問題但讀不到 AGENTS.md
- 同樣不重派 backend — 第二次閒置提示時背景測試閘仍在跑（第 34 檔，約 14 分鐘） — 掛住的話最晚整波逾時發現
- 讓 backend 修 qa 抓到的斷掉 symlink 缺陷 — 違反 AC1（多 repo 建出 CLAUDE.md），改動小 — 差異包要重打、reviewer 再看一次增量
## 重要決策
- 公開紀錄裡需求 7 的資料夾名範例用通用名稱 web_admin=web-admin — 本倉公開，原名可能是真實 repo 名 — 想要原名就改一處文件。
- 你親口同意過關卡①（總管 session 原話，雲端 session 已核對）。
- 執行領導用 sonnet/high 而不是 claude L 檔 — 使用者要測 Sonnet 當領導 — 裁定品質較差，由波審查（L 檔）把關
- 不重派 backend — 閒置提示是在等背景的 DK_TEST_CMD，行程仍在前進（跑了 11 分鐘，在第 33／41 檔附近） — 若測試其實掛住，最晚到整波逾時才發現
- 由 backend 修 11_chore 兩條 base 上就紅的測試，不用 --force、不改 DK_TEST_CMD — 兩條是本機環境造成（root；rm 保護腳本被測試連進沒有下一個 rm 的 PATH），已在 base 乾淨副本重現 — 任務多改一個測試檔；若修法削弱覆蓋，由波審查抓
- 修 b 的 Important（git 查不到狀態時不刪 CLAUDE.md）與 minor 1、2、4、5、6，minor 7 與 minor 3 只補文件，全部在波 1 內一輪修完再複看 — 違反 AC3 或便宜且實測會出錯 — 多一輪修復與複看
- check 不往總目錄的上層查 — 需求 5 只寫產品層或總目錄、AC7 照此；缺口為實測（reviewer-b 重現），補文件並記 BACKLOG — 總目錄上層有 CLAUDE.md 的人 check 會說沒問題但讀不到 AGENTS.md
- 同樣不重派 backend — 第二次閒置提示時背景測試閘仍在跑（第 34 檔，約 14 分鐘） — 掛住的話最晚整波逾時發現
- 讓 backend 修 qa 抓到的斷掉 symlink 缺陷 — 違反 AC1（多 repo 建出 CLAUDE.md），改動小 — 差異包要重打、reviewer 再看一次增量
## 給下次的話（≤3 行）
- 雲端環境是 root、`rm` 前面有保護腳本，假設一般使用者或攤平 PATH 的測試會紅。
- 切片不含 brief 的「做法」段，追加給成員的事要寫進「全域約束」或波次列（記 BACKLOG）。
## 時間
shell-init: error retrieving current directory: getcwd: cannot access parent directories: No such file or directory
任務 2026-12-26-hubagents
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-26T15:26 | 2026-12-26T17:49 | 143m | — | — |
| 計畫 | 2026-12-26T15:26 | 2026-12-26T15:32 | 6m | — | — |
| 波 1 | 2026-12-26T15:33 | 2026-12-26T17:48 | 135m | 29m | 56m |
| 結案 | 2026-12-26T17:48 | 2026-12-26T17:49 | 1m | — | — |
