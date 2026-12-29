# reviewer-a 報告（波 1，逐條核對驗收；第 3 輪增量複看）
審的是 17:22 的差異包（與工作樹一致）。結論：**Important 0 條，Minor 0 條**，AC1–AC10 全部 ✅。

這輪只看 17:00 版之後的改動：`.dkbo/install.sh` 的 symlink 判斷與 `pwd -P`、`tests/unit/14_install.bats` 新增 2 條、changes 小檔的測試數。其他檔與上一版逐檔比對，沒有變。

## 規格合規
| AC | 判定 | 說明 |
|---|---|---|
| AC1 | ✅ | 上一輪的缺口已補：斷掉的 AGENTS.md symlink 寫成 `./`、絕對路徑或多段都認得（`.dkbo/install.sh:54-65`，測試 `tests/unit/14_install.bats:198`） |
| AC2 | ✅ | 同上一輪；另加 settings.env 有語法錯誤時 upgrade 也不長出來（`tests/unit/48_ws.bats:499`） |
| AC3 | ✅ | 改成一次 `git status` 判狀態（`.dkbo/install.sh:72-85`、`:98-103`）；查不到狀態就不刪 |
| AC4 | ✅ | 同上一輪；AGENTS.md 反過來指向 CLAUDE.md 時也不再動到 CLAUDE.md，提醒改成先換成一般檔（`:95-96`） |
| AC5 | ✅ | `14_install.bats` 既有斷言沒改。單 repo 只有一處不同：settings.env 有語法錯誤時不再建 CLAUDE.md，改印一行 |
| AC6 | ✅ | 這輪沒碰相關程式 |
| AC7 | ✅ | 範圍沒改；沒有 HOME 時當成沒設，不再死掉（`48_ws.bats:503`） |
| AC8 | ✅ | 這輪沒碰相關程式 |
| AC9 | ✅ | 要求的內容都還在；「員工不受影響」改成較準確的說法，沒有拿掉 AC9 要求的意思 |
| AC10 | ✅ | qa 上一輪實測；這輪沒有改到 `dk-ws init` 的一般產出，照領導裁定不重跑 |

契約：新增的訊息都是一行、`install.sh: ` 開頭且含 `CLAUDE.md`，upgrade 轉印得到。改動仍都在 backend 所有權內，沒碰 VERSION、CHANGELOG.md。changes 小檔 +32（10＋16＋6）與實際相符。

### 前兩輪意見
| 意見 | 判定 |
|---|---|
| a Minor 1、4：「不刪檔」說法矛盾 | ✅ 兩份根 README 與 `dk-ws` 檔頭都補了例外 |
| a Minor 2：員工讀不到使用者自訂規則 | ✅ 三份文件都補了 |
| a Minor 3：check 不看總目錄上層 | ✅ 照裁定只補 `.dkbo/README.md` |
| b Important 1：git 失敗仍刪檔 | ✅ 已修，測試在 `14_install.bats:168` |
| b Minor 1、2、3 | ✅ 已修，各有測試；Minor 3 的漏網寫法這輪補齊 |
| b Minor 5 | ✅ 照裁定只補文件 |
| 第 2 輪 Important 1：斷掉的 symlink 仍建出 CLAUDE.md | ✅ 改成逐段解連結，不比字串 |
| 第 2 輪 Minor 1：往上找 `.git` 用 `$PWD` | ✅ 改成 `pwd -P`（`.dkbo/install.sh:78`），測試 `14_install.bats:209` |

## Important
無。

## Minor
無。（切片沒有列出先前各波累積的 Minor。）

## 測試
在 /tmp 的新副本跑，副本與差異包、工作樹都一致，沒有動共用 worktree。
- `14_install` 25、`25_docs_hubagents` 6、`21_version` 6、`37_shellcheck` 8：0 失敗。
- `48_ws`：分兩段，16＋40＝56 條，0 失敗。
- `links_to_claude` 單獨探測：`d/../CLAUDE.md`（相對與絕對）認得；別的資料夾的 CLAUDE.md、不相干的斷連結、指向自己的連結不會誤判；AGENTS.md 與 CLAUDE.md 互指也會正常結束。
- 變異檢查：`pwd -P` 改回 `$PWD` → 1 條紅；拿掉逐段解連結的判斷 → 2 條紅。
- `11_chore`、`25_docs_wsrepo` 這輪沒有重跑，兩檔與相關文件都沒變。整個測試閘沒跑；backend 報告記 821/821。
