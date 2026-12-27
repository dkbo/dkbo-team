# subworkers-backend-docs 報告（波 2）
## 做了什麼
- 新增 `.dkbo/SUBAGENTS.md`：怎麼選、差別表、走一遍（13 步）、結波、清對話之後、限制。
- 三份 README 各加「員工方式」一段並指到它；前置需求、設定鍵清單、目錄、文件清單同步；`.dkbo/README.md` 疑難排解補一句。
- ENTRY：子代理員工不要跑 `dk-whoami`（子代理一樣會讀到入口檔，照舊跑會把自己認成 leader）。
- LEADER 一段加一句；PROTOCOL 加「子代理模式」一節；plan 第 1 步、run 第 0 步與第 2 步、init 第 2f 步與第 3 步（十四鍵改十五鍵）。
- run 篇第 0 步另外寫明子代理任務不照 `HERDR_PANE_ID` 判斷、跑完不結束 turn。不寫的話，領導人在 herdr 裡會每次醒來都重跑交棒並結束。
- CLOUD.md 加「不裝 herdr：子代理模式」，標未驗證。PROJECT.md 加一行給改腳本的人。
- `changes/2026-12-27-subworkers.md`、`tests/unit/25_docs_workers.bats`（12 條，修復輪加 1 條）。
- `templates/report-employee.md` 兩種模式都適用，沒改。
## 測試
### 紅
寫文件之前：`tests/run.sh tests/unit/25_docs_workers.bats`
1..11，11 條全部 not ok，例：`not ok 8 …三份 README 有自己的一段並指到 SUBAGENTS.md`／`缺 DK_WORKERS="subagents"`
修復輪（波 2 審查），先改測試、還沒改文件：同一條指令
12 條中 4 條 not ok：1（缺「不在 herdr 裡才需要」）、3（缺 `[ANSWER]`）、6（缺「一位都派不出去」）、8（缺「已經交件的人不用重派」）
### 綠
`tests/run.sh tests/unit/{25_docs_workers,04_docs,42_changelog_release}.bats`
rc 0，沒有 not ok
提到我改過的檔的測試共 46 檔（含新的 25）逐檔跑，1171 條 ok：3 條 not ok，是 09_watch 的 AC18、AC5 與 12_task_close 的「沒有 flock」。波 1 兩份報告都把這 3 條列為起點 04a619a 就紅，我沒有自己再拿起點重跑。
整套沒跑，由領導跑。沒有動到 shell 腳本，shellcheck 沒跑。
修復輪：25、04、42 與碰到這些文件的既有測試共 28 檔逐檔跑，377 條全 ok、0 not ok。
改反會不會紅（在獨立副本逐一改 SUBAGENTS.md 再跑 25），6 種全部轉紅：審查與 qa「不必等 dev」、`settings.local.env`「也算數」、dev-done「不用等它」、`--agent` 改成 `--member`、`--force`「之後」才 TaskStop、已交件的人「也要重派」。
## 自我審查
- 修復輪根因：清對話那節只照 `dk-resume` 的輸出寫，沒想到它不看員工交件了沒；測試只驗字在不在，意思寫反也照綠。
- 修復輪改了：Important 1、Minor 1–6、qa BUG 1（`.dkbo/README.md` 疑難排解也補了另一句訊息）、CLOUD.md 驗證狀態。CLOUD.md 的「已驗證」照領導的說法寫，我沒有自己跑。
- 旗標那一條（25 第 4 條）加進去就是綠的，因為文件本來沒寫錯旗標；靠上面的 `--member` 證明它會紅。
- 測試取紅後改過一處斷言：run 篇那句的引號寫錯（反引號改成雙引號）。取紅那次該條停在更前面的斷言，所以這一句沒有單獨看過紅。
- 25 有一條拿 SUBAGENTS.md 引用的輸出字樣去比對腳本，也驗文件提到的每支 `dk-*` 都存在，腳本改字會紅。
- 行數上限都在：LEADER 30/30、plan 25/25、run 60/60、init 22/22，這四份已經沒有空行可加。
- 第一次用 6 份並行跑既有測試時指令被中斷（Claude Code 關閉，原因不明）；工作樹的檔完整，改用 3 份並行重跑完。
## 疑慮
程式與 brief／指示不同，文件照程式寫：
- `hooks/dk-session` 不影響標題。實際是兩件事：`/clear` 後送「接著做」到領導自己的 pane、對話太長發桌面通知。而且只有 `dk-leader` 開的領導才掛這支；人自己開的 session `/clear` 後不會自動補進度。
- `dk-verify start` 也需要 herdr，AC11 的清單沒列，我一起寫進限制。
- 結波清單印完、同一次執行就 commit，中間沒有停頓，照實寫。
要領導知道的：
- `.dkbo/lib/review.sh:91`、`.dkbo/bin/dk-brief-review:152` 沒派成時仍叫人 check herdr，子代理模式會誤導。是波 1 已記的 minor，我沒寫進文件。
- `roles/qa.md`、`roles/backend.md` 仍寫直接寄給 dev／qa，不在我的所有權，靠首段提示與 PROTOCOL 新節蓋過。
- 測試行已補上 61（9 條），修復輪 25 多一條，總數 +70。
- 沒有實測的事照實標：`/clear` 後 agentId 能否續傳；雲端 session 的換 session 接回、push 與 PR。「herdr 沒啟動也能跑」是照你實跑的說法寫的，我只讀碼確認子代理那條路不叫 herdr。
