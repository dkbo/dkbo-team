# 雲端・verify 技能 結案
結果：PR 到 beta   分支：claude/verify-skill

## 完成
- 技能 `.dkbo/skills/verify/SKILL.md`（`dkbo-verify`）與腳本 `.dkbo/bin/dk-verify`（`setup`／`start`／`wait`／`check`／`clean`）。
- 接線：`install.sh` 連進 `.claude/skills` 與 `.agents/skills`、`ENTRY.md`、三份 README、`changes/2026-12-26-verify.md`。
- 測試：`tests/unit/58_verify.bats` 10 條；`14_install`、`25_docs_boss` 跟著改技能數。

## verify 實跑結果（本台，真 herdr 0.9.5 與真 claude）
跑了兩次，各約 3 分鐘，走佇列路徑：規劃領導 → 計畫審查 → 自動過關卡① → 執行領導 → backend 員工 → 波審查 → 合併。第二次用的是定稿腳本。

| 步驟 | 第一次 | 第二次 |
|---|---|---|
| 全新安裝、dk-whoami | 過 | 過 |
| 開任務、brief、計畫審查、關卡① | 過 | 過 |
| 交棒、開波、派員工、員工回報 | 過 | 過 |
| 波審查、結波、合併 | 過 | 過 |
| 成果正確、worktree 收掉、佇列 merged | 過 | 過 |
| clean 後沒有殘留 workspace 與行程 | 過 | 過 |

- claude 在臨時專案第一次啟動跳「Trust this folder?」，腳本照設計停下（exit 3）；使用者在本 session 同意後才按 Yes。
- 沒驗到：人工關卡①、`/clear` 恢復、BOSS 層、多倉、PR 交付、codex／agy、macOS。

## 實跑找到的問題（只回報，沒修；前三項記在 BACKLOG）
1. 第二次的 `report.md`「時間」段混進 `shell-init: error retrieving current directory: getcwd…`。本倉 `tasks/2026-12-25-boss/report.md` 也有，是既有問題。
2. 全新專案的任務記憶 commit 帶進 `.blocked/`、`.panes` 這類執行期檔。
3. 雲端照 `CLOUD.md` 從 session 裡起 herdr server，員工繼承同一個 `CLAUDE_CODE_SESSION_ID`，同一資料夾的多個工作階段逐字紀錄寫進同一個檔。
4. 第一次的 backend 首段提示沒確認收到，`dk-spawn` 自動補送一次後正常（只出現一次）。

## 驗證
- `58_verify`、`14_install`、`25_docs_boss`、`04_docs`、`24_portability`、`35_test_hygiene`、`37_shellcheck` 共 64 條全過。
- `tests/run.sh --changed origin/beta`（660 條）本台只跑到第 476 條就到時限；紅兩條（`11_chore`「記錄檔寫不進去時 rollback」「沒有 flock」），在乾淨的 beta 上同樣紅（本台以 root 跑）。其餘交給 CI。
- 獨立審查一輪（不帶作者想法的 subagent）：important 4、minor 9，全部修掉並補測試（含兩個假過、一個舊標記造成誤刪）。

## 重要決策與偏離
- 這個任務由執行 session 直接寫碼，沒有照 `LEADER.md` 派員工、也沒走計畫審查；品質靠上面的獨立審查與兩次實跑。
- 臨時專案路徑固定（`~/.dkbo-verify/project`），信任詢問每台機器只問一次；放本專案底下的子 repo 一樣會問（實測），腳本不代按、不寫信任設定。
- 第一個 commit 的訊息帶了 session 連結尾註（`beta` 歷史裡本來就有同類），之後的 commit 與 PR 不帶；沒有改寫歷史。

## 時間
沒有用 `dk-task-new` 開任務，沒有 process 紀錄可算。
