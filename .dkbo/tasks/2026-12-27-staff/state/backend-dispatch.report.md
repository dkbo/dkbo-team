# backend-dispatch 報告（波 1、波 3）
## 做了什麼
### 波 3：整枝評議退回
- 根因：`dk_staff_pending` 只算領導送的訊息，所以領導漏轉時，qa 送 dev 的 [BUG] 在 `dk-resume` 與結波都看不到。
- 現在同事送的 [BUG] 也算未回，dev 對領導送 [DONE]、或對任何人送 [FIXED] 才清掉；照原文轉送的只算一則。`dk-wave-close` 遇到 dev 有未回的 [BUG] 就擋，並說怎麼轉。
- 員工互送的訊息，`dk-msg` 另記一則「[TASK] 請轉給 <員工>：…」給領導，`dk-resume` 的「未處理訊息」因此看得到；`dk-resume` 本身沒改（不在所有權內）。
- 沒有開著的波時，`dk-wave-open` 逐位印 `dk-wave-close --agent <員工>`，只改子代理那支。run 篇第 3、4 條同步，仍是 60 行。
- 重派只帶本波 `wave-open` 之後的訊息。
### 波 1
- `dk-spawn`：子代理任務不開 pane，寫 `.panes`、state 快照、`spawn`／`model` 兩行與派工單 `dispatch/<成員>.md`，stderr 印 Agent 參數；`--started <員工> <agentId>` 記 id。kind 不是 claude 就擋（AC5、AC6）。
- `dk-msg`：`--as`、沒帶就擋下送 leader、只落盤、領導送員工時印 SendMessage 的 to 與全文、qa 的 [BUG] 記一次 rework、本波 dev 交齊記 `dev-done`（AC7）。
- 環境變數蓋掉 model／effort 時警告並記 `env-override`；實際值記 `model-actual`，結波補讀（AC9）。
- `dk-review`、`dk-brief-review`：名單含非 claude，派任何人、寫任何紀錄之前就整批擋下（AC6）。
- `dk-wave-open`、`dk-wave-close`（含 `--agent`）：子代理任務不碰 herdr、不起守望（AC3）。
### 波 1 審查退回後的修正
- 續傳失敗的提示改成先跑 `dk-resume`，照它印的重派。
- `--resume`／`--handoff` 的派工單帶上領導送過、他還沒用 [DONE]／[FIXED] 回的訊息（全部，不只最後一則），並要他先把 state 改成 working。根因：派工單只叫人看 state，而退回的 [BUG] 只在 messages.log。
- `dk-wave-close`：子代理任務裡，state 還是派工或退回當下的內容、又沒回過 [DONE]／[FIXED] 的人，算沒交件。
- 派工單寫明 `dk-*` 只准跑 dk-msg；`--resume` 前先補記舊那位的實際模型；路徑含 `&` 不再壞掉；補多 repo 測試。
## 測試
### 紅
波 3，`tests/run.sh tests/unit/60_staff_dispatch.bats`，修正前：

    not ok 23 qa 送 dev 的 [BUG] 領導漏轉：dk-resume 看得到，dk-wave-close 擋；dev 回過就放行
    not ok 24 重派只帶本波開波之後的訊息
    not ok 25 沒收的人擋開波：沒有開著的波就叫人逐位 --agent，不跟 dk-wave-close 互指

波 1：
實作前跑 `tests/run.sh tests/unit/60_staff_dispatch.bats`，18 條全紅，例：

    not ok 1 dk-spawn：寫 .panes、快照、process 兩行與派工單，不開 pane
    #   `[ "$status" -eq 0 ]; [ "$output" = "login-backend sub:-" ]' failed
    not ok 7 AC6：角色 kind 不是 claude 就擋，明寫 --kind claude 才派
修正前（新測試）：

    not ok 2 … # 缺：只准跑下面的 dk-msg
    not ok 19 重派帶上領導還沒被回的訊息；什麼都不做不算交件
    not ok 20 --resume 先補記舊那位的實際模型，讀不到記 unknown
    not ok 21 路徑含 & 時接手的派工單照樣是對的
### 綠
波 3，同一條指令：

    1..25，ok 25，not ok 0

另跑 04 10、06 71、08 47、10 23、18 26、25_docs_policy 28、25_docs_staff 9、35 5、37 8（shellcheck）、59 29，全過。整套沒跑。

波 1：
同一條指令：`tests/run.sh tests/unit/60_staff_dispatch.bats`

    1..18，ok 18，not ok 0

修正後同一條指令：1..22，ok 22。修正後重跑 06 71、07 62、08 47、37 8、59 29，全過。
第一次交件時相關舊檔全過（條數）：06 71、07 62、08 47、18 26、20 25、22 20、27 8、28 67、34 40、35 5、37 8（shellcheck）、56_tier 23。
另外比對新舊 `dk_first_prompt` 33 種參數組合的輸出，逐字相同。整套測試沒跑，由領導跑。
## 自我審查
- 60 的假 herdr 一被呼叫就記檔並 exit 97，每條測試結束都檢查沒人叫過。
- 派工單裡的 [DONE] 指令，在清掉 `DK_ROOT`、`DK_PROJECT_ROOT`、從 `/` 開始的 shell 裡實跑過。
- `dk-spawn` 開 pane 的那段只是多縮一層，看差異用 `git diff -w`。
## 疑慮
- 波 3：dev 還不知道 qa 的 [BUG]（領導沒轉）就先為別的事送了 [DONE]／[FIXED]，那則 [BUG] 會被當成回過，結波不擋；「未處理訊息」仍看得到，直到領導 `dk-msg --ack`。
- 波 3：時間戳只到分，跟開波同一分鐘的上一波訊息仍會帶上。
- 契約沒寫、我自己定的：已在 `.panes` 的人要重派一定要帶 `--resume`；還沒 `--started` 就送訊息時照樣落盤，只提醒先記 id。
- `dev-done` 在 dev 送 [DONE]／[FIXED] 時才判斷。有人寫好 state 卻沒送訊息，又是最後一個，就不會記，時間表的 dev 欄會是「—」。
- 子代理在別人做完時不會被叫醒：qa 跟 dev 同波時，qa 會先做前置、回覆在等誰，要領導再叫他續做。run 篇要寫。
- 「只准跑 dk-msg」只是文字約束，擋不住不照做的子代理，文件的限制要寫明。
- 先 `dk-wave-close --agent` 再重新 `dk-spawn`（不帶 `--resume`）的人，派工單不帶未回的訊息。
- 真的 Agent 工具沒試過，留給 AC12。
