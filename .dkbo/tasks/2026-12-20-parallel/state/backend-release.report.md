# backend-release 報告（波 1）
## 做了什麼
AC5 的工具與測試部分（說明文件、CHANGELOG 檔頭、本任務小檔、`25_docs_parallel` 屬 backend-docs）：
- `tools/changelog-release`（新，bash 3.2，可執行）：`<版本> --tests <N> [--date YYYY-MM-DD] [--dry-run]`。repo 根取自腳本自己的位置（`<根>/tools/changelog-release`），不看 cwd、不吃環境變數（沒有新增任何環境變數）。先把整份新 CHANGELOG 組進暫存檔，所有檢查都過了才寫 `CHANGELOG.md` 並刪已合成的小檔，所以每個錯誤都是 exit 1 且不改任何檔。新節放在第一個 `## ` 之前；內容、測試行、差值、短名、`無小檔測試明細` 都照共用契約「出版合成」。stderr 提醒用 `grep -nF '/^## Unreleased/'` 掃 `tests/unit/*.bats`（排除 `42_changelog_release.bats`），印 `tests/unit/<檔>:<行>`，沒有就整段不印；`--dry-run` 也印。
- `changes/README.md`（新）：「小檔格式」契約逐字、出版用法與錯誤清單、「出版要同一個 commit 收這些斷言」、新任務文件斷言一律用 `changes_text`。
- `tests/unit/42_changelog_release.bats`（新，21 條）：假 repo 在暫存目錄，腳本 cp 進假 repo 的 `tools/` 跑。整份 CHANGELOG 逐字比對（兩小檔＋Unreleased，含排序、差值 850−806=44）、只有小檔、只有 Unreleased、小檔沒有測試行、合成後狀態（小檔刪、README 留、Unreleased 不見、新節在標題後第一個）、`21_version` 兩條判定式（有／無小檔測試行）、預設日期、`--dry-run` 不改檔且等於真跑結果、八種規格內錯誤加 `--tests` 小於上一版、測試行沒有 `+<M>`、缺版本／未知旗標／壞日期，每種都比對整個假 repo 的 cksum 不變；stderr 提醒（列出檔:行、排除 42、不誤列、dry-run 也印、沒有就不印）。
- `tests/unit/37_shellcheck.bats`：`sc_targets` 加 `tools/changelog-release`；「涵蓋」那條補一行斷言（測試標題沒動）。
## 測試
### 紅
取紅做法：cp 到獨立目錄，沒動共用 worktree。
- 42（工具還不存在）：`cp -r tests <暫存目錄> && cd <暫存目錄> && tests/lib/bats-core/bin/bats tests/unit/42_changelog_release.bats` → `1..21`、21 條全 `not ok`，原因 `cp: cannot stat '…/tools/changelog-release': No such file or directory`（setup 的 cp 失敗）。
- 37（檔案集合還沒加）：cp `tests/ .dkbo/ tools/` 到暫存目錄，`sed` 把 `sc_targets` 的 ` tools/changelog-release` 拿掉，跑 `tests/lib/bats-core/bin/bats tests/unit/37_shellcheck.bats` → `not ok 2 檔案集合涵蓋 …`，失敗行 `echo "$t" | grep -qx 'tools/changelog-release'`（`# (in test file tests/unit/37_shellcheck.bats, line 33)`）；第 1、3 條照綠。
### 綠
- `tests/run.sh tests/unit/42_changelog_release.bats` → `1..21`，21 條全 `ok`（`LC_ALL=C` 下也是 21 條 ok）。
- `tests/run.sh tests/unit/37_shellcheck.bats tests/unit/21_version.bats tests/unit/42_changelog_release.bats` → 30 條全 ok、無 skip（shellcheck 有裝，37 是實跑）；另跑 `35_test_hygiene`、`24_portability` 也全 ok。
- `shellcheck tools/changelog-release` 零警告（`37_shellcheck` 第 1 條實跑涵蓋它）。
- 拿真 CHANGELOG 在暫存目錄 `--dry-run` 一次看形狀：新節在 `## 0.21.0` 之前、`- 測試：1100 bats（+294；parallel +37：…）`、Unreleased 被取代、stderr 列出 `25_docs_parallel.bats:51` 與 `25_docs_policy.bats` 四處。
- 完整 `tests/run.sh` **沒有跑**：同波三位夥伴還在共用 worktree 改檔，現在跑會被他們的半成品弄紅；brief 指定由 backend-docs 等三則 `[DONE]` 後跑完整測試填條數。本波完成條件（42/37/21 全過、shellcheck 零警告）已達成。新增條數：+21（`42_changelog_release` 21；`37_shellcheck` 只加斷言，條數不變）。
## 自我審查
- 所有權：只動 `tools/changelog-release`、`changes/README.md`、`tests/unit/42_changelog_release.bats`、`tests/unit/37_shellcheck.bats`。改前 grep 過：引用 `tools/`／`changelog-release`／`37_shellcheck` 的測試只有 backend-docs 的 `25_docs_parallel.bats`；沒有寫死的計數斷言會被我的改動弄紅。
- 排除的假設：`ls | sort` 取小檔會被 shellcheck SC2012 擋，改 `find … | LC_ALL=C sort | sed 's#.*/##'`；空陣列在 bash 3.2 的 `set -u` 下展開會炸，所以全程用索引加計數，不展開 `"${files[@]}"`；測試行的括號用全形，bash 的 `=~` 在 C locale 與 UTF-8 locale 下都對得上（兩邊都跑過）。
- 不新增的東西照守：沒有新環境變數、沒有 bin、沒有必要依賴（`find`、`sed`、`awk`、`grep`、`mktemp` 都是 POSIX 工具），沒用 `date -d`／`-r`。
- 本任務**不能**宣稱用到：領導跑的是主樹腳本，本任務自己結案不走小檔，也不會呼叫 `changelog-release`。
## 疑慮
- 契約沒寫的三個決定（都是 exit 1、不改檔）：`--tests` 小於上一版（差值為負會讓 `21_version` 的 `（\+[0-9]+；` 形狀不成立）、小檔測試行沒有 `+<M>`、`--date` 形狀不對。backend-docs 寫文件時請別把錯誤清單說成只有六種。
- 「上一個版本節」取檔裡第一個 `## x.y.z` 節；它沒有 `- 測試：<N> bats` 行就報錯，不往更舊的節找。
- 小檔的 `- 測試：` 行被當成單行處理；若有人在它後面接縮排續行，那些續行會留在條目裡（格式契約沒有這種寫法）。
- 小檔測試行括號內文字原樣搬進彙總行，不驗證裡面的「<檔> <條數>」形狀、也不核對各 `+<M>` 加起來是否等於差值（契約沒要求）。
