## 需求覆蓋
逐條對照 request 的七項做完條件：
1. 設定預設值＋開任務可改＋中途不混用 → AC1、AC2、AC3。**必改 1：新安裝的專案拿不到這個設定鍵。** 新專案的 `settings.env` 來自 `.dkbo/templates/seed/settings.seed.env`，`dk-ws` 升級時也只照這份提醒「settings.env 沒有這個新鍵」；AC1 與所有權表只有本倉自己的 `.dkbo/settings.env`，seed 沒人擁有，補了會被 gate d 判 `unowned change`。改法：AC1 加「`.dkbo/settings.env` 與 `templates/seed/settings.seed.env` 都有 `DK_WORKERS="panes"` 加註解」（檢查：59），seed 檔加進 backend-task 的可改。
2. 完整流程與紀錄、檔位 → AC5、AC6、AC7、AC10。「做不到的明說」有 AC7、C3 的 `effort-unapplied`。
3. 只支援 Claude、不默默代換 → AC4。小缺口：`dk-leader --run --kind codex` 在子代理模式沒寫怎麼辦（見 Minor）。
4. 單一任務不需要 herdr → AC5、C6；雜務／佇列／BOSS／第二領導的原因在 AC11。
5. 先查文件或實測 → 「查證結果」一節有接住四個問題。但 AC11 的必寫清單漏了其中兩項（見 Minor）。
6. 文件、changes、bats → AC11、AC12、各 AC 的檢查欄。
7. 暫存專案實跑 → AC13 有標準，波次表沒有人與時點（見 Minor）。
範圍與「不做」：全域約束有接住，沒有多做。

## 驗收標準可驗證性
- AC1、AC2、AC3、AC4、AC6、AC7、AC10、AC12、AC14：能判定過或不過。
- **AC9：必改 2，與 C2 互相矛盾，照契約做必然不過。** AC9 寫「session id 只落在 `.blocked/`」，C2 規定綁定檔名是 `.sessions/cc-<CLAUDE_CODE_SESSION_ID>`，session id 必然也落在 `.sessions/`。改寫：「session id 只落在 `.blocked/` 與不進版控的 `.sessions/`；結案（合併與 `--abandon`）後 `.blocked/` 與 `.sessions/` 裡指向本任務的綁定都不在（含 `/clear` 前舊 session 留下的那一個），`git grep <測試用 session id>` 在所有 commit 內容零筆」。只刪目前的鍵會留下舊 session 的綁定，這點要寫明。
- **AC8／C4 的 `dev-done`：必改 3，照字面做會提早誤報。** C4 寫「使本波 dev 全員 status: done 時」記 `dev-done wave <N>`。state 檔跨波共用：波 2 沿用波 1 的兩位 dev 時，A 先交、B 還沒動筆，B 的 state 仍是波 1 的 done，就會記成全員完成。這正是 `dk-watch` 的 `dev_delivered` 註解記載實測踩過、用 `.blocked/<agent>.spawn` 快照與逐波 latch 解掉的問題，而子代理模式不跑 dk-watch。改寫 C4：「本波波次表的 dev 全員都**在這一輪**交付（`status: done` 且內容與 `dk-spawn`／重派時的快照不同，判準同 dk-watch 的 `dev_delivered`；還沒派出的算未交）才記」。AC8 加檢查：「兩波同成員，波 2 只有 A 交時不記，B 交了才記一次；重派後再交再記」。
- AC5：可驗。建議測試明訂自己設 `CLAUDE_CODE_SESSION_ID`，不靠跑測試的人的環境。
- AC8「隔離規則」：C4 沒有定義它，判不了。建議改寫：「員工（含 `--isolated` 的 reviewer）以 `--as` 送給 leader 以外的任何人都 exit 2、messages.log 不增加」。
- AC11：grep 只能證明有字，建議逐項列出要命中的關鍵句與檔名，讓 qa 對得上。
- AC13：可驗（步驟表），「沒跑成就明說」也有出口。

## 檔案所有權
- 成員之間沒有重疊。獨佔資源無漏（測試都在暫存專案）。
- 遺漏：`.dkbo/templates/seed/settings.seed.env`（已算在必改 1，不重複計）。
- `.dkbo/templates/brief-reviewer*.md`、`.dkbo/roles/*.md` 沒人擁有，內容仍叫員工跑 `dk-msg leader "[DONE] …"`、dev 還要 `dk-msg <qa>`；子代理模式下兩者都 exit 2。有 C5 首段提示與錯誤訊息兜底，不至於做不成；但 C5 要明寫「切片與角色檔裡的 dk-msg 寫法一律以本段為準，寄給 qa／dev 的改寄 leader」。
- 既有 bats「只准加條目」但沒有任何人擁有既有測試檔；若真的要加，會被 gate d 擋。目前看到的測試都不需要改，建議註明「需要時 ESCALATE」。

## 波次切法
- 順序合理：波 1 兩位以 C1、C2 相接，C1 已指定 backend-task 先交 `lib/workers.sh`，共用契約都有擁有者。C2 也在同一個檔，建議「先交」一併涵蓋 C2。
- 波 2 的 qa 要等 backend-docs 才能驗 AC11、AC12，靠「驗收」型態的上游等待，可行。
- 波 2 的 qa 若在波 1 的程式找到錯，擁有者已不在本波，需要開修復波；建議波次表或測試閘註一句。

## Minor
1. AC13、AC14 沒有執行者與時點。建議寫明「領導在波 2 收波後、整枝評議前做」，實跑踩到問題才來得及開修復波。qa 是子代理，沒有 Agent 工具，做不了 AC13。
2. AC11 限制清單補三項，request 第 5 點點名要查、領導也已查到：員工不能再開子代理；權限詢問會出現在領導的 session；effort 參數要 Claude Code 2.1.292 以上，否則不生效並記 `effort-unapplied`。
3. C5 沒寫 qa 怎麼等 dev。現有提示叫 qa 等 state 出現 done「或 dev 送來 [DONE]」，子代理模式後者永遠不會來，qa 可能空轉輪詢。建議：qa 做完前置就結束這一輪，領導在 `dev-done` 後用 `[TASK]` 續它；run 篇也寫這一步。
4. qa 抓到的 bug 改由領導轉，`dk-msg` 不會再自動記 `rework <波> <成員> qa`（現在只認 qa 直接送 dev）。run 篇要提醒領導自己記，否則首次通過率偏高。
5. AC4 補一句：子代理模式的 `dk-leader --run` 帶 `--kind`／`--model`／`--effort` 時怎麼處理。沿用同一個 session，這些旗標無效；建議死掉說明，不要默默忽略。
6. AC9 的 session 標記是 `-`（讀不到 session id）時，要當「session 不同」處理，不能兩個 `-` 相等就叫人續傳。
7. 文件行數已頂到既有測試上限：`skills/run/SKILL.md` 60/60、`skills/plan/SKILL.md` 25/25，`LEADER.md` 28/30。又規定不改斷言，backend-docs 要併句或把子代理細節放到另一份檔，建議在波次表先講。
8. `dk-ship`、`dk-pending` 內有 `herdr notification`，沒人擁有。失敗會被吞掉，不影響流程，但走 PR 交付（`DK_PR_BASE`）時「一次都不呼叫 herdr」不成立。建議目標或 AC11 註明這個例外。
9. 新測試要自己清掉或設定 `CLAUDE_CODE_SESSION_ID`、`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL`；`tests/helpers.bash` 只洗 `DK_*`，且沒人擁有。

## 結論
要改 3 處
