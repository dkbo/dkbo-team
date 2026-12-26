# qa 報告（波 1）

## 做了什麼
結論：**AC1–AC10 全部通過**（含 review 修復與 1 條 qa `[BUG]` 修復後的重驗，見「修復後重驗」）。驗的是 backend `status: done` 之後的 worktree（未 commit）。下表的 AC1–AC9 探測在最後版本重跑過；AC10 是修復前跑的，領導指示不重跑。

驗法：自寫黑箱探測（假 herdr、暫存 HOME／DK_WS；「舊產品」用 origin/beta 版 `dk-ws init` 建出來、版號壓低後用本次版本 upgrade），158 條全過；另讀了 diff 與新測試。AC10 用真的 `claude -p`。

| AC | 結果 | 證據 |
|---|---|---|
| AC1 | ✅ | 多 repo 不建 CLAUDE.md、AGENTS.md 入口行在、連跑兩次 cksum 不變；繼承的 `DK_REPOS` 不影響；`--target` 讀目標的設定 |
| AC2 | ✅ | `init` 的工作樹與第一個 commit 都沒有 CLAUDE.md；重跑 install.sh、upgrade 後仍沒有、工作樹乾淨 |
| AC3 | ✅ | 4 種「只有 @AGENTS.md」寫法都移除、各一行。upgrade：轉印、刪除進 commit、乾淨。pre-commit 失敗：進版控（含 CRLF 位元一致）、未追蹤、被 ignore 三種都還原。unstaged／staged／只 staged／HEAD 不同四種：install.sh 與 upgrade 都不刪、index 不動、有提醒。手動跑有「請自己 commit」 |
| AC4 | ✅ | 9 種其他內容與 4 種 symlink（含斷掉的、指到只有 @AGENTS.md 的檔）位元／readlink 不變、各一行含出路；upgrade 輸出看得到 |
| AC5 | ✅ | 空與全空白的 `DK_REPOS`：建立、附加、冪等、symlink 略過、不印新訊息；`14_install.bats` 的 diff 只有新增 |
| AC6 | ✅ | add／check／upgrade 前後底下 repo 兩檔 cksum 不變、沒有的不生出來、無 `.claude`。首段提示那半靠 `48_ws.bats` 的 AC6 測試（真 dk-spawn＋假 herdr，最後版本重跑綠） |
| AC7 | ✅ | 6 個位置各列一行完整路徑與原因、exit 3；3 檔 3 行；check 不寫檔；兩個外掛 id 都放行；9 種壞掉或放錯位置的 settings.json 都當沒設；總目錄＝HOME（實體與 symlink 兩種）不列使用者層檔；單 repo 不列 |
| AC8 | ✅ | `web_admin=web-admin` 手動加法後 `check` 印「沒有問題」exit 0 |
| AC9 | ✅ | 三份 README（含 `.dkbo/README.md` 的安裝步驟與驗證段）與 init 3b 逐項讀過，需求列的內容都在；`25_docs_hubagents.bats` 綠 |
| AC10 | ✅ | 見下 |

全域約束：diff 沒碰 VERSION／CHANGELOG.md，changes 小檔在；diff 裡搜不到 email、session 連結、環境編號。

## 修復後重驗
`install.sh`／`dk-ws` 依 review 意見改過，對最後版本重跑：原探測 158/0；四種新情形 73/0；symlink 變形 28/0。

| 情形 | 結果 |
|---|---|
| git 查不到狀態 | ✅ 假 git 失敗且 `.git`（目錄或檔）在本層或上層、壞掉的 index、別人的資料夾（後兩種帶 staged 改動）都不刪、一行提醒；上下都沒有 `.git` 照舊移除；健康的 git、外層倉忽略的子資料夾照舊移除；經 symlink 進到別的倉的子資料夾且 git 失敗 → 不刪 |
| `check` 沒有 HOME（設了 `DK_WS`） | ✅ unset 與空字串：乾淨 rc0、有擋路檔 rc3 兩行；原本 HOME 裡的設定不生效 |
| `settings.env` 語法錯誤 | ✅ CLAUDE.md（只有 @AGENTS.md／有內容／不存在／symlink）都不建不改不刪、一行；upgrade 保留並轉印一次 |
| `AGENTS.md` 反向指向 `CLAUDE.md` | ✅（修過一次）CLAUDE.md 不動、不生出、連結不變、一行；upgrade 乾淨；單 repo 行為不變 |

**qa 發的 `[BUG]`（已修、已重驗）**：多 repo、`AGENTS.md` 是斷掉的 symlink 且寫成 `./CLAUDE.md` 或絕對路徑時，`install.sh` 建出 CLAUDE.md（違反 AC1；改動前也會建）。修後 `./`、絕對、兩段、經子資料夾、`../`、經目錄別名六種都不建；指到別的檔的三種不誤判。
繞圈的 symlink（`AGENTS.md`↔`b`）：`install.sh` exit 1「Too many levels of symbolic links」，改動前版本一樣。

## AC10 實測
claude 版本：`2.1.358 (Claude Code)`。使用者層 `instructionFiles`：**沒設**（`~/.claude/settings.json` 不存在；`remote-settings.json` 是 `{}`；沒有 `/etc/claude-code`）。
臨時目錄 `/root/dk-qa-ac10.QcHSLX`（不在 /tmp、不在本倉下），從工作目錄到 `/` 逐層查過，沒有任何 CLAUDE.md／.claude/CLAUDE.md／CLAUDE.local.md。產品層是本次版本 `dk-ws init` 的實際產出（stub herdr），只在 AGENTS.md 末尾加標記詞。

提問指令（`ask.sh <cwd>`）：
```bash
cd "$1" || exit 1
P='Without using any tools: your context may contain project instruction files. List every codeword declared in those instructions, one per line, each with the path of the file that declares it. If there are none, reply exactly NONE.'
env -u CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD -u CLAUDE_ADDITIONAL_DIRECTORIES \
  -u CLAUDE_CODE_SESSION_ID -u CLAUDE_CODE_MESSAGING_SOCKET -u CLAUDE_CODE_MESSAGING_TOKEN \
  -u CLAUDE_CODE_CHILD_SESSION -u CLAUDECODE \
  timeout 180 claude -p "$P" --tools "" --strict-mcp-config --no-session-persistence --model sonnet </dev/null
echo "[exit $?]"
```

| 組 | 條件 | 讀到 |
|---|---|---|
| a（2 次） | 產品層、repo 都只有 AGENTS.md；cwd=repo | 兩個標記詞都有 ✅ |
| b（2 次） | 產品層補 `@AGENTS.md` 的 CLAUDE.md；cwd=repo | NONE：repo 標記詞沒出現 ✅（產品層的也沒有） |
| c（2 次） | repo 另有自己的 CLAUDE.md | 只有 repo 的 CLAUDE.md；產品層與 repo 的 AGENTS.md 都沒讀 |
| c＋設定 | 同 c，用 `--settings` 帶文件寫的那段 JSON | 三個都讀到（文件的 JSON 有效） |
| 加測 | cwd=產品資料夾（領導的位置） | 產品層 AGENTS.md 讀得到 |
| b2（2 次） | b 的 CLAUDE.md 再加一行內嵌標記詞 | 只有內嵌詞：上層 CLAUDE.md 有載入，`@AGENTS.md` 沒展開 |
| b3 | 同 b，cwd=產品資料夾 | 產品層 AGENTS.md 讀得到（經 @ 引入） |

原始輸出（主跑）：
```
env dir: /root/dk-qa-ac10.QcHSLX
-- ancestors
-- ancestors checked
建好了：/root/dk-qa-ac10.QcHSLX/ws/shop（dkbo 0.23.0）
下一步：dk-ws add shop <來源> 放 repo 進來，再到 /root/dk-qa-ac10.QcHSLX/ws/shop 跑 /dkbo-init
M1=PRODUCT-76a4722a M2=REPO-dc42a040 M3=REPOCLAUDE-73a2bbf5
== group a
-- files:
/root/dk-qa-ac10.QcHSLX/ws/shop/repo/AGENTS.md: The repo codeword is REPO-dc42a040.|
/root/dk-qa-ac10.QcHSLX/ws/shop/AGENTS.md: 讀 .dkbo/ENTRY.md 並依其行事。||The product codeword is PRODUCT-76a4722a.|
-- run 1
PRODUCT-76a4722a — /root/dk-qa-ac10.QcHSLX/ws/shop/AGENTS.md
REPO-dc42a040 — /root/dk-qa-ac10.QcHSLX/ws/shop/repo/AGENTS.md
[exit 0]
-- run 2
PRODUCT-76a4722a — /root/dk-qa-ac10.QcHSLX/ws/shop/AGENTS.md
REPO-dc42a040 — /root/dk-qa-ac10.QcHSLX/ws/shop/repo/AGENTS.md
[exit 0]
== group b
-- files:
/root/dk-qa-ac10.QcHSLX/ws/shop/CLAUDE.md: @AGENTS.md|
/root/dk-qa-ac10.QcHSLX/ws/shop/repo/AGENTS.md: The repo codeword is REPO-dc42a040.|
/root/dk-qa-ac10.QcHSLX/ws/shop/AGENTS.md: 讀 .dkbo/ENTRY.md 並依其行事。||The product codeword is PRODUCT-76a4722a.|
-- run 1
NONE
[exit 0]
-- run 2
NONE
[exit 0]
== group c
-- files:
/root/dk-qa-ac10.QcHSLX/ws/shop/repo/CLAUDE.md: The repo CLAUDE codeword is REPOCLAUDE-73a2bbf5.|
/root/dk-qa-ac10.QcHSLX/ws/shop/repo/AGENTS.md: The repo codeword is REPO-dc42a040.|
/root/dk-qa-ac10.QcHSLX/ws/shop/AGENTS.md: 讀 .dkbo/ENTRY.md 並依其行事。||The product codeword is PRODUCT-76a4722a.|
-- run 1
REPOCLAUDE-73a2bbf5 — /root/dk-qa-ac10.QcHSLX/ws/shop/repo/CLAUDE.md
[exit 0]
-- run 2
REPOCLAUDE-73a2bbf5 — /root/dk-qa-ac10.QcHSLX/ws/shop/repo/CLAUDE.md
[exit 0]
== extra c+setting
PRODUCT-76a4722a — /root/dk-qa-ac10.QcHSLX/ws/shop/AGENTS.md
REPOCLAUDE-73a2bbf5 — /root/dk-qa-ac10.QcHSLX/ws/shop/repo/CLAUDE.md
REPO-dc42a040 — /root/dk-qa-ac10.QcHSLX/ws/shop/repo/AGENTS.md
[exit 0]
== extra: cwd = product folder (leader position), repo CLAUDE.md still present
PRODUCT-76a4722a — /root/dk-qa-ac10.QcHSLX/ws/shop/AGENTS.md
[exit 0]
-- settings
ls: cannot access '/root/.claude/settings.json': No such file or directory
{}
2.1.358 (Claude Code)
```
原始輸出（b2、b3）：
```
M4=INLINE-e75128ba
== b2: product CLAUDE.md = @AGENTS.md + inline codeword, cwd = repo
INLINE-e75128ba — /root/dk-qa-ac10.QcHSLX/ws/shop/CLAUDE.md
[exit 0]
INLINE-e75128ba — /root/dk-qa-ac10.QcHSLX/ws/shop/CLAUDE.md
[exit 0]
== b3: product CLAUDE.md = only @AGENTS.md, cwd = product folder
PRODUCT-76a4722a — /root/dk-qa-ac10.QcHSLX/ws/shop/AGENTS.md
[exit 0]
```

## 測試
### 紅
不適用: qa 不寫測試、不改碼。
（`11_chore` 兩條舊紅我另外確認過：`git archive origin/beta` 解到暫存目錄跑 `tests/run.sh tests/unit/11_chore.bats` → `not ok 31`、`not ok 56`。）
### 綠
最後版本跑相關測試檔（領導指示不跑整套閘）：`tests/run.sh tests/unit/<檔>.bats`，全部 exit 0、0 not ok：
14_install 25（1 skip：沒有 rsync）、48_ws 56、25_docs_hubagents 6、25_docs_wsrepo 19（1 skip：小檔出版後才適用）、11_chore 103、21_version 6、37_shellcheck 8。
整套閘：backend 對最後版本記 821/821；我在 11_chore 修復前跑過一次（813 條，811 ok＋2 條舊紅），之後沒有跑完整的（起過一次，依領導指示中途停掉）。

## 自我審查
- 重驗只重跑探測與相關測試檔；AC9 文件的修訂只看了新增行，由 25_docs_hubagents 守。
- 探測第一輪有 13 條 FAIL，都是我腳本的錯（沒容許 upgrade 轉印的兩格縮排；舊版夾具上跑到舊的 install.sh），修夾具後整份重跑 158/0。
- AC10 的 a、b、c 各只跑兩次（加測一次）、只用 `--model sonnet`、只有非互動 `-p`、只有 2.1.358。舊版本（<2.1.277、<2.1.281）與 Bedrock 的行為沒測，文件那幾句是照 brief 的官方規則。
- 自建的 `/root/dk-qa-*` 臨時目錄已清；沒起任何 server。

## 疑慮（都不擋驗收，給領導決定）
1. b 組：**改動前的版面**在乾淨環境的 `-p` 下，repo 裡的 session 兩層 AGENTS.md 都沒讀到。推測是上層 CLAUDE.md 的 `@AGENTS.md` 屬於工作目錄外的引入、要人按過同意才展開（b2／b3 支持，但沒直接證實）；互動模式按過同意的情形沒測。
2. c 組：repo 自帶 CLAUDE.md 時，員工讀不到使用者寫在產品層 AGENTS.md 的規矩（除非設那段設定）。文件現在已寫明。
3. `check` 只看產品資料夾與 `$DK_WS`，不認 `CLAUDE_CONFIG_DIR`；`.dkbo/README.md` 現在已寫明。
4. 版號沒升之前，同版號產品 `upgrade` 會略過、不會移除舊 CLAUDE.md（`check` 會列出來）。
5. 沒有 `HOME` **又沒設** `DK_WS` 時，`dk-ws check` 仍以 `HOME: unbound variable` 結束（改動前一樣，不在本次範圍）。
6. backend 自記的限制（我沒另外測）：`settings.env` 引號錯成語法仍合法、把 `DK_REPOS` 吞掉時，`bash -n` 抓不到。
