# boss-reviewer-a 報告（波 1，單波＝整枝評議）
# 第 2 輪結論：還剩 0 條 Important，可以合併
審的是重打包後的 `waves/1.diff`，本段行號以它為準；審查期間工作樹沒有變動。第 1 輪全文留在後面，行號以 `waves/1.r1.diff` 為準。

## 規格合規（第 2 輪）
以更新後的 brief 為準：
- ✅ AC3：第 1 輪的 ❌ 已修好（Important 2）。
- ✅ AC6：第 1 輪的 ❌ 已修好（Important 1）。
- ✅ AC1、AC2：新增的 pane 環境變數判斷與 `CLAUDE_PROJECT_DIR` 條文，都與實作一致。
- ✅ 其餘 AC4、AC5、AC7–AC11：沒有退步。
- ✅ AC12：shellcheck 零警告、沒有 skip。完整測試我沒有跑，等結波；結案 report.md 還沒寫，不在本次範圍。

## Important（第 2 輪）
無。第 1 輪三條的複驗：

| 條 | 結果 | 怎麼驗 |
|---|---|---|
| 1 停住的題占名額 | 已修好 | 照原步驟讓佇列真的判逾時：領導還在 → blog 的題不派，`status` 寫明原因；領導不在 → 下一輪就派。查詢失敗、`remove` 之後、人自己起的任務由新測試涵蓋，都通過 |
| 2 `boss.json` 超過 128KB | 已修好 | 400 張單、檔案 401,742 bytes：`status`、`status --json`、`pending`、`order`、`--tick` 都 exit 0。產品的 `dk-status` 清單超過 128KB 也有測試並通過 |
| 3 重用沒有環境變數的舊 pane | 已修好 | 沒有就開新 tab、有就重用、查不到照舊重用、活著但沒有會提醒，四條都通過。真 herdr 唯讀核對：`process-info` 有 `shell_pid`，那個 shell 的環境看得到開 pane 時帶的 `DK_*` |

修復有沒有帶出新問題：
- 領導不在的判斷偏保守，查不清楚就照占，不會多派。真 herdr 查不存在的名字確實回 `agent_not_found`。
- 領導離開後又回來，會暫時顯示 2/1。這是裁定接受的「每輪重查」，不是錯。
- 其他把 JSON 當命令列參數的地方都看過，剩下的不會隨累積的單與題變大。
- 換來源：舊的沒退出時重跑 `start` 或 `resume` 都 exit 1，停止旗標保留，測試通過。
- README、boss 篇、小檔的測試條數（+88）與實作一致。

## Minor（第 2 輪）
裁定不修的 3、5、6、7 不重報；第 1 輪的 1、2、4 已修好。新增一條，不擋合併：
1. 同一份 dkbo 就地更新後，舊版排程器可能留下（`.dkbo/bin/dk-boss:388`、`.dkbo/README.md:72`）。README 教人 `stop` 再 `resume`；`stop` 若印「做完手上這一輪就退出」就馬上 `resume`，停止旗標會被刪掉，舊行程繼續跑。已實測：前後是同一個 pid，還印「已在跑」。原本就有，不是這次修復帶出來的。README 補一句「等 `status` 顯示沒在跑再 `resume`」即可。

## 測試（第 2 輪）
都在 scratchpad 的複本跑，沒有動共用 worktree。
- `50_boss` 50 條、`51_boss_seat` 18 條、`25_docs_boss` 14 條、`37_shellcheck` 8 條：全過，0 skip。
- 另寫 5 個探測情境，結果寫在上面。
- 沒做：完整測試、真 herdr 上起 BOSS 或重啟 herdr、bash 3.2、macOS、uutils／mawk。
- 仍是推論：herdr 還原的 pane 會保留 id、遺失環境變數。第一次重啟 herdr 後要看一眼。

---
# 第 1 輪（存查）
審的是 `waves/1.diff` 那一刻的快照，行號都以它為準。第一次交件前工作樹沒有變動；補判期間 `dk-boss`、`.dkbo/README.md`、boss 篇、`50_boss`、`25_docs_boss` 又有改動，不在本報告範圍，等重打差異包再複看。

### 規格合規
- ✅ AC1 座位、`start`／`stop`／`resume`、來源記錄都符合。換來源時有一個邊角，見 Minor 1。
- ✅ AC2 三種事件都補身分、notes、看板，合計 ≤9000；不送「接著做」；門檻 150000。任務領導那條路只多一個 `DK_BOSS=1` 才進的分岔。cwd 的差異可接受（見補判 S2）；herdr 重啟後補不回來，見 Important 3。
- ❌ AC3 平常符合，也確實不寫產品的檔（含 herdr 查 tab 失敗時，已實測）。但 `boss.json` 超過 128KB 後 `status` 整支失敗，見 Important 2。
- ✅ AC4 整批驗證、最後一個 `-` 切開、`granted` 等空位、先占名額再送、`--grant-min` 都符合。
- ✅ AC5 `go` 只涵蓋當下的題；送之前查沒涵蓋的項目；派到一半死掉不重派。
- ❌ AC6 「某題 `stopped` → 其他產品照派」與「`remove` 後解除」，在已交棒後才停住（逾時、領導不見）時不成立，見 Important 1。退回類的停住符合。
- ✅ AC7 三種事件、只送一次、同輪併一則、送不到留著。一個少見的重複叫醒見 Minor 3。
- ✅ AC8 端到端測試逐項對得上 brief。
- ✅ AC9 只 commit `settings.env`、原值先落檔、未 commit 的改動擋下。`granted` 的題見 Minor 2。
- ✅ AC10 白名單、逐字、退出碼照傳。
- ✅ AC11 必要字樣、行數上限、小檔都在。boss 篇第 32 行在 Important 1 的情境下會誤導，修法一起處理。
- ✅ AC12 三份 report 都有取紅；全綠是 backend-docs 報的 1636 條，我沒有重跑完整測試。結案 report.md 還沒寫，不在本次範圍。
- ✅ 全域約束：沒有越界改檔、沒有動 `VERSION`／`CHANGELOG.md`；沒查到 bash 4 語法、`tee`、管線接 `grep -q`；新增內容沒有本機路徑或帳號。

### Important
1. **已交棒的題逾時或領導不見而停住，會讓全部產品都不再派工，`remove` 也解不開**（`.dkbo/bin/dk-boss:109`、`:295`）。
   - 實測：shop 的題 `handoff run-leader` 後逾時 → `stopped`；blog 的題一直 `queued`。`dk-boss remove` 之後再跑一輪仍是 `queued`，`status` 顯示「在跑的任務 1/1：shop/one」。
   - 原因：`busy_tasks` 看 process，有 `handoff` 又沒結案就算在跑，不管 BOSS 自己已把它標成 `stopped`。
   - 這是 brief 自己的矛盾：「名詞」段把已交棒未結案的都算在跑，AC6 又要求其他產品照派。程式照了前者，**要領導裁定**。
   - 選項 A：BOSS 標成 `stopped` 的題不占名額。符合 AC6；代價是逾時但領導還活著時，可能短暫兩題並跑。
   - 選項 B：維持占名額，但停住的原因、`remove` 的輸出與 boss 篇都要寫明「還占著名額，要到該產品結案或放棄」。
   - 我建議 A 只用在「領導不見」，逾時用 B。
   - 現在的文件不夠：`.dkbo/skills/boss/SKILL.md:32` 說 `remove` 就解除；`.dkbo/README.md:285` 只提到領導不見。
   - 測試沒抓到，因為 `tests/unit/50_boss.bats:256` 的停住用 `auto-declined`，而且沒有先 `handoff`。
2. **`boss.json` 超過 128KB 後 `dk-boss status` 永遠失敗**（`.dkbo/bin/dk-boss:484`）。
   - `--argjson db "$(db)"` 把整個狀態檔當成一個命令列參數，Linux 單一參數上限是 128KB；單與題從不清掉。
   - 實測：400 張單各一題、檔案 158,853 bytes → `jq: Argument list too long`，exit 126，沒有任何輸出。`pending` 與 `order` 仍正常。
   - 換算約 330 題會碰到。之後 BOSS 看不到進度，`/clear` 後的看板也補不回來。
   - 修法：改用 `--slurpfile` 或從 stdin 餵，並補一條大檔測試。

3. **herdr 重啟後照 README 的做法重開 BOSS，會開在沒有環境變數的舊 pane，清對話補不回進度**（`.dkbo/lib/boss-seat.sh:108`、`.dkbo/README.md:90`）。
   - README 叫人「關掉它再 `dk-boss start`」。若只關 claude、沒關 tab，`boss__reusable` 只比對記錄檔、tab、pane 與 cwd，就在同一個 pane 重起。已用假 herdr 實測會重用。
   - 本倉 `.dkbo/README.md:281` 記載 herdr 還原的 pane 沒有 `DK_*`。所以新的 claude 沒有 `DK_BOSS`、`DK_WS`、`DK_ROOT`：hook 指令 `"$DK_ROOT"/hooks/dk-session` 找不到檔，boss 篇 ⓪ 也會判它不是 BOSS。
   - **沒有驗證的前提**：還原後 pane id 不變、環境變數遺失，是依本倉既有記載推論，沒有在真 herdr 上重啟過。
   - 最小修法：README 改成「關掉那個 tab」。較穩的修法：重用前查 pane 的 shell 有沒有 `DK_BOSS`（`dk-resume` 的 `stale_panes` 有現成作法），沒有就開新 tab。

### Minor
累積的 Minor：無（本任務第一波）。下面都不擋合併，建議順手修 1。
1. 換 dkbo 來源時舊排程器可能留下（`.dkbo/bin/dk-boss:435`、`:353`）。舊排程器一輪超過 10 秒 → `start` exit 1，叫人「稍後再跑一次」；馬上再跑，`start_sched` 刪掉停止旗標、認舊的為「已在跑」。實測結果：`source` 是新路徑，跑的仍是舊路徑那支。舊排程器已退出才重跑就沒事。
2. `unenroll` 之後，已 `granted` 的題有空位仍會轉出（`.dkbo/bin/dk-boss:296`，已實測）。人確實說過放行，但與「停止派工」有出入；至少在 `unenroll` 的輸出列出來。
3. 停在關卡①而產品當下沒建成待決項時，先以題號叫醒一次，補建後又以待決編號叫醒一次（`.dkbo/bin/dk-boss:245`，已實測）。
4. 沒有 `flock` 的機器（例如 macOS 預設）完全不上鎖（`.dkbo/bin/dk-boss:143`），指令與排程器同時改 `boss.json` 會互相蓋掉。這是讀碼推論，沒有實測；與既有腳本的軟依賴一致，但註解寫「拿不到就不做」，README 也沒提。
5. `dk-boss run <產品> dk-resume <任務>` 會寫產品的檔（`.dkbo/bin/dk-boss:745`），實測結果見補判 B2。brief 明列放行，目前只靠文件提醒。
6. 產品的舊任務一多，`/clear` 後的看板幾乎都來不及（1.5 秒）。實測單一產品 5 個舊任務 0.43 秒、25 個 2.03 秒。有退路（叫它自己跑 `status`），所以不擋。
7. 放行後 lead 寫過一行 process 才不見，`--grant-min` 抓不到，產品的佇列也不查 `held` 的領導，名額會一直占著（`.dkbo/bin/dk-boss:240`）。條件是 brief 定的；這條是讀碼推論。

### 三份報告逐條補判（領導 [TASK]）
#### backend-boss
| 條 | 判定 | 依據 |
|---|---|---|
| 自審 1 重複叫醒已修 | 可接受 | 對應測試在複本重跑通過 |
| 自審 2 文字只經 `jq --arg` 與引號 | 可接受 | 讀碼逐處看過，注入測試通過 |
| 自審 3 先記再動手 | 可接受 | 死在派工途中的測試通過；放行先占名額是讀碼確認 |
| 自審 4 沒在真 herdr 跑 | 可接受 | brief 已預期，changes 與 README 都寫明 |
| 疑慮 1 `status` 慢（B1） | Minor | 見 Minor 6；AC2 允許來不及 |
| 疑慮 2 `run dk-resume`（B2） | Minor | 實測：進行中的任務會寫 `.sessions/<pane>`；守望死了會重起並寫 `.task.env`、`process.md`。`DK_LEADER_PANE` 不變，領導的訊息不會改送 BOSS；`dk-ship` 不看綁定。已結案的任務與不帶任務名都不寫 |
| 疑慮 3 領導不見一直占名額（B3） | 人手動起的任務可接受；BOSS 派的題 **Important** | 就是 Important 1 |
| 疑慮 4 `--grant-min` 抓不到（B4） | Minor | 見 Minor 7 |
| 疑慮 5 停在確認時排程器沒起（B5） | 可接受 | 訊息與 README 都說按過再跑一次；接回的測試通過 |
#### backend-seat
| 條 | 判定 | 依據 |
|---|---|---|
| 自審 1 任務領導行為不變（S1） | 可接受 | 既有 22 條沒有刪改，重跑全過 |
| 自審 2 AC2 的 cwd 差異（S2） | 可接受，建議追認 | 實測 9 種組合。cwd 在 `shop`、起始資料夾是 `.boss/` 時認得，只看 cwd 會漏；從 `shop` 起的 session 不誤認；沒有 `DK_BOSS` 不誤認；symlink 認得。唯一認不得的是 cwd 在 `.boss/drafts` 而且沒有 `CLAUDE_PROJECT_DIR`，這時安靜不補 |
| 自審 3 `--add-dir` 只給 dkbo（S3） | 可接受 | 比給整個專案窄，草稿在 cwd 內 |
| 自審 4 別的 ws 的 `boss` 不誤送（S4） | 可接受 | 對應測試通過 |
| 疑慮 1 沒在真 herdr 起過 | 可接受 | 同上，列入第一次實跑 |
| 疑慮 2 信任畫面靠 herdr 判 blocked | 可接受，第一次實跑必看 | 假 herdr 的 blocked 路徑通過；真畫面沒有驗證 |
| 疑慮 3 herdr 還原的 claude | **Important** | 見 Important 3：不只缺 `--settings`，重開也可能修不好 |
#### backend-docs
| 條 | 判定 | 依據 |
|---|---|---|
| 自審 1 沒有本機路徑或帳號 | 可接受 | 自己掃過新檔與差異 |
| 自審 2 沒改刪既有測試 | 可接受 | 差異裡只新增 `25_docs_boss` |
| 自審 3 查進度用 `dk-status --json` | 可接受 | 實測不寫產品的檔 |
| 疑慮 1 `run dk-resume` | Minor | 同 B2 |
| 疑慮 2 `status` 慢 | Minor | 同 B1；README 可補一句「來不及時會叫它自己跑」 |
| 疑慮 3 `dk-ws add`／`remote` | 可接受 | AC11 ③ 本來就把搬專案、建遠端倉列為另要一句原話的事 |
| 疑慮 4 第一次實跑要看的事 | 可接受 | 應寫進結案 report.md |

**AC3 只讀實測**：比對產品目錄每個檔與資料夾（含 `.git`）的大小、mtime、ctime。`status`、`status --json`、`pending`，以及 `run` 的 `dk-status --json`、`dk-queue list`、`dk-pending list`、`dk-title <任務>`、`dk-timeline`、`dk-metrics`，前後完全相同；對 herdr 只有 `tab get`。

### 測試
全部在 scratchpad 的複本跑，沒有動共用 worktree。
- `tests/run.sh tests/unit/50_boss.bats`（分兩組）：44 條全過。
- `51_boss_seat`、`25_docs_boss`、`14_install`：40 條全過；`47_session_hook` 與 `48_ws` 的 BOSS 相關 6 條全過。
- `37_shellcheck`：8 條全過。第一次有 4 條紅，是我的複本漏了 `.github/`，補上後重跑即綠，與本次改動無關。
- `shellcheck`（0.12.0）對 `dk-boss`、`boss-seat.sh`、`dk-session`：零警告。
- 補判時重跑：`51_boss_seat` 的 BOSS 相關 7 條通過；`47_session_hook` 27 條都過，但分兩次湊齊（這次被 110 秒上限截斷在第 25 條，剩下兩條 BOSS 測試是前一次跑過的）。
- 另寫 12 個探測情境，結果寫在上面各條。
- 沒做：完整測試、真 herdr、macOS、Ubuntu 26 的 uutils／mawk。

### 自我審查
Important 1、2 都實際重現過。Important 3 只用假 herdr 重現了「重用舊 pane」，環境變數遺失是依本倉記載推論。

### 疑慮
第一次實跑先看：信任與 RC 確認按過後重跑 `start` 能否接回；叫醒訊息有沒有進 BOSS 的 pane；停住的題有沒有占著名額。
