# tierstats-backend-metrics 報告（波 1）
## 做了什麼
- `.dkbo/bin/dk-metrics`：單一任務在 `## 時間` 之後多 `## 席次`；`--all` 在 `## 彙總` 之後多 `## 首次通過率`（AC3、AC4、AC5）。門檻是具名常數 `RATE_MIN_SEATS=20`。待命用 `dk_brief_wave_standby` 判。仍唯讀、不叫 herdr、不讀角色檔與 kinds。
- `tests/unit/41_metrics.bats`：新增 11 條；標題那條的期望值多一個 `## 席次`（測試名「五節」改「六節」）；唯讀那條加一個帶 model／rework／brief 的任務。其餘既有斷言沒動。
- `tests/fixtures/README.md`：補四份夾具的席次人數（AC6）。

## 測試
### 紅
新測試檔放到 `git archive a478669` 解出的暫存目錄（base 的舊碼）跑：
```
$ tests/run.sh -f 'tierstats|六節|唯讀' tests/unit/41_metrics.bats
1..13
not ok 1 AC1 六節標題逐字、依序；時間節原樣附上 dk-timeline
not ok 2 AC3 唯讀：跑完前後 find -newer 標記檔為空
not ok 3 tierstats AC3 席次表：返工記到人、四種來源各自成欄數行數、只有 minor 算通過、resume 不增列
not ok 4 tierstats AC3 接手：原席沒通過、接手另列一席，返工行按 handoff 前後分；多次 handoff 只列一席、取最後一條
not ok 5 tierstats 席次的模型：第一條退回之前的最後一條；minor 不是退回
not ok 6 tierstats AC3 進行中與待歸屬：Important 沒記、tests failed 沒記；none 能解除；--force 關的波也算已結
not ok 7 tierstats AC3 不成席：待命、pm、波號 -、review；對不上席次的返工行
not ok 8 tierstats AC3 沒有 brief.md 照常印、stderr 空；沒有席次印一行 —
not ok 9 tierstats AC4 通過率表：跨專案合計、四捨五入、列序、滿 20 席不標樣本不足、固定附註
not ok 10 tierstats AC4 沒有任何席次：通過率表印一行 —
not ok 11 tierstats AC5 舊格式：取最後一條 spawn、濾掉 reviewer／qa／pm 與清單外的人；--all 只數已結波
not ok 12 tierstats AC5 升級到一半：有模型行的照新規則、舊的未記錄；舊原席＋handoff 模型行分兩列
not ok 13 tierstats AC6 四份夾具的席次人數＝人手算數，全是未記錄
#   `[ "$(section 席次 | head -1)" = "$SEAT_HEAD" ]' failed
```
### 綠
```
$ tests/run.sh tests/unit/41_metrics.bats
1..29
29 條全 ok（預設 awk＝gawk 5.2.1；PATH 換成 mawk、gawk --posix、busybox awk 各再跑一次，也都是 29 ok）
```
完整測試（送 DONE 前跑一次；`tests/unit/*.bats` 分成兩份並行，合起來涵蓋全部檔案）：
```
第一份 1..595：ok 595（其中 skip 3），not ok 0
第二份 1..541：ok 540，not ok 1
not ok 417 tierstats AC8: 小檔還在時格式合規，恰有一條測試行（tests/unit/25_docs_tierstats.bats:76）
```
- 唯一的紅在 `25_docs_tierstats.bats`，等 backend-docs 收尾填 `- 測試：+<M>` 條數，AC10 已預期。
- skip 的 3 條都是 `37_shellcheck`：本機沒裝 shellcheck，**我的改動沒有經過 shellcheck**，要看 CI。

### 主樹實跑（AC6）
`DK_ROOT=<主樹>/.dkbo <worktree>/.dkbo/bin/dk-metrics --all` 的新節：
```
## 首次通過率
| kind | 檔位 | 模型 | effort | 席次 | 首次通過 | 通過率 | 只改 Minor | 待歸屬 | 備註 |
|---|---|---|---|---|---|---|---|---|---|
| claude | S | 未記錄 | 未記錄 | 9 | — | — | — | — | 未記錄模型 |
| claude | M | 未記錄 | 未記錄 | 45 | — | — | — | — | 未記錄模型 |
| claude | L | 未記錄 | 未記錄 | 15 | — | — | — | — | 未記錄模型 |
各檔位派的工作難度不同，跨檔位不能直接比；要比模型，看同一檔位的不同模型
整枝評議 Important 總數：14（不歸到席次）
```
全是「未記錄」，符合預期；目前沒有任何真實的通過率數據。人數用另一份獨立的簡單計數核對：S 9、L 15 吻合，M 多 1，差的是 watchtime 波 2 打錯別名、一分鐘後關掉的 `backend-backend-watch`，不在開波名單內，依 AC5 應濾掉。

## 自我審查
- 新舊派工的分辨：`model` 行緊跟自己的 `spawn` 行，讀到模型行就銷掉同一 agent 最近那條 `spawn`，剩下的才算舊派工。所以波號 `-`、pm、待命者的 `spawn` 行不會被誤當成「未記錄」席次。
- 接手席依它自己的派工順序排（契約「依該波首次派工順序」），所以可能排在同波其他人之後，不一定緊接原席。
- `rework <N> none …` 不計入「對不上席次的返工行」。
- 通過率表只列有已結波席次的組合；只有進行中或接手席的組合不成列。只有待歸屬的組合會列，席次 0、通過率 `—`。

## 疑慮
- 請領導知悉一處判讀：名詞段說原席模型「都沒有就取最後一條」非 handoff 模型行，AC5 說只有舊 `spawn` 行、之後才 handoff 的原席印未記錄。接手者又 `--resume` 時兩句衝突；我採用「第一條 handoff 之後的模型行不算給原席」，否則接手者的模型會算到原席頭上。只影響升級到一半的任務。
- `--force` 關的波若行首是 `wave-close <N> tests failed`，照名詞段 (b) 也會觸發待歸屬，要補記 `tests` 才解除。
- 沒有真的 BSD awk 可測，只驗了上列四種。
