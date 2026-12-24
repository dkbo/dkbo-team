# titlerc-backend-title 報告（波 1）
## 做了什麼
- AC1 `lib/title.sh`：`dk_title_status <dir>`、`dk_title_make <dir> tab|session [狀態]`、不需要任務資料夾的 `dk_title_compose <產品> <任務> [狀態]`。只比對 process.md 欄位；字元數與截斷都不靠 locale。
- AC2 `dk_title_sync`：守望每輪呼叫；`dk-task-close` 在放棄、in-tree、合併（不自動關 tab）與 `--auto` 退回時呼叫。記錄檔 `.sessions/title/<任務資料夾名>` 是一個 tab 一列，換 tab 自然重新開始，交棒失敗退回規劃 tab 也接得上。佇列項新增 `tablabel` 鍵，記規劃 tab 建立時的 label。
- AC3 `bin/dk-title`（顯示、set、auto）。
- AC4、AC5：`dk-leader` 的 CLI 參數改成陣列；各 kind 新增 `kind_rc_args`；兩個失敗出口各印自己的提示；新設定鍵 `DK_PRODUCT`、`DK_RC`。
- 假 herdr：逐 tab 記住 label，並逐個記下 `agent start` 的參數。
- 既有測試只改期望值：13、23、44（label、session 名、鍵數 15 → 17）；03 加一條 `kind_rc_args`。

## 測試
### 紅
```
$ tests/run.sh tests/unit/46_title.bats        # 實作前：36 條裡 33 條紅
not ok 1 AC1 狀態：計畫中 → 準備中 → 波N → 波N審查 → 波N → 收尾 → 已完成
#   `is 計畫中' failed with status 127
# …/.dkbo/lib/title.sh: No such file or directory
not ok 11 AC2: 標題有變才 rename 一次，沒變不呼叫 herdr；DK_TASK_TAB 空就不動
not ok 28 AC3: set 改名並立刻更新 tab（人改過的也重新接手）…
not ok 31 AC4+AC5: 執行領導帶 --name 與 --remote-control，含空白的標題各是一個參數
not ok 35 AC5: agent start 失敗與首段提示失敗各印自己那句；沒帶 RC 時不印
$ tests/run.sh -f '讀不到 label → 下一輪' tests/unit/46_title.bats   # 自查補的洞，修之前
not ok 1 AC3: 人改過的 tab，set 當下讀不到 label → 下一輪仍重新接手
```
實作前就綠的 3 條（13、33、34）是「不該做某事」的反面斷言，那時本來就沒有這個行為，不能當取紅證據。
### 綠
```
$ tests/run.sh tests/unit/46_title.bats        # 實作後：36 條全綠；補上接手那條後共 37 條，併在下面兩組裡跑
$ tests/run.sh <46 13 23 03 24 35 00>          # 122 條，0 紅
$ tests/run.sh <44 09 12 37 14 26>             # 315 條，0 紅；37_shellcheck 沒有 skip
```
### 完整測試（交件前一次）
53 個測試檔分兩組同時跑（單雙數交錯），含 backend-docs 當時的 `25_docs_titlerc`：
```
$ tests/run.sh <第一組 27 檔>    # 1..616，rc=0，0 紅
$ tests/run.sh <第二組 26 檔>    # 1..747，rc=0，0 紅
```
合計 1363 條全綠，沒有 skip。第二組第 264 條的 `ok` 被 `sh: 0:` 雜訊接在同一行，用 `^ok` 數會少一條；編號 1–747 已核對齊全。
### 真環境唯讀確認（沒有改任何 tab 名）
```
$ herdr tab get wC:t9
{"id":"cli:tab:get","result":{"tab":{"agent_status":"done","focused":false,"label":"dk/titlerc","number":9,"pane_count":3,"tab_id":"wC:t9","workspace_id":"wC"},"type":"tab_info"}}
```
## 自我審查
- 未決待決項也套用「其後沒有新的 wave-open」（照名詞段字面）：佇列退回時會建一條授權待決項，不這樣做，修復波期間會一直顯示「等你決定」。同一分鐘內先後發生時，算還沒解決。
- 任務 tab 已開、`handoff` 行還沒寫的幾秒內，`dk_title_make … tab` 把「計畫中」換成「準備中」，避免 tab 閃一下；`dk_title_status` 本身仍照名詞段。
- 標題沒變的那一輪完全不呼叫 herdr，所以人改過的 tab 要等下次標題有變才會被記下；期間不會覆蓋，`dk-title` 顯示時會當場讀 label 判斷。
- 沒有記錄、但 label 剛好等於將要設的值時，當作 dkbo 設的（照「等於將設的值」那句）。
- `dk-title` 請人打的是 `/rename <產品>・<新名>`，不是只有新名，這樣才和其他 session 標題一致。
- 標題開頭的 `-` 會去掉，免得被 CLI 當成旗標。
## 疑慮
- `--remote-control` 只用假 CLI 驗過參數，沒有真的開過 RC；第一次真跑要到下一個任務交棒時。
- 升級當下已在佇列規劃中的任務，規劃 tab 還叫 `plan/<短名>`、也沒有記錄，照 AC2 會視為人改過而不更新；交棒後的任務 tab 正常。
- 結案 report.md 要寫的兩個出入：狀態只在 tab；升級的既有專案 RC 預設不開。

# 返工第 1 輪（reviewer-a Important 1、Minor 1–3）
## 給 backend-docs 的定稿
- 測試條數：`46_title` 37 → 41；`03_kinds` 仍是 +1。
- `agent start` 失敗的提示（README 要跟著改）：先看那個 pane。停在 RC 確認就在那裡按過，再離開 claude（`/exit`）回到 shell 提示字元，然後重跑 `dk-leader <短名> --run`（claude 還開著時不要重跑）；CLI 已經退出、或不支援 `--remote-control`，才改 `DK_RC="0"` 再重跑。
- 首段提示失敗的提示沒有改。
## 根因與修法
- Important 1：`dk-title` 與守望各自推「上次設的值」，前者沒有記錄就直接答自動更新。抽成 `dk_title_last` 與 `dk_title_touched`，兩邊共用。
- Minor 1：`dk-leader` 沒拿鎖就讀整檔再寫回。改經 `dk_title_locked` 在鎖內寫；等 5 秒拿不到仍會寫，因為缺這一列會判錯。
- Minor 2：「重新接手」只活在那一次呼叫裡。改成搶鎖前先落 `.sessions/title/<任務>.take`，做成才刪；原本 tab 記錄裡的 `take` 狀態併進這裡。
- Minor 3：herdr 要 agent 就緒才算成功，而且 pane 必須在 shell 提示字元（`herdr agent start --help`），所以按過確認後要先離開 claude 再重跑。
## 測試
### 紅
```
$ tests/run.sh -f '沒有記錄的 tab 也|拿不到鎖|要等鎖|agent start 失敗' tests/unit/46_title.bats   # 修之前
not ok 1 AC3: 沒有記錄的 tab 也答對：佇列規劃 tab 被人改過、升級前的任務 tab 被人改過；沒改就是自動更新
not ok 2 AC3: 人改過的 tab，set 當下拿不到鎖 → 下一輪仍重新接手
not ok 3 AC2: 交棒寫任務 tab 的記錄要等鎖，不被同時在寫的守望蓋掉
not ok 4 AC5: agent start 失敗與首段提示失敗各印自己那句；沒帶 RC 時不印
ok 5 AC5: agent start 失敗後照提示離開 claude 再重跑 --run，走得完交棒而且不多開 tab   # 行為本來就對，留作提示的佐證
```
### 綠
```
$ tests/run.sh tests/unit/46_title.bats
41 條全綠；shellcheck 零警告
```
完整測試（backend-docs 改完文件之後，53 檔分兩組同時跑）：
```
$ tests/run.sh <第一組 27 檔>    # 1..620，rc=0，0 紅
$ tests/run.sh <第二組 26 檔>    # 1..747，rc=0，0 紅
```
合計 1367 條全綠，沒有 skip。
## 疑慮
- 「停在 RC 確認會從 agent start 這個出口失敗」與「離開 claude 後重跑」只用假 herdr 走過，真機沒試。
