| 日期 | 來源 | 一句描述 | 建議處理 |
|---|---|---|---|
| 2026-09-19 | highfix 波 1 疑慮 | `kinds/agy.sh` 的 `KIND_BLOCK_RE` 沒有資料夾信任詢問的畫面字樣（agy 的 `trustedWorkspaces` 逐路徑精確比對、不繼承上層，新 worktree 第一次跑必問），守望認不出這種卡住 | 下次實跑 agy 員工時把信任詢問的原文抄進 `KIND_BLOCK_RE`，順便決定要不要由 dkbo 代寫全域信任設定（decisions.md 2026-09-19 那條尾巴）；多 repo 任務是 N 個 worktree 各問一次（原 multirepo 結案那條併進來） |
| 2026-09-20 | multirepo 結案（2026-09-24 改寫） | 單 repo 的 `dk-leader --run` 交棒已在真 herdr 實跑三次：2026-09-22 tasktab（主樹仍是 0.10.0，走 `workspace create`）、2026-09-23 ops（0.11.0 起開 tab，`materialize … tab wB:tJ`）與 2026-09-24 testtrust（`materialize … tab wB:tK`）；**多 repo** 的交棒路徑（逐 repo 切 worktree、逐 repo 跑 `DK_SETUP_CMD_<名>`）仍沒在真 herdr 上走過 | 第一個設了 `DK_REPOS` 的專案就是第一次實跑；跑之前先 `dk-resume` 看 `.repos`，交棒失敗時 pane 會留著，`herdr pane read` 看它 |
| 2026-09-20 | multirepo 結案 | `setup.<名>.log`（`DK_SETUP_CMD` 的輸出）落在 `tasks/<t>/` 進任務記憶，一次 `pnpm install` 的輸出就進版控 | 觀察體積；太大就改寫到 `.sessions/` 並加 gitignore，一行的事 |
| 2026-09-23 | ops 整枝評議第三輪 Minor | codex 在重置時間是同一天時可能只印 `try again at 3:15 PM`（不帶日期），目前會落 guess＝現在＋5h；未實測 | 下次 codex 撞額度時收一份真樣本；若屬實，`dk_kind_parse_codex_reset` 補「只有時分」的分支（今天，已過則明天） |
| 2026-12-19 | noprompt 整枝評議 Minor 4 | 輪詢與訂閱並行時，同一次寬限內自解可能各記一行 `block self-cleared`（dk-watch 的 task_block_clear 檢查→記錄→刪除無鎖）；目前無程式讀這行 | 日後若有程式讀 self-cleared 行，先在 task_block_clear 加 flock |

已修好的條目在修掉它的同一個 commit 裡整列刪掉，不留「已修」標記；表頭固定佔前兩行（`dk-resume` 讀 `head -n 2`），說明只能寫在表格之後。
| 2026-12-20 | autofinish 整枝評議 Minor 3 | `dk-task-close --auto` 依 `/` 切 verdict 段，附註含 `/`（如 `a: ok (複看：全套 772/772)`）的乾淨任務會被退回（實測）；修 Minor 1 後附註含 ASCII 冒號（`README.md:109`、`10:21`）也會被當成第二個別名而退回（Minor 8，實測） | 依實跑數據放寬時一起看：改成只在 ` / ` 切段、別名限制成 `^[a-z][0-9]*:`，或 run SKILL 規定 verdict 附註不寫 `/` 與 `file:line` |
| 2026-12-20 | autofinish 整枝評議 Minor 5 | 結案方式的取值邏輯在 `dk-task-new` 與 `dk-brief-check` 各寫一份（兩處註解已互相提醒） | 收進 `lib/brief.sh` 共用 |
| 2026-12-20 | brloop 整枝評議 Minor 2 | `dk-brief-review --recheck` 派的替補，`dk-spawn` 首段提示寫死第 1 輪報告路徑 `state/reviewer-<別名>.report.md`，與複看切片的 `.r<N>.report.md` 不一致；目前只靠複看範本括註「以切片為準」 | 讓 `dk-spawn` 接受報告路徑參數，或由切片覆寫首段提示 |
| 2026-12-20 | brloop 整枝評議第 2 輪 Minor 1 | 舊制任務（無 round 行）verdict 後補派、未裁定就 `--recheck` 且原成員 dk-msg 送不出時，`dk_brief_members` 的條件 (3) 把補派者當成替補踢出第 1 輪（實測重現：應 `1 5 p1 p2` 印成 `1 2 p1`）；四條件同時成立才會發生 | 舊制任務第一次 `--recheck` 時先補記 `round 1 <舊成員>`，就不必再推斷 |
| 2026-12-20 | brloop 整枝評議第 2 輪 Minor 2 | `25_docs_policy` 的 CHANGELOG 全形括號配對斷言用 `${line//[^（]/}`，`LC_ALL=C` 下逐位元組比對會紅（實測 38 vs 32），C.UTF-8 為綠 | 改成 `grep -o '（' <<< "$line" \| wc -l`，或該條測試設 `LC_ALL=C.UTF-8` |
| 2026-12-20 | metrics 整枝評議 Minor 2／3／5 | 41 的錨定測試沒斷言逾時熔斷 0 與大類額度 0；guard 擋下用 `grep -c .`、逐樣式表濾 <3 欄的行（guard 寫不出壞行，讀碼確認）；`timeline()` 用 `2>&1`，dk-timeline 的警告會混進時間節 | 下次動 dk-metrics 時順手補斷言、時間節改 `2>/dev/null` 並另印錯誤摘要 |
| 2026-12-20 | metrics 整枝評議 Minor 4／6 | `dk-metrics` 設 `DK_KIND_LOADED=1` 依賴 `lib/review.sh` 的內部守門變數名（改名不壞功能，只會多 source 一次 kinds.sh）；錯誤訊息是英文（與 dk-timeline 一致） | 改 review.sh 守門變數時一起改；錯誤訊息中英統一另案處理 |
| 2026-12-20 | metrics 修復波 2 Minor 1／2 | `41_metrics.bats:253` 彙總斷言的 `\|\|` 退路多餘、`總數：N` 子字串未錨行尾；`:246`／`:252` Important 期望值取自單一任務表加總而非寫死（reviewer 實測舊碼 3、新碼 1，目前分得開） | 下次動 41 時錨行尾、寫死 flowgap 的逐波 Important |
| 2026-12-22 | parallel 執行中發現 | 重開機或 herdr 重啟後，herdr 還原的員工 pane 沒有 `DK_*` 環境變數：`dk-whoami` 認成 leader、`dk-msg` 送不出、guard 沒掛，員工停住不動（實測兩次） | `dk-resume` 偵測在線員工的 pane 是否還有 `DK_AGENT`，沒有就提示 `dk-spawn <角色> <別名> --resume` |
| 2026-12-22 | parallel 整枝評議 Minor 5 | `.github/workflows/ci.yml:31` 的 shellcheck 清單沒有 `tools/changelog-release` 與 `hooks/dk-guard`（`37_shellcheck.bats` 有涵蓋） | 下次動 CI 時補上，或讓 CI 與 37 共用同一份清單 |
| 2026-12-22 | parallel 整枝評議第 3 輪 Minor 1 | `dk-task-close` 的 `sync_state`：最後一條結波 sha 在 repo 裡找不到時停在 exit 1，訊息沒說是哪個 sha（讀碼推論，未實測） | 下次動 dk-task-close 時把 sha 印進訊息 |
| 2026-12-23 | tierstats 整枝評議 Minor 1 | 多 repo 專案第一次結波就 `--force` 且測試紅，`wave-close` 行第 4 欄是 repo 名，`dk-metrics` 不觸發待歸屬，該席印成「通過」（reviewer 實測） | 待歸屬條件 (b) 的比對也收 `wave-close <N> tests <repo> failed` 開頭的行，補一條多 repo 測試 |
| 2026-12-23 | tierstats 整枝評議 Minor 2／3 | run SKILL 沒寫「先記 `rework` 再 `--handoff`」（順序反了返工數到接手席）；`dk-task-close` exit 7「照同樣處理」沒說 `rework … tests` 的波號填哪個 | 下次動 run SKILL 時各補半句（行數上限 60） |
| 2026-12-23 | tierstats 整枝評議 Minor 4 | 領導送 `[BUG]` 給 pm 也印返工提醒，但 pm 不成席，照做只會多一條「對不上席次的返工行」 | 下次動 dk-msg 時提醒那段比照自動記的那段排除 pm |
| 2026-12-23 | tierstats 整枝評議 Minor 5 | `dk-process`、`dk-metrics` 有變數名直接接全形字（`$hint；`、`$g_timp（`），bash 3.2 某些 locale 可能併進變數名（推測，未驗；倉內既有同樣寫法） | 有 bash 3.2 環境時實測，成立就全倉改 `${var}` |
