# CI 在 Ubuntu 26 修綠
來源：人的口頭需求   需求原文：request.md
分支：dk/cifix   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併並關 tab   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
讓 `bats` 在 Ubuntu 26（bash 5.3）也全綠：`dk-guard` 遇到壞的自訂規則時不再多印錯誤；並讓 CI 把紅掉的測試名稱印成公開註記，下次不必登入就看得到。
不做：鎖定 CI 的 runner 版本、改 guard 的擋與放行判斷、push、升版。

## 全域約束
bash 3.2+；shellcheck 0.12.0 零警告；不新增依賴、bin、settings 鍵
guard 的擋與放行結果、退出碼、訊息一字不變；既有測試不刪、不放寬
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-23-cifix.md`
例外：本任務的成員**可以**修改 `.dkbo/hooks/dk-guard`（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑 `40_guard` 與 `37_shellcheck`，完整測試只在交件前跑一次；request.md 給的暫存目錄只讀不改
只能宣稱「本機用 Ubuntu 26 的 bash 5.3 是綠的」，結案 report.md 要明寫「CI 是否轉綠尚未確認，要等人 push」

## 驗收標準
- [ ] AC1 （guard 不多印）`dk-guard` 試壞 ERE 的那一行在 bash 5.3 不往 stderr 印東西，回傳碼判斷不變；同檔其他用到 `GUARD_RE` 的地方在壞 ERE 時不會執行到（讀碼確認，寫進 report）。既有測試「AC3 DK_GUARD_DENY_RE 是壞的 ERE 時失敗放行」用 request.md 給的 bash 5.3 跑：改前紅、改後綠；用系統 bash 前後都綠
- [ ] AC2 （CI 公開註記）`.github/workflows/ci.yml` 的 bats 步驟失敗時，把每一條行首是 `not ok <編號> ` 的（錨定行首，明細行不算）印成一行 `::error::<測試名稱>`（去掉 `not ok <編號> ` 前綴，`%` 轉成 `%25`，最多 10 條），步驟仍以非零結束；全綠時輸出與現在相同。做法不得吞掉 `tests/run.sh` 的退出碼（pipefail 或先存檔再判斷）。`37_shellcheck` 的 ci.yml 清單測試照過。測試加在 `37_shellcheck.bats`，不開新檔：從 ci.yml 取出那個步驟的腳本，在暫存目錄放替身 `tests/run.sh`、從那個目錄實跑（不得覆寫 worktree 的 `tests/run.sh`），旗標要與 CI 相同：該步驟沒寫 `shell:` 就用 `bash -e <檔>`，寫了 `shell: bash` 就用 `bash --noprofile --norc -eo pipefail <檔>`；替身一紅一綠時（紅的測試名含 `%`，並另印一行 `# not ok 9 明細`）斷言恰有一行 `::error::` 且逐字相符、退出碼非零；紅 11 條以上時恰好 10 行 `::error::`；替身全綠時沒有 `::error::`、輸出與替身原輸出逐字相同、退出碼 0
- [ ] AC3 `changes/2026-12-23-cifix.md` 照 `changes/README.md` 寫 `fix(guard)`、`fix(ci)` 各一條與 `- 測試：+<M>（…）` 實際值；`tests/run.sh` 用系統 bash 全綠且 `37_shellcheck` 沒有 skip；另用 request.md 給的那套 PATH 跑 `40_guard`、`37_shellcheck` 全綠。report「## 測試」附 AC1（bash 5.3）與 AC2 的紅與綠

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | .dkbo/hooks/dk-guard, .github/workflows/ci.yml, tests/unit/40_guard.bats, tests/unit/37_shellcheck.bats, changes/2026-12-23-cifix.md | .dkbo/**, changes/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | guard 不多印、CI 註記、小檔（AC1–AC3） | M | AC1–AC3 過 | 預設 |
