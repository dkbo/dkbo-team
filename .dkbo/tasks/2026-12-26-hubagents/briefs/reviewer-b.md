# 產品層改用 AGENTS.md — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend(M) qa(M)

## 全域約束（全文，逐條當硬要求檢查）
- 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔（含 skills/init/SKILL.md）；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
- bash 3.2+；不加新依賴（jq、git 既有）。shellcheck 要過（tests/unit/37_shellcheck.bats）。
- 絕不新增、修改、刪除底下任何 repo 的 AGENTS.md／CLAUDE.md／.claude/**。
- 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、使用者真實的產品或 repo 名稱。
- 不升版號、不改 CHANGELOG.md；只附 changes/2026-12-26-hubagents.md（格式見 changes/README.md）。
- 「多 repo」的定義只有一個：該資料夾 .dkbo/settings.env 的 DK_REPOS 去掉空白後非空（hub=. 單獨一項也算）。
- 「只有 @AGENTS.md」：是一般檔（不是 symlink），忽略行尾 CR／空白與空行後恰好一行 `@AGENTS.md`。
- 追加（領導裁定）：修 tests/unit/11_chore.bats 兩條在 base 上就紅的測試，讓結波測試閘能過。只改測試，不改 dk-chore／dk-chore-close，不改 DK_TEST_CMD。
  - 「記錄檔寫不進去時 rollback」：`chmod 555` 對 root 無效。優先換成 root 也擋得住、走同一條 rollback 路徑的做法；做不到才在 uid 0 時 skip 並寫原因。
  - 「沒有 flock」：保留原 PATH 各段的順序，只把含 flock 的那幾段換成「少了 flock 的連結資料夾」，其他段原樣保留。PATH 前段的 rm 保護腳本要照常生效，不得拿掉、繞過或改指向真的 rm。

## 你的分工：專找漏洞與會壞掉的情況
這一波有兩位 reviewer 分開看，驗收標準由另一位逐條核對；你的「規格合規」段寫「由另一位核對」即可。假設這份改動會出事，去找怎麼出事：繞過授權或檢查、沒測過就合併或放行、誤刪或覆蓋資料、兩個行程同時跑、做到一半失敗後的殘留、空值與查詢失敗時被當成通過。每一條寫出觸發步驟與後果。
碰到的危險類別：專案指定路徑（.dkbo/bin/dk-ws）
## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/state/reviewer-b.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
