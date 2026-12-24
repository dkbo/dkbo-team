# wsrepo-reviewer-a 報告（整枝評議）
## 複看（2026-12-25，只核對 Important 1）
已修好，Important 0。程式碼沒有再動，差異包與工作樹仍一致；其他段落維持上一輪的結論。

## 做了什麼
讀 `waves/task.diff`（23 檔）、brief、process.md、五位成員的報告。通讀 `dk-task-close`、`dk-ws`、`dk-chore`、`dk-chore-close`、`lib/repos.sh` 全文，`dk-ship` 讀到 PR 段之前（PR 段只有「不支援多 repo」的入口檢查與本任務有關），以及六個測試檔的差異與文件差異。這輪重點是跨波的接縫：`dk-wave-close` 寫的行對 `dk-task-close` 的解析、`dk-ws` 建的產品對結案／推送／雜務、佇列與待決項的消費端。差異包與工作樹現況一致。

## 規格合規
- ✅ AC1：接入、衝突全還原、三 sha 行在全部接成功後才寫、任一接過就全部重測、紅了要修復波、中斷補跑；衝突解掉後與 `--no-sync` 邊界也都重測（`.dkbo/bin/dk-task-close:373` 起的 `ms_process`）。
- ✅ AC2：①–⑩ 逐 repo 判並點名；沒變更的 repo 也驗 ⑩（要停在 base）。
- ✅ AC3：子 repo 依序、主 repo 最後；exit 4 列已合（含 sha）、失敗、未碰；重跑不重合。佇列把 `merge-failed` 當停住，之後的 `task-close merged` 會改判成已合併（`.dkbo/bin/dk-queue:62`）。
- ✅ AC4、AC5、AC6、AC7、AC8：`init`、`add`、`list`／`check`、`upgrade`、`remote` 與 brief 相符；失敗路徑都有還原。
- ✅ AC9：全部檢查過才推，推的是檢查時記下的 sha；待決項題目 `CI 紅：<名>:<sha>` 與 auto 篇、`fix-request` 的寫法對得上。
- ✅ AC10：分支、接主分支、依賴鉤子、測試、合併都在指定的 repo；記錄檔 `repo=<名>`。
- ✅ AC11：文件與實作相符；行數 LEADER 30、run 60、auto 39、brain 35。
- ✅ AC12：兩條端到端走真的 `dk-ws`、`dk-wave-close`、`dk-task-close --auto`。
- ⏳ AC13：四位波 2 實作成員的報告或 [DONE] 都寫 1561 條全綠、0 skip，取紅紀錄都在。波 2 結波的完整測試還在跑，我寫報告時 208 條 ok、0 條紅，結果以它為準。
- 全域約束：✅ shellcheck 0.12.0 零警告、沒有管線接 `grep -q`（新增的部分）、沒看到 bash 4 語法、新增檔只有列出的五個、`CHANGELOG.md` 與 `VERSION` 沒動、被改寫的既有測試只有 brief 允許的兩條。✅ 「不寫下游專案名與這台機器的專案名」：差異包內沒有；任務紀錄檔原本有，複看時已全部換成代稱。

## Important
無。

（複看已修）1. 任務紀錄檔含這台機器的專案名與一個 GitHub 帳號名，結案時會被 commit 進這個 public 倉。
   - 現況：整個任務資料夾（含隱藏檔、`waves/`、`state/`）搜尋先前那幾個名稱，零命中；再拿家目錄現有的其他專案資料夾名比對，也沒有。`request.md:21`、`:38`、`brief.md:16` 已是代稱，句意不變。
   - 結案時一起 commit 的 `decisions.md`、`tasks/INDEX.md`、`tasks/BACKLOG.md` 也零命中。
   - 這個資料夾還沒有任何 commit，舊名稱沒有進歷史。
   - titlerc 那份（`tasks/2026-12-24-titlerc/request.md:24`，已在本機 `master`、未推）不屬於本任務，已列為待決 1 等人決定；決定之前不要推 `master`。

## Minor
先前累積的 14 條逐條判定：**沒有一條要在 merge 前再修，14 條都已處理**（12 條改了碼或文件並附測試或斷言，2 條是測試條數，已更新並核對）。
- 波 1「衝突解掉後其他 repo 不重測」：已修（`dk-task-close` 的 `conflict:` 規則），不擋。
- 波 1「check-ignore 認全域 excludes」：已修（`dk-ws:99` 的 `repo_ignored`），不擋。
- 波 1「agent 沒有 cwd 時不提醒」：已修（`dk-ws:278`），不擋。
- 波 1「來源的自訂角色被帶走」：README 寫明要從乾淨來源跑（`.dkbo/README.md:24`），不擋。
- 波 1「新檔被 .gitignore 忽略沒進 commit」：已修（`dk-ws:525` 用 `-f`），不擋。
- 波 1「hub 缺 DK_TEST_CMD 時 check 不報」：README 已寫例外（`.dkbo/README.md:31`），不擋。
- 波 1「還原失敗仍說都已還原」：已修（`dk-task-close:525`、`:528`），不擋。
- 波 1「--no-sync 留下的 tests ok」：已修（`dk-task-close:391`、`:400`），不擋。
- 波 1「測試條數過時」：已更新，不擋。
- 波 2「訊息沒點名 repo」：已修（`dk-chore-close:231`），不擋。
- 波 2「清理指令指錯 repo」：已修（`dk-chore:56` 起），不擋。
- 波 2「push 少印一行提醒」：已修（`dk-ship:58`、`:173`），不擋。
- 波 2「沒明說一個都沒推」：已修（`dk-ship:184`、`:194`），不擋。
- 波 2「測試條數還是波 1 的」：已更新；+118 與各檔 `@test` 增量（37＋33＋19＋14＋13＋2）相符，不擋。

這一輪新增：
1. `.dkbo/README.md:258` exit 3 那一列寫「一個 repo 都還沒合併」。多 repo 先 exit 4 合了一部分、重跑又撞衝突時不成立；程式的訊息是對的（會列「先前已合」），只有文件沒跟上。可以留著。

## 測試
### 紅
不適用: 審查波，沒有寫測試；角色規定不跑會寫入的指令，所以沒跑 bats，結論來自讀碼。
### 綠
$ shellcheck -x .dkbo/bin/dk-* .dkbo/lib/*.sh .dkbo/install.sh .dkbo/kinds/*.sh
零輸出，rc=0（0.12.0）
$ diff <(task.diff 的 diff 段) <(git diff -U10 c9c73b0)
只差結尾一個空行，內容一致

## 自我審查
只寫了自己的 state 與 report，沒有改任何專案檔。

## 疑慮
- `remote`（真 GitHub）、`--move`（真專案、macOS）與真的多倉產品都沒有實跑過，changes 已寫明。
- 本倉是 public 這點取自 brief，我沒有上網查證。

---
## 波 2 與波 1 紀錄（原報告）
## wsrepo-reviewer-a 報告（波 2 審查）
### 做了什麼
讀 `waves/2.diff`（00:51 打包）、完整 brief、process.md、三位 dev 的報告（ship、chore、close），通讀 `dk-ship`、`dk-chore`、`dk-chore-close`、`lib/repos.sh` 全文與 `dk-task-close` 的 `ms_process`。結論來自讀碼與唯讀比對，沒有跑 bats。
打包後又變的只有 `.dkbo/README.md` 與 `skills/brain/SKILL.md`（backend-docs 還在核對），我讀的是工作樹現況，與實作相符；程式檔與測試檔都跟差異包一致。

### 補看（2026-12-25T03:15 重打的差異包）
只看 `changes/2026-12-24-wsrepo.md`：測試條數已改成 +118，分項與各檔實際 `@test` 增量相符，合計也對得上完整測試的 1561 條（任務前 1443）。上次複看後只有這一檔動過，差異包與工作樹 14 檔一致。沒有新的 Important 或 Minor。

### 複看（2026-12-25T01:01 重打的差異包）
沒有新的 Important。差異包與工作樹現況 14 檔全部一致。下面「Important」「Minor」兩段已改成複看後的現況。
| 前一輪 | 判定 | 依據 |
|---|---|---|
| Important 1 管線接 `grep -q` | ✅ | `11_chore` 本波新增的三處與 `49_multirepo_close` 四處都改成 here-string；剩下的 5 處早於本任務 |
| Minor 1 訊息只寫「主樹」 | ✅ | `dk-chore-close:231` 改用 `${tree}`，單 repo 字樣不變；新測試斷言點名 `repo api` 與路徑、髒檔沒被動 |
| Minor 2 清理指令指錯 repo | ✅ | `dk-chore` 撞到既有 worktree 時逐 repo 查擁有者，指令指向它；單 repo 不走這段；有測試 |
| Minor 3 少一行 settings 提醒 | ✅ | `load_repos` 分 `quiet`：`push` 與 PR 照舊提醒，`ci`、`fix-request`、狀態、監看照舊不提醒；`45_ship`「審查 M3」守 `push`、`ci`、狀態 |
| Minor 4 沒明說一個都沒推 | ✅ | 檢查階段的錯誤都附「所有 repo 一個都沒推」，開始推之後就不附；「審查 M4」兩個方向都守到 |
| Minor 5 測試條數 | 未改 | backend-docs 交件前更新，見下 |

### 規格合規
- ✅ AC1 邊界（`--no-sync` 留下的 `tests ok` 不算數）：`dk-task-close` 的 `clash` 讓衝突後第一個結波行成為重測起點；接入行會清掉它；一波寫多行 commit 時只有第一行算起點。上一波我列的 Minor 1 就此解掉。`49_multirepo_close`「審後 --no-sync」守到紅與綠。
- ✅ AC9：全部檢查完才開始推；推的是檢查時記下的 sha；子 repo 依序、主 repo 最後；失敗就停並列出已推與未推、exit 1；紅的待決項題目帶 repo 名；`ci`、`fix-request` 收 `<名>:<sha>` 或逐 repo。單 repo 的訊息與退出碼逐條比過沒變（一個極端例外見 Minor 3）。
- ✅ AC10：分支、worktree、接主分支、依賴鉤子、測試、合併都在指定的 repo；沒給 `--repo` → exit 1；記錄檔多 `repo=<名>`；單 repo 與非程式雜務走原路。
- ✅ AC11 波 2 部分：README 兩處過時描述已改、PR 不支援多 repo 那句保留、brain 篇有 `--repo`、行數未超（LEADER 30、run 60、auto 39、brain 35）。
- ✅ AC12：兩條端到端都用真的 `dk-ws init`＋`add` 建產品；有接入、兩個 repo 都重測、都合併；`web` 紅時兩個主分支都沒動。
- ✅ AC13：依 backend-ship 與 backend-close 的報告，審查修正後的完整測試各跑一次，都是 1561 條全綠、0 skip。我沒有自己跑。未收尾：backend-chore 報告的「完整測試」段還是「（跑完後填）」，chore 與 docs 的 state 仍是 working。
- ✅ 全域約束：管線接 `grep -q` 已改掉；四支改到的腳本 shellcheck 0.12.0 零警告、沒看到 bash 4 語法、改動檔都在所有權內、沒有新增 process 行形狀、沒寫下游專案名。

### Important
無。

### Minor
無（測試條數已更新）。

### 測試
#### 紅
不適用: 審查波，沒有寫測試；角色規定不跑會寫入的指令，所以沒跑 bats，上面各條都是讀碼推得，沒有實跑重現。
#### 綠
$ shellcheck -x .dkbo/bin/dk-ship .dkbo/bin/dk-chore .dkbo/bin/dk-chore-close .dkbo/bin/dk-task-close
零輸出，rc=0（0.12.0）；複看時重跑，一樣零輸出
### 自我審查
只寫了自己的 state 與 report，沒有改任何專案檔。
### 疑慮
- 多 repo 推送只用本機 bare 倉與假 GitHub 測過，changes 已寫明。

---
### 波 1 紀錄（原報告）
#### wsrepo-reviewer-a 報告（波 1 審查）
##### 做了什麼
讀差異包 `waves/1.diff`、完整 brief、process.md、backend-close 與 backend-ws 的報告，並通讀 `dk-task-close`、`dk-ws`、`lib/repos.sh` 全文與 48、49、25 三個新測試檔；對照 `dk-wave-close`（結波行格式）、`dk-pending`（原話與待決）、`dk-queue`（狀態值）、`lib/title.sh`。結論來自讀碼，沒有另做重現。

##### 補看（2026-12-24T23:57 重打的差異包）
只看 `.dkbo/README.md`、`changes/2026-12-24-wsrepo.md`、`tests/unit/25_docs_wsrepo.bats`，三檔都與實作相符，沒有新的 Important 或 Minor。
- README：還原不了會點名並附 sha（`dk-task-close` 的 `sync_stuck`）、沒回報工作目錄的 agent 只提醒（`dk-ws` 的 `nobody_under`）、衝突解掉後全部重測（`ms_process` 的 `conflict:` 規則）、沒基準也列出（`dk-ws` 的 `over` 清單），逐句對過。
- `changes`：測試條數已改成 +83（37＋30＋14＋2），與實際 `@test` 數相符，前一輪 Minor 2 已修。
- `25_docs_wsrepo`：新增的斷言守的就是上面這幾句。
- 差異包與工作樹一致，程式檔的修改時間都早於上次複看。

##### 複看（2026-12-24T22:32 重打的差異包）
重讀更新後的 AC1、AC7 與修正處。前一輪的 Important 1 與 Minor 1–7 全部修好，沒有新的 Important。
| 前一輪 | 判定 | 依據 |
|---|---|---|
| Important 1 沒基準時不列出 | ✅ | `dk-ws` 拿掉「有基準」條件，先印「查不到基準（…）」再逐檔列出；`48_ws`「審查 I1」斷言改過的有列、沒變與新增的不列 |
| Minor 1 衝突解掉後其他 repo 不重測 | ✅ | `ms_process` 把 `conflict:` 行也算重測起點；`49`「審後 Minor 1」兩條守到紅與綠。剩一個邊界，見下 |
| Minor 2 全域 excludes | ✅ | `add`、`check` 共用 `repo_ignored`，全域 excludes 與 `.git/info/exclude` 都不算 |
| Minor 3 沒 cwd 的 agent | ✅ | 印提醒並點名，不擋 |
| Minor 4 來源的自訂角色 | ✅ | README 寫明要從乾淨的 dkbo 來源跑 |
| Minor 5 新檔被 `.gitignore` 忽略 | ✅ | commit 與還原的清單併入換掉的檔，`git add -f`；「審查 M5」兩個方向都守到 |
| Minor 6 `hub` 缺測試指令 | ✅ | README 的 `check` 列補了例外 |
| Minor 7 還原失敗訊息矛盾 | ✅ | 改在 stdout 點名 repo 與 sha，不再說都已還原 |

##### 規格合規
- ✅ AC1（含新增的「衝突由修復波解掉後全部重測」）、AC2、AC3、AC4、AC5、AC6、AC7（含新增的「沒基準也要列」）、AC8。
- ✅ AC11 波 1 部分；行數上限未超。
- — AC9、AC10、AC12：波 2，本波不判。
- ✅ AC13：依三位 dev 的回報，修復後完整測試全綠（backend-docs 1526 條、backend-ws 與 backend-close 各 1525 條），0 skip 由 backend-docs、backend-ws 的報告寫明，`28_brief_review` 沒再紅；三位都附了取紅紀錄。我沒有自己跑。
- ✅ 全域約束：shellcheck 0.12.0 零警告；改動檔都在所有權內；沒有新增 process 行形狀。

##### Important
無。

##### Minor
1. `.dkbo/bin/dk-task-close` 的 `ms_process`（`conflict:` 那一條規則）— 重測起點是 `conflict` 行，不是解掉衝突的那次結波。衝突後、還沒修就跑過 `--no-sync` 時，會先測出一組 `tests ok`，再由預檢以衝突擋下；之後修復波解掉衝突、重跑，這組舊的 ok 比 `conflict` 行晚，狀態就是 `ok`，沒改到的 repo 不會重測。符合 AC1 字面的判定方式，而且要人在衝突未解時手動跑 `--no-sync` 才會發生，可以留著。要補的話，比照 `red`：衝突之後的第一個結波行也設成起點。
2. （已修）`changes/2026-12-24-wsrepo.md` 的測試條數，現在是 +83。

##### 測試
###### 紅
不適用: 審查波，沒有寫測試；角色規定不跑會寫入的指令，所以沒有跑測試；前一輪的 Important 1 與這一輪的 Minor 1 都是讀碼推得，沒有實跑重現。
###### 綠
$ shellcheck -x .dkbo/bin/dk-task-close .dkbo/bin/dk-ws .dkbo/lib/repos.sh tests/stub/cli/gh
零輸出，rc=0（0.12.0）
複看時對 `dk-task-close`、`dk-ws`、`repos.sh`、假 `gh` 重跑 shellcheck，一樣零輸出。
逐檔比對工作樹與重打的 `waves/1.diff`：程式檔全部一致；打包後 `.dkbo/README.md` 多兩個半句（接入還原不了會點名、herdr 沒回報工作目錄只提醒）、`25_docs_wsrepo` 多一條對應的測試，我都讀過，與實作相符。wave-close 可能把這兩檔列成 review-drift。
##### 自我審查
只寫了自己的 state 與 report，沒有改任何專案檔。
##### 疑慮
`remote`（真 GitHub）、`--move`（真專案、macOS）與真的多倉產品都沒有實跑過，兩位 dev 與 changes 都已寫明。
