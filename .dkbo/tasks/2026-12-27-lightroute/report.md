# 輕量路線與流程調整 結案
結果：merged 313d9c9   分支：dk/lightroute   波數：1
摘要：merged 313d9c9・自主裁定 0 條・遺留 6 條・已知紅 6 條
## 完成
1. 輕量路線 `dk-chore --light`：1 位做、1 位審、測試綠才合併。必改退回原本那位修、原本那位複看。碰到 `DK_RISK_PATHS` 在開頭、派審查、收尾各擋一次。多窗格與子代理都能用，留機器紀錄。不帶 `--light` 的雜務行為不變。
2. `backend`、`frontend` 的 M 檔改成 `opus/low`。
3. 修必改、補漏續用原本那位；員工只跑相關測試；整套由領導在合併前跑一次。同時跑用 `beta` 的 `tests/run.sh --jobs N`：原本自己做了 `--parallel`，PR 期間 #22 先合併了同樣功能，改用它的、拿掉重複的。
4. `dk-review`、`dk-brief-review` 可指定模型與 effort；子代理超時會提醒；查得到已結束的不用再停一次。
5. `CLOUD.md`：雲端預設子代理模式、原因、實際驗證到哪裡。
6. `dk-task-close` 寫自由文字改走 `ENVIRON`，mawk、original-awk、busybox awk 都能跑。
## 未完成 / 遺留
- 執行記錄不見、INDEX 被還原、雜務檔也沒有「輕量：」行，三件同時發生時，沒審的輕量雜務仍會走舊雜務路徑合併。
- 執行記錄不見的輕量雜務還掛在 INDEX 上時，沒有執行記錄的舊雜務也只能 `--abandon`（寧可多擋）。
- 不帶 `--light` 的多 repo 雜務仍會用只寫在 `settings.local.env` 的測試指令當合併的關卡。這是原本就有的，照「舊雜務行為不變」沒改。
- `dk-chore` 與 `lib/light.sh` 不在 `DK_RISK_PATHS`；新 hook `dk-subagent-mark` 不在 CI 的 shellcheck 清單（由 62 的測試掃）。兩件都要改本任務不能動的檔。
- `11_chore` 也假設夾具裡沒有雜務紀錄，哪天本倉有雜務紀錄進版控就可能紅；現在不會。
- 沒驗到：macOS 與 gawk；輕量路線的子代理模式用真的 Agent 工具走完整條；子代理自己開著背景指令就停下。
- `dk_worker_ended` 還有一個很窄的空窗，`SUBAGENTS.md` 有寫避開的做法。
## 驗證
- 收尾整套（分 4 份同時跑，33 分鐘）：2228 條，2222 綠（含 12 條 skip）、6 紅。6 條都是起點就紅、已登記的，見 `known-red`；新增 91 條全綠。shellcheck 零警告。
- 輕量路線漏洞：審查員 b 找到「執行記錄不見時沒審過也能合併」，已補。領導另在拋棄式專案試了 10 種繞法（危險檔改名或刪除、審後改寫 commit、合併時夾帶、報告寫 0 條卻列必改、分支自己清空危險路徑、測試中換 commit 等），全部擋下。
- 已結束的判斷：真的 Agent 工具在雲端實測，跑著沒有標記、停下有、續傳後第一次用工具就清掉。
- 審查：計畫 2 位 2 輪，必改 10；程式 2 位，第 1 輪必改 4，之後必改 0。
## 已知的紅測試
這不是測試全過：下面這些測試在任務開工前就是紅的，登記後照樣放行，沒有修好。
- 起點：d918d5612434161bb34ce1a02672cc09f5c816c9
- 登記用的指令：tests/run.sh tests/unit/09_watch.bats tests/unit/12_task_close.bats tests/unit/26_watch_events.bats tests/unit/39_procs.bats tests/unit/45_ship.bats
- 登記時的環境：missing 1: 乾淨 worktree 少了 1 個被忽略的檔或資料夾；DK_SETUP_CMD 是空的
- 放行過：波 1（6 條）
- 登記的測試（6 條）：
  - tests/unit/12_task_close.bats: queue AC3: 沒有 flock → stderr 警告、記 merge-lock unavailable、照舊合併
  - tests/unit/26_watch_events.bats: dk-task-close 兩條都收，訂閱器不會變成沒人管的常駐行程
  - tests/unit/39_procs.bats: dk-wave-close 收掉綁在本任務 worktree 上的 listen 行程並記 reap；主樹的不動
  - tests/unit/39_procs.bats: dk-wave-open 收掉綁在本專案已刪除 worktree 上的孤兒（明文路徑與 scratchpad 編碼兩種），現存 worktree 的不動
  - tests/unit/39_procs.bats: dk-task-close 刪 worktree 前收掉綁在它上面的 listen 行程
  - tests/unit/45_ship.bats: AC1: pushurl 是同一個倉的另一種寫法（https、ssh、scp）→ 放行
- PR 的 CI 第 1 次紅 1 條：61 的「不建任務」被本倉自己的任務紀錄影響（收尾整套在合併前的 worktree 跑，沒遇到）。改成比派工前後，已修。
- 接入 `beta`（#22）後重算：2240 條、本任務新增 86 條；兩邊的測試名稱逐條核對，沒有漏或重複。整套以 PR 的 CI 為準。
## 自主裁定（待你複核）
- 不帶 `--light` 的 `--code` 只留給一兩行的雜事或人指定不用審。若錯：改兩句文件。
- `CLOUD.md` 的交代範本多一句：Agent 工具找不到 `dkbo-worker` 就停下來說，不默默改用沒有防護的子代理。若錯：刪半句。
- 多 repo 的測試指令只在輕量路線嚴格。中途曾裁定連舊雜務一起改，複看發現會變成不測就合併，已收回。
## 重要決策
- 這個 session 啟動時沒有子代理定義檔，Agent 工具派不出 `dkbo-worker`，員工與審查員改用背景 `claude -p --agent dkbo-worker`，防護照舊生效。
- 已知紅登記 6 條：另 2 條（`09_watch`）只在 POSIX 語系紅，dk 工具自己設 UTF-8，所以是綠的。
- 其餘見 `process.md` 的 `ruling:` 行。
## 給下次的話（≤3 行）
- 雲端環境要在 session 啟動前跑過 `install.sh`，並裝好 shellcheck，不然要到 CI 才看得到警告。
- `dk-review` 不帶參數就會真的派人，想看用法要讀檔頭。
## 時間
任務 2026-12-27-lightroute
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-27T13:50 | 2026-12-27T16:43 | 173m | — | — |
| 計畫 | 2026-12-27T13:50 | 2026-12-27T14:00 | 10m | — | — |
| 波 1 | 2026-12-27T14:01 | 2026-12-27T16:43 | 162m | 88m | — |
| 結案 | 2026-12-27T16:43 | 2026-12-27T16:43 | 0m | — | — |
