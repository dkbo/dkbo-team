# shipci-reviewer-p1 報告（計畫審查）
必改的條目以【必改 n】編號，共 8 條；其餘是建議。

## 需求覆蓋
| request 的要求 | 對應 | 判定 |
|---|---|---|
| push 後顧 CI、等結果 | AC1–AC3 | ✅ |
| 紅了自動開修復任務 | AC3、AC4、AC7 | ⚠ 改成先進待決清單（process.md 已有 ruling），見下 |
| 推送要人一句話授權 | AC1、全域約束 | ✅ |
| 推送失敗不得接著等 CI | AC1、全域約束 | ✅ |
| 開 PR → CI 綠 → 合併 | AC5、AC6 | ✅ |
| 外部 reviewer 反覆審到 LGTM | AC5、AC6、AC7 | ❌ 【必改 1】【必改 2】 |
| 腳本輪詢、不花 token | AC2、AC3、AC5 | ✅ |
| finding 分流：修／開 issue／不處理 | AC6、AC7 | ✅「開 issue」改成記 BACKLOG，「不做」段有寫明 |

- 【必改 1】AC5「審查有結論」沒有定義，「反覆審」的迴圈也沒有接完。
  - `reviewDecision` 是 `APPROVED`「或該倉不要求審查」就建合併待決項。沒設必要審查的倉，外部 reviewer 還沒留言，CI 一綠就會請人授權合併；只留 COMMENT 的審查機器人也永遠等不到。這跟 request「審到 LGTM」相反。
  - 修完再推的那一輪沒寫用哪個指令、要不要新的一句原話（全域約束說推送一律要原話，AC7 只寫「一輪一次改完再推」）。
  - 改寫建議：「`reviewDecision` 為空時不得當成已核准：待決項題目寫明『此倉不要求審查，目前審查 N 則、未解決留言 M 則』；有未解決留言時改為通知領導，不建合併待決項。審查修完後重跑 `dk-ship pr <短名> "<新的原話>"` 推同一分支並重起監看。」替身測四種：空且無審查、空且有未解決留言、`APPROVED`、`CHANGES_REQUESTED`。
- 【必改 2】AC7 沒寫 run 篇收到「合併 PR #N」的 `pending-grant` 要做什麼，而既有條文會導向錯的動作。
  - `skills/run/SKILL.md:38`（結案第 4 點）現在寫 `pending-grant` → 不帶 `--auto` 跑 `dk-task-close`。這條的前提是佇列退回，但沒有依題目區分；照做就是在本機直接合併，繞過 PR。
  - 結案第 3 點（同檔 :37）在 `merge`／`merge-close` 時寫完 report 就跑 `dk-task-close --auto`，PR 還沒開任務就結案了。
  - 改寫建議：AC7 加「走 PR 的任務：寫完 `report.md` 先 `dk-ship pr`，不跑 `dk-task-close`；『合併 PR』的 `pending-grant` → 以 process.md 裡那句原話跑 `dk-ship pr-merge`，成功後才 `dk-task-close`；`pending-drop` → 停在原地」，並由 `25_docs_shipci` 斷言。
- （建議，請讓人知道）「紅了自動開修復任務」現在要人先答 A，多半還要再說一句開始，與領導當初對人的說明不同。方向保守、ruling 也有，我不列必改；但請寫進 report.md 的「自主裁定」，不要只留在 process.md。

## 驗收標準可驗證性
- AC1：【必改 3】範圍與全域約束矛盾。AC1 的條件是「目前分支有 upstream」，全域約束卻是「不推主分支與任務分支以外的 ref」。主樹停在別的有 upstream 的分支時，照 AC1 會推、照約束不得推；而且沒說怎麼認出主分支。改寫：「目前分支不是主分支（`origin/HEAD` 所指，取不到時的退路要寫明）→ exit 2；推送用明確的 refspec，只推這一個 ref」，附一條「在其他分支上 → exit 2 且遠端 ref 不變」的測試。
- AC2：【必改 4】「沒有任何 run → exit 4」與「`--watch` 等到有結論」衝突，並且有假綠的空窗。
  - 剛推完的幾秒內本來就還沒有 run；照字面實作，背景監看第一次查詢就會以「不知道」收場，整個功能失效。
  - 帶 `needs` 的 job 或第二個 workflow 較晚才出現；只看「現有的 check-run 都完成」會提早說綠。
  - 改寫：「`--watch` 時零 run 視為尚未開始、繼續等，到 `--max-min` 才 exit 4；全綠的條件是該 sha 的每個 workflow run 本身都 completed，不只是目前列得到的 job」。替身用序列回應測：空 → 執行中 → 完成；第一個 workflow 已綠、第二個仍在跑時不得回 0。
- AC3：可判定。
- AC4：可判定。「該次推送的 commit 清單」只有經 `dk-ship push` 推的 sha 才有紀錄；請補「沒有紀錄時寫明不知道推送範圍，只列該 commit」。
- AC5：【必改 5】對外內容的限制沒有可驗的條件。全域約束說 PR 內文不放人的原話、email、本機路徑，但內文取自 report 的「完成」「驗證」兩節，這兩節是自由文字，常有指令與絕對路徑；沒有任何 AC 要求檢查。改寫：「建 PR 前檢查標題與內文，含 email 樣式、`$HOME` 或專案根的絕對路徑，或本次原話 → exit 2 並指出哪一行，不推也不建」，各附一條測試。
- AC6：【必改 6】`gh pr merge` 不可逆，之後的 `git pull --ff-only` 卻有常見的失敗情境，而且事前不檢查。
  - 結案、雜務都會把任務記憶 commit 到本機主分支（`dk_commit_memory`）。本機主分支只要有未推的 commit，PR 在遠端合併後兩邊就分岔，`--ff-only` 必然失敗。`dk-task-close` 自己也會 commit 記憶，所以走 PR 的專案第二個 PR 起就容易碰到。
  - 任務分支若是從未推的本機主分支切出，PR 還會夾帶那些不相干的 commit。
  - 改寫：「`pr` 與 `pr-merge` 都先 `git fetch`，本機主分支有未推的 commit → exit 3，說明先 `dk-ship push`，不開也不合併；主樹不在主分支上也 exit 3。合併成功但 pull 失敗 → 明說 PR 已合併、本機未更新與補救指令，仍記 `ship pr-merged`」，各附測試。
- AC6：【必改 7】「`dk-task-close` 能正常結案、不會重複合併」只測最單純的情境會漏掉真正有問題的那個。
  - 主分支在開工後沒有別的程式變動時，讀碼看來會是 already up to date，正常結案。
  - 主分支另有程式變動時，`needs_sync` 會成立（`bin/dk-task-close:229`），先把主分支接進任務分支、重跑測試，再 `merge --no-ff`，本機主分支會多出一個遠端沒有的合併 commit。
  - 改寫：測試必須含這兩種情境，並寫明第二種的預期（例如允許多一個 merge commit，但檔案內容與遠端主分支一致）；不能接受就依 AC 原文 `[ESCALATE]`。
  - 依據是讀碼，**未實測**：我想用拋棄式 repo 模擬，被 guard 擋下（含 `git push`），沒有繞過。
- AC7：關鍵字串可判定，但「上述關鍵字串」請列出清單，否則斷言幾條由實作者自己決定。
- AC8：可判定。

## 檔案所有權
- 成員之間沒有重疊；AC1–AC7 要動的檔都有擁有者；獨佔資源沒有遺漏。
- 【必改 8】全域約束「新增檔只有」四個檔，與所有權表、測試約束互相矛盾。現有 `tests/stub/cli/` 只有 `agy`、`claude`、`codex`，測試要的 `gh`、`curl` 替身在所有權表劃給 backend-ship（`tests/stub/cli/**`），卻不在新增檔清單裡。請把 `tests/stub/cli/gh`、`tests/stub/cli/curl` 加進清單，或寫明替身由 `45_ship.bats` 在暫存目錄產生。注意 `tests/helpers.bash:30` 把 `tests/stub/cli` 放進所有測試的 PATH：替身放那裡時，「沒有 `gh`」的測試要另外把它移出 PATH。

## 波次切法
- 同一波裡 backend-docs 要等 backend-ship 的 `[DONE]` 才能收尾。全域約束已寫明交接方式，契約也有擁有者與消費者，可行；代價是 backend-docs 閒置時會觸發 `[TIMEOUT]` 提醒，屬預期。
- （建議）拆成兩波：波 1 做推送與 CI（AC1–AC4 與對應文件），波 2 做 PR（AC5、AC6 與對應文件）。目前一位成員在一個檔裡扛六條 AC；PR 那半在本倉無法實跑，AC6 又可能 `[ESCALATE]`，會連帶卡住人最需要的 CI 監看。單波也做得出來，所以不列必改。

## Minor
- AC1 的非互動保證只寫 `git push`，但 `git fetch` 先跑，也會卡在密碼或 passphrase 提示；兩者都要套用。另外 `GIT_SSH_COMMAND` 會蓋過使用者的 `core.sshCommand` 設定，有設這個值時也不該覆蓋。
- 本倉 `.github/workflows/ci.yml` 有 `cancel-in-progress: true`：別的 session 或人手動再推一次，舊 sha 的 run 會變 `cancelled`，依 AC2 算紅。建待決項前先確認該 sha 仍是 upstream 的 HEAD，不是就當「已被較新的推送取代」。
- AC6 用 `gh pr merge --match-head-commit <sha>`，堵住檢查與合併之間 head 又變動的空窗。
- AC3 紅的時候 `dk-pending add` 自己就會發桌面通知，再發一則會重複；寫明只發一則。
- 人直接 `git push` 的情況仍沒有人看 CI。可讓不帶參數的 `dk-ship` 在 upstream 的 HEAD 沒有紀錄時提示跑 `dk-ship ci`。
- 全域約束的「填條數」沒說填什麼、填在哪。

## 測試
不適用：計畫審查，沒有程式改動，沒有跑測試。查證方式是唯讀讀 request、brief、process.md，以及 `dk-task-close`、`dk-pending`、auto／run／plan 篇、`ci.yml`、`tests/helpers.bash`。沒有連網，GitHub 端的行為（`reviewDecision` 為空、run 較晚出現）是依既有知識，未實測。

## 結論
要改 8 處
