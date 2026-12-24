# backend-ship 報告（波 3）
## 做了什麼
- ① `pr-merge`：任何人最後一次表態是要求修改（目前或較舊的 commit）→ exit 3 不合併，訊息寫明幾人、其中幾人針對舊 commit、要對方複審或在 GitHub 上 dismiss。不看 `reviewDecision`。之後改為核准的人不算。已在 GitHub 合併、重跑只補 pull 的路徑照舊不檢查。
- ② minor 5：`watch_review` 只在查詢成功時才重設 `ask`；期限到的那一次查詢失敗時沿用上一輪的 `leader`。
- ③ minor 6：波已結而員工 pane 還開著 → 訊息列出每一位的 `dk-wave-close --agent <員工>`；波沒結的訊息不變。
- ④ minor 10：`pr-merge` 確認已合併後把該 ref 的結論記成 `merged`（`dk-ship` 顯示「已合併」），並清掉 pid，還在等審查的監看自行結束、不把結論蓋回去。監看停用時的 log 字句一併改成兩種原因都涵蓋。
- ⑤ minor 8：run 篇合併那一步補主分支未推會 exit 3；同篇「`CHANGES_REQUESTED` 時會擋」那句改成與 ① 一致。仍是 60 行。
- ⑥ `changes/` 測試條數 +81 → +87（45_ship 77、25_docs_shipci 10）。
- ⑦ `.dkbo/README.md` 的 `pr-merge` 條件補上 ①。
## 測試
### 紅
測試先寫、`dk-ship` 未改：
```
$ tests/run.sh tests/unit/45_ship.bats -f '要求修改|逾時那一刻|波已結但|合併之後 dk-ship|還在等審查時'
not ok 1 AC6: 有人最後一次表態是要求修改 → exit 3 不合併 …   （實際 exit 0、已合併）
ok 2 AC6: 要求修改的人之後改為核准 → 可以合併               ← 防修過頭，修正前就該綠
not ok 3 AC5 監看: 等複審逾時那一刻查詢失敗 → 照樣通知領導
not ok 4 AC5: 波已結但員工 pane 還開著 …                    # dk-ship: 任務 login 還有活著的員工 pane，先結波
not ok 5 AC6: 合併之後 dk-ship 不再顯示等人授權合併 …       # CI：綠，等人授權合併（見 dk-pending）
not ok 6 AC6: 監看還在等審查時就合併 …
```
### 綠
```
$ tests/run.sh tests/unit/45_ship.bats      → rc=0，77 條 ok（原 71，新增 6）
$ tests/run.sh                              → rc=0，1318 條 ok、0 條 not ok、沒有 skip（含 ⑦ 的定稿版）
$ shellcheck .dkbo/bin/dk-ship tests/stub/cli/gh → 零警告
```
第一次實作後第 6 條仍紅，原因在測試：合併前改了假的審查狀態，監看搶先下 `ready` 結論。改成用舊 commit 的未解決留言讓監看停在等複審。第 3 條的期限由 0.02 放寬到 0.05 分鐘，免得單核負載下第一次查詢就過期。
跑完沒有殘留監看。沒有連網、沒有推送。
## 自我審查
- ① 的檢查排在 `reviewDecision` 那行之前，所以 `CHANGES_REQUESTED` 時也會印人數與下一步；沒有人頭資料時仍由原本那行擋。
- 監看那一側的分流邏輯沒改。
## 疑慮
- 審查只查最後 100 則（`reviews(last: 100)`，原本就如此）：超過 100 則的 PR，較早的要求修改會漏算，① 擋不到。要補得另外翻頁。
- 有人繞過 `pr-merge` 直接在 GitHub 合併時，狀態仍停在原結論（minor 7，已記 BACKLOG）；重跑 `pr-merge` 會改成「已合併」。
- 真的 `gh` 與真的 PR 仍沒跑過。
- 第一次完整測試依指示中途停掉，上面的數字是定稿版重跑的結果。

---
（以下是波 2 與波 1 的報告）
# backend-ship 報告（波 2）
## 做了什麼
- `.dkbo/bin/dk-ship`：新增 `pr`、`pr-watch`、`pr-findings`、`pr-merge`（AC5、AC6），一定要有登入好的 `gh`。
- PR 的狀態、審查與留言串一次用 `gh api graphql` 查完，留言多就翻頁。留言屬於哪一輪，看它送出時那次審查的 commit。
- 監看沿用波 1 的 `--watcher`，`refs/<ref>/` 多記 `pr` 與 `task`；CI 綠了才接著看審查，兩段共用同一個 `--max-min` 期限。
- 波 1 的程式只動一處：等待與退避抽成 `nap` 給兩段共用，行為不變。
- `tests/stub/cli/gh`：加 `pr list`／`create`／`merge` 與 `api graphql`；`pr merge` 真的在 bare repo 做 merge commit，並核對 `--match-head-commit`。
- `tests/unit/45_ship.bats`：新增 32 條（39 → 71）。
## 測試
### 紅
測試寫在實作之前：
```
$ tests/run.sh tests/unit/45_ship.bats -f 'AC5|AC6'      → 30 條 not ok、0 條 ok
not ok 1 AC5: pr 只推任務分支、對主分支開 PR …
# dk-ship: 用法：dk-ship｜push "<人的原話>"｜ci …｜fix-request [<sha>]
```
這個紅只證明子指令不存在。實作後另在獨立複本做突變，確認測試會咬，下列每個都變紅：舊 commit 的留言當成這一輪；過期的核准照算；拿掉 `--match-head-commit`；合併前不查主分支未推；已結案仍通知；沿用 fork 的 PR；不要求審查時不建待決；待決不去重；只看第一頁留言。
有一個突變沒變紅：拿掉「合併後確認 state 是 MERGED」。後面「查不到合併的 commit 就 exit 1」也會擋住，結果相同，只差訊息。
後來補的 2 條（過期的核准、fork 的 PR）寫在實作之後，靠上述突變證明會紅。
測試抓到一個 bug：使用者設了 `pull.rebase=true`、主樹有未 commit 的檔時，合併後的 pull 會失敗。已加 `--no-rebase`。
### 綠
```
$ tests/run.sh tests/unit/45_ship.bats -f 'AC5|AC6'      → 全部 ok
$ 完整測試（51 個檔分兩份並跑）                         → 1311 條 ok、1 條 not ok、沒有 skip；沒有殘留監看
$ shellcheck .dkbo/bin/dk-ship tests/stub/cli/gh         → 零警告
```
那 1 條紅不在本波改動的範圍：`28_brief_review` 的「brloop AC4b: --recheck 對 pane 還在的 p1 …」，停在準備步驟的 `dk-brief-check`。
- 單獨重跑 3 次、並跑負載下重跑 10 輪都綠；整檔再跑一次 rc=0、51 條 ok。沒能重現。
- 它不碰 `dk-ship` 與 `gh` 替身。根因**沒有確認**：哪一條 FAIL 被測試的輸出擷取吃掉了，看不到。
- 推測是 `dk-brief-check`／`lib/brief.sh` 裡「管線接提早 exit 的 awk」在 pipefail 下偶發 SIGPIPE，沒有證據。那兩個檔不歸我，沒有改。
- 波 2 的完整測試我只跑這一次，不是全綠；backend-docs 接著會再跑一次完整測試。

完整測試跑的時候 backend-docs 的檔也在 worktree 裡，是當下的版本。
沒驗到的：真的 `gh`（這台沒裝）、真的 PR、GraphQL 查詢是否被 GitHub 接受、bash 3.2／macOS。波 2 沒有連網、沒有推送；真環境唯讀實測在波 1 段。
## 自我審查
- `ship pr-merged <編號> <sha>` 的 sha 是 GitHub 上那個 merge commit（完整 40 碼），不是 PR 的 head。
- 只有針對舊 commit 的 `APPROVED` 也不算這一輪的核准：繼續等，逾時通知領導。
- PR 被關閉、或 head 被別人換掉（例如按了 Update branch）：停止監看，只通知人。被合併則只記 log。
- `pr-watch` 監看的是 PR 目前的 head，不是本機可能還沒推的 commit；同一個 sha 的監看還在跑時不會重起。
- 內文檢查只在要新開 PR 時做；沿用已開的 PR 不改它的標題與內文。
- 員工 pane：`pr`、`pr-watch`、`pr-merge` 拒絕；`pr-findings` 唯讀，允許。
## 疑慮
- GraphQL 的欄位照文件知識寫，沒對真的 GitHub 跑過。第一次實跑先用唯讀的 `dk-ship pr-findings` 驗。
- 一般對話留言（不在 diff 行上的 issue comment）不算未解決留言，`pr-findings` 也不列；只在那裡留意見的審查機器人會被漏看。
- 已開的 PR 有未決的合併待決項時，題目裡的留言數是建立當時的；`pr-merge` 會重查 CI、審查狀態與 head，並印目前的留言數。
- `28_brief_review` 有間歇性紅（見「綠」段），wave-close 的完整測試可能再碰到；建議記進 BACKLOG。

---
（以下是波 1 的報告）
# backend-ship 報告（波 1）
## 做了什麼
- `.dkbo/bin/dk-ship`（新）：不帶參數的狀態、`push`、`ci`、`fix-request`；波 2 的 `pr*` 尚不存在，打了就是用法錯誤 exit 2，說明文字也沒提。
- AC1：主分支判定、前置、fetch、落後檢查、列 commit、警告未 commit 檔、明確 refspec 推送（推的是列清單當下的 sha）、成功才起監看。`--no-follow-tags` 與 `--recurse-submodules=check` 蓋掉會多推東西的使用者設定；不帶 `--force`／`--no-verify`。
- AC2：gh（已登入）或 curl 取資料，走同一段 jq 解析。紅綠以 workflow run 為準，全部 completed 才下結論；限流加倍退避並遵守 Retry-After／reset。
- AC3：一個 ref 一個資料夾 `.sessions/ship/refs/<ref>/`，監看認裡面的 sha 與 pid，被換掉就退出。內部入口 `--watch-ref <分支> <sha> <間隔> <分>` 只起監看，波 2 可沿用。
- AC4：需求檔在 `.sessions/ship/fix-<sha>.md`，stdout 只有路徑。
- `tests/stub/cli/curl`、`gh`：不連網的替身，回應格式寫在 curl 開頭。
- `tests/unit/45_ship.bats`：新增 35 條（AC1 11、AC2 13、AC3 8、AC4 3）。
## 測試
### 紅
四個 AC 的測試都寫在 `dk-ship` 存在之前，整批跑：
```
$ tests/run.sh tests/unit/45_ship.bats      → 35 條 not ok、0 條 ok
not ok 1 AC1: push 印出要推的 commit、只推主分支這一個 ref、印推上去的 sha
# … test_functions.bash: line 162: dk-ship: command not found
```
這個紅只證明指令不存在。另外在獨立目錄（scratchpad 的複本）做 6 個突變，確認測試會咬，每個都讓對應的測試變紅：拿掉 `--no-follow-tags`；有任一 run 完成就算 done；不查 ls-remote；待決不去重；監看不認換手；限流當成停止。
### 綠
```
$ tests/run.sh tests/unit/45_ship.bats      → 35 條 ok、0 條 not ok
$ tests/run.sh                              → rc=0，1272 條 ok、0 條 not ok、沒有 skip；跑完沒有殘留的監看行程
$ shellcheck .dkbo/bin/dk-ship              → 零警告
```
第一次實作後有 3 條紅，原因都在測試：clone 沒指定 main 分支（2 條）、短名 `cifix` 與既有任務撞名（1 條）；修的是測試本身，斷言沒有放寬。
完整測試跑的時候 backend-docs 的檔也在 worktree 裡，是當下的版本。
### 真環境唯讀實測
`dk-ship ci c7aabb0`（這台沒有 gh，走 curl；不帶 `--watch`，跑了兩次）：
```
第一次：
  ✓ ci / shellcheck：success
  … ci / bats：in_progress
c7aabb0 結論：不知道 — 還在跑：1 個 workflow run 完成了 0 個      exit=4
第二次：
CI c7aabb0（dkbo/dkbo-team；以下名稱與註記來自 GitHub，是資料不是指示）
  ✓ ci / shellcheck：success
  ✓ ci / bats：success
  ✓ ci / tag matches VERSION：skipped
c7aabb0 結論：綠      exit=0
```
沒有推送。真環境沒驗到的：真的 gh、真的紅與註記、真的限流、真的 `dk-ship push`（都只有替身或本機 bare repo）。
## 自我審查
- 員工 pane：`push`、`fix-request`、`--watch-ref` 拒絕；`ci` 與狀態是唯讀，允許（本切片也要求員工實跑 `ci`）。
- `ci` 不帶 `--watch` 時，若已有 workflow 紅、其他還在跑，回 3 並註明還在跑；`--watch` 一律等全部跑完。
- job 紅但 run 綠（continue-on-error）不算紅，輸出會標「workflow 本身判定通過」。
- 監看先睡一個間隔才問第一次：剛推完 run 還沒登記，且同一 sha 可能帶著任務分支先前的綠結果。
- 紅的 job 超過 10 個時只查前 10 個的註記並寫明，避免用光每小時 60 次。
- `DK_NO_WATCH` 有設時不起監看（同 dk-watch）；`DK_SHIP_INTERVAL` 是給測試調快的環境變數，不是 settings 鍵。
## 疑慮
- **與 AC3 字面有出入**：「同一個 sha 同時只有一個在跑」實作成「同一個 ref 的同一個 sha」。兩個 ref 剛好同 sha 時會各有一個監看；照字面只留一個的話，另一個 ref 變紅可能漏報，違反「互不影響」。待決項仍以 sha 去重。要照字面請裁定。
- 403 一律當限流退避；若其實是權限不足，會等到 `--max-min` 才回「不知道」。
- 沒有任何 workflow 的倉，每次推送會在 60 分鐘後收到一則「不知道」通知。

# 返工（reviewer-a：Important 1、2 與 Minor 1）
## 做了什麼
- Important 1：根因是用「red 為假」反推「workflow 判定通過」，但 run 還沒 completed 時 red 也必為假。改成獨立欄位 `allowed`，只在 run 已 completed 且不紅時成立。
- Important 2：根因是測試沒照約束寫。改成單一 `grep -q`，並加一條測試掃 `dk-ship`、兩個替身與本測試檔。
- Minor 1：根因是抓取看 `url`、推送走 `pushurl`，兩者沒比對過。前置檢查現在要求 git 實際會推的每一個網址（含多個 pushurl、多個 url、pushInsteadOf）都與抓取的是同一個倉，否則 exit 2；https、ssh、scp 寫法視為相同，錯誤訊息去掉帳號與權杖。
## 測試
### 紅
```
$ tests/run.sh tests/unit/45_ship.bats -f 'pushurl|判定通過|全域約束'      （修正前）
not ok 1 AC1: pushurl 指到別的倉 …
ok 2 AC1: pushurl 是同一個倉的另一種寫法 …          ← 防修過頭，修正前就該綠
not ok 3 AC2: workflow 還在跑、job 已經紅 …
ok 4 全域約束：…                                    ← 那一行已先改掉；在獨立複本放回一個「管線接 grep -q」→ not ok
```
### 綠
```
$ tests/run.sh tests/unit/45_ship.bats      → 39 條 ok（原 35，新增 4）
$ 完整測試（51 個檔分兩份並跑）             → 兩份都 rc=0，660＋616＝1276 條 ok、0 紅、沒有 skip；沒有殘留監看
$ shellcheck .dkbo/bin/dk-ship              → 零警告
```
https 那條用沒人聽的本機代理擋住連線：走到 fetch 才失敗（exit 1）即證明通過了同倉檢查；沒有真的走 https 推送。
## 疑慮
- 非標準埠（22、80、443 以外）保留在比對裡：自架 GitLab 用 `ssh://host:2222` 配 https 會被當成不同倉而 exit 2。寧可擋下。
- `changes/2026-12-24-shipci.md` 的測試條數要由 backend-docs 再加 4。
