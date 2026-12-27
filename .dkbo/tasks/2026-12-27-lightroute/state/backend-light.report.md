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

## 返工：波 1 審查（reviewer-b）I1–I3、Minor 2–4
| 項 | 根因 | 修法 |
|---|---|---|
| I1 | 認輕量雜務靠 INDEX 的絕對路徑，收尾卻會把它換成 `<專案根>` 或 `~` | 只比 `_chores/` 之後的尾段。雜務檔對不上（被改寫、改名、搬到根層、補了假的「關閉：」）時，INDEX 上只要還有找不到記錄的輕量雜務，就只准 `--abandon` |
| I2 | 挑編號到寫好記錄之間沒有鎖 | 整段用 `.sessions/light/new.lock` 包起來，只給 `--light` |
| I3 | 暫存檔同名、沒有鎖，`grep … \|\| true` 把讀不到當成空的 | 每件雜務一把鎖、暫存檔用 `mktemp`（放 `.sessions/light/`）、grep 只容許 exit 1；送不到人時只換回那幾個鍵，不再整份還原 |
| M2 | `[` 只配到最近的 `]` | 第一個 `[` 到最後一個 `]` 整段當成 `*`（沒有照建議拒收 `[:`，因為 `DK_RISK_PATHS` 那邊也可能這樣寫） |
| M3 | 記錄不見就查不到 `rpane` | 照名字問 herdr 再關；找不到就提醒 |
| M4 | `tests=紅` 沒有綁 commit | 多記 `tsha`，worktree 還在那個 commit 才附 log |

鎖的做法：先寫好 pid 再用 `ln` 佔位，不用 flock。持有的行程不在了、或鎖放超過 10 分鐘就清掉；等不到就印鎖的路徑並 exit 1，什麼都不寫。
### 紅
```
$ bats -f '^(I1|I2|I3|M2|M3|M4)' tests/unit/61_light.bats     （修之前）
not ok 1 I1 …  # 不該成功：merged ade6f18
not ok 3 I2 …  not ok 4 I3 …  not ok 5 I2、I3 …  not ok 6 M2 …  not ok 7 M3 …  not ok 8 M4 …
```
8 條裡 7 條紅；第 2 條「有別的輕量雜務在跑時，真的舊雜務照常關」是防修過頭的，本來就綠。
### 綠
```
$ bats tests/unit/{61_light,11_chore,24_portability,37_shellcheck}.bats     （四檔同時跑）
61：40／40　11：103／103（測試檔沒動）　24：2／2　37：8／8（沒有 skip）
```
另外對 4 支 bin 與 `lib/light.sh` 跑 shellcheck，零警告。61 原有的 AC4 有一行斷言從逐字比對記錄檔改成排序後比對：鍵值要求一樣，只是還原後行的順序會變。

### 還剩的
- 員工把雜務檔的「成員：」行也拿掉：找不到雜務檔，收尾 exit 1，不會合併，要手動清。
- INDEX 沒 commit 就被還原、記錄檔也不見、雜務檔又沒有「輕量：」：三處都沒有跡象，仍會走舊路徑合併。要三件同時發生。
- 有找不到記錄的輕量雜務時，沒有記錄檔的舊雜務也只能 `--abandon`（分不清就擋）。
- 不帶 `--light` 的 `dk-chore` 照要求沒加鎖：它跟同角色的 `--light` 子代理雜務剛好同時起跑，仍可能撞名。
- 沒有在 macOS 上實跑；檔案系統不支援硬連結的話，`ln` 會失敗，輕量指令會等到逾時後報錯。

## 返工：reviewer-b Minor 1 在輕量這邊
- 根因：`dk_light_stopped` 只看停下標記與「最後一次指派後有 `[DONE]`」，兩者都可能是上一件留下的。
- 跟領導描述的差別：輕量的 `--fix` 在他還沒交上一件時本來就拒絕送出，那條路走不到。走得到的是「交過 `[DONE]`、但人還沒停」時又被 `--fix`：他再補一則 `[DONE]` 才停，就被當成這一次交了。審的人被叫去複看時同理。
- 修法：子代理模式續傳訊時，沒有停下標記就在執行記錄記 `wmix=1`／`rmix=1`；之後 `dk_light_stopped` 一律印要停的 id，直到 `--handoff` 換人（清掉）或帶 `--stopped`。多窗格是等他閒下來才算起點，沒有這個空窗。
- 影響：hook 沒跑起來、一直沒有標記時，續用過的人收尾都要 `--stopped`；沒有標記本來就要，沒有變嚴。
- `dk_light_gate` 沒改。空窗裡的 `[DONE]` 確實可能讓它（與 `--review`）以為交件了，但不會合併到沒審的東西：合併的 commit 必須等於審過的 `rsha`，他之後再 commit 就對不上；已追蹤檔有沒 commit 的改動會被 `require_clean` 擋；測試前後都再核對。加上這次的記號，收尾還會先要求停人。最多是白審一輪。
- 還剩：領導不經 `dk-chore`、直接用 `SendMessage` 傳話，腳本看不到，不會有記號。
### 紅
```
$ bats -f 'Minor 1' tests/unit/61_light.bats     （修之前）
not ok 2 Minor 1: 指派當下還沒停的人，之後的 [DONE] 分不出是哪一件的 → …
# 不該成功：merged 0d7141a（輕量，必改 1→0）
```
### 綠
```
$ bats tests/unit/61_light.bats
1..41（ok 41、not ok 0，exit 0）
```
shellcheck 對 4 支 bin 與 `lib/light.sh` 零警告；其他測試檔這次沒重跑。子代理走完整條那條測試補了「交件後留下停下標記」，照真實順序走。

## 返工：波 1 審查（reviewer-a）Minor 1、2（dk-chore-close 那句）、3
- 根因：加 `--stopped` 與輕量路線時只改了檔頭第一行與 brain 篇一處，usage 字串、檔頭說明與舊的「完整測試」說法沒有一起改。
- `dk-chore-close`：usage 補 `[--stopped]`；檔頭改成「雜務不自動合併危險改動（一般雜務沒有審查，輕量的只有一位審）」；同檔另一處註解的「完整測試」也改成 `DK_TEST_CMD`。
- brain 篇兩處「完整測試才合併」與一處「完整測試可能很久」改成說 `DK_TEST_CMD` 那條測試指令，仍是 40 行。
- `25_docs_clearchore.bats` 釘著舊句子，期望值換成新句子（沒有放寬）；它因此列進 touched。
### 紅
```
$ bats -f 'usage 列得出|brain 篇講何時' tests/unit/61_light.bats tests/unit/25_docs_clearchore.bats     （改文字之前）
not ok 1 usage 列得出 --stopped …  # 輸出缺「[--stopped]」
not ok 2 clearchore AC7: brain 篇講何時用雜務 …  # 缺 會先跑 `DK_TEST_CMD` 那條測試指令，綠了才合併
```
### 綠
```
$ bats 61_light 11_chore 04_docs 25_docs_*（19 檔同時跑）
61：42／42　11：103／103　04：10／10　25_docs 16 檔：全綠，0 紅
```
shellcheck `dk-chore-close` 零警告。`.dkbo/README.md:263` 那句不是我的檔，沒有動。

## 返工：最後一輪小修（reviewer-a r2 Minor 1、reviewer-b r2 Minor 1、2）
領導破例讓我改 `lib/common.sh`、`62_subagents_gap.bats`、`SUBAGENTS.md`、changes 檔。
- **舊雜務退步**。根因：清 `DK_TEST_CMD_*` 放在共用的 `dk_settings`，連不帶 `--light` 的收尾也清掉。`dk_settings` 還原成起點 b5071ca 的樣子；清的動作搬到 `lib/light.sh` 的 `dk_light_settings`，只有 `--light` 派工與輕量收尾用。
- **寫記錄失敗**。根因：先做對外動作才拿鎖，失敗時沒有善後。新派的人記錄寫不進去就關掉剛開的 pane，說「沒有派成」；送不到又換不回記錄時照樣印「送不到」，並說記錄現在是已指派、要用 `--handoff`。
- **SUBAGENTS.md**：「已結束的判準」補一段，說明「交件後還沒停就收到下一件」的窄空窗，要重派或關掉前自己先 `TaskStop`。沒有改程式。
- **changes**：刪掉 `fix(chore)` 那條，「只認 `settings.env`」併進輕量路線；測試數 +88 改 +91（61 是 44、62 是 25）。README 等文件沒有提到那個改動，不用改回。
- 測試改動：62 的 `--code --repo` 那條改成守舊行為（本機那條會跑，紅了 exit 7，綠了合併）；`dk_settings --project-tests` 那條改測 `dk_light_settings`，斷言不變；`--light` 不派那條沒動；新增輕量收尾時只剩本機那條就不合併。
### 紅
```
$ bats -f '記錄寫不進去|換不回記錄|多 repo：|dk_light_settings' tests/unit/{61_light,62_subagents_gap}.bats     （修之前）
not ok 1 審查員起來了但記錄寫不進去 …  not ok 2 送不到又換不回記錄 …
not ok 4 多 repo：不帶 --light 的 --code --repo …  # DK_TEST_CMD_shared 是空的，沒有測試就合併
not ok 6 dk_light_settings …  # command not found
```
第 3、5 條（`--light` 不派、輕量收尾不合併）修之前就綠，用來守住不退步。
### 綠
```
$ bats 61 62 11 33 49 52 25_docs_*（同時跑）
62：25／25　11：103／103　33：25／25　49：33／33　52：6／6　25_docs 16 檔全綠（其中 9 條 skip）
61：第一次 43／44，紅的是新測試自己比太嚴（連本來就會先記的 `outside=` 也比）；改斷言後重跑 44／44
```
`dk-chore`、`dk-chore-close` 與 `lib/*.sh` shellcheck 零警告。
