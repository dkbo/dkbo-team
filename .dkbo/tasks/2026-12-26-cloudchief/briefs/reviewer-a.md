# 雲端總管說明與派工測試指令 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cloudchief/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cloudchief/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend(M) backend-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
bash 3.2+，不得使用 bash 4 語法；不新增依賴；shellcheck 零警告（用 /tmp/claude-0/s/932565319500/scratchpad/sc/bin/shellcheck 跑自己改的腳本）
測試：過程只跑自己的相關檔；交件前跑一次下面「測試閘」那條指令，不跑 `tests/run.sh --changed origin/beta` 也不跑整套（這台約 35 分鐘，整套交給 PR 的 CI）。改到 `lib/brief.sh`、`lib/repos.sh`、`templates/brief.md` 的人先單獨跑 `15_brief_lib`、`16_brief_check`、`49_multirepo_close`
既有測試不刪、不放寬、不改斷言；不改 `tests/helpers.bash`、`tests/stub/`、`tests/run.sh`、`.dkbo/VERSION`、`CHANGELOG.md`
文案是繁體中文、簡短白話；本倉是 public：不寫 email、環境 ID、session 連結、下游專案名
不做：git 倉傳遞層、通知指令、subagent 模式、換 BOSS 機制。順手發現的別的問題寫進 report，不改
例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`；不推任何東西。需求原文在主樹 `/home/user/dkbo-team/.dkbo/tasks/2026-12-26-cloudchief/request.md`，只讀


## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cloudchief/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
