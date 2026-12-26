# subworker-backend-docs 報告（波 1）
## 做了什麼
- AC11。新檔 `.dkbo/SUBAGENTS.md` 集中寫子代理模式：選擇、需求、流程、派工、通訊、波與審查、guard、換 session、沒有的東西；標查證版本與官方文件。
- `README.md`、`README.en.md`、`.dkbo/README.md` 各加一節：怎麼選（設定、旗標、範例指令）、對照表、限制；把「一定要 herdr」的幾處改成有例外。
- `LEADER.md`、`PROTOCOL.md`、`ENTRY.md`、`CLOUD.md`、`status-schema.md`（`workers`）、run／plan／brain／init 篇各補子代理該怎麼做。行數上限沒動（run 60、plan 25）。
- `changes/2026-12-26-subworker.md`：功能、升級、測試條數（整波 +75）。
- 新測試 `tests/unit/25_docs_subworker.bats`（10 條）。
- 領導裁定後改 `tests/unit/21_version.bats`：放行清單與註解加 292，其他斷言沒動。
- 交件前照兩位 backend 的最終程式對過一次，補了：審查用 `--kinds "claude claude"`、開著波時 `dk-leader --run` 會拒絕（改用 `dk-resume`）、重派要 `--resume`／`--handoff`、`agent-id` 未記或過期的處理、`dev-done` 不另推給領導、`main-drift` 只看工作樹、`/dkbo-verify` 也要 herdr。
## 測試
### 紅
    tests/run.sh tests/unit/25_docs_subworker.bats
    not ok 1–4、6–10（例：「README.md 沒有「派工方式：多窗格或子代理」一節」；第 5 條當時沒有檔可查，空過）

收到的兩個 [BUG]（重現後才改）：

    tests/run.sh tests/unit/35_test_hygiene.bats
    not ok 1：tests/unit/25_docs_subworker.bats:69 ! grep …
    tests/run.sh tests/unit/21_version.bats
    not ok 2：README.md: '2.1.292' != .dkbo/VERSION '0.23.0'
### 綠
    tests/run.sh tests/unit/35_test_hygiene.bats tests/unit/25_docs_subworker.bats
    15/15 ok
    tests/run.sh tests/unit/21_version.bats tests/unit/25_docs_subworker.bats
    16/16 ok
    tests/run.sh tests/unit/25_docs_*.bats tests/unit/04_docs.bats
    1..176，沒有 not ok

交件前整套測試閘（`LC_ALL=C.UTF-8`，PATH 加 shellcheck，`tests/run.sh --changed origin/beta --shard 1/4`…`4/4` 並行）：2053 條中 2047 過、6 條紅：12「沒有 flock」、26「兩條都收」、39_procs 三條、45「pushurl」。與兩位 backend 報告在開工前 base 上查到的紅同一批（base 我沒有自己重跑）。
## 自我審查
- 根因（35）：第 5 條用 `! grep` 做否定斷言，bats 的 `set -e` 抓不到，那條斷言等於沒有作用。改 `refute_grep`。
- 根因（21）：我沒跑 `21_version`；它把三份 README 裡不在放行清單的 `x.y.z` 都當 dkbo 版號。排除過「改寫 README 寫法」：AC11 要寫最低版本，靠同一行帶 herdr 來躲過濾等於繞過檢查；照領導裁定改放行清單。
- Claude Code 的能力與限制只寫 brief「子代理的事實」有列的；其餘描述是 dkbo 自己腳本的行為，照程式核對。
## 疑慮
- `SUBAGENTS.md` 與 changes 小檔寫「整套流程的端到端實跑：尚未驗證」。波 2 的 AC12 跑完後要有人照結果改這兩處。
- `CLOUD.md` 寫雲端用子代理可不裝 herdr，標了（雲端未驗證）。
- 沒裝 herdr 就派不了雜務，brain 篇「判成小直接派雜務」在那種環境走不通；brief 只定「雜務固定多窗格」，沒有給替代做法，這裡沒有自己補規則。
## 返工（波 1 審查，fix2）
1. `SUBAGENTS.md` 列出 guard 擋子代理的指令（含 `dk-review`、`dk-brief-review`，`dk-process`、`dk-review-pack` 不擋）與殘留風險（資料夾沒信任時 guard 不跑）；README 三份的限制那一列各補一句；`.dkbo/README.md`「員工 guard」補子代理一條。
2. 重派段寫先停掉舊的子代理；run 篇第 0 步既有行內加一句（仍 60 行）。
3. 主樹警告改成也看 commit（`main-commits N`）。
4. changes 小檔測試條數改 +98，補 guard 一條。
另照 backend-flow 的返工改了交棒段：`--run` 重跑不再是「沒有副作用」，沒跑完的會收掉重切。
根因：第一版照 AC11 寫，guard 只寫了「沒信任不跑」、沒寫它擋什麼與不在時的後果；重派只寫了換 session 的情形，漏了同一個 session 裡舊的還活著。
### 紅
    tests/run.sh tests/unit/25_docs_subworker.bats
    not ok 11（g.txt 缺 dk-pending answer）、12（r.txt 缺「先停掉舊的」）、13（仍有「只看工作樹」）
    加 dk-review、dk-brief-review 的斷言後：not ok，g.txt 缺 dk-review
### 綠
    LC_ALL=C.UTF-8 tests/run.sh tests/unit/25_docs_*.bats tests/unit/04_docs.bats tests/unit/21_version.bats tests/unit/35_test_hygiene.bats
    1..190，ok=190、not ok=0
照返工單沒有跑整套。
### 疑慮
- 文件提到 `TaskStop`（照 `dk-spawn` 印的字）。brief「子代理的事實」沒有列它、也沒寫停子代理實測過，波 2 可以順便確認。
## 返工 2（fix3）
1. `SUBAGENTS.md` 的 guard 名單照 `hooks/dk-guard` 的 `SUB_RULES` 改（全擋、看子指令、放行），已知擋不到的一句帶過。
2. 交棒段：`--run` 重跑的處理、有 gitignore 檔的半成品改名 `<worktree>.kept-N`（結案不自動刪）、不是任務分支就報錯、鎖被佔用 `fuser`。
3. changes 小檔測試條數改 +108。
4. reviewer-a 第 2 輪的文件 Minor（`TaskStop` 不在「子代理的事實」）：三處提到的地方都標「未實測」，沒有拿掉，因為 `dk-spawn` 印給領導的就是這個字。
新增一條防漂移測試：照實跑 `dk-guard`，它擋子代理的每一支 `dk-*` 都要出現在 `SUBAGENTS.md`。
### 紅
    tests/run.sh tests/unit/25_docs_subworker.bats -f '返工2'
    not ok 1–4（guard 當時只擋 11 支、缺 dk-kind up、缺改名、TaskStop 沒標未實測）
### 綠
    LC_ALL=C.UTF-8 tests/run.sh tests/unit/25_docs_*.bats tests/unit/04_docs.bats tests/unit/21_version.bats tests/unit/35_test_hygiene.bats
    1..194，ok=194、not ok=0
照清單沒有跑整套。

# 波 2
## 做了什麼
照 `briefs/backend-docs.w2.md` 五項改，依據 qa report 的實測：
1. `SUBAGENTS.md` 與 changes 小檔的端到端「尚未驗證」→ 2026-12-26 用 2.1.358 跑成，寫明範圍：單波、一位 dev、沒有 qa 員工（「續傳訊叫 qa」沒在整套實跑裡走到）。
2. `TaskStop` 兩處「未實測」→ 實測可停、收 agentId、執行中的 Bash 一起停。`25_docs_subworker` 原本「每行都要有未實測」的斷言一起換掉。
3. 「權限與 guard」補一條：`claude -p` 沒有人答權限詢問會直接拒絕，無人值守用 `auto`。
4. 「換 session 或 /clear」補一條：沒先 `dk-resume` 會看到 `not running inside herdr`。
5. changes 測試條數 +108 → +112（`git grep '^@test'`：c6764e3 是 1978、現在 2090）；13_leader 15→17、25_docs_subworker 17→19。
## 測試
### 紅
    LC_ALL=C.UTF-8 tests/run.sh tests/unit/25_docs_subworker.bats -f 'AC12'
    not ok 1–3（SUBAGENTS.md 仍有「未實測」「尚未驗證」，沒有 claude -p 那句）
### 綠
    LC_ALL=C.UTF-8 tests/run.sh tests/unit/25_docs_*.bats tests/unit/04_docs.bats tests/unit/21_version.bats tests/unit/35_test_hygiene.bats
    1..196，ok=196、not ok=0、skip 9（別的任務的小檔已在出版時合成）
照返工單只跑這幾檔，沒有跑整套。
## 自我審查
- 只寫 qa report 與 brief「子代理的事實」有列的實測；沒改其他段落。改動 3 檔，都在所有權內。
## 疑慮
- qa 觀察的錯誤訊息（`not running inside herdr` 沒提示 `dk-resume`）本波只補文件；程式不改是領導已裁定的。

## 補充：模型與識別碼的寫法
- 領導追加：公開檔、report、state 只寫模型別名，不寫完整識別碼、agentId、session id。
- 用樣式比對掃過我所有權內的文件、兩支測試、自己的 state 與 report：沒有找到，沒有改公開檔，也沒有重跑測試。
- 返工單 `backend-docs.w2.md` 五項即上面「波 2」段，已交。

# 返工（波 2，qa Minor）
## 做了什麼
`SUBAGENTS.md:96`「連 `bash` 都跑不了」→「連 `bash check.sh` 這類跑測試的指令都被拒」。只改這句，沒動測試與條數。
## 測試
### 紅
    grep -nF '連 `bash check.sh` 這類跑測試的指令都被拒' .dkbo/SUBAGENTS.md（另查舊句 '連 `bash` 都跑不了'）
    改前：新句找不到，舊句在第 96 行
### 綠
    同一條 grep；LC_ALL=C.UTF-8 tests/run.sh tests/unit/25_docs_subworker.bats
    改後：新句在第 96 行、舊句沒有；1..19，ok=19、not ok=0
## 自我審查
- 根因：我照抄了 brief「子代理的事實」的概括寫法，沒對照 qa report 列出的實際被拒指令。
- 這次照返工單只改一句，沒有替它加 bats 斷言，紅綠用一次性的 grep。
## 疑慮
- `brief.md`「子代理的事實」的 `claude -p` 那條仍是同一個概括寫法；那是領導的檔，我沒動。

# 波 2 第二批（backend-docs.w2b.md）
## 做了什麼
1. `SUBAGENTS.md` guard 段：`dk-resume` 從「其他照常」拿出來，寫明子代理只能跑不帶名字的；guard 沒跑時，帶著派工檔的 `DK_*` 跑，腳本自己也只看不綁。殘留風險那條同步補例外。對照 backend-flow 波 2 的 diff（`dk-guard`、`dk-resume`）寫。
2. `25_docs_subworker` 的 TaskStop 斷言改成只看含 `TaskStop` 的行。
3. changes 測試條數 +112 → +117（`git grep '^@test'`：c6764e3 是 1978、現在 2095）。
## 測試
### 紅
    第 1 項：LC_ALL=C.UTF-8 tests/run.sh tests/unit/25_docs_subworker.bats -f '不帶名字的 dk-resume'
    not ok 1（`dk-resume` 仍列在「其他照常」）
    第 2 項（暫存目錄副本，加一行與 TaskStop 無關的「未實測」）：舊斷言 not ok 1
### 綠
    第 2 項同一份副本換新斷言：ok 1；再加一行含 TaskStop 的「未實測」仍 not ok
    LC_ALL=C.UTF-8 tests/run.sh tests/unit/25_docs_*.bats tests/unit/04_docs.bats tests/unit/21_version.bats tests/unit/35_test_hygiene.bats
    1..197，ok=197、not ok=0、skip 9（別的任務的小檔已在出版時合成）
照返工單沒有跑整套。
## 自我審查
- 根因：上一版照當時 guard 的放行表寫「`dk-resume` 照常」，沒去看帶名字時它會寫綁定。
- 腳本那一層只在帶著派工檔環境變數時生效，文件照這個條件寫，沒有寫成一定擋得住。
## 疑慮
- 無。
