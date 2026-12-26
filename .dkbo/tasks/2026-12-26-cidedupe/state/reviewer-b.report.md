# cidedupe-reviewer-b 報告（波 1，專找漏洞）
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
