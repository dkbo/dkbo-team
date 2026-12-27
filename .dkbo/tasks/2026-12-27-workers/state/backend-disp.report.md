# workers-backend-disp 報告（波 3）
## 做了什麼
- I1：`.dkbo/lib/kinds.sh` 的 `dk_kinds_available` 在找不到 herdr 時，候選改用 `kinds/*.sh` 的檔名，再照舊只留裝了的。有 herdr 時走原來那一行，沒改。
- M1：`.dkbo/README.md` 主樹偵測那條補「多 repo 任務只看主 repo 的主樹，其他 repo 的主樹被改到不會警告」。
- M2：`tests/unit/61_workers_e2e.bats` 加一條多 repo 加子代理模式的測試，從 dk-task-new 走到 main 與 api 兩個 repo 都合併，環境沒有 herdr。
- `changes/2026-12-27-workers.md` 測試條數改成 +79（59 37、60 31、61 2、25_docs_workers 9），跟 `grep -c '^@test'` 對過。
## 測試
### 紅
I1，在獨立副本用起點 b850633 的 `kinds.sh` 跑定稿的測試（副本多一行 echo 印輸出）：
```
tests/run.sh -f '整枝 I1' tests/unit/60_workers_disp.bats
not ok 1 整枝 I1：沒有 herdr 時 dk_kinds_available 從 kinds/*.sh 取候選，照樣只列裝了的
# status=0 output=[]
```
M2 沒有紅：這條是補覆蓋，第一次跑就過，產品沒有對應的 bug。M1 是文件。
### 綠
```
tests/run.sh tests/unit/60_workers_disp.bats
ok 31 整枝 I1：沒有 herdr 時 dk_kinds_available 從 kinds/*.sh 取候選，照樣只列裝了的
```
### 其他
指令都是 `tests/run.sh tests/unit/<檔>.bats`，沒有紅：
- 完成條件：60 31/31、61 2/2、25_docs_workers 9/9。
- 所有權內：06 71、07 62、08 47、18 26、20 25、28 67、40 35（含 1 條 skip）。
- 相關：03 28、04 10、34 40、35 5、59 37、37_shellcheck 8（shellcheck 0.12.0）。
- 沒跑整套。
## 自我審查
- I1 測試的第一版有兩個自己的錯：`no_herdr` 會清掉 teardown 要用的 `HERDR_STUB_LOG`；精簡 PATH 漏了 `dirname`，所以當時的紅混了別的原因。修好後才重取上面那次紅。
- diff 新增行沒有 email、session 連結、家目錄路徑。
## 疑慮
- M2 用 `skipped:` 略過計畫審查、波審查與整枝評議，所以多 repo 下的 dk-review-pack／dk-review 沒有在子代理模式測到；單 repo 的那條有。
- M2 沒有測「改到其他 repo 的主樹不會警告」，那句文件的依據是 `.dkbo/bin/dk-wave-open` 只對主 repo 取摘要。

## 附：前幾波報告
## workers-backend-disp 報告（波 2）
### 做了什麼
- AC5：新增 `tests/unit/61_workers_e2e.bats`，一條測試照驗收列的順序走完，並加上 `[BUG]`→`--relay`→`[FIXED]` 與領導→員工。改動真的進主分支，`.workers`、綁定、worktree 都收乾淨。
- 環境：PATH 沒有 herdr、沒有 `HERDR_*`；員工一律用包裝腳本、在 `env -i`（只留 PATH、HOME）下發訊。
- 被 `|| true` 吞掉的 herdr 呼叫也抓得到：用 bash 的 `command_not_found_handle` 記下來，最後斷言沒有。
- 產品程式沒有改：e2e 沒跑出 bug。到交件時沒有收到 qa 的 BUG。
### 測試
#### 紅
功能是波 1 做的，所以紅取自起點 04a619a 的 `git archive` 副本（放進新測試與新 helpers.bash）：
```
tests/run.sh tests/unit/61_workers_e2e.bats
not ok 1 AC5 沒有 herdr：子代理任務從 dk-task-new 一路走到 dk-task-close 合併
## 步驟失敗（exit 127）：安裝：.dkbo/install.sh
```
起點停在第一步（沒有 herdr 就裝不了），後面的步驟在起點沒跑到。
另做一次變異：在 HEAD 副本的 dk-wave-close 塞一行吞掉錯誤的 `herdr pane list`，同一條測試紅在 `refute_grep herdr "$MISSING_LOG"`。
#### 綠
```
tests/run.sh tests/unit/61_workers_e2e.bats
ok 1 AC5 沒有 herdr：子代理任務從 dk-task-new 一路走到 dk-task-close 合併
```
#### 既有測試
所有權內全過：06 71/71、07 62/62、08 47/47、18 26/26、20 25/25、28 67/67、40 35/35、60 30/30。另跑 59 37/37。整套沒跑（照領導備註由領導跑）。
#### 審查後修正（waves/2.fix.md，M1）
根因：員工側用 `env -i` 起行程，把 `MISSING_LOG` 與匯出的 handler 一起清掉，所以員工側被吞掉的 herdr 呼叫不會留紀錄。修法：`as()` 帶這兩樣進去，身分仍全靠包裝腳本。
在 HEAD 副本的 dk-msg 加變異，跑 `tests/run.sh tests/unit/61_workers_e2e.bats`：
```
只在有 DK_AGENT（員工側）時 herdr pane list || true：舊測試 ok（漏抓）、新測試 not ok
無條件 herdr pane list || true：新測試 not ok
##   `refute_grep herdr "$MISSING_LOG"' failed
沒有變異的本分支：ok 1
```
多做員工側那個變異，是因為領導也跑 dk-msg，無條件的版本分不出是哪一側抓到的。只改了 61 這一檔，其他檔沒重跑。
### 自我審查
- `install.sh` 會跑一次 `herdr --version` 決定要不要提醒，這是裝機時刻意的探測，測試從安裝之後才開始計。
- 記錄檔起初放在主樹裡，讓變異紅在別條斷言（main-tree-changed）；移到主樹外後才確認是該紅的那條。
### 疑慮
- 測試扮演員工，Agent／SendMessage／TaskStop 只驗有印出來，沒有真的執行；要靠 qa 的 AC15。
- 任務只有一波、單 repo、手動結案；多波、多 repo、`--auto` 不在這條裡。
### 附：波 1 報告
### workers-backend-disp 報告（波 1）
#### 做了什麼
- AC8 `dk-spawn`：子代理模式寫 `.workers/<agent>.prompt.md`、包裝腳本、`.gitignore`（`*`），在 stderr 印 Agent 呼叫與 `--bind` 下一步，stdout 是 `<agent> subagent`。驗證與 `spawn`／`model`／ruling 行走原本那條路。`--resume`／`--handoff` 先印 `TaskStop`；新增 `dk-spawn --bind`。
- AC9 `dk-spawn`、`dk-review`、`dk-brief-review`：非 claude 就擋，點名 kind、來源、改法。檢查放在濾熔斷之前，熔斷中的 codex 不會被悄悄濾掉。
- AC10 `dk-msg`：員工→領導落盤、dev 全員完成自己記 `dev-done`；領導→員工印 `SendMessage`；員工→員工進 `relay`；`dk-msg --relay`。
- AC11 `dk-wave-close`（含 `--agent`）：不碰 herdr，沒 done 的印 `TaskStop`；結波時清掉沒轉的待轉訊息並說明。
- AC12 `dk-spawn` 找不到（或同名但少了防護的）`dkbo-worker` 就改 `general-purpose` 並警告；`dk-guard` 沒有 `DK_ROOT` 時從自己的位置找 settings.env。
- AC13 `dk-wave-open` 記 `main.sums`，`dk-wave-close` 比對後警告並記 `main-tree-changed`；員工在主樹 commit 的檔也比得出來。
- 共用函式放 `lib/prompt.sh`（子代理段）與 `lib/review.sh`。
#### 測試
##### 紅
實作前 `tests/run.sh tests/unit/60_workers_disp.bats`：22 條全紅
```
not ok 1 AC8 dk-spawn：Agent 呼叫、提示檔、包裝腳本、.panes 與 process
###   `[ "$status" -eq 0 ]; [ "$output" = "login-backend subagent" ]' failed
```
##### 綠
實作後 `tests/run.sh tests/unit/60_workers_disp.bats`：22/22
```
1..22
ok 1 AC8 dk-spawn：Agent 呼叫、提示檔、包裝腳本、.panes 與 process
```
##### 既有測試
指令都是 `tests/run.sh tests/unit/<檔>.bats`。
- 所有權內：06 71/71、07 62/62、08 47/47、18 26/26、20 25/25、28 67/67、60 22/22；40 有 35 條過，另含 1 條 skip。既有測試的斷言一條都沒改。
- 其他提到這些檔的：01、03、04、05、10、11、14、15、19、22、24、27、29、30、34、35、56、59 全過。
- 紅 7 條，起點 04a619a 的副本跑同一條也紅，沒修：09 的「AC18 中文命中行」「AC5 三個上限」、12 的「queue AC3 沒有 flock」、39 的第 2、4、6 條、45 的「AC1 pushurl」。
- 沒跑整套（25_docs_* 與 43、44、46–49 等沒跑），AC16 的整套對照留給領導與 qa。
- shellcheck 0.12.0（領導給的路徑）：37 檔 8/8，全部目標零警告。
##### 審查後修正（waves/1.fix.md）
先寫測試：新增 7 條、改 1 條，修之前 8 條全紅；修完 60 檔 29/29。60 檔分三次跑湊齊（第一次被我設的 110 秒上限切在第 17 條，其餘 12 條補跑）。
```
not ok 4 審查 b.2：待轉清單有沒送的 BUG／FIXED／QUESTION／ANSWER 就拒絕結波，轉完或 --force 才過
###   `run dk-wave-close; [ "$status" -eq 1 ]; ...' failed
ok 審查 b.2（修後同一條）
```
修後重跑：06 71/71、07 62/62、08 47/47、18 26/26、20 25/25、28 67/67、40 35/35。上面「其他檔」那批沒有在修正後重跑。

| 項 | 根因 | 修法 |
|---|---|---|
| b.2 | 結波的閘只看 state，沒看待轉清單 | 有這四種沒轉的就列進拒絕原因，在關人與 commit 之前 |
| b.3 | 沒有 `DK_AGENT` 一律當領導 | 領導寄給自己時除 `[DECISION]` 外 exit 2 並指向包裝腳本；`--relay --again` 重印上一批 |
| b.4 | 清單一行一則，寫入沒處理換行 | 子代理模式收到內文就把換行換成空白（messages.log 也是一行） |
| a.M1 | 用 state 猜人還在不在跑，舊的 done 會騙人 | `--agent`／`--resume` 綁過就印；沒綁印提醒 |
| Minor | — | `--force` 寫明先停人；清 relay 拿鎖；git status 失敗走「讀不到」；開波訊息不提 tab |

60 檔有兩處我自己的舊斷言跟著新條文改（`--agent` 對 done 的人也印；清待轉清單那條改用 `[DONE]`）。
##### 第二輪修正（waves/1.fix2.md，a.M7）
根因：`--agent` 只從名單拿掉人，沒處理待轉清單裡給他的列，留下的列轉不出去又擋結波。現在關人時逐則印出並清掉，別人的不動。
```
修前 not ok 1 審查 a.M7：--agent 關人時逐則印出並清掉給他的待轉訊息，別人的不動
修後 ok（60 檔 30/30，分三份同時跑；59 檔 37/37；08 檔 47/47；dk-wave-close 的 shellcheck 零警告）
```
#### 自我審查
- 60 每條測試結束都斷言假 herdr 一次都沒被叫過；沒有用「PATH 找不到 herdr」的環境跑，那個留給波 2 的 e2e。
- 自己找到並修掉：BSD sed 不認 `\t`、bash 5.2 取代字串的 `&`。
#### 疑慮
- b.3 擋的是寄給 leader；員工裸跑 `dk-msg <同事>` 仍會被當成領導送出，程式分不出來，只靠提示檔。
- `--agent` 清掉的待轉訊息不會自動轉給替補，領導要照印出來的內容自己重送。
- 印出的 Agent／SendMessage／TaskStop 沒有對真的 Claude Code 跑過，要等 qa 的 AC15 實測。
- `fable` 不在 kinds/claude.sh 的表，但 AC8 列它可用：子代理模式放行，effort 限 low 到 max；多窗格照舊不收。
- `.panes` 契約固定 `1 0`，pm（worktree:false）會擋開波：`dk-wave-open` 在子代理模式改看角色檔排除它，契約沒動。
- 領導→員工沒綁 id 時不落盤（沒送就不記），補綁後要重送。
- 主樹比對看不到被 gitignore 的檔；同一波裡領導或別的任務改主樹也會警告，訊息有寫明。
