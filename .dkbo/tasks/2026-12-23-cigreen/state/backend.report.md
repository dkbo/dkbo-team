# cigreen-backend 報告（波 1）

## 做了什麼
- AC1：11 處「管線接 `grep -q`」改寫。上游是變數的直接改 here-string；上游是指令的（`dk-spawn:96`、`dk-task-close:321`、`dk-watch:19`）先用 `$( )` 收進變數（保住上游回傳值），成功才用 here-string 比對。
- AC2：`dk-msg` 的 `queue_leave` 註解改成 `# shellcheck disable=SC2317,SC2329`，原因保留。沒有新增其他 disable。
- AC3：`ci.yml` 的 shellcheck 指令補 `.dkbo/hooks/dk-guard`、`tools/changelog-release`、`tests/run.sh`。`37_shellcheck.bats` 新增第 4 條守門測試；`setup` 的 skip 改成 `need_shellcheck`，由原有三條第一行呼叫（skip 行為不變，新條目不受影響）。
- AC4：`25_docs_policy.bats` 全形括號改用 `grep -o … | wc -l` 計數。同檔在 `LC_ALL=C` 下只有這一條紅。
- AC5：BACKLOG 刪兩列（parallel Minor 5、brloop 第 2 輪 Minor 2），其他不動；新增 `changes/2026-12-23-cigreen.md`。

### AC1：四種情形（改前 → 改後）
「成立」指該條件式回 0。改前的「命中」另有競態：`grep -q` 提早退出，上游可能吃 SIGPIPE 讓 pipefail 判成不成立；改後沒有管線。

| 位置 | 命中 | 不命中 | 上游沒有輸出／空字串 | 上游指令失敗 |
|---|---|---|---|---|
| dk-brief-review:94 | 成立→成立（die） | 不成立→不成立 | 不成立→不成立 | 不適用 |
| dk-brief-review:116 | 成立→成立 | 不成立→不成立（die） | 不成立→不成立（die） | 不適用 |
| dk-spawn:96 | 成立→成立（算 upstream） | 不成立→不成立 | 不成立→不成立 | 不成立→不成立；在 `if` 條件內，`set -e` 不中止 |
| dk-spawn:176 | 成立→成立 | 不成立→不成立（記 missing） | 不成立→不成立 | 不適用 |
| dk-task-close:152 | 成立→成立（decline） | 不成立→不成立 | `-z` 先短路；grep 本身不成立→不成立 | 不適用 |
| dk-task-close:321 | 不印→不印 | 印→印 | 印→印（只有 `（` 指引行、空檔） | `report.md` 不存在：印→印，不中止 |
| dk-task-new:36 | 成立→成立 | 不成立→不成立 | 不成立→不成立 | 不適用 |
| dk-task-new:54 | 成立→成立 | 不成立→不成立 | 不成立→不成立 | 不適用 |
| dk-task-new:60 | 成立→成立 | 不成立→不成立 | 不成立→不成立 | 不適用 |
| dk-watch:19 | 成立→成立 | 不成立→不成立 | 不成立→不成立 | 行程不存在：非零→非零 |
| dk-watch:136 | 成立→成立（仍 `-qiE`，樣式與內容原樣） | 不成立→不成立 | `-n` 守門回 1→回 1 | 不適用 |

here-string 會替空內容補一個空行。這 11 處的樣式都不匹配空行（`sname`、`$m` 非空，`dk_fm_list` 已濾掉空項；其餘是固定字串開頭的式子；`screen_hits` 的式子來自 kind 檔，且空 TEXT 已先擋掉），文字又都經 `$( )` 去掉尾端換行，所以結果不變。
上表另以臨時腳本在 `set -euo pipefail` 下把改前與改後的敘述對跑（含函式／`ps` stub 模擬失敗與無輸出），57 列全部 `ok`、沒有 `DIFF`。`dk-watch` 的 `alive`、`screen_hits` 是直接從改後的檔案取出來跑的。

### AC1：掃描
```
files=(.dkbo/bin/* .dkbo/lib/*.sh .dkbo/kinds/*.sh .dkbo/install.sh .dkbo/hooks/dk-guard tools/changelog-release tests/run.sh)
# A 同一行管線接 grep q/m/L
grep -nE '\|[[:space:]]*(LC_ALL=[^ ]+ +|command +)?[ef]?grep( +-[^ |]+)* +(-[A-Za-z]*[qmL]|--quiet|--silent|--max-count|--files-without-match)' "${files[@]}"
# B 續行（行尾是 | 或行首是 |）
grep -nE '(^|[^|])\|[[:space:]]*\\?$|^[[:space:]]*\|[^|]' "${files[@]}"
# C 寬鬆複查：同一行有 grep q/m/L 又有單一 |
grep -nE 'grep +(-[^ ]+ +)*(-[A-Za-z]*[qmL]|--quiet|--silent|--max-count)' "${files[@]}" | grep -E '(^|[^|])\|([^|]|$)'
```
改後命中與排除理由（沒有任何一條是管線接 `grep -q`）：

| 命中 | 排除理由 |
|---|---|
| dk-brief-check:229 | A、C：讀 here-string；`\|` 在 regex 內，另一處在註解 |
| dk-task-close:152 | A、C：讀 here-string；`\|` 是 regex 的或 |
| dk-wave-close:103 | A、C：讀 here-string；`\|` 在註解 |
| dk-wave-open:23 | A、C：讀 here-string；`\|` 在註解 |
| lib/repos.sh:111 | A：整行是註解 |
| dk-brief-review:116 | C：讀 here-string；`\|` 是 regex 的或 |
| dk-spawn:96 | C：`\|` 在 `$( )` 內接 `sed`；`grep` 讀 here-string |
| dk-task-new:25 | C：`grep` 讀檔；`\|` 在 regex 內 |
| dk-wave-close:48 | C：`grep` 讀檔；`\|` 在 regex 內 |
| tools/changelog-release:46 | C：`grep` 讀檔；`\|` 是 `$( )` 內接 `sed` 與 regex 群組 |
| B：dk-brief-check:170、181；dk-metrics:455；dk-spawn:85；dk-task-close:133；dk-watch:204；dk-wave-open:69；lib/brief.sh:23；lib/layout.sh:62；lib/ownership.sh:18 | 續行的下游是 `tr`／`sed`／`awk`／`sort`／`cut`／`grep -v`（無 q/m/L） |
| B：dk-status 47–239 各行 | jq 程式內的管線，或接 `jq` |

行尾是 `|` 的行：0。

## 測試
### 紅
指令：`tests/run.sh tests/unit/37_shellcheck.bats`（新測試已加、實作未改；shellcheck 0.12.0）
```
not ok 1 全域約束的檔案集合 shellcheck 零警告
   （SC2337：dk-brief-review:94、116；dk-spawn:96、176；dk-task-close:152、321；dk-task-new:36、54、60；dk-watch:19、136。SC2329：dk-msg:265。共 12 條）
not ok 4 ci.yml 的 shellcheck 清單與 sc_targets 同一個集合
#  < .dkbo/hooks/dk-guard   < tests/run.sh   < tools/changelog-release
```
指令：`LC_ALL=C tests/run.sh tests/unit/25_docs_policy.bats`
```
not ok 27 brloop AC6: README 三份與 CHANGELOG Unreleased 講計畫審查收斂迴圈
# CHANGELOG 測試那行全形括號不成對: 42 vs 36
```
### 綠
指令：`tests/run.sh tests/unit/37_shellcheck.bats`
```
ok 1 全域約束的檔案集合 shellcheck 零警告
ok 2 檔案集合涵蓋 bin、lib、install.sh、kinds、hooks/dk-guard 與 tests/run.sh
ok 3 自我驗證：同一個 sc_run 對含 SC2086（未加引號的 $x）的腳本回非零、印出原文
ok 4 ci.yml 的 shellcheck 清單與 sc_targets 同一個集合
```
指令：`LC_ALL=C tests/run.sh tests/unit/25_docs_policy.bats`、`LC_ALL=C.UTF-8 …`：兩者都是 28/28 ok。
`shellcheck` 對 `sc_targets` 的 41 個檔：rc=0、零輸出。
PATH 拿掉 shellcheck 時跑 37：1–3 skip、4 照跑且 ok。

完整測試（本機仿 CI）：
指令：`env -i HOME="$HOME" PATH="$PATH" LANG=C.UTF-8 TERM=dumb USER="$USER" tests/run.sh`（在 worktree 跑，含未 commit 的改動；不是淺層 clone）
```
1..1140
rc=0   （ok 1140、not ok 0、skip 0；37_shellcheck 四條都實跑）
```

## 自我審查
- diff 只動所有權內的 11 個檔；沒有新增依賴、環境變數、disable（`dk-msg` 只是補代碼）。
- 對外訊息與回傳條件沒改；既有測試沒刪沒放寬（`25_docs_policy` 那條換計數方式、判準相同；`37` 原三條只把 skip 從 `setup` 移到各條第一行）。
- `$( )` 收上游的三處沒有用 `< <(cmd)`：process substitution 會吞掉上游回傳值，違反「上游指令失敗」的要求。
- 沒有用 `grep … >/dev/null` 代替 `-q`：GNU grep 偵測到 `/dev/null` 一樣會提早退出。

## 疑慮
- CI 是否轉綠要 push 後才能確認；這裡只驗到「本機仿 CI」。CI 的 shellcheck 版本沒鎖（依任務要求），runner 再升級仍可能冒新警告。
- 舊版 shellcheck（SC2317）本機沒有，未驗；bash 3.2 本機沒有，未驗。
- here-string 在 bash 3.2（及大內容時的新版）要寫暫存檔；暫存目錄不可寫時條件會判不成立。倉內既有多處同寫法，且全域約束指定用它。
