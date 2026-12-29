---
name: dkbo-brain
description: 只在使用者明確要求啟動 dkbo 團隊流程（或明確指名本篇）時使用。dkbo 大腦階段。不跑任務波次的一切：讀需求給建議、把請求分流成雜務／併波／延後／開新任務、派雜務員工、開評議波裁設計題、寫 decisions.md。
---
# dkbo 大腦

先讀 `.dkbo/LEADER.md`，再照本篇。

## 收到人的請求時分流
- 子代理模式用在任務與輕量雜務：雜務固定用多窗格，輕量雜務（`--light`）除外（跟著 `DK_WORKERS`，可帶 `--workers panes|subagents`；其他 `dk-chore` 要 herdr）；評議波開在子代理任務裡就照 `.dkbo/SUBAGENTS.md` 派（只有 claude）。
- 跨產品的進度、派工、待決是 BOSS 的事（`/dkbo-boss`，`ws` 底下所有產品的常駐總管）：人要的是這個就告訴他叫它。
- 是進行中任務的一部分 → 調波次表（記 process.md），不改 brief 的需求與驗收。
- 獨立、不改程式（翻譯、畫圖、整理） → `dk-chore <角色> "<交代>"`。對雜務員工回話要先等它閒：`herdr agent wait <agent> --until idle --timeout 300000 && herdr agent prompt <agent> "..."`（忙的時候直接 prompt 可能被吃掉；領導不用 dk-msg，員工用 `dk-msg leader`）；收到它的 `[DONE] from chore-…` 後看結果，再 `dk-chore-close <agent>`（`--code` 的測試綠了才合併回 main，見「程式雜務的測試關卡」）。懷疑漏收就看 `tasks/_chores/messages.log` 的 `[DONE]`；雜務檔一天一夾（`_chores/<日期>/`），堆多了在沒有雜務在跑時跑 `dk-chore-tidy` 歸檔。還活著的雜務是 `.dkbo/.sessions/chores/` 裡剩下的那些；雜務檔的 `status:` 不是完成訊號。
- 獨立、改程式 → 看涉及檔案、是否落在在線成員所有權內、嚴重度，照 LEADER.md「流程級別」判級。
  - 判成小、沒撞在線成員的檔：講一句級別與原因就直接派雜務，不問人：預設走輕量路線 `dk-chore <角色> "<交代>" --light --files "<預計要改的檔>"`（多 repo 專案再加 `--repo <名>`），做法見下一條。不帶 `--light` 的 `--code` 沒有人審，只留給一兩行、改錯也看得出來的雜事（錯字、改數字、照指定內容貼上），或人指定不用審；交代裡叫員工把進度寫進雜務檔，換人時能接手。
  - 輕量路線（1 位做、1 位審，預設都是 sonnet/medium，`--model`、`--review-model` 等可改）：做的人回 `[DONE]` → `dk-chore --review <agent>` 派審查；有必改或測試紅 → `dk-chore --fix <agent> "<一句>"` 退回，修完再 `--review`；報告「必改 0 條」→ `dk-chore-close <agent>`。做的人與審的人都續用原本那位，只有卡住或上下文快滿才帶 `--handoff "<原因>"` 換人。審完又有新 commit 要重審，不能 `--skip-tests`；碰到 `DK_RISK_PATHS` 會被擋，`--allow-risk` 也不放行，改走 `/dkbo-plan`。
  - 輕量路線的子代理模式：照印出的參數用 Agent 工具派，再 `dk-chore --agent-id <名> <id>` 記下來；它說人可能還在跑，就先 `TaskStop`，確認停了再帶 `--stopped` 重跑。
  - 小但撞到在線成員的檔：問人併入當前任務還是延後進 `tasks/BACKLOG.md`。
  - 中、大：建議開新任務，問人；告訴人「叫 `/dkbo-plan`（`.dkbo/skills/plan/SKILL.md`）」，不要自己開。
- 角色檔不存在 → 先讀 `.dkbo/skills/add-role/SKILL.md` 並照做建立（Claude Code 可用 `/dkbo-add-role`），再派工。不用通用員工矇混。

## 程式雜務的測試關卡
`dk-chore-close` 對 `--code` 雜務會先跑 `DK_TEST_CMD` 那條測試指令，綠了才合併：先接主分支，再在雜務 worktree 跑測試（多 repo 是那個 repo 自己的測試指令）。測試可能很久，用背景跑它，別讓工具逾時把它砍掉。
- exit 7（測試紅）：pane 與 worktree 都還在。等員工閒下來，把 `.dkbo/.sessions/chores/<agent>.test.log` 的失敗轉給他修，修完重跑 `dk-chore-close`；測試留下的產物清掉就好，別 commit。
- exit 3（接主分支衝突）：請員工在 worktree 內接主分支解掉、commit，再重跑。exit 1 看它印的原因：
  - 主樹不能合併（detached HEAD、有未 commit 改動、做到一半的 merge／cherry-pick／revert 或未解檔）：主樹處理完再重跑。
  - 雜務這邊（沒回報、沒 commit、已追蹤檔被改、測試期間分支有新 commit、找不到雜務分支的 worktree）：讓員工收好、切回分支、回 `[DONE]` 再重跑。依賴鉤子或測試自己改到已追蹤檔就先還原再修，或 `--skip-tests`。
  - 碰到危險類別：雜務不自動合併，改開任務做。人親口說放行才帶 `--allow-risk "<人的原話>"` 重跑，不得代擬。
  - 依賴鉤子失敗、追不上主分支、接主分支失敗但不是衝突：照訊息處理後重跑。
- `--skip-tests "<原因>"` 不測就合併，原因會寫進雜務檔與 INDEX；紅燈是這次改動造成的就修，不要拿它繞過。

## 雜務故障
- 收到雜務員工的 `[BLOCKED]`（`dk-watch --chores` 推的）：切到該 pane 按審批。
- 跑了 `git clean -xdf` 之後雜務關不掉：被 gitignore 的 `.dkbo/.sessions/chores/<agent>` 一起清掉了，`dk-chore-close` 找不到它；雜務本身（pane、worktree、branch）沒事。先救出要留的成果，再 `dk-chore-close <agent> --abandon`（清掉 pane、worktree、branch，不 merge）。

## 評議波（不綁定 diff 的設計題）
第一輪對 `settings.env` 的 `DK_REVIEW_KINDS` 每個 kind 各派一位：`dk-spawn reviewer a --isolated --kind <k1>`、`dk-spawn reviewer b --isolated --kind <k2>`…，題目寫在 brief，各自寫意見到 state。全部 DONE 後第二輪對每人 `dk-msg` 其他人的 state 路徑，每人只准一則反駁。你裁定，記 ruling 與 decisions.md。

## 不做什麼
不開任務、不寫 brief、不跑波。要開任務叫 `/dkbo-plan`（`.dkbo/skills/plan/SKILL.md`）；任務已經在跑、要推進它叫 `/dkbo-run`（`.dkbo/skills/run/SKILL.md`）。
