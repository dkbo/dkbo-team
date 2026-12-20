# reviewer-p3 報告：計畫審查第三輪（複看採納 p2 後的整份 brief）：結案方式在關卡①決定

## 做了什麼
讀了 request.md、目前的 brief.md、process.md（p1、p2 的裁定與 ruling），也看了 p2 的 report，避免重提已經採納的意見。AC3 的九條判定都靠比對 process.md 的行格式，所以我拿它們對照寫入端的實際程式，全程只讀：`bin/dk-wave-close:110-217`（review-drift／tests 行）、`bin/dk-task-close` 全檔（前置、預檢、in-tree、退出碼、finish_note）、`bin/dk-task-new:14-42`（gate1 三道閘、錨定比對的寫法）、`bin/dk-leader:91-165`（`.repos` 的 base 欄、`DK_BASE`）、`lib/common.sh:147-171`、`skills/run/SKILL.md` 第 4、5、32、36 行、`templates/report.md`、`templates/brief.md`、`bin/dk-watch` 的 `notification show`。另外用 awk 掃了各任務 process.md 的 verdict 行，看每個審查對象最後一條 verdict 是什麼。沒有改任何檔。

## 需求覆蓋
- ✅ 開工前決定做完後要不要合併、要不要關 tab：AC1、AC2、AC8；關 tab 在 AC6。
- ✅ 自主裁定不擋合併，照舊列進報告讓人複核：AC3 末句、AC5 計數；report 範本既有的「自主裁定（待你複核）」段不動。
- ✅ 四種硬條件：整枝評議沒修掉的 Important（②⑨）、驗收項擱置（③）、測試沒全綠或審查後又改過（⑧④⑤）、合併衝突（⑦）。多加的 ①⑥ 已記 ruling，關卡①會請人確認。
- ✅ 退回時寫明原因：AC4 寫在 report 第 2 行，為什麼不是第 1 行已記 ruling。
- ✅ 報告最上面一行摘要（commit、自主裁定條數、遺留條數）：AC5。
- 本段沒有必改。

## 驗收標準可驗證性
AC1、AC2、AC4–AC10 都可以判定，沒有意見。AC2 的 13_leader 斷言做得到，p2 已經查證過（`dk_env_set` 逐鍵改寫）。問題集中在 AC3：

- ❌ **必改 1：⑧ 在多 repo 任務上，解除條件永遠不會成立。** brief 寫「（多 repo 的寫法同樣算）」，解除條件卻是「其後有 `wave-close <N> tests ok`」。多 repo 的通過行是逐 repo 組成的：`wave-close N tests api ok (<cmd>) web skipped (no change) K agents closed`（`bin/dk-wave-close:171,215`），裡面從來不會出現 `tests ok`。結果是：多 repo 任務只要有一波 wave-close 紅過一次（不帶 `--force` 會記 `wave-close N tests failed (api: cmd)`，`:177`），之後就算修好、重關也綠了，`--auto` 還是一律退回「波 N 測試沒全綠」。另外，多 repo 用 `--force` 關掉的紅波，記的是 `wave-close N tests api failed (cmd, forced) …`，開頭也不是 `tests failed`。
  可驗證的改寫：⑧ 改成「每一波取 process.md 最後一條 `^[^ ]+ wave-close <N> tests ` 行；這一行含 `failed` → 『波 <N> 測試沒全綠』」。單 repo 的 `tests failed (…)`、`tests failed (…, forced)`，多 repo 的 `<名> failed (…)` 都會中；紅了之後重關變綠，最後一條就沒有 failed。AC4 補一條多 repo 測試：先記 `tests failed (api: …)`、再記 `tests api ok (…)`，結果不退回。
- ❌ **必改 2：⑥ 的基準在多 repo 時是錯的。** `DK_BASE` 只記主 repo（第一列）的 base（`bin/dk-leader:146,163`），其他 repo 的 base 在 `.repos` 的第 4 欄（`dk-leader:129`、`lib/repos.sh:85-88` 的 `dk_repo_field … base`）。照字面「任一 repo 的主分支在 `DK_BASE` 之後」去比第二個 repo，拿的是另一個 repo 的 sha：在 `set -e` 底下可能直接讓腳本死掉，也可能被當成「有變動」而退回。兩種結果都測不出一個確定的預期。
  可驗證的改寫：「每個 repo 拿 `.repos` 第 4 欄的 base（主 repo 就是 `DK_BASE`），用 `git -C <root> diff --name-only <base> HEAD` 看變動；排除 `.dkbo/tasks/`、`.dkbo/decisions.md` 的規則只用在主 repo」。AC4 的 ⑥ 測試至少要有一條在第二個 repo 動手。
- ❌ **必改 3：AC3 沒有規定 process 行要錨定在第 2 欄比對，而 process.md 確實有自由文字行提到這些字樣。** 實例：`tasks/2026-09-19-watchtime/process.md` 有一行是 `更正: 23:46 那組 review task verdict／ruling「不修直接合併」…`。不錨定的話，② 取「最後一條 `review task verdict`」會拿到這一行；這一行沒有 `<別名>:` 段，結果是**前一條 `important 1` 被蓋掉、照常合併**。⑨ 也有同樣的洞：任何 `ruling:` 的理由裡寫到「review task verdict」，⑨ 就判成「有整枝評議」。這兩種失敗都是**誤合併**，不是多退回。`dk-task-new:20,25,31` 的 brief-review 已經是錨定比對（`^[^ ]+ brief-review (verdict|skipped:)`），而且註解還記了不錨定會出什麼事。
  可驗證的改寫：AC3 開頭加一句「②④⑤⑧⑨ 比對的 process 行一律錨定行首：`^[^ ]+ review <對象>( verdict| skipped:)`、`^[^ ]+ review-drift <N>:`、`^[^ ]+ wave-close <N> tests `，對象 `task` 寫成 `task(\([^)]*\))?`」。AC4 補一條測試：`ruling:` 的自由文字提到 `review task verdict`，結果仍判 ⑨。

## 檔案所有權
- 三位成員可改的檔互不重疊。每條 AC 要動的檔都有人擁有：退出碼註解和 `templates/report.md` 歸 backend-close；`templates/brief.md`、`13_leader` 歸 backend-brief；SKILL、README、CHANGELOG、`25_docs_policy` 歸 backend-docs。
- 必改 1–3 都只動 `dk-task-close` 和 `12_task_close.bats`，都在 backend-close 的欄位裡，所有權不用改。
- 獨佔資源全填 `—` 是合理的：純 bash 加假 herdr。
- 本段沒有必改。

## 波次切法
- 單波三人並行是合理的。`DK_FINISH` 的契約有擁有者，backend-close 的測試自己在夾具裡寫這個鍵；backend-docs 等兩則 `[DONE]` 都到了才跑全套，等待點有寫明。
- 「--auto 的對外行為」那一列已經寫了 exit 6、`【未達成】`、`DK_TAB_CLOSE_DELAY`，backend-docs 照抄不會走樣。
- 本段沒有必改。

## Minor
- **run SKILL 第 4 步沒有要求複看後重記 verdict。** 波審查是 Important → `[BUG]` → `[FIXED]` → 複看。SKILL 只規定第一次要裁定，沒寫複看完要再記一條 `review N verdict a: ok`。少了這一行，最後一條 verdict 還是 `important N`，② 就會退回。歷史上各任務每一波的最後一條 verdict 都不是 important，可見領導一直有重記，所以算 Minor。建議 AC7 在第 4 步「複看 waves/N.diff」之後加半句：「複看後記新的 verdict」。這跟 p2 在第 2 步補的「降級不修要記新的 ok verdict」是同一件事。
- **一波的 verdict 每一段都是 `skipped (...)` 時（reviewer 全部逾時），沒有任何一條擋得住。** ② 不算 skipped 的段，⑤ 只看 `review N skipped:` 行。這一波實際上沒人審過，卻會照常合併，方向是誤合併。SKILL 的 `DK_REVIEW_MIN` 補派規則應該能防住，但機械閘多一道比較穩：⑤ 可以加「或該波最後一條 verdict 的每一段第一個詞都是 `skipped`」。
- **AC6 的背景關 tab 行程要把 stdin、stdout、stderr 都導到 `/dev/null`。** 不導的話，呼叫端（領導的 Bash 工具，或測試裡的 `run`／`$(...)`）會一直等到這支行程結束才返回。建議在 AC6 寫明，測試設 `DK_TAB_CLOSE_DELAY` 為 2 秒左右，斷言 `dk-task-close` 在這段時間以內就返回。
- **AC9 的 `git revert -m 1 <sha>` 在多 repo 時只能退主 repo。** 摘要行的 sha 只取 `DK_PROJECT_ROOT` 的 HEAD，README 要補一句：多 repo 要在每個 repo 各 revert 一次自己的 merge commit（commit 訊息是 `task <short>: …`）。
- ⑤ 的「波次表該波第一列的審查欄」：修復波是領導事後補進波次表的（SKILL 第 36 行）。要是忘了補那一列，⑤ 會找不到審查欄。建議寫明找不到該波的列時，當作不是 `skip:`，結果是退回、方向安全，並補一條測試。

## 測試
不適用：這是計畫審查，不跑測試、不改程式。查證只用了唯讀指令：
- `sed -n`、`grep -n` 讀 `bin/dk-task-close`、`bin/dk-wave-close`、`bin/dk-task-new`、`bin/dk-leader`、`lib/common.sh`、`skills/run/SKILL.md`、`templates/report.md`、`templates/brief.md`、`bin/dk-watch`。
- `grep -rhoE` 統計歷史 process.md 的 `wave-close N tests …` 寫法（多 repo 的寫法在歷史資料裡沒有出現過，結論是從 `dk-wave-close:171,215` 的程式推出來的）。
- 用 awk 取每個任務、每個審查對象的最後一條 verdict，篩出 `important [1-9]` 的：只出現在 `task` 對象上，波審查一條都沒有。
- `git show --stat 30df031`：確認 BACKLOG 在 `.dkbo/tasks/BACKLOG.md`，落在 ⑥ 的排除範圍內，執行領導記 BACKLOG 不會觸發 ⑥。

## 自我審查
- 三條必改都有程式行號或歷史 process 行當證據：必改 1 是 `dk-wave-close:171,177,215`，必改 2 是 `dk-leader:129,146,163`，必改 3 是 watchtime 的 `更正:` 行和 `dk-task-new:20-31` 的錨定前例。
- 必改 1、2 只影響多 repo 任務，方向是多退回或腳本死掉；必改 3 的方向是**誤合併**，是這三條裡最該先改的。
- 已經排除、沒有列進來的：⑥ 會不會被執行領導自己 commit 的記憶或 BACKLOG 觸發（不會，都在 `.dkbo/tasks/`）；13_leader 的 `DK_FINISH` 會不會被洗掉（p2 已查證不會）；`herdr notification show` 是不是既有用法（`dk-watch:189` 已經在用）。
- p1、p2 的必改都已經落地，沒有重提。

## 疑慮
必改 1、2 只影響多 repo。如果領導想把多 repo 排除在 `--auto` 之外，比照 in-tree 的寫法「多 repo 任務一律退回」，也算可以驗證的替代方案，但這樣要在關卡①讓人知道。

## 結論
要改 3 處
