# subworker-reviewer-p1 報告（計畫審查）

必改的條目標「**必改 N**」，其餘是建議。

## 需求覆蓋
| request | brief 接在哪 | 判定 |
|---|---|---|
| 1 預設值、臨時改、中途不混用 | AC1、AC2 | 有 |
| 2 照走完整流程、紀錄、model/effort | AC4–AC8 | 有，但同一波 dev＋qa 的交接沒接住，見必改 1 |
| 3 只支援 Claude、不默默換 | AC3 | 有 |
| 4 盡量不需要 herdr；BOSS、佇列不改 | AC7、AC8、AC9、全域約束 | 有 |
| 5 能力限制先查證 | 「子代理的事實」、AC11 | 有；/clear 後怎麼接回只有半句，見 Minor 1 |
| 6 文件、changes、每項行為有 bats | AC1–AC11 | 大致有；dk-status 例外，見必改 2 |
| 7 真跑一次，沒跑成要明說 | AC12 | 有 |
| 範圍、不做、分支、公開 repo | 全域約束、交付 | 有 |

- **必改 1（AC5、AC6）：同一波有 dev 又有 qa 時，沒寫 qa 由誰、在何時叫起來。** AC5 說「等上游」沿用多窗格的首段提示，那段叫 qa 等 dev 的 state 變 done 或「它們送來 [DONE]」。但 AC6 規定員工→員工一律 exit 2，dev 的 [DONE] 到不了 qa；子代理沒事做就會結束，也沒有守望叫它。照字面做，qa 可能提早結束，或自己空轉輪詢。
  建議補進 AC6：dev 全員交件、記 `dev-done` 時，領導續傳訊給 qa（或這時才派 qa）；派工檔寫明「前置做完、上游還沒交就寫 state 後結束，等領導續傳」。檢查：07_spawn 斷言派工檔有這句、沒有「送來 [DONE]」；25_docs_subworker 斷言 run 篇有這一步。

## 驗收標準可驗證性
- **必改 2（AC11 的「status-schema 補 workers」、檔案所有權 backend-flow 的 dk-status／38_status）：`dk-status` 要不要輸出 `workers` 沒有任何 AC 寫。** 欄名、值、舊任務給什麼、放 list 還是 detail 都沒定，docs 卻要寫 schema。它還撞上全域約束「既有斷言不改（唯二例外）」：38_status.bats 逐字比對任務摘要的全部鍵，加欄位必須改那條斷言。
  建議二選一：(a) AC8 加「`dk-status --json` 任務摘要多 `workers`，值 `panes`｜`subagents`，舊任務＝`panes`（檢查：38_status.bats）」，列進共用契約（擁有者 backend-flow、消費者 backend-docs），並把 38_status 的鍵清單加進例外；(b) 不做，刪掉 AC11 那句。
- **必改 3（AC10 對 AC8）：guard 找任務的鍵跟綁定的鍵不一致。** AC8 的綁定鍵是 `HERDR_PANE_ID` 優先，沒有才用 session id；AC10 卻只從 session_id 找。在 herdr 裡開子代理任務時，綁定檔用 pane id 命名，guard 找不到任務，又因為失敗放行而靜靜不記 guard.log，AC10 的「記得到是哪位員工」不成立。
  建議改成「用與 `dk_session_key` 相同的順序：有 `HERDR_PANE_ID` 用它，否則用輸入的 session_id」，40_guard.bats 兩種各一條。
- **必改 4（AC7 末句）：主樹寫錯地方的警告只看「已追蹤」的檔，漏掉新增的檔。** 子代理起始目錄是主樹，新測試、新模組寫錯地方時都是未追蹤檔，正好不會警告。「業務檔」也沒定義，判不出過不過。
  建議改寫：「`dk-wave-open` 記下主樹當時的 `git status --porcelain`（含未追蹤）與已改檔的 cksum；結波時多出或內容變了的路徑列出來警告，`.dkbo/tasks/`、`.dkbo/.sessions/` 不算」。08_wave_close.bats 測改檔、新增檔、開波前就髒的檔三種。
- AC1–AC4、AC9 可明確判定。
- AC12「跑不成就寫明卡在哪」不論結果都算交差，但 request 第 7 點本來就允許。建議 report 明確寫「跑成／沒跑成」，沒跑成就在 AC 行尾標 `【未達成】`，並寫進 PR 內文。

## 檔案所有權
- 可改範圍彼此不重疊；AC1–AC12 點名要改的檔都有人擁有。
- dk-brief-check 印了一批「沒人擁有的測試檔」WARN，領導已裁定照現狀，不重提。
- qa 的獨佔資源欄是空的，但 AC12 用 `$HOME/.dkbo-verify/project`，那也是 `dk-verify` 的預設專案路徑，它的 setup 與 clean 會刪。建議填上，或改用別的目錄。波 2 只有 qa，不列必改。
- backend-flow 可改 dk-pending、dk-kind、43_pending，但沒有 AC 說要改什麼。建議補一句用途，或拿掉。

## 波次切法
- 兩波順序合理，qa 在實作之後真跑。三項共用契約都有擁有者。
- 波 1 內有先後：backend-disp 等 backend-flow 的 common.sh 函式，59_workers_e2e 又等 backend-disp 交件。「做法」有寫順序，且無循環等待，可接受。
- backend-docs 與實作並行，旗標、錯誤訊息、輸出可能事後變動。建議完成條件加「交件前對照兩位 backend 的最終輸出」。

## Minor
1. AC8：request 第 5 點點名「清上下文後怎麼接回」。session id 換了，`cc-<id>` 的綁定就找不到。建議寫明先跑 `dk-resume <短名>` 重綁再 `--resume` 重派，10_resume.bats 用兩個不同的 `CLAUDE_CODE_SESSION_ID` 測；結案時舊的 `cc-*` 綁定一併清掉。
2. AC6：`dev-done` 改由 dk-msg 記，兩位 dev 可能同時交件。建議寫明要上鎖、每一輪只記一次、返工後可再記，並各有測試。
3. AC6：員工忘了帶環境變數又傳給別的員工時，會被當成領導發的指派，清掉對方的 latch。目前只擋了傳給 leader 的情形；建議派工檔強調，或一併想辦法辨識。
4. AC10、AC12：guard 的 bats 只餵假輸入，證明不了定義檔的 hook 真的會跑。建議 AC12 在已信任的資料夾讓員工試一條會被擋的無害指令，核對 guard.log。
5. ENTRY.md 沒人擁有。子代理若照專案的 AGENTS.md 去跑沒帶環境變數的 `dk-whoami`，會得到 `leader`。建議派工檔寫明「身分以本檔為準」，或把 ENTRY.md 劃給 backend-docs。
6. AC11：run 篇已 60／60 行、plan 篇已 25／25 行、LEADER 28／30 行，既有測試守著上限又不准改斷言。建議先決定細節放 `.dkbo/README.md`，skill 篇只在既有行內加短句並指路。
7. AC11 的限制清單建議補「`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL` 會蓋掉指定值」，AC4 已為它做警告。
8. 級別 `大` 恰當：會改到 `DK_RISK_PATHS` 裡的 dk-guard、dk-task-close、dk-wave-close、dk-pending、settings.env。

## 測試
不適用: 計畫審查，沒有程式碼。只跑了唯讀的 grep／sed 與 `dk-brief-check`（只有所有權 WARN）來核對上面的事實，沒跑 bats。

## 結論
要改 4 處
