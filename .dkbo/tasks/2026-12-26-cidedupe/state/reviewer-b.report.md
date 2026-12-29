# cidedupe-reviewer-b 報告（波 1，專找漏洞）
## 複看（13:16 重打包的差異包）
**結論：Minor 2、3 都修好了；Important 0 條，新的 Minor 1 條，不修也可以合。**

- Minor 1（PR 可能先綠）：裁定不修，`running` 沒動。
- Minor 2（舊的成功仍算數）：✅ 修好。`tools/ci-dedupe:65-75` 多查一次失敗紀錄，同 tree 有一樣新或更新的失敗就照跑。上次重現的「先綠後紅」現在 master 與 PR 都輸出 full；「先紅後綠」仍會跳過。
- Minor 3（說明重疊）：✅ 修好。`changes/README.md:39-40` 改成「推送到 `master`」，手動那列註明含 `master`。

「證據作廢」規則逐項看：
- AC2：反例與正例都有（57 第 6–8 條）。比的是 `run_started_at`，重跑後才紅的也抓得到。失敗查詢壞掉、時間或欄位缺漏都照跑。
- AC8：失敗查詢算在 6 次上限內，最壞仍是 90 秒。代價是可檢查的候選少一筆（master 4 筆、PR 3 筆），不夠時照跑。
- AC9：理由改成「不跳過：」，作廢時附那次失敗的連結。
- AC10：中文 README 已寫明只有 `master` 與到 `master` 的 PR 會跳過，與英文同義。
- AC11：作廢規則、PR 在分支那次正在跑時會跳過，都寫進說明或小檔；小檔的 +22 與實際（57 有 19 條、54 加 3 條）相符。

新的 Minor：
1. `tools/ci-dedupe:66`：只認 `failure`。較新的一次若結論是 `timed_out`，不會讓舊證據作廢，仍會跳過。這符合 brief 的字面定義，而且要有人對同一份內容再跑一次、又剛好逾時才會遇到。可以留著。

只會多跑、不會誤放的情況（不用改）：
- shellcheck 或 publish 失敗也會讓整次 run 變成 failure，同樣讓證據作廢。
- 最近 100 筆失敗裡，只要有一筆本倉的 run 缺 `head_commit`，就一律照跑，直到它排出 100 筆之外。

複看的測試（都在 /tmp 複本，內容由差異包套到 bbdb447 產生，9 個檔與 worktree 逐位元相同）：
- 57：19 條、54：13 條、37：8 條、42：24 條，全綠，沒有 skip。
- 改壞檢查 4 種都有測試變紅：一樣新不作廢、改比 `created_at`、不取最新的失敗、不看失敗的 tree。
- `publish.yml`、`prepare-release.yml`、`tests/run.sh`、`tests/helpers.bash`、`tests/stub/`、`.dkbo/`、`CHANGELOG.md` 對 bbdb447 零差異。
- 沒跑：測試閘整條、整套、真的 GitHub API。GitHub Actions 上真的跳過仍**未驗證**。

以下是第一次審查的原文，行號對應舊的差異包。

## 規格合規
由另一位核對。

## Important
無。沒找到「沒跑過整套卻讓 master 跳過並發布」的路，也沒找到判斷步驟壞掉會讓 job 紅或讓 publish 被 skip 的路。

## Minor
累積的 Minor：切片沒有列任何一條，不用判。

1. `tools/ci-dedupe:46-49`：PR 只看分支那次「還在跑」，不看它是不是已經有分片紅了。
   - 觸發：分支那次第 1 份已紅，其他份還在跑（`fail-fast: false`，這段可能有好幾分鐘），這時開 PR。同一個 commit 有一次已紅、另一次還在跑也一樣。
   - 後果：PR 跳過並變綠，分支那次之後紅了也不會回頭改。四份各自判斷，所以也可能第 1 份跳過、其他份照跑，PR 一樣全綠。
   - 不列 Important：brief 明文允許這個例外；master 仍要有效證據，會照跑整套擋住發布。但紅的內容可能已經進了 master，合併的人一定要看分支那次。`changes/README.md:42` 有寫。
2. `tools/ci-dedupe:57-58`：只要有一次成功就算，不管同一個 tree 後來有沒有紅過。
   - 觸發：同一個 commit 分別手動執行兩次，第一次綠、第二次紅（測試不穩，或 `tests/run.sh` 抓的 bats-core 最新版變了），然後合併。
   - 後果：master 用第一次的證據跳過並發布；以前 master 會自己再跑一次。符合 brief 的「有效證據」定義，要不要收緊由領導決定。
   - 在原本那次按 Re-run 沒有這個問題：run 的結論會被新的一次蓋掉。
3. `changes/README.md:39-40`：`master` 那列寫「已通過就跳過」，下一列寫「對分支手動執行一定跑」，手動對 `master` 執行兩列都符合。實際是一定跑（`tools/ci-dedupe:81` 只認 push）。建議 39 行改成「推送到 `master`」。

## 測試
### 紅
不適用: 審查不寫測試。改壞檢查在 /tmp 複本做，6 種裡 4 種有測試變紅：記號條件改成 `always()`、拿掉「每份分片都要在」、不看 job 結果、改掉 dedupe 的 id。
沒變紅的 2 種不會造成誤放：jobs 查詢改成 `filter=all`（只會多看到舊的紅）；test job 加 job 層 `continue-on-error`（腳本另外查每個 job 的結果）。
### 綠
```
$ tests/run.sh tests/unit/57_ci_dedupe.bats   # /tmp 複本，下同
ok 1 … ok 16
$ tests/run.sh tests/unit/54_shard.bats
ok 1 … ok 13
$ tests/run.sh tests/unit/37_shellcheck.bats
ok 1 … ok 8（shellcheck 在 PATH，沒有 skip）
```
- 沒跑：測試閘整條、整套 `tests/run.sh`、真的 GitHub API。
- 差異包套到 bbdb447 後，9 個檔與目前 worktree 逐位元相同。
- 假 gh 探測：同名 job 一好一壞、候選資料壞掉、兩份 JSON 接在一起，都照跑；100 筆約 2 MB 的回應正常處理。上面第 1、2 條的情境都實際重現（輸出 skip）。
- ci.yml 的兩個 `if` 展開 12 種觸發 × 6 種判斷結果：只有「步驟成功且輸出 skip」會讓該跑的跳過；beta 與開發分支的 push 照舊不跑；到 beta 的 PR 沒有記號。這是用 Python 模擬，不是 GitHub 的運算器。

## 自我審查
看過、沒問題的：
- 偽造證據：tree 相同代表 ci.yml 與腳本也相同，在別的分支改 workflow 做不出同 tree 的假證據；fork 的 run 被 `head_repository` 擋掉。
- 注入：分支名只從環境變數拿來比對，不進 `run:`、網址或 log；`HEAD_SHA` 進網址前驗過 40 位十六進位。
- 權限：`actions: read` 只能讀，只加在 test job。
- 做到一半失敗：答案最後才寫，中途死掉就沒有輸出，下一步照跑。
- 同時跑：分支那次剛結束、還查不到，或正在重跑，master 都照跑。

違規一件：我在共用 worktree 跑了 `git add -N changes/2026-12-26-cidedupe.md` 和 `git reset -q`，reviewer 不該跑。當時沒有任何 staged 的東西，前後 `git status` 相同，檔案內容與差異包一致，沒有殘留。

## 疑慮
- GitHub 上真的跳過仍是**未驗證**，要等下次發正式版。
