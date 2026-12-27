# 計畫審查 第 1 輪 reviewer-p1
標「必改 n」的共 6 處，其餘是說明或建議。行號指現有腳本。

## 需求覆蓋
- 需求 1（預設值、逐次改、不混用）→ AC1、AC2 有接住；但專案審查名單含 codex／agy 時，逐次改走不通，見必改 1。
- 需求 2（照走流程與紀錄）→ AC3、AC5、AC7、AC8、AC9 有接住；員工身分有一個靜默失效的洞，見必改 2。
- 需求 3（非 claude 要擋）→ AC6 有接住。
- 需求 4（盡量不需要 herdr）→ AC3、AC4、AC10 有接住；換 session 的情況見必改 4。
- 需求 5（先查證）→ 全域約束末條與 AC11 有接住。需求 6 → AC11 與各 AC 的 bats。需求 7 → AC12。

**必改 1（AC6 的 dk-brief-check「審查名單 FAIL」）**：沒說名單是波次表審查欄的 `kinds:`，還是 settings 的 `DK_REVIEW_KINDS`。
若含後者：專案預設是 `claude codex`、只這次開 `--staff subagent` 的任務，`dk-brief-review --kinds claude` 也過不了，因為它一開始就跑 dk-brief-check，有 FAIL 就停，而 dk-brief-check 看不到 `--kinds`。出路只剩改整個專案的設定，違反需求 1。
改法：審查欄明寫非 claude → FAIL；只是 `DK_REVIEW_KINDS` 含非 claude → WARN，並講出出路（計畫審查與整枝評議帶 `--kinds claude`，波次表審查欄寫 `kinds: claude`）。真正派工時照 AC6 整批擋。補一條測試：預設名單含 codex 時 `dk-brief-review --kinds claude` 派得出去。

**必改 2（AC7 的 `--as`、AC5 的派工單內容）**：員工會讀到的 PROTOCOL、`roles/*.md`、`templates/brief-reviewer*.md` 都教他跑 `dk-msg leader "[DONE] …"`，沒有 `--as`；roles 與 templates 也不在任何人的可改範圍。
子代理沒有 `DK_AGENT`，dk-msg 會把寄件人當成領導，訊息記成「領導 → 領導」並回 0：dev 的 state 檢查被跳過、`dev-done` 不會記、reviewer 的隔離也失效，沒有人會發現。
改法：AC7 加「子代理模式下沒帶 `--as` 而對象是 leader → exit 非 0，並印出正確寫法」。AC5 寫明派工單必含：完整的 `dk-msg --as <員工>` 指令並說明它取代角色檔與切片裡的寫法、`DK_ROOT` 的實際路徑（子代理沒有這個環境變數，角色檔與 PROTOCOL 都用 `$DK_ROOT/…`）、該成員的 worktree 絕對路徑（子代理的起始目錄是主樹）。兩者都進測試。

## 驗收標準可驗證性
**必改 3（AC3、AC5、AC6、AC7、AC9 的「檢查：59_staff.bats」對不上所有權表與波次表）**：59 歸 backend-core，而 AC5、AC7、AC9 與 AC6 的派工部分由 backend-dispatch 做，他只有 60_staff_dispatch.bats。照字面做，他要嘛改別人的檔，要嘛驗收項沒有測試；reviewer 也會照字面判 ❌。
另外兩人同在波 1 卻互相等：dispatch 的每支腳本要先有 core 的 `lib/staff.sh`；core 的 AC3 整條流程測試要先有 dispatch 的 dk-spawn、dk-msg、dk-wave-close。
改法：AC5、AC7、AC9 與 AC6 的 dk-spawn／dk-review／dk-brief-review 改成「檢查：60_staff_dispatch.bats」，AC6 的 dk-brief-check 留在 59。波次表寫明次序：core 先交 `lib/staff.sh` 並通知 dispatch，dispatch 交齊後 core 才跑 AC3 整條流程並送 [DONE]。

- AC1、AC2、AC4、AC8、AC10、AC13：判得出過或不過。
- AC11：可驗；「四個問題各附連結或實測」要在 25_docs_staff.bats 逐題驗，不要只驗檔裡有出現關鍵字。
- AC12：可驗；沒跑成也有明確寫法。

## 檔案所有權
- 成員之間沒有重疊，獨佔資源沒有漏。
- 盤點過 herdr 呼叫點：單一任務會走到的腳本都有人擁有。`lib/layout.sh`、`lib/title.sh`、`lib/herdr.sh` 沒人擁有，但從呼叫端繞開即可，不必改；`dk-watch --ensure` 的五個呼叫點（dk-task-new、dk-resume、dk-spawn、dk-wave-open、dk-msg）也都在兩位 dev 手上。
- roles 與 templates 沒人擁有，照必改 2 由派工單與 dk-msg 擋住就不用動。

## 波次切法
波 1 兩位 dev、波 2 文件加實跑的順序合理（qa 本來就等同波 dev 交件）。波 1 內部的次序見必改 3。共用契約有三處照寫會做錯：

**必改 4（共用契約「模式與席位函式」的 `dk_require_host`）**：它只看「席位綁著的任務」，但 `dk-task-new` 與 `dk-leader --run` 的對象是參數給的短名。
後果一：`/clear` 或換 session 後直接跑 `dk-task-new <短名> --gate1` 或 `dk-leader <短名> --run`，席位解析不到，落到 herdr 檢查，沒有 herdr 的人只看到「not running inside herdr」。
後果二：席位還綁著舊的子代理任務時開新的 herdr 任務，會跳過 herdr 檢查；反過來則是開子代理任務卻被要求 herdr。
改法：契約寫明開新任務用這次決定的模式判；`--gate1`、`--run` 先由短名找到任務再判，並把目前席位綁上去；其他指令在 Claude Code 裡、席位沒綁任務又不在 herdr 時，訊息要指向 `dk-resume <任務>`。各補一條測試。

**必改 5（共用契約「模式與席位函式」的 `dk_staff_dev_done`）**：只寫「本波 dev 都交齊回 0」。state 檔跨波共用，上一波留下的 `status: done` 還在；波 2 只要一人送 [DONE]，另一位剛派、還沒動筆的也會被算成交齊，提早記 `dev-done`。dk-watch 為了這件事比對 `.blocked/<員工>.spawn` 快照（dk-watch 324–333 行的 `dev_delivered`），而寫快照的是 dispatch、寫這支函式的是 core，契約不寫 core 不會知道。
改法：契約加上「只算波次表本波的 dev，待命除外；每位都要在 `.panes`、state 是 done，且內容與 `.blocked/<員工>.spawn` 不同（交過後又重派的豁免照 `dev_delivered` 的 latch 規則）」，並補「兩波同一位成員」的測試。

**必改 6（共用契約「.panes 列（子代理）」第五欄固定 1）**：herdr 模式下 `worktree: false` 的角色（pm）記 0，`dk-wave-open` 靠它判斷「不算本波成員」。固定記 1，計畫階段派過的 pm 還在列上時，開波會被「live panes remain」擋下。
改法：第五欄寫成「`worktree: false` 的角色記 0，其餘 1」，補一條 pm 在列上仍能開波的測試。

## Minor
- AC9：背景開的子代理在 `--started` 當下多半還沒有任何回應，紀錄讀不到模型，會常常記成 `unknown`。建議讀不到時先不記，留到 `dk-wave-close`（含 `--agent`）再讀一次，仍沒有才記 `unknown`。
- AC5：`effort` 參數要 2.1.292 以上，但沒有 AC 說舊版怎麼辦。建議 dk-spawn 的輸出或文件講明舊版不會照指定的 effort 跑。
- AC7：qa 給 dev 的 [BUG] 在 herdr 模式會自動記 `rework … qa`。子代理模式由領導轉送，請寫明由哪一步記，免得漏記或記兩次。
- AC7：dk-wave-open、dk-resume 等文字裡的「開 tab」「pane」在子代理模式會誤導，順手換掉即可。
- `tests/helpers.bash`：在 Claude Code 裡跑測試會繼承 `CLAUDECODE` 與 `CLAUDE_CODE_SESSION_ID`，CI 沒有。setup_project 應先清掉，免得兩邊結果不同。
- AC11 的檔案清單沒有 `.dkbo/CLOUD.md`，但所有權表有；兩邊對齊。
- 文件寫一句：換 session 後要先 `dk-wave-close --agent` 或 `dk-spawn --resume` 重派，`dk-brief-review --recheck` 看到還在 `.panes` 的人會請領導續傳，而那個 agentId 已經失效。

## 結論
要改 6 處
