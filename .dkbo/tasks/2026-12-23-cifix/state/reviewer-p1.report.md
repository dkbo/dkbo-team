# reviewer-p1 報告（計畫審查）
## 需求覆蓋
- 「自動修 issue」＋「按照建議全部做到好」→ 修 bats 的紅：AC1 接住。
- 「順便確認 CI」暴露的「記錄檔要登入才看得到」：AC2 接住。這項出自 request「領導查到的現況」，不是人的原話；屬合理延伸，不算越界。
- 未能確認：request 沒有抄下「建議」的內容，只寫「另開小任務修好」。若當時還建議了別的事，brief 看不出有沒有漏，請領導自行對一次。
- 「CI 轉綠」本任務不會確認到（「目標」的不做：push；「全域約束」最後一行已誠實寫明）。見 Minor 1。

## 驗收標準可驗證性
- AC1：可驗證。我直接比過兩個 bash：5.3.9 裸跑印 `invalid regular expression`，5.2.21 不印；包 `{ …; } 2>/dev/null` 後兩者都不印，回傳碼都是 2。既有測試的 `allows` 會斷言無輸出，所以改前紅、改後綠的前提成立。
- **【必改 1】AC2 的測試沒有規定用什麼 shell 跑取出的腳本，會假綠。** ci.yml 的 `run:` 沒寫 `shell:` 時，GitHub 用 `bash -e {0}` 執行（有 `-e`、沒有 pipefail）；寫 `shell: bash` 才是 `bash --noprofile --norc -eo pipefail {0}`。AC2 建議的「先存檔再判斷」若寫成 `tests/run.sh > f; rc=$?`，用普通 `bash` 測會過，在 CI 上卻在第一行就中止：退出碼仍非零，但一條註記都沒有，正好是要解決的問題。我用同形的小腳本試過：`bash` 印得出後續輸出，`bash -e` 直接 exit 1、什麼都沒印。
  - 改寫：在 AC2 的測試句補「用與 CI 相同的旗標實跑：該步驟沒寫 `shell:` 就用 `bash -e <檔>`，寫了 `shell: bash` 就用 `bash --noprofile --norc -eo pipefail <檔>`」。
- AC2 其餘（`::error::`、退出碼、全綠時沒有註記）：可判定。「最多 10 條」與「全綠時輸出相同」沒有測試要求，見 Minor 2。
- AC3：可驗證。本機 shellcheck 是 0.12.0，`37_shellcheck` 不會 skip；u26 那套指令沒有 git、shellcheck，要放在 PATH **最前面**而不是取代 PATH（request 已這樣寫）。

## 檔案所有權
單一成員，沒有重疊。AC1–AC3 要動的檔（dk-guard、ci.yml、兩個 bats、changes 小檔）都有人擁有。獨佔資源留空合理。

## 波次切法
一波一人，沒有相依，也沒有共用契約，合理。

## Minor
1. 結案報告請明寫「CI 是否轉綠尚未確認，要等人 push」。人的原話含「確認 CI」，而本任務自動合併並關 tab，不寫的話容易被當成已確認。
2. AC2 的測試可再加兩個便宜的斷言：替身紅 11 條以上時恰好 10 行 `::error::`；替身全綠時輸出與替身原輸出逐字相同。
3. AC2 的「測試名稱」請講明是否去掉 `not ok <編號> ` 前綴。比對要錨定行首 `^not ok`，因為 bats 的失敗明細以 `# ` 開頭，也可能含這串字。
4. 註記內容的 `%` 要轉成 `%25`（workflow command 的跳脫規則）。目前沒有測試名含 `%`，所以不是必改。
5. AC2「放 `40_guard` 以外的新檔不行，放 `37_shellcheck.bats`」難讀，建議改成「不開新檔，加在 `37_shellcheck.bats`」。
6. AC2 的替身要指明放在暫存目錄的 `tests/run.sh`、從該目錄執行取出的腳本，不可覆寫 worktree 的 `tests/run.sh`（它也不在 backend 的可改清單）。

## 測試
不適用：計畫審查，沒有跑測試套件。只做了唯讀核對：讀 ci.yml、dk-guard、37／40 兩個測試檔；用兩個 bash 各跑一次壞 ERE；在 scratchpad 用小腳本比對 `bash` 與 `bash -e`。GitHub 預設 shell 旗標是依既有知識，未上網查證。

## 結論
要改 1 處
