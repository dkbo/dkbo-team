# cidedupe-reviewer-a 報告（波 1，逐條核對驗收）

## 第二次複看（2026-12-26T13:22 重打包的 waves/1.diff）
結論：**Important 0 條，Minor 0 條新增**。上次複看的新 Minor 已修好，做法與 process.md「修法細節」一致。只看這次的改動，其餘結論沿用下一段。

- ✅ 失敗紀錄看不出是哪個 repo 就照跑：tools/ci-dedupe:71-72 先篩出 ci.yml 的 `push`／`workflow_dispatch`，再檢查 `head_repository.full_name` 是字串，不是就當查詢失敗。57 的反例把兩種事件各配四種缺法（null、沒有欄位、空物件、名稱是 null）。
- ✅ PR 的失敗紀錄是 null（fork 刪掉了）不影響：在檢查之前就濾掉，57 有正例，結果是 skip。
- ✅ 沒有新問題：`ours` 拆出 `branch_run` 後條件不變（:41-42），成功紀錄與「正在跑」的查詢行為相同；成功那筆缺這個欄位仍是不算證據、照跑。查詢次數上限沒變。
- ✅ 小檔 `+24` 核對過（57 有 21 條，54 加 3 條）。

測試（/tmp 的獨立 clone，9 個檔與 worktree 逐位元組相同）：
- 測試閘同一組 26 個檔、-P4、shellcheck 在 PATH：全部 exit 0，328 條 ok、0 條 not ok，9 條 skip 都是「小檔已在出版時合成」。
- `shellcheck tools/ci-dedupe`：零警告。不該動的檔（publish.yml、prepare-release.yml、`tests/run.sh`、`tests/helpers.bash`、`tests/stub/`、`.dkbo/`、CHANGELOG.md）仍是零差異。
- 改壞檢查 2 種，都只有對應的那條新測試變紅：拿掉 repo 檢查 → 反例紅；不先濾掉 PR → 正例紅。
- 沒跑：整套 `tests/run.sh`、真的 GitHub API。GitHub 上真的跳過仍未驗證。

## 複看（2026-12-26T13:16 重打包的 waves/1.diff）
結論：**Important 0 條**。上一輪的 Important 1 與 Minor 1–3 都修好；新規則「證據作廢」符合 brief，只有 1 條新 Minor。這一段取代下面第一輪的結論，第一輪的行號是舊版的。

上一輪的意見：
- ✅ Important 1：README.md:203 改成「其中只有 `master` 與到 `master` 的 PR…不重跑」，與 README.en.md:203 同義。AC10 改判 ✅。兩份 README 仍各只改 2 行。
- ✅ Minor 1：tools/ci-dedupe:25 改用「不跳過：」，57 的 `full` 跟著改，沒有放寬。
- ✅ Minor 2：小檔寫了 PR 在分支那次正在跑時也會跳過。
- ✅ Minor 3：it.report.md 的對照表補上 37 的 `run_ci_test_step`。

新規則與有改字的驗收標準：
- ✅ 名詞段「證據作廢」：同 tree、本倉、ci.yml、`push`／`workflow_dispatch` 的失敗在 tools/ci-dedupe:66-71 取最新一筆；:74 要證據嚴格比它新才算，所以一樣新也作廢；用的是 `run_started_at`（:44）。
- ✅ AC2 反例 57:99（一樣新、較新、重跑後才紅，master 與 PR 都有）、57:121（查詢壞掉、缺時間或欄位）；正例 57:112（較舊的失敗）、57:108-110（失敗之後又綠）。
- ✅ AC8 上限仍是 6 次 × 15 秒 = 90。失敗查詢佔 1 次，所以 master 最多看 4 筆候選、PR 3 筆，超過就照跑。
- ✅ AC9 作廢時的理由附那次失敗的連結（tools/ci-dedupe:75），57:99 有驗。
- ✅ AC11 changes/README.md:39 是「推送到 `master`」，手動執行那列註明含 `master`，:43 說明作廢規則，與其他敘述沒有矛盾。小檔 `+22` 核對過（57 有 19 條，54 加 3 條）。
- ✅ 其餘 AC 沒有退步；publish.yml、prepare-release.yml、`tests/run.sh`、`tests/helpers.bash`、`tests/stub/`、`.dkbo/`、CHANGELOG.md 仍是零差異。

新的 Minor：
1. tools/ci-dedupe:70：失敗那筆缺 `path`、`event`、`tree_id` 或時間都會照跑，但缺 `head_repository` 時被當成別的 repo 而略過，結果是 skip（用假回應重現過 null、缺欄位、空物件三種）。brief 寫的是看不懂就照跑。本倉的 push 與手動執行正常都有這個欄位，實際碰到的機會很小，可以留著；要修就在 :70 的型別檢查加上 `.head_repository.full_name`，並在 57:128 加一條反例。

複看的測試（/tmp 的獨立 clone，9 個檔與 worktree 逐位元組相同）：
- 測試閘同一組 26 個檔、-P4、shellcheck 在 PATH：全部 exit 0，326 條 ok、0 條 not ok，9 條 skip 都是「小檔已在出版時合成」。
- `shellcheck tools/ci-dedupe`：零警告。
- 改壞檢查 8 種，每種都有測試變紅：不看失敗時間、取最舊的失敗、不比 repo／事件／workflow、不比 tree、一樣新不作廢、改用 `created_at`、不套用作廢、上限改成 7 次。
- 沒跑：整套 `tests/run.sh`、真的 GitHub API。GitHub 上真的跳過仍未驗證。

---
# 第一輪（13:07 的差異包）
審的是 waves/1.diff（base bbdb447）；套到 /tmp 的 clone 後，9 個檔與 worktree 逐位元組相同。

## 規格合規
- ✅ AC1 `tools/ci-dedupe:81`、`:52-73`；ci.yml:48-55 只擋步驟，job 層沒有 `if`，publish 的 `if`／`needs` 沒動（ci.yml:107-108）。測試：57:67、57:71、54:30、54:69。
- ✅ AC2 run 的條件在 `tools/ci-dedupe:38`、`:58`，分片與記號在 `:66-69`。反例：57:76、57:81、57:89；證據排在後面的正例：57:71。
- ✅ AC3 `tools/ci-dedupe:28-35`、`:44`、`:55`、`:63`；ci.yml:50 要 outcome 是 success 且輸出等於 skip 才跳過。測試：57:97（含 runs 有、jobs 失敗）、57:112、57:123、54:47。
- ✅ AC4 tree 相等 `tools/ci-dedupe:87-88`；同 sha、同分支、五種 status `:46-48`；有效證據 `:90`。測試：57:143（五種 status、release 與 hotfix）、57:153（release 與 hotfix）。
- ✅ AC5 `tools/ci-dedupe:83-88`。測試：57:159、57:169、57:176；到 beta 的 PR 不查詢 57:176，仍帶 BASE 跑精簡版 54:30。
- ✅ AC6 `tools/ci-dedupe:80-92` 沒列到的觸發都是 full。測試：57:183 斷言呼叫 gh 0 次；prepare-release 那一行 54:69。
- ✅ AC7 記號條件 ci.yml:62-64。測試：54:61；名稱逐字比對 57:192。
- ✅ AC8 ci.yml:25、33、34；`tools/ci-dedupe:18-19` 是 15 秒 × 6 次 = 90，加上 `-k 1` 最壞 96 秒。測試：54:47、54:69、57:123、57:134。
- ✅ AC9 `tools/ci-dedupe:24-25`。測試：57 的 `skips`／`full` 每次都驗理由，`skips` 另驗 `::notice::` 與連結。
- ❌ AC10 只差「中英同義」：見 Important 1。其餘都符合：ci.yml:72 與 37 的清單有新腳本、shellcheck 零警告、37 沒被 skip、兩份 README 各只改 2 行、假回應用 0.23.0 的欄位形狀。
- ✅ AC11 changes/README.md:31、33-44 寫到誰跑、何時跳過、分支沒跑完就合併會重跑、hotfix 與 release 各跑一次、合併前要看分支那次也綠；與既有敘述沒有矛盾。小檔有 `- fix(ci):` 與 `- 測試：+19`，條數核對過（57 有 16 條，54 從 10 到 13 條）。
- ✅ AC12 測試閘我自己重跑：exit 0，見「測試」。
- ✅ AC13 beta 兩種事件不查詢 57:183；整套步驟排除 beta 54:30，所以記號步驟也不成立；publish.yml、prepare-release.yml 零差異。

全域約束：
- ✅ `tests/run.sh`、`tests/helpers.bash`、`tests/stub/`、`.dkbo/`、`CHANGELOG.md` 零差異，沒有越界改檔，分片方式沒變。
- ✅ 既有測試沒刪。54 的 `if` 由 1 個改成 2 個，另加 job 層 0 個；37 的步驟抽取限定在 `id: bats`，另要求整個 job 只有一處跑 `tests/run.sh`。都沒有放寬。
- ✅ `run:` 沒有直接插入外部字串；新增內容沒有 email、session 連結。
- 未驗證：GitHub 上真的跳過，要等下次發正式版。dev 的報告也這樣標。

共用契約：brief 的表是空的，沒有要核對的。

## Important
1. README.md:203 中文與英文不同義（AC10 要求中英同義）。
   - 中文把「同一份內容已在分支上整套通過…就不重跑」接在 `release/*`、`hotfix/*`、`master`、PR、`v*` tag 整串後面，讀起來是每一種都會跳過。
   - 實際只有 `master` 與到 `master` 的 PR 會跳過；README.en.md:203 寫對了，changes/README.md:37、40 也寫分支與 tag「一定跑」。
   - 建議改成「其中 `master` 與到 `master` 的 PR，同一份內容已在分支上整套通過（PR 則是分支那次正在跑也算）就不重跑」。
   - 只影響文件，不影響 CI 行為。

## Minor
累積的 Minor：切片沒有列出，無需判定。
1. tools/ci-dedupe:24、83、92：beta 的 push、開發分支的 push、到 beta 的 PR，log 也印「照跑整套：…」，但下一步其實不跑或只跑精簡版。後面有「要跑什麼看下一步」補充，仍容易看錯；可改成「不跳過：…」，57 的 `full` 要跟著改。
2. changes/2026-12-26-cidedupe.md:1：只寫「查得到紀錄就跳過」，沒提 PR 在分支那次正在跑時也會跳過。
3. state/it.report.md 的新舊對照表漏一項：37 的 `run_ci_test_step` 改從 `ci_bats_step` 取 `shell:`，並多一條 `grep tests/run.sh`。改動本身更嚴，只是沒列。

## 測試
都在 /tmp 的獨立 clone 跑，沒有動共用 worktree。
- 測試閘（brief 那條的同一組檔與 -P4，shellcheck 在 PATH）：exit 0，323 條 ok、0 條 not ok，9 條 skip 都是「小檔已在出版時合成」。
- `shellcheck tools/ci-dedupe`：零警告。
- 改壞檢查 12 種，每種都有測試變紅。腳本 6 種：拿掉 hotfix、四份改成任一份、允許少一份、不看 job 結果、不比 run 的 tree、不比 PR 的 tree。ci.yml 6 種：記號不排除精簡版、記號不看整套結果、跳過條件改寫、拿掉 continue-on-error、加 job 層 `if`、改記號名稱。
- 沒跑：整套 `tests/run.sh`；也沒有呼叫真的 GitHub API。
