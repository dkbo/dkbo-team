# backend 報告（波 1）
## 做了什麼
- AC1：`.dkbo/hooks/dk-guard:397` 改成 `{ [[ x =~ $GUARD_RE ]]; } 2>/dev/null; rc=$?`，只丟掉這一行的 stderr，回傳碼判斷不變。
- AC1 讀碼確認：`GUARD_RE` 只出現在 35（初值空字串）、290–291（`judge_seg` 比對）、393–398（讀設定與試 ERE）。壞 ERE 時 398 行因 `rc=2` 清空 `GUARD_RE`，290 行的 `[ -n "$GUARD_RE" ]` 不成立，291 行不會執行。ERE 能否編譯與被比對的字串無關。
- AC2：`.github/workflows/ci.yml` 的 bats 步驟改成 `shell: bash`（帶 pipefail），`tests/run.sh | awk …`：awk 逐行轉印，同時收集行首 `not ok <編號> ` 的名稱（`%`→`%25`、最多 10 條），結尾印 `::error::`。
- AC2 測試：`tests/unit/37_shellcheck.bats` 加三條，取出該步驟腳本、在暫存目錄用替身 `tests/run.sh` 實跑。
- AC3：新增 `changes/2026-12-23-cifix.md`（`fix(guard)`、`fix(ci)`、`- 測試：+3（37_shellcheck 3）`）。

**與一般寫法不同處：沒有用 `tee`。** Ubuntu 26 的 uutils `tee` 0.8.0 在本機會截掉分批到達的輸出（`{ echo a; sleep 0.2; echo b; } | tee log`：uutils 20/20 截斷、GNU `tee` 0/20）。我第一版用了 `tee`，第一次在 5.3 跑是 43/43（剛好沒撞到），之後同組合紅 2 條才發現。

## 測試
`U=/tmp/claude-1001/s/086729622234/scratchpad/u26/bin1`

### 紅
AC1（bash 5.3，改 dk-guard 前）：
`PATH=$U:$PATH tests/run.sh tests/unit/40_guard.bats -f '壞的 ERE'`
`not ok 1 … # 放行時不該印東西：npm publish … line 397: [[: invalid regular expression '(unclosed'`

AC2（改 ci.yml 前，系統 bash）：
`tests/run.sh tests/unit/37_shellcheck.bats`
`not ok 6 …（grep -c '^::error::' 應為 1）`、`not ok 7 …（應為 10）`；第 8 條（全綠）改前本來就綠。

AC2 追加（`tee` 版，bash 5.3，全綠那條的替身改成分兩批印之後，連跑 3 次）：
`PATH=$U:$PATH tests/run.sh tests/unit/37_shellcheck.bats -f '全綠'`
3 次都是 `not ok 1 ci.yml 的測試步驟：全綠時沒有 ::error::、輸出逐字相同、退出碼 0`

### 綠
AC1：同一指令，5.3 `ok 1`；系統 bash 改前 `ok 1`、改後 `ok 1`。
AC2：`PATH=$U:$PATH tests/run.sh tests/unit/37_shellcheck.bats -f 'ci.yml 的測試步驟'` 連跑 10 輪皆 3/3。
AC3：
- `PATH=$U:$PATH tests/run.sh tests/unit/37_shellcheck.bats tests/unit/40_guard.bats` → 43/43，0 skip
- `tests/run.sh`（系統 bash 5.2.21，最終版）→ 1163/1163，0 not ok、0 skip
- 步驟腳本另外過 `shellcheck -s bash`

中途紀錄：第一次完整測試 1162/1163，紅的是 `35_test_hygiene`（我寫了 `! grep`），改用 `refute_grep` 後重跑全綠。

## 自我審查
- 排除「bash 版本造成截斷」：uutils `tee` 配系統 bash 一樣截（102/200），GNU `tee` 配 bash 5.3 是 0/200。
- 倉內 `.dkbo/`、`tools/`、`tests/`、`.github/` 搜不到其他管線 `tee` 用法。
- guard 的擋與放行、退出碼、訊息未改；既有測試沒有刪或放寬。

## 疑慮
- CI 是否轉綠尚未確認，要等人 push。本機只用了 Ubuntu 26 的使用者空間指令（核心與 runner 不同），uutils `tee` 的截斷也只在本機觀察到。
- runner 的 mawk 讀管線會分塊，CI 的即時記錄會晚一塊才出現（內容完整，結束時全部印出）。本機量過：`-W interactive` 可即時，但那是 mawk 專有旗標，本機 awk 是 gawk，所以沒加。若步驟被取消或逾時，最後一塊可能看不到。
- 兩條紅的步驟測試替身只印 stdout；bats 的 `not ok` 本來就走 stdout，stderr 不經過 awk。
