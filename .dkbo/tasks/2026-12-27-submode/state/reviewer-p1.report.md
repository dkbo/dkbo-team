# submode 計畫審查（p1，第 1 輪）

格式照切片；切片本身有問題，見 Minor 第 1 條。行號均指本任務的 brief.md。查過現行 .dkbo/ 腳本；子代理能力那一段對過官方文件（sub-agents、tools-reference）：可再開三層、SendMessage 可續傳且不需 agent teams、權限詢問浮到主 session、permission mode 沿用、Agent 可帶 effort（2.1.292 起）、settings 的 hooks 套用在子代理，都成立。

## 規格合規
計畫階段，逐條看「寫得夠不夠、判不判得出過不過」。需求 1、4 與「不做」清單有接住；需求 2、5、6 有缺口（下面 Important）。

- AC1 ❌ 與全域約束相衝（I6）
- AC2 ❌ 指令鏈漏掉現行流程必經步驟（I2）
- AC3 ❌ resume／handoff 沒處理舊子代理（I3）
- AC4 ✅（時點見 Minor）
- AC5 ✅
- AC6 ❌ 寄件人身分與交件流程未定（I1）、回傳碼未定（I2）
- AC7 ✅
- AC8 ❌ 基準未定義（I4）
- AC9 ❌ 限制清單漏項（I7）
- AC10 ✅
- AC11 ❌ 基準清單不存在（I5）

## Important
I1. 子代理的身分與交件流程沒定義（brief.md:23、brief.md:32）。子代理沿用主 session 的環境，沒有 DK_AGENT／DK_ROLE／DK_ROOT／DK_ISOLATED。照現行 dk-msg（`sender="${DK_AGENT:-$leader}"`），員工送的每一則都記成領導送的：dk-resume 的未讀、qa→dev `[BUG]` 的自動 rework 記錄（要看 sender 的 group）、dev `[DONE]` 的 state 格式閘、reviewer 隔離全部失效，process／模型首次通過率紀錄就跟 panes 不同（需求 2）。首段提示（lib/prompt.sh）與 PROTOCOL 也叫員工跑 dk-msg 回報。改法：在 AC3／AC6 寫明 (a) 派工單提示給絕對路徑、要 report／state 照寫、用什麼方式帶寄件人（例如指令前綴 `DK_AGENT=…`，或只准回最後一句由領導代記）；(b) `dk-sub done` 由誰跑；(c) `dk-sub done` 做 dk-msg 現有的 state 格式檢查（report 存在、touched 形狀），dev-done 排除「待命」成員、返工後再交會再記一次。各附 bats。

I2. 「續傳給在跑或做完的員工」這條路沒接（brief.md:28、brief.md:32）。dk-brief-review --recheck、波審查複看、BUG 轉送都靠 `dk-msg <員工>`。dk-brief-review --recheck 看回傳碼決定「已送出」：dk-msg 若回 0，只在 stderr 提一句，process 就記 round 已派而其實沒人收到；回非 0 則整輪 die。大級任務至少要 2 輪，必經。另外 AC2 的鏈沒有 `dk-wave-close --agent`（--gate1 在 reviewer 列還在 .panes 時一定拒絕）。改法：AC6 定回傳碼；AC3 或 AC6 寫明子代理任務的 --recheck 與複看要印出「SendMessage 給哪個 agent ID、內容是什麼」的派工單，沒記 ID 時怎麼派替補；AC2 鏈加入 `dk-wave-close --agent` 與 `dk-brief-review --recheck`。

I3. --resume／--handoff 只換 .panes 列（brief.md:29）。panes 模式會先關舊 pane；背景子代理不關就繼續跑，新舊兩個同時改同一個 worktree，舊的還可能把 state 寫成 done。改法：AC3 要求派工單第一步是 TaskStop 舊 agent ID（有記錄時），舊 ID 作廢、之後它的 `dk-sub done` 被拒。

I4. AC8 沒有基準（brief.md:34）。「本波期間新出現」要有 wave-open 時的快照，沒寫存什麼。只比路徑清單的話，開波前已髒的檔再被改會漏；只看未提交的話，子代理在主樹 commit 會整個漏掉。子代理不能指定 cwd，這道閘是唯一防線。改法：dk-wave-open 記主樹 HEAD 與髒檔的內容雜湊，wave-close 比兩者（排除 .dkbo/tasks、.sessions）；bats 三例：新檔、原本就髒的檔再改、主樹多一個 commit。HEAD 因別的 panes 任務結案而移動的情形要寫明怎麼判。

I5. AC11 與全域約束驗不了（brief.md:8、brief.md:37、brief.md:19）。「起點紅燈以 request 提醒的清單為準」，但 request.md 只說約 8 條、要求先跑起點留清單，沒有清單。改法：波 1 第一步在改任何檔前跑全套，清單（檔名＋測試名）寫進指定路徑，AC11 比它。另外本容器沒有 shellcheck，37_shellcheck 會 skip，「shellcheck 乾淨」現在沒有檢查法：寫明由誰、用什麼驗，或明記為未驗（不得裝依賴則進 report 遺留）。結波測試指令 `--changed beta` 在起點有紅燈時 gate c 會擋，一併寫明怎麼處理。

I6. AC1 要求寫 process.md `staff <模式>`、`.task.env` 加 `DK_STAFF`（brief.md:27），全域約束說 panes 的輸出不變（brief.md:15），照字面兩者不能同時滿足。改法：只有模式為 subagent 或帶了 --staff 時才記那一行（或在約束明列這是唯一例外）。同時寫明沒有 DK_STAFF 鍵的舊任務要先 unset 繼承來的 DK_STAFF（dk-task-close 對 DK_FINISH 已是這個做法），bats 帶一例。

I7. AC9 的限制清單漏掉會讓紀錄或行為不實的幾項（brief.md:35；需求 2「做不到的項目明說」、需求 5）：
- `CLAUDE_CODE_EFFORT_LEVEL` 有設時蓋過每次呼叫帶的 effort（官方文件明載），process.md 的 `model …` 行會記錯；dk-spawn 宜在有設時警告。
- agent teams 開啟時，帶 `name` 的 Agent 呼叫會變成 teammate，不是子代理：派工單不帶 name，或寫明。
- reviewer 的 `--isolated`／唯讀只剩提示約束。
- /clear 後沒有現行那套自動補回進度（LEADER.md「自己上下文吃緊」），要人重叫 /dkbo-run 跑 dk-resume。
改法：四項加進 AC9 的列舉與文件斷言。

## Minor
1. briefs/reviewer-p1.md 是波審查範本 templates/brief-reviewer.md 手抄的，{{WAVE}}、{{DIFF}}、{{MEMBERS}}、{{FOCUS}}、{{MINORS}} 沒代入；計畫審查應用 brief-reviewer-plan.md。下一輪請換。本任務沒有累積 Minor 可 triage。
2. brief.md:30：`kinds:` 欄要到 dk-review 才讀，那時 dev 早派了。宜讓 dk-brief-check 對子代理任務的非 claude kind FAIL；並在 dk_review_kinds 靜默濾掉熔斷 kind 之前就檢查。
3. brief.md:29：「`.panes` 有對應列」要寫欄位值。dk-wave-open 把第 5 欄為 0 的列當顧問、不算 live。
4. brief.md:23：沒寫 subagent_type 用哪個（建議 general-purpose），也沒寫子代理模式的 `dk-leader --run` 行為（切 worktree、不開 tab、不交棒、同一 session 續跑、可重跑）。
5. 預設子代理常被要求不要寫 report／summary 類 .md；派工單提示要明講 report 與 state 檔必寫。
6. brief.md:34：`--force` 會一併跳過審查與測試閘，拒絕訊息宜提醒。

## 結論
要改 7 處
