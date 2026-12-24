# boss-backend-docs 報告（波 1）
## 做了什麼
- 新增 `.dkbo/skills/boss/SKILL.md`（`/dkbo-boss`，40 行）。多寫了一段「⓪ 你是哪一個」：一般 session 被叫「開 BOSS」只跑 `dk-boss start`，有 `DK_BOSS=1` 才照本篇當 BOSS。
- `auto`、`plan`、`run` 各補「BOSS 派來的題與佇列任務相同」；`brain`、`LEADER.md`（仍 30 行）、`ENTRY.md`（含「開 BOSS」）提到 BOSS 是誰；`PROJECT.md` 加一行。
- `.dkbo/README.md` 加「BOSS 層」一節（從零到第一張單、指令表、設定、第一次開的確認、更新後重起排程器），改安裝段的 symlink 數（七個／十四個）、清對話恢復段、目錄表、疑難排解兩列。
- `README.md`、`README.en.md`：BOSS 層一節、skill 表、指令表 `dk-boss` 列、步驟。
- 新增 `changes/2026-12-25-boss.md`（含 `升級（BOSS）：`、`尚未在真 herdr 上實跑`、測試 +75）與 `tests/unit/25_docs_boss.bats`（11 條）。
- 收齊兩則 DONE 後對照 `dk-boss`、`boss-seat.sh` 核對過指令、旗標、訊息字樣。
## 測試
### 紅
$ tests/run.sh tests/unit/25_docs_boss.bats（文件改動之前；11 條中 10 條 not ok，第 11 條因小檔不存在而 skip，不算取紅）
not ok 1 boss AC11: boss 篇的 frontmatter，description 講得出叫它起來的說法 — 沒有 skills/boss/SKILL.md
not ok 7 boss AC11: .dkbo/README.md 有一節講 BOSS 層：指令、設定、從零到第一張單 — 沒有「BOSS 層」一節
### 綠
$ tests/run.sh tests/unit/25_docs_boss.bats
ok 1 … ok 11（第一版 skill 47 行讓「≤45 行」紅一次，刪空行後 40 行）
$ tests/run.sh（交件前一次，三位的改動都在）
1..1636，1636 ok、0 not ok、0 skip（含 37_shellcheck），rc=0
## 自我審查
- 新增內容掃過：沒有本機路徑、帳號或下游專案名，例子只用 `shop`、`blog`。
- 既有測試沒有改或刪（本席所有權內）；`CHANGELOG.md`、`.dkbo/VERSION` 沒動。
- BOSS 查進度用唯讀的 `dk-status --json <任務>`：帶任務名的 `dk-resume` 會寫產品的 `.sessions` 綁定並起守望，skill 與 README 都寫了。
## 疑慮
- `dk-boss run` 仍放行 `dk-resume`（brief AC10 列在清單內），帶任務名時會寫產品檔；目前只靠文件擋。
- `dk-boss status` 慢（backend-boss 量到約 11 秒），`/clear` 後的看板多半走「自己先跑 status」那條（fix-1 已在 README 寫明這條退路）。
- 搬專案與建遠端倉沒有 `dk-boss` 子指令，boss 篇教它直接跑 `dk-ws add … --move`／`dk-ws remote`（帶人的原話）。`dk-ws add` 會改產品檔，與「BOSS 不改產品的檔」字面上有出入，我當作人明講時可以做。
- 第一次實跑先看：信任／RC 確認按過後重跑 `start` 能否接回；BOSS 是否照 skill「先回報再 `go`」、不自己改順序；叫醒訊息有沒有送進 pane。

## fix-1（審查後修復，含 06:14 追加段）
### 做了什麼
- `skills/boss/SKILL.md` ④「題停住」、`.dkbo/README.md`「BOSS 不再派工」照新的占名額規則改寫。
- `.dkbo/README.md`：補沒有 `flock` 的機器不上鎖；herdr 重啟後改成「關掉那個 tab 再 `dk-boss start`」；清對話恢復段與 BOSS 層補「看板來不及就叫它自己跑 `dk-boss status`」；`start` 那列補「pane 沒有 BOSS 的環境變數就開新 tab」。
- `changes` 測試條數改成 +88（總數 1649）。
- 根因：文件照舊規則與舊的重用行為寫，只講「`remove` 就解除」「領導不見會一直占著」「關掉 claude 再 start」。
### 紅
$ tests/run.sh tests/unit/25_docs_boss.bats（改文件前，兩輪各一次）
not ok 4 boss AC6: 題停住的名額：領導不見自動放掉，領導還活著照占 — 該段缺 領導不見
not ok 5 boss AC11: README 講沒有 flock 的機器不上鎖 — 該段缺 flock
not ok 6 boss AC1、AC2: README 講 herdr 重啟後關掉那個 tab 再 start、看板來不及叫它自己跑 status — 該段缺 沒有
### 綠
$ tests/run.sh tests/unit/04_docs.bats tests/unit/25_docs_*.bats tests/unit/37_shellcheck.bats
1..135，135 ok、0 not ok、0 skip，rc=0
完整測試依 fix-1 沒跑，由領導結波時跑。

