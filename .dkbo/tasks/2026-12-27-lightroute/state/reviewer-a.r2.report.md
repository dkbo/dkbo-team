# lightroute-reviewer-a 報告（波 1，第 2 輪複看）
審的是重打的 `waves/1.diff` 與 `waves/1.r2-delta.diff`。測完時工作樹與這份差異包只差 `changes/2026-12-27-lightroute.md`（測試數改成 +88，跟 61 的 42 條、62 的 24 條對得上）。

## 規格合規
20 條全部 ✅。上一輪唯一的 ❌（AC1b）已修好；其餘 19 條這輪只看有沒有被修正弄壞，沒有發現。

### 上一輪的意見
- ✅ Important 1（多 repo 吃到本機的測試指令）：`lib/common.sh:206`。用上一輪同一條重現再跑，`dk-chore --light --repo shared` 現在 exit 1、沒有開 worktree。62 有三條新測試守著。
- ✅ Minor 1：usage 有 `[--stopped]`（`dk-chore-close:14`）。
- ✅ Minor 2：`.dkbo/README.md:263` 與 `dk-chore-close:5` 都改成「不自動合併」。
- ✅ Minor 3：brain 篇不再說「完整測試」。
- ✅ Minor 4：過時註解已改。
- ✅ Minor 5：記錄檔不見時照名字問 herdr 再關審查員的 pane，找不到就提醒；測試 61「M3」。只在假 herdr 上驗過。

### 修正有沒有弄出新問題
- `dk_settings --project-tests` 的時機與影響面：只有 `dk-chore:68`（在子殼裡）與 `dk-chore-close:232` 會帶這個旗標。清除在載入 `settings.env` 之前，專案那份會重新載回來；`DK_SETUP_CMD_*` 不受影響。`dk-wave-close`、`dk-task-close` 不帶旗標，行為沒變。
- 不帶 `--light` 的雜務：單 repo 沒變，`11_chore.bats` 沒改而且全綠。有變的兩處：
  - 多 repo 且測試指令只寫在本機檔的，見 Minor 1。
  - 沒有執行記錄的舊雜務，遇到 INDEX 有找不到記錄的輕量雜務時只能 `--abandon`。light 的報告已寫明，方向是多擋。
- 鎖、記錄改寫、`wmix`／`rmix`、`.since`：讀過，沒有找到會放行沒審過的 commit 的路。查不出時都是多叫人停一次。
- 文件與實作：README、SUBAGENTS、brain、usage 對得上，例外是 Minor 1 的升級說明。

## Important
無。

## Minor
1. `changes/2026-12-27-lightroute.md` 的 `fix(chore)` 與升級條目 — 沒說清楚修正後會怎樣：多 repo 專案若只把 `DK_TEST_CMD_<名>` 寫在 `settings.local.env`，`--code --repo` 雜務收尾會變成**不測就合併**，只在 stderr 印一行「是空的，沒有測試就合併」。
   - 實測：本機檔寫 `DK_TEST_CMD_shared="false"`，收尾 exit 0、已合併。照修正前的程式會跑那一條，紅了就 exit 7。
   - 「沒設就警告後合併」是 `.dkbo/README.md:268` 原本就寫的規矩，所以不算錯。但 15:36 的裁定寫的代價是「要寫進專案設定」，沒提到不改的話會不測就合併，請領導知道這點。
   - 建議升級條目加一句：這類專案要先把測試指令搬到 `settings.env`。

## 測試
在 `/tmp` 的副本跑，副本由差異包重建，沒有動共用 worktree。
- 27 個檔：04、08、11、24、33、37、42、49、52、61、62 與 25_docs 全部。513 條 ok（含 9 條 skip），0 紅。
- 另用自己寫的兩條 bats 做上面的兩個重現。
- 沒跑整套。07、10、20、28 等這輪沒跑；`dk-spawn` 的改動只由 62 涵蓋到。
- 暫存副本留在 `/tmp/rva.*`、`/tmp/rva2.*`，沒有刪。
