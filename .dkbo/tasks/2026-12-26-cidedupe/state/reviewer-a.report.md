# cidedupe-reviewer-a 報告（波 1，逐條核對驗收）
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
