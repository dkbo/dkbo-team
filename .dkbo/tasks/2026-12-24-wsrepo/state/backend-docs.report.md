# wsrepo-backend-docs 報告（波 1）
## 做了什麼
AC11 波 1 部分（自動合併與 `dk-ws`），文件已對照審查修復後的 `dk-task-close`、`dk-ws` 核對過。
- `.dkbo/README.md`：新增「產品資料夾與多倉」一節（資料夾規則、`dk-ws` 用法、多倉自動合併的條件與中途失敗）；改掉結案／結案方式兩段裡「多 repo 不接主分支、不能 `--auto`」的舊說法；疑難排解 exit 3／7／4 三列（exit 4 原本寫「不要整個重跑」，改成重跑接著合）；「更新 dkbo」加 `dk-ws upgrade`。
- `.dkbo/LEADER.md`：授權段加搬專案、更新 dkbo、建遠端紀錄倉（改寫原句，仍 30 行）。
- skills：run 篇結案段（多倉 `--auto`、exit 4 重跑）、init 篇（產品資料夾裡照 `DK_REPOS` 逐 repo 問）、auto 篇（多倉題目標明 repo）。
- `README.md`、`README.en.md`：指令表加 `dk-ws`、「產品資料夾」一節含目錄圖。
- `changes/2026-12-24-wsrepo.md`（測試行 +83）、`tests/unit/25_docs_wsrepo.bats`（14 條）。
- AC7 裁定：只有角色檔改過才不換，其餘照換並列出；內容不同又沒被 git 追蹤的跳過整個產品；查不到基準也列出被換掉的檔。
- 波 1 審查（reviewer-a）歸我的兩條：Minor 4（README 寫明要從乾淨的 dkbo 來源跑）、Minor 6（`check` 不報 `hub` 缺 `DK_TEST_CMD`，但會讓 `--auto` 退回）。
- AC1 補的行為（衝突解掉後全部重測）、還原不了的 repo 會點名、herdr 沒回報工作目錄只提醒。

## 測試
### 紅
每一輪都是先加斷言、跑紅，再改文件。指令同一條：`tests/run.sh tests/unit/25_docs_wsrepo.bats`
1. 改任何文件之前：`not ok 1、2、3、4、5、6、8`，例 `# 沒有「產品資料夾與多倉」一節`、`# 該段缺 搬專案`（行數上限那條本來就綠、小檔格式那條因小檔未建而 skip）
2. AC7 改版：`not ok 2 … AC7: upgrade 只有角色檔改過才不換…` `# 該段缺 只有角色檔改過才不換`
3. 第一次對照實作：`not ok 3 … 哪些子指令擋員工、接入 log、合併行、exit 1 前置` `# 該段缺 `init`、`add`、`upgrade`、`remote``
4. 審查後：`not ok 4 … 衝突解掉後全部重測、查不到基準…` `# 該段缺 接入衝突`；`not ok 5 … 乾淨的 dkbo 來源、check 不報 hub` `# 該段缺 乾淨的 dkbo 來源`
5. 修復後對照實作：`not ok 6 … 接入還原不了會點名、herdr 沒回報工作目錄只提醒` `# 該段缺 還原不了`
### 綠
$ tests/run.sh tests/unit/25_docs_wsrepo.bats tests/unit/25_docs_policy.bats tests/unit/25_docs_clearchore.bats tests/unit/25_docs_shipci.bats tests/unit/25_docs_titlerc.bats tests/unit/04_docs.bats tests/unit/25_docs_autoq.bats
1..87，沒有 not ok

### 完整測試（交件前）
`tests/unit/*.bats` 58 檔分兩份同時跑（23:05–23:55）：
$ tests/run.sh <第 1 份>
1..763，763 ok、0 not ok、0 skip，rc=0
$ tests/run.sh <第 2 份>
1..763，763 ok、0 not ok、0 skip，rc=0
合計 1526 條全綠，`37_shellcheck` 沒有 skip。跑的前後 `.dkbo/bin`、`.dkbo/lib`、`tests/unit` 的雜湊相同。`28_brief_review` 這次沒有紅。
（22 點前後有一次完整測試照領導指示中途停掉，結果不採用。）

## 自我審查
- 行數上限：LEADER 30、run 60、auto 39、brain 35（沒改）。
- 沒寫下游專案名與本機專案名，例子只用 `shop`、`web`、`api`。
- 沒動 `CHANGELOG.md`、`.dkbo/VERSION`；`.dkbo/PROJECT.md`、`25_docs_policy`、`04_docs` 在所有權內但不需要改。

## 疑慮
- `.dkbo/README.md`「雜務測試關卡」的「多 repo 專案的程式雜務只在主 repo 進行」與「推送與等 CI」的「多 repo 專案不支援」留到波 2。在波 2 合併前，`dk-ws` 建出的多倉產品不能用 `dk-ship push`、雜務只能動主 repo（而主 repo `hub` 沒有程式）。
- 我沒有等 backend-close 的 `[FIXED]`（照領導指示）。它之後若再改碼，完整測試要重跑、`dk-task-close` 那段文件要重核。
- `dk-ws` 與多倉自動合併都只用假 herdr／假 gh／暫存倉測過，文件照程式碼寫，沒有在真的產品上走過一遍。

---
# wsrepo-backend-docs 報告（波 2）
## 做了什麼
AC11 波 2 部分（推送與雜務多倉），先照共用契約與 AC9、AC10 寫；同波實作收齊後再對照程式碼。
- `.dkbo/README.md`：push 段與雜務段各加「多 repo 專案」一條，刪掉「不支援」「只在主 repo 進行」兩句；PR 不支援多 repo 那句保留。
- `skills/brain`（`--repo <名>`、該 repo 的測試指令）、`skills/auto`（CI 紅的待決項用 `<名>:<短 sha>`）。
- `README.md`、`README.en.md`：`dk-chore`、`dk-ship` 列與推送段落。
- `changes/2026-12-24-wsrepo.md`、`tests/unit/25_docs_wsrepo.bats`（+4 條，改 1 條）。

## 測試
### 紅
$ tests/run.sh tests/unit/25_docs_wsrepo.bats   （改文件之前）
not ok 12、13、14、15、17；例 `refute_grep: 不該命中卻命中了: -F 多 repo 專案的程式雜務只在主 repo 進行`、`該段缺 dk-ship push`
### 綠
$ tests/run.sh tests/unit/25_docs_wsrepo.bats
1..18，沒有 not ok
$ tests/run.sh tests/unit/25_docs_*.bats tests/unit/04_docs.bats
1..112，沒有 not ok

### 對照實作（領導指示，三則 [DONE] 未收齊前）
- 讀過 `dk-ship`、`dk-chore`、`dk-chore-close`、`dk-task-close` 的差異。補進文件：推送失敗後重跑略過已推的、`ci`／`fix-request` 的退出碼與 `<名>:<sha>`、非 github remote 算不知道、雜務 repo 沒測試指令不借主 repo 的；`brain` 篇的測試指令鍵名改掉（主 repo 不帶 `_<名>`）。
- `dk-task-close` 的 `--no-sync` 邊界不需改文件。
- 取紅：`tests/run.sh tests/unit/25_docs_wsrepo.bats` → `not ok 16`、`該段缺 重跑`；改後 `25_docs_*`＋`04_docs` 1..113 沒有 not ok。

### 完整測試（波 2 交件前）
`tests/unit/*.bats` 58 檔分兩份同時跑：
$ tests/run.sh <第 1 份>
1..705，705 ok、0 not ok、0 skip，rc=0
$ tests/run.sh <第 2 份>
1..856，856 ok、0 not ok、0 skip，rc=0
合計 1561 條全綠，`37_shellcheck` 沒有 skip。跑的前後 `.dkbo/bin`、`.dkbo/lib`、`tests/unit` 的雜湊相同，含 ship、chore、close 三人的 [FIXED] 版本。

## 自我審查
- 測試條數自己點過：以任務起點 c9c73b0 比 `^@test`，1443 → 1561（+118），與 reviewer 一致；`changes` 已更新。
- 行數上限：LEADER 30、run 60、auto 39、brain 35。
- 沒寫下游專案名與本機專案名；沒動 `CHANGELOG.md`、`.dkbo/VERSION`。
- ship、chore 審查後改的訊息與清理指令不影響文件敘述。

## 疑慮
- 多倉的 `dk-ship`、雜務、自動合併都只用暫存倉、假 herdr／假 gh／假 curl 測過，沒在真的多倉產品上跑過（`changes` 已寫明）。
