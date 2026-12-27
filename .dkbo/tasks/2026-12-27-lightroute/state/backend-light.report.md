# lightroute-backend-light 報告（波 1）
## 做了什麼
- `dk-chore --light`：派 1 位做的人（AC1、AC1b）。先驗旗標、模型、測試指令、危險路徑，全過才開 worktree。
- `dk-chore --review`／`--fix`／`--agent-id`（AC2–AC4）。續用原本那位；換人只有 `--handoff`。多窗格送不到人時記錄還原。
- `dk-chore-close`（AC5、AC6、AC7b、AC8）：核對集中在 `lib/light.sh` 的 `dk_light_gate`，在開頭、每次 `snapshot`、合併前最後一刻都過。沒有 commit、測試指令空的、`--skip-tests`、記錄檔不見都擋。
- 審過的 commit 只有腳本自己乾淨接主分支時往前推（兩個 parent 要剛好對上）；員工自己接的要重審。
- `dk-msg`：輕量的子代理只記 log、不需要 herdr；審查員送 `[DONE]` 時報告格式不對當場退回。
- `dk-watch --chores`：多看審查員的 pane；只剩子代理雜務時自己退。
- 超時提醒（AC10 的輕量那半）、員工不能跑（AC7）。
- `LEADER.md`（28 行）與 brain 篇（40 行）改成小改預設走 `--light`（AC17a）。
- `dk-chore-tidy`、`templates/chore.md`、11／09／06／25_docs_clearchore 測試檔沒有動。

## 測試
員工只跑相關檔，沒有跑整套。

| 檔 | 結果 |
|---|---|
| 61_light | 32／32 綠 |
| 11_chore（測試檔一條沒改） | 103／103 綠 |
| 06_msg | 82／82 綠 |
| 09_watch | 115 綠、2 紅（起點就紅，見下）。整檔跑的途中改過 `chore_tick`，改完只重跑名字含 chore／雜務的 14 條，全綠 |
| 24_portability、04_docs | 2、10，全綠 |
| 25_docs_subworker、clearchore、lanes、wsrepo、tier、policy、boss | 21、10、12、19、3、28、14，全綠 |
| shellcheck（後來裝上，直接跑我的 4 支 bin 與 lib/*.sh） | 我的檔零警告；剩 `common.sh` 2 條（SC2119、SC2120）不是我的。`37_shellcheck.bats` 裝上後沒重跑 |

起點就紅的 2 條（`09_watch.bats`），用 `git archive b5071ca` 解到 `/tmp/light-base` 跑同樣兩條也紅：
- `AC18: 中文命中行（>160 bytes）截斷不切半個字元，hit: 與訊息皆合法 UTF-8`
- `AC5: 三個上限——hit: 最多 5 行、每行截 160 字、[LIMIT] 訊息 ≤200 字`

`dk_light_must` 與危險樣式重疊判定另外用 mawk、original-awk、busybox awk 手動跑過，結果一致；gawk 沒裝、沒測。
### 紅
（61_light.bats 放進起點 b5071ca 跑，32 條全紅）
```
$ bats tests/unit/61_light.bats
not ok 1 AC1: 派一位 sonnet/medium，開 worktree，不建任務；檔案清單寫進派工檔
# exit 1：dk: unknown flag --light
```
### 綠
```
$ bats tests/unit/61_light.bats
1..32（ok 32、not ok 0，exit 0）
```
## 自我審查
- 途中抓到並修掉兩個問題：收尾第一次核對時還沒載入 `DK_RISK_PATHS`；具體檔名被當成資料夾，專案只要有 `**/x` 這種危險樣式就會擋下所有輕量雜務。
- 停下標記的測試用真的 `dk_sub_stopped`，標記檔由測試照 hook 的格式手寫；沒有用真的 Agent 工具或真的 herdr 跑過。

## 疑慮
- `--files` 寫寬 glob（如 `src/**`）而專案有 `**/x` 類危險樣式時會擋，訊息叫人寫窄。這是照 AC6「判不出來當命中」。
- `--fix` 之後做的人沒有新 commit、只回 `[DONE]`：commit 還是審過的那個，收尾會放行。
- 通用危險類別（鎖、登入等）審過了也照舊擋，要人放行才 `--allow-risk`；照 AC6「照現有規矩」。
- 記錄檔不見的子代理雜務，`--abandon` 要再帶 `--stopped`，因為 agent-id 也跟著不見。
- `--files` 寫了還不存在、名字像資料夾的路徑（沒加 `/`）會當成檔案；真的碰到危險檔，`--review` 與收尾仍會擋。
- `/tmp/light-base` 是取紅用的暫存目錄，留著沒刪。

## 返工：shellcheck 警告
- 根因：`dk_light_overlap` 的區域陣列叫 `a`，同檔其他函式的 `a` 是字串，shellcheck 跨函式當成同一個變數（SC2178／SC2128）；陣列改名 `risks`。`dk-chore` 的 `tpl=light-chore` 沒加引號被看成減法（SC2100），加引號。行為不變，沒用 disable。
- 改完重跑 `tests/run.sh tests/unit/61_light.bats`：32／32 綠。其他檔沒重跑。
