# backend-overlap 報告（波 1）
## 做了什麼
- AC1：`dk_glob_overlap G1 G2` 搬進 `lib/ownership.sh`，任務內與跨任務共用（任務內訊息不變）。`dk-brief-check` 新增「並跑」段：只 WARN／INFO、不 FAIL；讀別的任務用 `sed` 取值、不 source、不寫檔。
- AC1 夾具：`tests/helpers.bash` 的 `fixture_copy_dkbo` 最後丟掉進行中任務資料夾（`fixture_drop_active_tasks`，INDEX 列不動）。
- 共用契約：`changes_text <任務資料夾名> <錨字>`（`tests/helpers.bash`）。
- AC2：本倉 `settings.env` 設 `DK_HOTSPOTS` 熱點清單、seed 為 `""` 加註解；`23` 鍵數 12 → 13。
- `05_task_new`、`28_brief_review` 不必改（既有斷言照過）。

## 測試
### 紅
做法：`git archive 8adbf0e` 解到 scratchpad 暫存目錄，只把新的 16/22/23 測試檔蓋上去（實作與 helpers 維持 base）。
```
$ tests/run.sh tests/unit/16_brief_check.bats tests/unit/22_ownership.bats tests/unit/23_leader_kind.bats   # rc=1
not ok 42 並跑: 兩個任務同一個非熱點檔 → WARN 列出那一對，exit 0，不印 OK 也不印「並跑：可」
not ok 57 夾具: 來源 repo 的 HEAD 裡 commit 了一個 running 的任務，setup_project 之後 dk-brief-check 仍是 OK
not ok 71 並跑 AC1: dk_glob_overlap 字面相等 → 重疊
not ok 75 並跑 AC1: changes_text 小檔存在 → 印它的全文（優先於 CHANGELOG）
not ok 85 settings.env 有整波逾時這個鍵
not ok 88 並跑 AC2: DK_HOTSPOTS —— 本倉 settings.env 設熱點清單，seed 是空字串加一句註解
（共 66 ok、22 not ok）
```
### 綠
```
$ tests/run.sh tests/unit/05_task_new.bats tests/unit/14_install.bats tests/unit/16_brief_check.bats tests/unit/22_ownership.bats tests/unit/23_leader_kind.bats tests/unit/28_brief_review.bats tests/unit/37_shellcheck.bats   # rc=0
1..209 → 209 ok、0 not ok、0 skip（shellcheck 實跑）
```
完整套件（resume 後重跑一次）：
```
$ tests/run.sh   # rc=0
1..1076 → 1076 ok、0 not ok、0 skip
```

## 自我審查
- bash 3.2：沒有用 bash 4 語法；空陣列用 `${a[@]+"${a[@]}"}`；`read -a` 不做 pathname expansion。
- 否定斷言用 `refute_grep`。
- 「熱點」判定照 brief：兩條 glob 字面相等且符合任一樣式才算；`dir/**` 包住熱點檔算 WARN。

## 疑慮
- `DK_HOTSPOTS` 的樣式用 `case` 比，`*` 會跨 `/`（`locales/*.json` 也比中 `locales/a/b.json`）。只影響 WARN／INFO 分級。
- 測試輸出的 `sh: 0: getcwd() failed` 雜訊在 base `8adbf0e` 上也有，不是本次造成。
- 本任務內並跑段不會生效（領導跑主樹腳本）。
