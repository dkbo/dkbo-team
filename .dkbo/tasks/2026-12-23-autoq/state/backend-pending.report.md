# backend-pending 報告（波 1）
## 做了什麼
- 新增 `.dkbo/bin/dk-pending`（AC1、AC2）：`add`／`list [--all]`／`answer`／`grant`／`drop`。資料在 `.sessions/pending.log`，只追加、一行一個 JSON 物件，題目與原話只經 jq 進出；編號在 flock 裡取。決定後記行到未結案任務的 `process.md`，再背景呼叫 `dk-msg leader`（寄件人就是領導本人，送不到時 dk-msg 自己記 `undelivered leader-<短名> [DECISION]`）。
- `.dkbo/bin/dk-resume`（AC3）：有未決項時在 `## brief` 之前印一行 `待決：N 項（dk-pending 看清單）`。
- `tests/unit/43_pending.bats`（15 條，新檔）、`tests/unit/10_resume.bats`（加 2 條）。
- 共用契約（指令、process 行、退出碼）照切片，沒有改動。

## 測試
### 紅
- AC1：`tests/run.sh tests/unit/43_pending.bats` → `not ok 1 AC1: add 印編號…`（`dk-pending add … exited with code 127, indicating 'Command not found'`）
- AC2：同一指令，只有 add／list 的版本 → `not ok 7`～`not ok 15`（例：第 7 條 `run dk-pending answer "1b, 2C"; [ "$status" -eq 0 ]' failed`）
- AC3：`tests/run.sh tests/unit/10_resume.bats` → `not ok 20 autoq AC3: 有未決項時…`（`grep -c '^待決：')" -eq 1 ]' failed`）。第 21 條是否定斷言，實作前本來就過。
### 綠
- `tests/run.sh tests/unit/10_resume.bats tests/unit/43_pending.bats tests/unit/37_shellcheck.bats tests/unit/24_portability.bats tests/unit/35_test_hygiene.bats` → `1..48`，48 ok、exit 0
- `shellcheck -x .dkbo/bin/dk-pending .dkbo/bin/dk-resume`（0.12.0）→ 零警告
- 之後只刪了 `dk-pending` 裡一個契約外的別名（`--all` 不經 `list`），完整測試跑的是刪除後的版本
- 完整測試 `tests/run.sh` → `1..1218`：1215 ok、3 not ok、0 skip、exit 1。三紅都不在我的檔案：
  - `25_docs_autoq`（第 797 條，`changes/` 小檔的測試行，backend-docs 的新檔）
  - `44_queue`（第 1197 條「AC5: 領導 pane 連續 3 次查不到 → stopped」，`44_queue.bats:130`，backend-queue 的新檔）
  - `23_leader_kind`（第 784 條，`settings.env` 鍵數）：完整測試進行中該檔才被同伴改好（13→15），之後單獨重跑 `tests/run.sh tests/unit/23_leader_kind.bats` 無紅

### review BUG（reviewer-a 的 M2、M8）
根因：`dk-pending` 的 `task_closed` 看 `process.md` 的結案行，沒照 brief 的名詞定義「已結案＝沒有 `.panes`」；測試夾具又留著 `.panes` 寫結案行，跟定義相反，所以沒抓到。
- 紅：`tests/run.sh tests/unit/43_pending.bats` → `not ok 13 AC2: 沒有 .panes 就算已結案…`（`[[ "$output" == *"任務已結案：…"* ]]' failed`）
- 修：`task_closed` 改成 `[ ! -f "$1/.panes" ]`。只照定義看 `.panes`，沒有照 report 建議的「兩個條件併用」。
- 綠：`tests/run.sh tests/unit/43_pending.bats tests/unit/44_queue.bats tests/unit/10_resume.bats` → `1..79`，79 ok、exit 0；`shellcheck -x .dkbo/bin/dk-pending` 零警告
- M8：結案那條改成先刪 `.panes`、斷言整個任務資料夾一個 byte 都沒變；另加「沒有 `.panes` 也沒有結案行」一條。
- 完整測試：`tests/run.sh` → `1..1228`，1228 ok、0 not ok、0 skip、exit 0（前一輪列的三紅已全綠）

## 自我審查
- 授權：`DK_AGENT` 非空時 `answer`／`grant`／`drop` 在任何解析之前就 exit 2；`grant` 只收 auth 項，擋空白、換行、少於 4 字元（用 jq 數字元，跟 locale 無關）、整句都是代號（含 `1A 3B`、`1A,3B`）。
- 整批驗證與寫入在同一把鎖裡，兩個 session 同時回答不會重複決定。
- `list` 不建任何檔、不拿鎖，`dk-resume` 仍唯讀。
- 寫到一半的壞行由 `fromjson?` 略過。

## 疑慮
- `--task` 指到不存在的任務資料夾會 exit 2（`-` 除外）。切片沒明寫，視為「驗證不過」；`dk-queue` 在資料夾還沒建時要傳 `--task -`（AC5 本來就這樣寫）。
- `add` 沒擋員工 pane（切片只擋 `answer`／`grant`／`drop`）。
- 題目、原話會照契約寫進 `process.md`。多數比對都錨定行首，但 `dk-wave-open:31` 的 `grep -q " wave-open $n "` 沒錨定：題目或原話若剛好含「` wave-open 2 `」，波 2 會被誤判成開過。不在我的所有權，沒改；機率很低，建議進 BACKLOG。
- 沒有 `flock` 的機器照全域約束仍可跑，但並行 `add` 可能撞號。
- `DK_AGENT` 是環境變數層的閘，擋得住員工 pane，擋不住領導自己代打 `grant`；那一層靠 AC8 的文件規則。
