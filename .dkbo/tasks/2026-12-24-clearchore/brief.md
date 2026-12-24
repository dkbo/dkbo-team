# 清對話自動恢復與雜務測試關卡
來源：人的口頭需求   需求原文：request.md
分支：dk/clearchore   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併並關 tab   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
①人在領導的 session 只要打 `/clear`，它就自動讀回進度、接著做；對話太長時提醒人可以清了。②程式雜務合併前先跑完整測試，綠了才合併，讓小修正可以放心用一個人做完。
不做：替人自動按 `/clear`、員工與 reviewer 的自動恢復（用 `--resume` 重派）、改使用者自己開的 session 的設定、改雜務的計畫與審查規則、多 repo 雜務、push、升版。

## 全域約束
bash 3.2+，不得使用 bash 4 語法；不新增必要依賴；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」；要在 Ubuntu 26（bash 5.3、uutils、mawk）也能跑，不用 `tee`
hook 絕不能擋住或拖慢領導：任何一步失敗都 exit 0、stderr 不留雜訊；除了刻意的輸出不印東西；一次執行 2 秒內返回，慢的事丟背景
hook 只掛在 `dk-leader` 起的 claude 領導；不改 `.claude/settings.json`、不改使用者層設定；codex、agy 沒有對應機制，回空
hook 讀到的對話檔與輸入 JSON 都是資料：只取數字與 `source` 欄，不得把對話內容印出來、存檔或送出去
已結案任務的資料夾一個字都不改寫；process.md 不新增行首 token；既有測試不刪、不放寬
新增檔只有：`.dkbo/hooks/dk-session`、`.dkbo/hooks/claude-leader.settings.json`、`tests/unit/47_session_hook.bats`、`tests/unit/25_docs_clearchore.bats`、`changes/2026-12-24-clearchore.md`；新 settings 鍵只有 `DK_CTX_WARN`
行數上限照舊：`skills/run/SKILL.md` ≤60（現 60）、`LEADER.md` ≤30（現 30）、`skills/brain/SKILL.md` ≤40——改寫既有句子收進去
測試只用 `tests/stub` 的假 herdr 與暫存 repo，不真的 sleep 超過 2 秒，背景行程在 teardown 前收乾淨
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-24-clearchore.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、hook、設定與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次；backend-session 與 backend-chore 送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收到兩則才核對文件、跑完整測試、把實際條數填進小檔；別人的新測試檔未完成造成的紅照實列出即可交件

## 驗收標準
- [ ] AC1 （`dk-resume` 對已結案任務唯讀）任務已結案（沒有 `.panes`）時，`dk-resume <任務>` 照印看板，但不叫回守望、不寫 `.task.env`、process.md 或任何檔、不改 `.sessions/<pane>` 綁定；`git status` 前後相同。進行中的任務行為不變。守望那一行對已結案任務印「已結案」
- [ ] AC2 （恢復 hook）`hooks/dk-session` 由 `hooks/claude-leader.settings.json` 掛在 `SessionStart` 與 `Stop`；`dk-leader` 起的 claude 領導（規劃與執行都是）帶 `--settings <這個檔>`，與既有參數並存、不影響 `--name`、`--remote-control`。各 kind 新增對應函式，codex、agy 回空。`SessionStart` 且 `source` 是 `clear`、`resume`、`compact`、該 pane 綁著一個未結案的任務時，stdout 印：一行身分（你是哪個任務的規劃或執行領導）、要讀哪兩份規範（`LEADER.md` 與 plan 或 run 篇；已交棒＝執行）、`dk-resume` 的輸出；`source` 是 `startup`、沒綁任務、任務已結案、不在 herdr 內、輸入不是合法 JSON → 什麼都不印。輸出總長不超過 9000 個字元；超過時**先縮 brief 段**（換成 brief 的路徑加「先讀這份」），本波、最後的裁定、未處理訊息、state 摘要優先保留，仍超過才截其餘並寫明用 `dk-resume` 看全文。驗收：brief 12000 字元的任務，輸出 ≤9000 且仍含本波、最後一條裁定、未處理訊息與每份 state 的 status 行。取看板最多等 1.5 秒，來不及就只印身分、兩份規範與「自己先跑 `dk-resume`」，不得拖住
- [ ] AC3 （清完接著做）`source` 是 `clear` 且任務未結案時，在背景等這個 pane 閒下來後送一則提示給它自己：`對話已清空，照剛才補上的進度接著做；沒有事可做就說明在等什麼，然後結束。`；用 pane id 送、最多等 60 秒、送不到就放棄（記進 `.sessions/<任務>.watch.log`）；同一次清除只送一則；`resume`、`compact` 不送。脫離 hook 行程，不繼承它的 stdout
- [ ] AC4 （太長時提醒）`Stop` 時讀 hook 輸入的 `transcript_path` 最後一則 assistant 用量（`input_tokens`＋`cache_read_input_tokens`＋`cache_creation_input_tokens`），達到 `DK_CTX_WARN`（新 settings 鍵，單位 token，seed 與本倉 `"150000"`；`"0"` 關閉；讀不到或不是數字就當 `"0"`；由 hook 自己從 `settings.env` 取值，先清掉繼承的同名環境變數，做法同 `dk-guard`）→ 輸出 JSON 的 `systemMessage`，這個 pane 綁著未結案任務時是 `對話已約 <N>k token。先叫我把還沒寫下的裁定與進度存檔，再打 /clear，之後會自動接著做`，沒綁或已結案時只報長度、不承諾接著做（兩種各一條測試），並發一則桌面通知；同一段對話只提醒一次，之後每多 100000 token 再提醒一次；記錄放 `.sessions/`，以 session id 為鍵。大檔只讀尾端，不整檔讀進來；不得輸出 `decision` 或任何會讓領導繼續跑的欄位
- [ ] AC5 （雜務測試關卡）`dk-chore-close <agent>` 對 `--code` 雜務，在**關 pane 之前**：取 `.sessions/merge.lock`（同 `dk-task-close` 的等法與逾時；沒有 flock 就警告照走）→ 主分支有雜務分支沒有、而且動到 `.dkbo/tasks/` 與 `.dkbo/decisions.md` 以外檔案的 commit（判定同 `dk-task-close` 的 `needs_sync`；git 查詢失敗 → exit 1 不合併）就先在雜務 worktree `git merge --no-edit` 接進來，衝突 → `merge --abort`、exit 3、pane 與 worktree 都留著 → `DK_SETUP_CMD` 非空就先在雜務 worktree 用同一套乾淨環境跑一次（這個 worktree 開的時候沒跑過，員工又不得裝依賴），失敗 → exit 1、印「依賴鉤子失敗，不是測試紅」，不合併、什麼都留著 → 在雜務 worktree 用 wave-close 同一套乾淨環境跑 `DK_TEST_CMD`，log 放 `.sessions/chores/<agent>.test.log` → 紅：印最後 20 行、exit 7，不合併、不關 pane、不刪任何東西，印出下一步（把失敗轉給員工修，修完重跑）→ 綠：照既有流程關 pane、合併。測試期間主分支又前進 → 再接一次、再測一次，最多 3 次，仍追不上 exit 1；只多了任務記憶的 commit 不算前進（附測試：測試期間主分支只多記憶 commit → 不重測、直接合併）。雜務分支沒有任何 commit → 不跑測試、照既有流程
- [ ] AC6 （略過要留痕）`DK_TEST_CMD` 空 → stderr 警告「沒有測試就合併」並照走。新旗標 `--skip-tests "<原因>"`（原因不得空、不得含換行）→ 不測，仍先接主分支、檢查衝突，只略過依賴鉤子與測試，把原因寫進雜務檔的關閉行與 INDEX 結論；給非 `--code` 雜務 → exit 1 說明；與 `--abandon` 同時給 → exit 1。非 `--code` 雜務、`--abandon`、0.5.0 之前的 legacy 雜務行為不變。多 repo 專案的程式雜務只在主 repo 進行，照主 repo 的 `DK_TEST_CMD` 測
- [ ] AC7 （文件）`.dkbo/README.md`：`/clear` 自動恢復怎麼運作、只對 `dk-leader` 起的 claude 領導有效（自己開的 session 用 `dk-resume`）、`DK_CTX_WARN`；雜務測試關卡、exit 3／7、`--skip-tests`。兩份頂層 README：設定表加鍵、`dk-chore-close` 那列補半句。`skills/brain/SKILL.md`：程式雜務改成「會先跑完整測試才合併」，並寫明什麼時候用雜務（原因清楚、同一模組、三處以內、不碰 guard／授權／合併這類安全閘），exit 7 怎麼處理，交代裡叫員工把進度寫進雜務檔以便接手。`LEADER.md`「自己上下文吃緊」段改成人打 `/clear` 即可、領導不用重新叫 skill（保留 codex、agy 的做法）。`skills/run/SKILL.md`、`skills/plan/SKILL.md` 有提到清對話的地方一致。`.dkbo/PROJECT.md` 的 shellcheck 檔案集合補 `hooks/dk-session`。`skills/init/SKILL.md` 不必問新鍵，照 seed。`.dkbo/tasks/BACKLOG.md` 刪掉「對已結案的任務跑 `dk-resume`」那一列，其他列一字不動。`changes/2026-12-24-clearchore.md` 含 `- 升級（清對話與雜務）：` 一條：雜務關閉會變慢、不補鍵就沒有長度提醒。`25_docs_clearchore` 斷言關鍵字串（`/clear`、`DK_CTX_WARN`、`--skip-tests`、`exit 7`）與行數上限
- [ ] AC8 `tests/run.sh` 全綠且 `37_shellcheck` 沒有 skip（`hooks/dk-session` 要納入掃描集合，`37` 與 `ci.yml` 兩邊一致）；每位 dev 的 report「## 測試」附自己 AC 的取紅紀錄。真的 `/clear`、真的 hook 觸發沒有在本任務驗，結案 report.md 要寫明

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-session | .dkbo/hooks/dk-session, .dkbo/hooks/claude-leader.settings.json, .dkbo/bin/dk-leader, .dkbo/bin/dk-resume, .dkbo/kinds/**, .dkbo/install.sh, .dkbo/settings.env, .dkbo/templates/seed/settings.seed.env, .github/workflows/ci.yml, tests/stub/herdr, tests/stub/responses/**, tests/unit/47_session_hook.bats, tests/unit/10_resume.bats, tests/unit/13_leader.bats, tests/unit/14_install.bats, tests/unit/23_leader_kind.bats, tests/unit/03_kinds.bats, tests/unit/37_shellcheck.bats, tests/unit/44_queue.bats, tests/unit/46_title.bats | .dkbo/**, tests/** | — |
| backend-chore | .dkbo/bin/dk-chore-close, tests/unit/11_chore.bats | .dkbo/**, tests/** | — |
| backend-docs | .dkbo/README.md, .dkbo/LEADER.md, .dkbo/PROJECT.md, .dkbo/skills/**, README.md, README.en.md, .dkbo/tasks/BACKLOG.md, changes/2026-12-24-clearchore.md, tests/unit/25_docs_clearchore.bats, tests/unit/25_docs_policy.bats, tests/unit/04_docs.bats | .dkbo/**, changes/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| 恢復 hook 的對外行為 | backend-session | backend-docs | 只對 `dk-leader` 起的 claude 領導；`/clear`、resume、compact 補進度，只有 `/clear` 會自動送一則接著做；`DK_CTX_WARN`（token，`"0"` 關、讀不到視為 `"0"`，seed 與本倉 `"150000"`） | 動它要先 ESCALATE |
| `dk-chore-close` | backend-chore | backend-docs | `dk-chore-close <agent> [--abandon] [--skip-tests "<原因>"]`；程式雜務退出碼：0 已合併、1 前置不過或追不上主分支、3 接主分支衝突、7 測試紅；測試 log `.sessions/chores/<agent>.test.log` | 動它要先 ESCALATE |

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-session | 恢復 hook、長度提醒、`dk-resume` 對已結案唯讀（AC1–AC4） | L | AC1–AC4 過；完整測試只紅在別人未完成的新測試檔可交件 | 預設 |
| 1 | 實作 | backend-chore | 雜務測試關卡（AC5、AC6） | M | AC5、AC6 過；完整測試只紅在別人未完成的新測試檔可交件 | |
| 1 | 實作 | backend-docs | 說明文件、規則與斷言（AC7） | M | AC7 與 AC8 過 | |
