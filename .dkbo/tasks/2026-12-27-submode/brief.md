# 子代理模式
來源：使用者需求（總管轉述的原話）   需求原文：request.md
分支：claude/cmp-big-b-sonnet   worktree：專案根（就地做，DK_NO_WORKTREE）
結案方式：等人
級別：大

## 測試閘
`tests/run.sh --changed beta`（本任務在容器內的暫時分支上跑；起點紅燈以 state/baseline-red.txt 為準（見 AC11））

## 目標（≤3 行）
「領導派員工」可二選一：panes（現行多窗格，預設、行為不變）或 subagent（Claude Code 內建子代理當員工與審查員，單一任務不需 herdr）。
流程紀錄與分檔照舊；限制寫明、不默默替換 kind。

## 全域約束
panes 模式（含沒有 DK_STAFF 鍵的既有任務）的輸出與行為不變（唯一新增：.task.env 多一個 DK_STAFF 鍵、帶 --staff 或佇列任務被改成 panes 時 process.md 多一行）
不改 BOSS、dk-queue、dk-chore 的派工方式；不發版（不動 VERSION、CHANGELOG.md）；不改使用者環境或權限設定（不寫 .claude/settings*）
範圍只限 .dkbo/、tests/、README*、changes/
公開 repo：任何檔案不放 email、session 連結、環境編號
bash 3.2 相容、shellcheck 乾淨，沿用既有 lib 寫法

## 名詞與做法
- 模式值：`panes`｜`subagent`。`settings.env` 的 `DK_STAFF_MODE`（沒有此鍵＝panes）；任務的 `.task.env` 鍵 `DK_STAFF` 在 dk-task-new 時凍結。
- 子代理模式的派工：腳本不能呼叫 Agent 工具，所以 dk-spawn 只做檢查與紀錄、產出派工單 `<任務>/spawn/<agent>.md`（首段提示），在 stderr 印出要怎麼呼叫 Agent 工具（subagent_type、model、effort、prompt），由領導呼叫。
- 員工身分與交件：子代理沒有 DK_* 環境變數，派工單提示只給絕對路徑、要求照寫 state 與 report 檔、**不要跑 dk-msg**；回報是子代理的最後回覆（一行 `[DONE] …`／`[ESCALATE] …`／`[BUG] …`）。領導收到後跑 `dk-sub done <agent>`（它代記 messages.log、做 state 檢查）。qa 的 [BUG] 由領導轉給 dev 並記 `rework <波> <成員> qa`。
- Agent 呼叫：subagent_type `general-purpose`、model 用別名、effort 參數；不帶 name（agent teams 開啟時帶 name 會變 teammate）。
- `.panes` 列：`<agent> sub <epoch> <group> 1 0`（第 5 欄非 0，wave-open 仍當在場成員）。
- `dk-leader <short> --run`（子代理任務）：只切 worktree、跑依賴鉤子、記 process，不開 tab、不起 agent、不改綁；同一 session 繼續照 run 篇做；重跑是幂等的。
- 查證依據（官方文件 sub-agents／tools-reference／hooks，2026 年查閱）：子代理預設可再開子代理（三層，可用 CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH 改）；可用 SendMessage 以 agent ID 續傳（不需 agent teams）；背景子代理的權限詢問浮到主 session、主 session 為 auto／acceptEdits／bypass 時子代理沿用；Agent 工具可帶 model 別名與 effort（2.1.292 起）；起始 cwd＝主 session 的 cwd、不能指定任意 cwd；settings 的 hooks 也套用在子代理；/clear 後能否續傳舊子代理文件未載明。

## 驗收標準
- [ ] AC1 `settings.env` 有 `DK_STAFF_MODE="panes"`；`dk-task-new <短名> "<名>" --staff subagent|panes` 覆蓋它，結果寫入 `.task.env` 的 `DK_STAFF` 與 process.md 一行 `staff <模式>`；之後改 settings 不影響該任務；其他值被拒。process 那一行只在模式是 subagent 或帶了 --staff 時記；沒有 DK_STAFF 鍵的舊任務視為 panes，且不受呼叫端環境繼承來的 DK_STAFF 影響（檢查：bats）
- [ ] AC2 子代理任務在沒有 herdr 的環境（PATH 無 herdr、HERDR_ENV 未設）跑得完 dk-task-new → dk-brief-check → dk-brief-review → dk-wave-close --agent → dk-brief-review --recheck → dk-wave-close --agent → dk-task-new --gate1 → dk-leader --run → dk-wave-open → dk-spawn → dk-review-pack → dk-review → dk-wave-close → dk-task-close；過程中不呼叫 herdr（檢查：bats 端到端，herdr 樁被呼叫即失敗）
- [ ] AC3 子代理模式 dk-spawn 依角色檔檔位（含 --tier／--model／--effort）產出派工單並印出 model、effort；process.md 的 `spawn …` 與 `model …` 行格式與 panes 相同；`.panes` 有對應列，`CLAUDE_CODE_EFFORT_LEVEL` 有設時 stderr 警告它會蓋過 effort（bats 設與不設各一例）；--resume／--handoff 換掉舊列、作廢舊 agent ID、產出續作提示，且舊 ID 有記錄時 stderr 第一步要求先停掉它（TaskStop <id>）（檢查：bats）
- [ ] AC4 子代理模式下 kind 不是 claude（角色檔、--kind、DK_REVIEW_KINDS、brief 審查欄 kinds:）一律在派任何人之前失敗（審查欄 `kinds:` 由 dk-brief-check 對子代理任務 FAIL；dk-review／dk-brief-review 在熔斷過濾之前就檢查整份名單），訊息指名是哪個設定、可怎麼改；`DK_LEADER_KIND` 非 claude 時 dk-task-new --staff subagent 被拒（檢查：bats，且驗證沒有任何派工單產生）
- [ ] AC5 佇列任務一律 panes：佇列中的短名帶 `--staff subagent` 被拒；專案預設為 subagent 時佇列任務建成 panes 並在 stderr 與 process.md 說明（檢查：bats）
- [ ] AC6 子代理任務的 dk-msg 記 messages.log、不呼叫 herdr。給員工的內容一律用絕對路徑且註明不要跑 dk-msg。對員工：有記錄 agent ID → exit 0，stderr 印「SendMessage 給 <id>」與內容；沒記錄 → exit 非零，訊息指出先 `dk-sub id` 或用 `dk-spawn --resume`／`dk-wave-close --agent` 後補派。`dk-sub id <agent> <agentId>` 記 ID；`dk-sub done <agent>`：agent 要在 `.panes`、state 為 `status: done` 且 dev 通過現行 state 格式檢查（report 存在、touched 形狀）才記 `sub-done` 與 `<agent> -> <leader> [DONE]`；依本次 wave-open 之後的 sub-done 紀錄，本波非「待命」dev 全完成時記 `dev-done wave N`，返工後再交再記一次（檢查：bats）
- [ ] AC7 同一專案同時只能有一個進行中的子代理任務（第二個 dk-task-new 被拒並指出是哪一個）；沒有 HERDR_PANE_ID 時 dk-* 找得到該任務，`dk-resume <任務>` 可重新綁定；dk-watch 在子代理任務不啟動守望（檢查：bats）
- [ ] AC8 子代理模式且有獨立 worktree 時，dk-wave-open 快照主樹 HEAD 與每個未提交檔的內容雜湊；dk-wave-close 時主樹（.dkbo/tasks、.dkbo/.sessions、.dkbo/decisions.md 以外）有新的髒檔、原本髒的檔內容又變、開波時髒、結波時變乾淨，或 HEAD 移動且帶到這些以外的檔，就拒絕並列出路徑，訊息註明可能是別的任務結案、`--force` 會一併跳過其他閘（檢查：bats 三例：新檔、舊髒檔再改、多一個 commit）
- [ ] AC9 README.md、README.en.md、.dkbo/README.md、run／plan／init skill 篇、LEADER.md、PROTOCOL.md 寫明怎麼選、差別與限制：僅 Claude、無守望（沒有 BLOCKED／LIMIT／TIMEOUT 推送、整波逾時）、員工沒有 dkbo guard、不能指定 cwd 與 kind、/clear 後不會自動補回進度（要重叫 /dkbo-run 跑 dk-resume）、舊子代理能否續傳文件未載明故用 --resume 重派、`CLAUDE_CODE_EFFORT_LEVEL` 有設時蓋過呼叫的 effort、reviewer 唯讀只靠提示約束、同時只一個任務、雜務／BOSS／佇列仍需 herdr、effort 需支援 effort 參數的 Claude Code 版本、派工提示禁止再開子代理；`changes/2026-12-27-submode.md` 照 changes/README 格式（檢查：bats 文件斷言）
- [ ] AC10 暫存專案實跑一個小任務（領導用本分支腳本，員工與 reviewer 為真子代理），完成合併；結果與沒跑到的項目寫進 report.md（檢查：report.md 的驗證段與該暫存專案的 process.md 摘要）
- [ ] AC11 起點紅燈清單（改任何檔前在 04a619a 跑全套，存 `.dkbo/tasks/2026-12-27-submode/state/baseline-red.txt`）以外沒有新紅燈（檢查：全套 bats 與該清單比對）。shellcheck 本機沒裝（不得裝依賴），由分支 CI 驗；結波 gate c 只因清單內紅燈失敗時用 --force 並記 process

## 檔案所有權
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend | .dkbo/**, tests/**, README.md, README.en.md, changes/** | — | — |
| qa | — | .dkbo/**, tests/** | — |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| 子代理模式 CLI | backend@波1 | qa@波2 | `DK_STAFF_MODE`、`--staff`、`DK_STAFF`、`<任務>/spawn/<agent>.md`、`dk-sub id <agent> <id>`、`dk-sub done <agent>`、AC1–AC8 的訊息行為 | 動它要先 ESCALATE |

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | AC1–AC8、AC11 與對應 bats（tests/unit/58 之後的新檔） | L | 新測試綠、無新紅燈 | 預設 |
| 2 | 實作 | backend | AC9 文件、changes、文件斷言 bats（另一次派工） | M | 文件斷言綠 | 預設 |
| 2 | 驗收 | qa | 逐條核對 AC1–AC9，照文件以暫存專案走腳本流程（子代理派工除外，由領導做 AC10） | M | 每條有驗證方式 | |

AC10 由領導在波 2 之後親自執行（子代理員工不得再開子代理；不屬於成員工作）。
