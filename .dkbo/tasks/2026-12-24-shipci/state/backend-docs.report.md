# shipci-backend-docs 報告（波 2）
## 做了什麼
- `.dkbo/skills/run/SKILL.md`「結案」：新增第 5 步（走 PR：`dk-ship pr`、不跑 `dk-task-close`、留言三類分流、`pr-watch`、`pr-merge`、不代回留言或開 issue）；第 4 步的 `pending-grant` 改成依題目區分；第 3 步註明走 PR 的任務跳過。60 行（上限 60）。
- `.dkbo/LEADER.md`：授權段列入「推任務分支開 PR、合併 PR」（改寫原句，仍 30 行）。
- `.dkbo/README.md`：新增「走 PR（選用）」一節；補員工 pane 擋哪些子指令；補波 1 審查留下的兩句（沒有 workflow 的倉約一小時後收到「不知道」通知、`ssh.github.com:443` 與主機別名不推）。
- `README.md`、`README.en.md`：PR 段落與指令表；英文版「60 次」改成 `60 requests`。
- `changes/2026-12-24-shipci.md`：加 PR 條目與「PR 流程尚未實跑」，測試行改 +81（45_ship 71、25_docs_shipci 10）。
- `tests/unit/25_docs_shipci.bats`：6 → 10 條，改限流斷言（中文「60 次」、英文 `60 requests` 且不含「60 次」）。

## 測試
### 紅
指令：`tests/run.sh tests/unit/25_docs_shipci.bats`（改文件之前）
輸出：`not ok 3`（run 篇缺 `dk-ship pr`）、`4`（pending-grant 沒依題目區分）、`5`（授權段沒列合併 PR）、`6`（README 缺 `dk-ship pr`）、`7`（README.en 缺 `60 requests`）、`9`（條目缺「PR 流程尚未實跑」）
### 綠
指令：`tests/run.sh tests/unit/25_docs_shipci.bats`
輸出：`1..10`，`ok 1`–`ok 10`
交件前完整測試（backend-ship 交件之後、文件定稿後）：`tests/run.sh` → `rc=0`、`1..1312`、ok 1312、not ok 0、skip 0（含 `37_shellcheck`，shellcheck 0.12.0）。backend-ship 回報的 `28_brief_review` 間歇性紅這次沒出現；跑完沒有殘留的 `dk-ship --watcher`。

## 自我審查
- 對照 `dk-ship` 波 2 的實作核對過子指令、旗標、前置、監看結論與 exit code。據此補了：`report.md` 要的是「## 完成」有內容、已開的 PR 不改標題內文、逾時找誰、一般對話留言不列入、`pr-merge` pull 失敗後可重跑。
- run 篇加一句：審查狀態仍是 `CHANGES_REQUESTED` 時 `pr-merge` 會擋（分流成「不修」也一樣）。
- 測試條數 +81 以 `^@test` 行數核對；總數 1276＋32＋4＝1312 與實跑一致。

## 疑慮
- PR 流程的文字只能照實作與替身寫，沒對真的 GitHub 驗過。
- run 篇第 5 步是一行很長的段落，為了守 60 行上限；之後要再加內容得先精簡別段。
- 推測（未實測）：佇列任務若走 PR，人授權合併前不會結案，佇列可能等到單項逾時而停下。brief 沒規定這個組合，文件沒寫；建議記 BACKLOG。
- `28_brief_review` 間歇性紅的根因仍未確認（見 backend-ship 報告），建議記 BACKLOG。

---
（以下是波 1 的報告）
# shipci-backend-docs 報告（波 1）
## 做了什麼
- `.dkbo/skills/auto/SKILL.md`：⑤ 加 CI 紅待決項的做法（A → `fix-request` → `dk-queue add` → 視人的回覆 `start`；B → 不動）；⑥ 加佇列跑完後問人一句、拿到原話才 `dk-ship push`。38 行（上限 40）。
- `.dkbo/LEADER.md`：授權段列入推送（改寫原句，仍 30 行）。
- `.dkbo/README.md`：新增「推送與等 CI」一節（指令、沒有 `gh` 能做什麼、限流、退出碼）。
- `README.md`、`README.en.md`：指令表加 `dk-ship`，新增「推送與 CI」一節。
- `changes/2026-12-24-shipci.md`、`tests/unit/25_docs_shipci.bats`（6 條）。
- PR 相關文字（run 篇、合併 PR）照波次表留到波 2。

## 測試
### 紅
指令：`tests/run.sh tests/unit/25_docs_shipci.bats`（改文件之前）
輸出：`not ok 1 … auto SKILL 缺 dk-ship fix-request`、`not ok 2 … 授權段沒列推送`、`not ok 3 … .dkbo/README.md 缺 dk-ship push`、`not ok 5 … 讀不到本任務條目`（4 行數上限本來就綠、6 因小檔不存在而 skip）
### 綠
指令：`tests/run.sh tests/unit/25_docs_shipci.bats`
輸出：`1..6`，`ok 1`–`ok 6` 全過
另跑 `tests/run.sh tests/unit/25_docs_autoq.bats tests/unit/04_docs.bats`：沒有 `not ok`

交件前完整測試（backend-ship 交件之後）：`tests/run.sh` → `rc=0`、`1..1272`、ok 1272、not ok 0、skip 0（含 `37_shellcheck`，shellcheck 0.12.0）

## 自我審查
- 對照實際的 `dk-ship` 核對過：子指令與旗標名、短 sha、退出碼、待決題目開頭 `CI 紅：<短 sha>`。
- 核對後改了三處文件：員工 pane 只擋 `push`／`fix-request`（`ci` 與狀態可跑）；紅但已被較新推送取代時不建待決項；小檔寫明 `dk-ship ci` 已唯讀實跑過、推送與監看未實跑。
- 測試條數 +41＝`45_ship` 35＋`25_docs_shipci` 6，以 `^@test` 行數核對。
- 波 1 文件沒有提到任何 `pr*` 子指令。
## 疑慮
- `README.en.md` 為了符合 AC7「三份 README 含『60 次』」，英文句子裡帶了中文「60 次」。
- 波 2 要補：run 篇、`LEADER.md` 的合併 PR、README 的 PR 段、小檔的「PR 流程尚未實跑」與測試行、`25_docs_shipci` 的 run 篇斷言。
- backend-ship 報告的「AC3 字面出入」（同 ref 同 sha 才算重複監看）要 leader 裁定；文件沒寫到這個細節，裁定結果不影響本波文件。

# 返工後更新（backend-ship 的 review 返工）
## 做了什麼
- `changes/` 測試行改為 +45（45_ship 39、25_docs_shipci 6）；升級段加 `pushurl`／`pushInsteadOf` 指到不同倉時不推。
- `.dkbo/README.md` 的 `push` 前置補上同倉檢查。
## 測試
### 紅
不適用: 只更新數字與說明文字，沒有新斷言
### 綠
不適用: 同上；全套 `tests/run.sh` → `rc=0`、`1..1276`、ok 1276、not ok 0、skip 0
## 疑慮
- process.md 裁定 Minor 3（沒有 workflow 的倉會收到「不知道」通知，README 補一句）排在波 2，本次沒做。
