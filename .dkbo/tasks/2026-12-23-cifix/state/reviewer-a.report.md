# reviewer-a 報告（波 1）
## 規格合規
- ✅ AC1（guard 不多印）：`.dkbo/hooks/dk-guard:397` 只把試 ERE 那一行的 stderr 丟掉，`rc=$?` 取到的仍是 `[[ ]]` 的回傳碼。讀碼確認：`GUARD_RE` 只在 35、290–291、393–398 出現；壞 ERE 時 398 清空，290 的 `-n` 不成立，291 不會執行。既有測試在 bash 5.3.9 用舊的那一行跑是紅的（`invalid regular expression`），改後綠；系統 bash 5.2.21 改後綠（改前綠是 dev 的紀錄，我沒重跑）。
- ✅ AC2（CI 公開註記）：`.github/workflows/ci.yml:27-32`。行首錨定、去前綴、`%`→`%25`、上限 10 條、退出碼照傳，都有實跑確認。測試 `tests/unit/37_shellcheck.bats:74-135` 從 ci.yml 取出腳本，在暫存目錄用替身實跑，旗標依 `shell:` 選，與 CI 相同；brief 列的斷言都在。既有的 ci.yml 清單測試照過。
- ✅ AC3（小檔與測試）：`changes/2026-12-23-cifix.md:1-3` 有 `fix(guard)`、`fix(ci)` 各一條與 `- 測試：+3（37_shellcheck 3）`，與實際新增 3 條相符，格式合 `changes/README.md`。37＋40 在系統 bash 與 bash 5.3 都是 43/43（系統 bash 那次確認 0 skip）。完整測試 1163/1163 是 dev 的紀錄，我沒有重跑。dev 報告附有 AC1、AC2 的紅與綠。
- ✅ 全域約束：動到的 4 個檔都在 backend 的所有權內；既有測試沒有刪或放寬；沒有新增依賴、bin、settings 鍵；`CHANGELOG.md`、`.dkbo/VERSION` 沒動；shellcheck 0.12.0 零警告（CI 步驟的腳本另外掃過，也是零警告）。
- 待結案處理（不算 dev 的缺漏）：結案 report.md 要明寫「CI 是否轉綠尚未確認，要等人 push」。

## Important
無。

## Minor
本任務沒有累積的 Minor 要判。以下兩條都可以留著，不必在 merge 前修。
- `.github/workflows/ci.yml:29`：runner 的 awk 是 mawk，讀管線會分塊，即時記錄會晚一塊；`::error::` 又只在 END 印，所以步驟被取消或逾時的時候看不到註記。正常結束不受影響。這點是依 dev 的量測與讀碼，我沒有另外量。
- `tests/unit/37_shellcheck.bats:113-120`：「紅 11 條以上」那條只數了 10 行，沒有斷言是前 10 條、順序正確；兩條紅的測試也沒有斷言原輸出仍完整轉印（只有全綠那條用 `cmp` 比對）。brief 沒有要求這些，讀碼與實跑的行為都正確。

## 測試
都在 scratchpad 的副本跑，沒有動共用 worktree。`U=/tmp/claude-1001/s/086729622234/scratchpad/u26/bin1`
### 紅
- 把 397 行換回舊寫法，`PATH=$U:$PATH tests/run.sh tests/unit/40_guard.bats -f '壞的 ERE'`
  → `not ok 1 …`，`line 397: [[: invalid regular expression`
- 對 ci.yml 做 4 個變異，跑 `tests/run.sh tests/unit/37_shellcheck.bats -f 'ci.yml 的測試步驟'`，每個都被抓到：
  - 拿掉 `n < 10` → 第 2 條紅
  - 拿掉 `%25` 轉換 → 第 1 條紅
  - 拿掉行首錨定 → 第 1 條紅
  - 拿掉 `shell: bash`（沒有 pipefail）→ 第 1、2 條紅
### 綠
- `tests/run.sh tests/unit/37_shellcheck.bats tests/unit/40_guard.bats` → 43/43，0 skip
- `PATH=$U:$PATH tests/run.sh tests/unit/37_shellcheck.bats tests/unit/40_guard.bats` → 43/43
- 用 YAML 解析器取出步驟腳本，配真的 bats（一紅一綠，bash 5.3＋mawk）跑 → 恰有一行 `::error::紅的 50%25 重現`，退出碼 1；明細裡的 `# ::error::假的` 仍以 `# ` 開頭，不在行首
- 重現 dev 說的 `tee` 截斷：uutils `tee` 10/10 次截斷，GNU `tee` 0/10。改用 awk 有根據。

## 自我審查
差異包與 worktree 現況一致（逐字比過三個已追蹤的檔；小檔內容也相同）。

## 疑慮
CI 是否轉綠尚未確認，要等人 push；本機只有 Ubuntu 26 的使用者空間指令，不是真的 runner。
