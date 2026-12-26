# subworker-reviewer-a 報告（波 2）

結論：Important 0、Minor 1。波 1 第 1 輪原報告另存 `state/reviewer-a.w1.report.md`。

## 做了什麼
審 `waves/2.diff`（3 檔，都是 backend-docs 的），對照完整 brief、qa report 與 `$HOME/.dkbo-verify/evidence/` 原始紀錄。
打包（22:15）後 `.dkbo/SUBAGENTS.md:96` 又改了一次（領導轉的 qa Minor），下面的結論也涵蓋目前 worktree 版。

## 規格合規
AC1–AC10 本波沒有程式改動，沿用波 1 審查與 qa 抽驗，我沒有逐條重跑。
- ✅ AC1、AC3、AC4、AC5、AC9、AC10：qa 在真環境抽驗過。
- ✅ AC2：qa 只實測「明寫旗標 exit 1」；預設值退回 `panes` 靠單元測試。
- ✅ AC6、AC8：qa 抽驗過；`--abandon`、`merge-close` 靠單元測試。
- ✅ AC7：qa 抽驗過；`--recheck` 派替補、`dk-review --task`、多 repo 靠單元測試。
- ✅ AC11：本波改動與 qa 實測相符。端到端跑成的範圍（單波、一位 dev、沒有 qa 員工）有寫明（`.dkbo/SUBAGENTS.md:10`、`changes/2026-12-26-subworker.md:6`）。`not running inside herdr` 與 `.dkbo/lib/common.sh:108` 的訊息一致。
- ✅ AC12：**跑成**。我核過原始紀錄：
  - `clean.sh` 下找不到 herdr、沒有 `HERDR_*`。
  - 兩段 `claude -p` 是 2.1.358、`auto`。全流程唯一一次權限拒絕是預定的 guard 測試。
  - `greet-task/process.md` 與 qa report 貼的全文相同（agent-id 除外）。沒看到 `--force`。
  - 臨時專案有合併 commit 1540053 與 `greet.sh`。
  - 子代理實際的 model／effort 與三條 model 行相同。
  - `guard.log` 有 `greet-backend dk-pending answer`。
  - codex 角色與名單被擋，見 `21-spot2.txt`（直接跑腳本，沒另開 `claude -p` 領導；條文沒要求）。
  - qa report 沒寫核過 `report.md`；我看了 `greet-task/report.md`，結果、波數、遺留與 process 對得上。
- ✅ 全域約束：沒動版號與 CHANGELOG.md；小檔格式照舊；本波三檔沒有 email、session 連結、agentId、完整模型識別碼。`25_docs_subworker` 換掉的斷言是本任務自己加的，不是多窗格的既有斷言。
- ✅ 所有權：三檔都是 backend-docs 的。測試條數 +112 與逐檔拆分相符（`@test` 1978 → 2090）。

## Important
無。

## Minor
累積 Minor：切片寫「逐波審查不 triage，整枝評議才做」，清單也沒附，本次不判。

1. `tests/unit/25_docs_subworker.bats:169`：`refute_grep -F '未實測' "$DOC"` 禁止整份 SUBAGENTS.md 出現「未實測」。以後要照實標別的未實測事項會紅。可改成只檢查含 `TaskStop` 的行。不擋合併。

## 測試
在 `/tmp` 的副本跑，沒有動 worktree。
### 紅
    LC_ALL=C.UTF-8 tests/run.sh tests/unit/25_docs_subworker.bats -f 'AC12'   （SUBAGENTS.md 與 changes 小檔換回 HEAD 版）
    not ok 1–3（TaskStop 實測、端到端跑成、claude -p 與 dk-resume 三條都紅）
### 綠
    LC_ALL=C.UTF-8 tests/run.sh tests/unit/25_docs_*.bats tests/unit/04_docs.bats tests/unit/21_version.bats tests/unit/35_test_hygiene.bats
    1..196，ok 196、not ok 0、skip 9（打包版內容＋副本當下的 worktree）
沒有跑整套，也沒有自己重跑 AC12。

## 自我審查
- AC12 的結論靠 qa 留下的原始紀錄，我只讀它們，另跑了一次 `clean.sh` 確認沒有 herdr。
- AC1–AC10 是沿用的結論，上面已標明。

## 疑慮
- `brief.md`「子代理的事實」仍寫「`acceptEdits` 下員工連 bash 都跑不了」，比實測寬（文件已改窄）。那是領導的檔。
- 22:06 裁定說要記 BACKLOG（換 session 沒 `dk-resume` 的錯誤訊息），結案時別漏。
