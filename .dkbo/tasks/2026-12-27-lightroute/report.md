# 輕量路線與流程調整 結案
結果：merged   分支：dk/lightroute   波數：1
## 完成
1. 輕量路線 `dk-chore --light`：1 位做、1 位審、測試綠才合併。必改退回原本那位修、原本那位複看。碰到 `DK_RISK_PATHS` 在開頭、派審查、收尾各擋一次。多窗格與子代理都能用，留機器紀錄。不帶 `--light` 的雜務行為不變。
2. `backend`、`frontend` 的 M 檔改成 `opus/low`。
3. 修必改、補漏續用原本那位；員工只跑相關測試；整套由領導在合併前跑一次。`tests/run.sh --parallel [N]` 分份同時跑。
4. `dk-review`、`dk-brief-review` 可指定模型與 effort；子代理超時會提醒；查得到已結束的不用再停一次。
5. `CLOUD.md`：雲端預設子代理模式、原因、實際驗證到哪裡。
6. `dk-task-close` 寫自由文字改走 `ENVIRON`，mawk、original-awk、busybox awk 都能跑。
## 未完成 / 遺留
- 執行記錄不見、INDEX 被還原、雜務檔也沒有「輕量：」行，三件同時發生時，沒審的輕量雜務仍會走舊雜務路徑合併。
- 執行記錄不見的輕量雜務還掛在 INDEX 上時，沒有執行記錄的舊雜務也只能 `--abandon`（寧可多擋）。
- 不帶 `--light` 的多 repo 雜務仍會用只寫在 `settings.local.env` 的測試指令當合併的關卡。這是原本就有的，照「舊雜務行為不變」沒改。
- `dk-chore` 與 `lib/light.sh` 不在 `DK_RISK_PATHS`；新 hook `dk-subagent-mark` 不在 CI 的 shellcheck 清單（由 62 的測試掃）。兩件都要改本任務不能動的檔。
- 沒驗到：macOS 與 gawk；輕量路線的子代理模式用真的 Agent 工具走完整條；子代理自己開著背景指令就停下。
- `dk_worker_ended` 還有一個很窄的空窗，`SUBAGENTS.md` 有寫避開的做法。
## 驗證
- 收尾整套（分 4 份同時跑，33 分鐘）：2228 條，2222 綠（含 12 條 skip）、6 紅。6 條都是起點就紅、已登記的，見 `known-red`；新增 91 條全綠。shellcheck 零警告。
- 輕量路線漏洞：審查員 b 找到「執行記錄不見時沒審過也能合併」，已補。領導另在拋棄式專案試了 10 種繞法（危險檔改名或刪除、審後改寫 commit、合併時夾帶、報告寫 0 條卻列必改、分支自己清空危險路徑、測試中換 commit 等），全部擋下。
- 已結束的判斷：真的 Agent 工具在雲端實測，跑著沒有標記、停下有、續傳後第一次用工具就清掉。
- 審查：計畫 2 位 2 輪，必改 10；程式 2 位，第 1 輪必改 4，之後必改 0。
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
