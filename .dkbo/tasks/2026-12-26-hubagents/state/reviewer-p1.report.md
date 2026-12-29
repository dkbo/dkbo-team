# hubagents-reviewer-p1 報告（計畫審查，第 1 輪）
讀了 request.md、brief.md、官方 memory.md 的 AGENTS.md 段；另唯讀核對 install.sh、dk-ws、dk-spawn 的首段提示、dk-boss 與過去的 brief。標【必改】的才計入結論。

## 需求覆蓋
| request | brief | 判定 |
|---|---|---|
| 1 產品層只建 AGENTS.md；init／upgrade／重跑 install 都不長回來 | AC1、AC2 | ✅ |
| 2 只有 @AGENTS.md 就移除並印一行；有別的內容不動並提醒 | AC3、AC4 | ✅ |
| 3 單 repo 不變 | AC5 | ✅ |
| 4 不動底下 repo；repo 自帶 CLAUDE.md 時員工仍拿得到規範 | AC6（首段提示給絕對路徑，與現行 dk-spawn 相符） | ⚠️ 員工這側有接住，副作用沒講，見 R1 |
| 5 check 列出會擋住的檔 | AC7（產品層與總目錄、三種檔） | ✅ |
| 6 版本與設定說明 | AC9＋「官方規則」段 | ✅ 設定位置、兩個外掛 id、2.1.277／2.1.285 都與官方文件相符，更正了 request 的寫法也有交代 |
| 7 名字不能有「-」的手動加法，先測 check | AC8、AC9 | ✅ |
| 驗收：每點有測試＋claude -p 實測 | AC1–AC10 | ✅（AC10 的判法見 V1） |
| 分支、PR 到 beta、停下條件 | 標頭只有 dk/hubagents 與「自動合併」 | 見 Minor 1 |

- 【必改】R1（AC6、AC9、AC10）：**repo 自帶 CLAUDE.md 時，這次改動會讓它少讀產品層規則，brief 沒有任何地方告訴使用者。** 官方規則：工作目錄或上層只要有 CLAUDE.md，就只讀各層的 CLAUDE.md。現在產品層有 CLAUDE.md（引用 AGENTS.md），這種 repo 兩層都讀得到；移除之後只剩 repo 自己的。員工有首段提示補上 dkbo 規範，但人自己在該 repo 開的一般 session、以及寫在產品層 AGENTS.md 的產品規則，都會不見。這是需求 1 的必然結果，不必改方向，但要講清楚。
  建議：AC9 加一項「說明寫明：底下 repo 自帶 CLAUDE.md（或 .claude/CLAUDE.md、CLAUDE.local.md）時，在那裡開的 session 預設讀不到產品層 AGENTS.md；dkbo 員工不受影響（首段提示指名規範檔）；要兩層都讀就設 claude-md-and-agents-md」，由 25_docs_hubagents.bats 斷言；結案時也告訴使用者。

## 驗收標準可驗證性
- AC1–AC5、AC8：可判定。
- AC6：可判定。「不靠入口檔」本身測不到，以「首段提示含三個絕對路徑」為準即可。
- AC7：可判定。
- AC9：可判定（文字斷言）。
- 【必改】V1（AC10）：**照現在的寫法，假綠與假紅都會發生。**
  - 假綠：`claude -p` 可以自己用工具打開 AGENTS.md，標記詞回得出來不代表是自動載入的；使用者層若已設 claude-md-and-agents-md 也會過。
  - 假紅：只排除 /tmp 不夠。臨時目錄若放在本倉或它的 worktree 底下，上層主樹就有一個 CLAUDE.md（內容 @AGENTS.md，已確認存在），會擋住 AGENTS.md。
  - 改寫：「臨時目錄不在 /tmp、也不在本倉底下，從它到 / 的每一層都沒有 CLAUDE.md、.claude/CLAUDE.md、CLAUDE.local.md（~/.claude/CLAUDE.md 除外），使用者層沒設 instructionFiles（或記下其值）；執行時禁用讀檔與 Bash 類工具，提示詞不含標記詞。三組：(a) 產品層＋repo 都只有 AGENTS.md → 兩個標記詞都要出現；(b) 對照組，產品層補回只有 @AGENTS.md 的 CLAUDE.md → repo 的標記詞不得出現（使用者的實測是兩個都沒出現，照實記錄）；(c) repo 另有 CLAUDE.md → 預期只有 repo 的 CLAUDE.md，照實記錄。(a) 不成立就是不過；做不到就寫明沒測與原因。」

## 檔案所有權
- 成員之間沒有重疊；每條 AC 要動的檔都有擁有者（qa 只讀，AC10 只在倉外建臨時目錄）。獨佔資源沒有漏：AC10 不用 port 或服務。
- request 的範圍含「相關 lib」，表裡沒有 .dkbo/lib/**。照「做法」段在 install.sh 與 dk-ws 內就做得完，不算漏；若 backend 想抽共用函式，要先 ESCALATE。
- 【必改】O1（檔案所有權表 backend 列 × 全域約束）：backend 被派去改 `.dkbo/skills/init/SKILL.md`，而 PROTOCOL 的停止條件是「不改 `.dkbo/` 下的規則檔」，碰到就要停手 ESCALATE。過去改 `.dkbo/` 的 brief（boss、lanes、donelatch 等）都有例外句，這份沒有。
  建議在全域約束加一行：「例外：本任務的成員可以修改 `.dkbo/` 底下劃給自己的檔（PROTOCOL 停止條件『不改 .dkbo/ 規則檔』在本任務不適用）」。

## 波次切法
- 一波、backend 做完 qa 驗，合理。qa 確實要等 backend 的產出，但這是既有的 dev→qa 模式，首段提示會叫 qa 先做前置；AC10 的目錄與對照組可以先備好。
- 共用契約有指定擁有者，前綴 `install.sh: `＋`CLAUDE.md` 可以機械比對，不會誤轉印現有的「…exists and is not a symlink」那行。
- 級別 `大` 正確：`.dkbo/bin/dk-ws` 在 DK_RISK_PATHS 裡，而且會刪檔。

## Minor
1. 標頭／結案方式：request 要從 beta 開 claude/hub-agents-md、PR 到 beta、CI 全綠才合併，紅燈或被安全檢查擋下就停。主樹現在就在那個分支，`DK_PR_BASE="beta"`，所以「本機自動合併進工作分支，再 `dk-ship deliver`」走得通，但 brief 一個字都沒寫。執行領導可能是交棒來的新 session，建議在標頭下補一行交付方式與停下條件。
2. AC3／AC4 邊界：CLAUDE.md 有未 commit 的改動時，upgrade 只 commit「這次才變動」的路徑，刪除會留在工作樹沒進 commit。建議寫明這種情形不刪、只提醒，並加一條測試。
3. AC3：手動重跑 install.sh 移除後，刪除還沒 commit，check 會報工作樹不乾淨。那一行說明順便提醒要 commit。
4. AC4：多 repo 而 CLAUDE.md 有其他內容、又沒有 @AGENTS.md 時（全新安裝），dkbo 入口不會被讀到。提醒文字要給出路：把內容併進 AGENTS.md 後刪掉它，或改設定。
5. AC7：官方規則是「任一上層」都會擋。總目錄預設是 ~/ws，所以 ~/CLAUDE.md 也會擋住卻不會被列。request 只要求產品層與總目錄，不算漏；要加就一路往上查，成本很低。
6. AC7：2.1.277 到 2.1.284 不認 `cc-plugin-agents-md@builtin`，只設新 id 的舊版會被當成已解決。可接受，README 寫明即可。settings.json 不存在或不是合法 JSON 時應當成沒設，建議加一條測試。
7. AC7：總目錄的檔會在每個多 repo 產品各列一次，dk-boss 的問題數（數 check 的行數）也會跟著各加一。可接受，知道就好。
8. AC9：官方另註明 2.1.281 之前，部分環境（如 Amazon Bedrock、關閉遙測）讀不到 AGENTS.md，建議文件順手寫「建議 2.1.281 以上」。

## 測試
不適用: 計畫審查，沒有程式可測。只做唯讀核對：讀原始碼、抓官方文件、確認主樹 CLAUDE.md 存在。沒有跑 bats，也沒有跑 claude -p。

## 結論
要改 3 處
