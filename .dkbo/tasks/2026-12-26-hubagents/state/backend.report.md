# backend 報告（波 1）
## 做了什麼
- `.dkbo/install.sh`：CLAUDE.md 那段移到 seed settings.env 之後。DK_REPOS 在子 shell 先 unset 再讀目標自己的 settings.env。空的照舊；非空時不建不附加，只有 `@AGENTS.md` 的移除（已進版控且有未 commit 改動的保留），其他內容或 symlink 保留。每種情形印一行 `install.sh: …CLAUDE.md…`。
- `.dkbo/bin/dk-ws`：`init` 在跑 install.sh 之前就備好 settings.env（DK_PRODUCT、DK_REPOS）；`upgrade` 成功後轉印 CLAUDE.md 那一行；`check` 對多 repo 產品列出產品資料夾與 `$DK_WS` 的三種擋路檔，使用者層設定已兩種都讀時不列。
- 文件：`.dkbo/README.md`（新增「入口檔」小節、安裝步驟、驗證段、check 列）、README.md、README.en.md、`skills/init/SKILL.md` 3b。
- `changes/2026-12-26-hubagents.md`。
- `tests/unit/21_version.bats`：版號斷言排除 Claude Code 版號（AC9 要求 README 寫它們）。
- 沒有改共用契約；訊息形狀照 brief。

## 測試
### 紅
指令：`tests/run.sh tests/unit/14_install.bats`（另兩檔同樣跑法：48_ws、25_docs_hubagents）
輸出：`not ok 16 hubagents AC1: DK_REPOS 非空 → 不建 CLAUDE.md…` / `[ ! -e CLAUDE.md ]… failed`（14：16–20 紅）
指令：`tests/run.sh tests/unit/48_ws.bats`
輸出：`not ok 42 hubagents AC3: upgrade 移除只有 @AGENTS.md 的 CLAUDE.md…` / `` `[ ! -e "$P/CLAUDE.md" ]; clean "$P"' failed ``（41、42、44–46、49–53 紅）
指令：`tests/run.sh tests/unit/25_docs_hubagents.bats`
輸出：`not ok 1 hubagents AC9: .dkbo/README.md 的產品資料夾一節…`（1–5 全紅）

改動前就綠、屬於守住現況的：AC3 失敗還原（43）、AC6 兩條（47、48）、AC8（54）。AC8 依需求 7 就是先確認 check 本來就接受。
### 綠
指令：`tests/run.sh tests/unit/14_install.bats`、`…/48_ws.bats`
輸出：`1..20`、`1..54`，沒有 `not ok`，exit 0
指令：`tests/run.sh tests/unit/25_docs_hubagents.bats`、`…/37_shellcheck.bats`
輸出：`1..5`、`1..8`，沒有 `not ok`（本機有 /usr/bin/shellcheck）

### 測試閘
指令：`tests/run.sh --changed origin/beta`（約 17 分鐘）
結果：exit 1，813 條中 810 ok、3 not ok：
- 207（21_version，README 版號）：本任務造成。README 新增的 `2.1.277` 被當成 dkbo 版號。版號測試改成另外排除 `2.1.277|281|285` 三個 Claude Code 版號（8 條 dkbo 版號照驗），之後單檔 `tests/run.sh tests/unit/21_version.bats` 6/6 過。紅＝上面這次 `README.md: '2.1.277' != .dkbo/VERSION '0.23.0'`。
- 45、70（11_chore）：改動前就紅。把 HEAD 用 `git archive` 解到暫存目錄跑 `tests/run.sh tests/unit/11_chore.bats`，同樣兩條紅（該目錄內編號 31、56）。我沒修。
改完 21_version.bats 後沒有重跑整個測試閘（只動了那一個測試檔）。

### 追加：11_chore 兩條（領導裁定，只改測試）
以下取代上面「測試閘」段對 45、70 的「我沒修」。
紅：`tests/run.sh tests/unit/11_chore.bats`（改測試前）
`not ok 31 記錄檔寫不進去時 rollback…`：`[ "$status" -ne 0 ]' failed；`not ok 56 clearchore AC5: 沒有 flock → 警告照走`：`rm: command not found`
綠：同一指令，`1..103`，沒有 `not ok`，exit 0
- rollback 那條根因：`chmod 555` 擋不住 root。改用只讓 `mv "$crec.tmp" "$crec"` 失敗的假 `mv`，一樣走 `dk-chore` 的 rollback trap，root 與非 root 都成立，沒有 skip。多兩條斷言：確實死在這一步、`.tmp` 也清掉。
- flock 那條根因：PATH 前段的 rm 保護腳本會轉呼下一個 `rm`，測試把整條 PATH 攤平成一個資料夾、每個名字只留第一個，下一個 `rm` 就沒了。改成只把含 `flock` 的 PATH 段換成少了 `flock` 的連結資料夾，其他段與順序不動，保護腳本照常生效；另斷言新 PATH 找不到 `flock`。
- 反向確認：暫存副本拿掉 rollback 清記錄檔那行，新測試紅在 `.tmp` 那條斷言。
- 沒改 `dk-chore`／`dk-chore-close`／`DK_TEST_CMD`。

**最後一次測試閘**：`tests/run.sh --changed origin/beta` → `1..813`，813 ok、0 not ok。

### 追加：review 意見（reviewer-a、reviewer-b）
紅（先寫測試、改碼前）：`tests/run.sh tests/unit/14_install.bats`（48_ws、25_docs_hubagents 同樣跑法）
`not ok 21 … git 查不到狀態 … → 不刪`、`not ok 22 … settings.env 有語法錯誤`、`not ok 23 … AGENTS.md 是指向 CLAUDE.md 的 symlink`；48_ws `not ok 55`（upgrade＋語法錯誤）、`not ok 56`（沒有 HOME）；25_docs `not ok 6`（文件）
綠：同指令 `1..23`、`1..56`、`1..6`，沒有 `not ok`；25_docs_wsrepo 19、21_version 6、37_shellcheck 8 也過

| 意見 | 處理 |
|---|---|
| b Important 1 | `install.sh` 改用一次 `git status` 判狀態；git 失敗且本層或上層有 `.git` → 不刪、印「git 查不到」；都沒有 `.git` 才照舊移除 |
| b Minor 1 | `dk-ws check` 沒有 HOME 時當成沒設使用者層設定，不再死掉 |
| b Minor 2 | `settings.env` 過不了 `bash -n` → CLAUDE.md 不建、不附加、不刪，印一行（upgrade 也轉印） |
| b Minor 3 | 多 repo 且 AGENTS.md 是指向 CLAUDE.md 的 symlink（含斷掉的）→ 入口行不附加、CLAUDE.md 不動，提示先換成一般檔。單 repo 行為不變 |
| a Minor 1、4 | 兩份根 README 與 `dk-ws` 檔頭補上刪檔的唯一例外 |
| a Minor 2 | 三份文件補：使用者寫在產品層 AGENTS.md 的規則，員工在自帶 CLAUDE.md 的 repo 裡也讀不到 |
| a Minor 3（＝b Minor 4）、b Minor 5 | 只補 `.dkbo/README.md`：check 不看總目錄更上層、不認 `CLAUDE_CONFIG_DIR`；check 範圍沒改 |

**最後一次測試閘**（取代前面各段的數字）：`tests/run.sh --changed origin/beta` → exit 0，`1..819`，819 ok、0 not ok。

限制：`bash -n` 只抓語法錯誤；引號錯成偶數個、把 DK_REPOS 吞進字串而語法仍合法的檔抓不到。

### 追加：qa BUG 與 reviewer-b 複看
紅：`tests/run.sh tests/unit/14_install.bats`（各自改碼前）
`not ok 24 hubagents qa: 斷掉的 AGENTS.md symlink…` → `./CLAUDE.md：建出了 CLAUDE.md`
`not ok 25 hubagents review: 經 symlink 進到別的倉的子資料夾…` → `install.sh: 移除了 CLAUDE.md…`
綠：同指令 `1..25`，沒有 `not ok`；37_shellcheck `1..8` 過
- qa BUG（＝reviewer-b 複看 Minor 2）根因：斷掉的連結只比對 `readlink` 字串是否正好是 `CLAUDE.md`。改成逐段解 symlink（`./`、絕對路徑、多段），看有沒有指到本資料夾的 CLAUDE.md。
- reviewer-b 複看 Minor 1 根因：往上找 `.git` 用帶 symlink 的 `$PWD`。改用 `pwd -P`。
- **最後一次測試閘**（取代前面各段的數字）：`tests/run.sh --changed origin/beta` → exit 0，`1..821`，821 ok、0 not ok。

## 自我審查
- AC5：14_install 既有測試一條未改。
- 沒有任何程式路徑寫底下 repo 的檔；AC6 用 cksum 與不存在斷言守。
- `git status` 失敗時當成「有改動」，不刪檔。
- 紅測試期間改過測試 helper `old_claude`（加 `--allow-empty`，blog 用 `ln -sfn`），讓舊碼上的紅落在行為斷言而不是夾具本身，改完重取過紅。
- 排除：發版工具 `tools/release` 改 README 版號時只替換舊的 dkbo 版號字串，不會改到 `2.1.x`。
- `getcwd() failed` 雜訊在改動前的紅 log 就有，與本次無關。

## 疑慮
- 多 repo 且 CLAUDE.md 有使用者內容、沒有 `@AGENTS.md` 時，照 AC1 不再附加，claude 領導在產品層讀不到 AGENTS.md 的 ENTRY 行；只有提醒。
- 「多 repo」照 brief 只看 DK_REPOS：主 repo 本身是程式、DK_REPOS 指向兄弟目錄的專案，升級後同樣移除只有 `@AGENTS.md` 的 CLAUDE.md；Claude Code 低於 2.1.277 的使用者會因此讀不到入口行（文件寫了要升級）。
- `check` 只看產品資料夾與 `$DK_WS`（照 AC7）；`$DK_WS` 更上層的 CLAUDE.md（例如 `~/CLAUDE.md`，當總目錄是 `~/ws`）一樣會擋但不列。`CLAUDE_CONFIG_DIR` 換掉的使用者層設定位置也沒認。
- 已是最新版的產品 `upgrade` 會略過、不跑 install.sh，保留提醒只在真的升級時印；`check` 仍會列。
- AC10（真的 `claude -p`）不在我的項目，由 qa 測；我沒有跑。
