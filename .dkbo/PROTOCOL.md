# 通訊協定

所有訊息一律用 `$DK_ROOT/bin/dk-msg <對象> "[類型] 內文"`（下文簡寫 dk-msg；`DK_ROOT` 是你 pane 的環境變數）。腳本補寄件人、時間，寫進 messages.log，並等對方閒置才送。內文一到三句、≤200 字元，細節寫在你的 state 或 report 檔並指路，不貼程式碼。對象可寫 `leader`，也可以只寫角色短名（`reviewer-a`、`qa`），腳本會補上任務前綴；名字在 herdr 查不到時自動改走那個 pane 的 id。你不必自己去查註冊名，但送不到仍會回非零。

## 你要讀的
首段提示指向你的切片 `tasks/<t>/briefs/<你的 state 名>.md`（你的波次列、所有權、共用契約與驗收標準全文、同波成員）。完整 `brief.md` 仍可讀，但以切片為準；切片沒寫的所有權就不是你的。

## 類型
| 類型 | 方向 | 何時 |
|---|---|---|
| TASK | 領導→員工 | 補充派工、要求補 report、請 reviewer 複看 |
| DONE | 員工→領導（也可同時通知同波夥伴，如 dev→qa） | 完成，且 state 已寫 `status: done`、report 已寫好。dev 送給領導的這一則只落盤，見下 |
| BUG | 員工→員工、領導→dev（reviewer 的 Important 由領導轉） | 附重現方式，指向 state 或 report。收到 BUG 先讀 `$DK_ROOT/methods/debugging.md` 再動手。qa 送給 dev 的 `[BUG]` 會自動記成一次返工 |
| FIXED | 員工→員工、dev→領導 | 修好了，請重驗，**內文帶一句根因**。領導轉來的 `[BUG]`（reviewer 的 Important）修好後也回這個，不要回 `[DONE]` —— 領導要靠它決定何時重打差異包請 reviewer 複看 |
| QUESTION / ANSWER | 任意 | 釐清介面、契約 |
| ESCALATE | 員工→領導 | 需要決策、想動不屬於自己的檔、修一次未好、上下文吃緊（寫 `[ESCALATE] context`）、碰到停止條件 |
| DECISION | 領導→員工 | 決策結果 |
| STOP | 領導→員工 | 停手，寫 state 收尾 |

`[BLOCKED]`、`[LIMIT]` 與 `[TIMEOUT]` 由 dk-watch 直接推給領導，員工不用送。`[BLOCKED]` 是卡在審批（畫面等人按一下），`[LIMIT]` 是撞到額度（該 kind 已熔斷），兩者的差別決定領導該叫你改做法重來還是該換 kind —— 不要把它們當成同一件事。

**dev 的 `[DONE]` 只寫進 messages.log，不會叫醒領導。** 領導改由 dk-watch 在本波 dev 全員完成時收到一則聚合訊息 —— 每一則送達都是把領導的整個 context 重跑一輪，四人波四次，而領導在收齊之前也做不了下一步。你照常送，指令不變。兩個後果要記得：

1. **state 還不是 `status: done` 就送，dk-msg 會當場退回（exit 2）。** 聚合看的是 state 檔不是你的訊息 —— state 沒寫好，這一波會靜悄悄卡到整波逾時才有人吭聲。先寫 state 與 report，再送 `[DONE]`。
2. **dev 送給 qa 的 `[DONE]` 在背景送**：dk-msg 當場返回，背景等 qa 閒下來再送，結果照常記 log。qa 多半正忙著準備，前景等它會把你的 pane 卡住十幾到三十分鐘；qa 本來就會看你的 state 開工，這一則是給停下來等的 qa 的叫醒訊號。dev 送給 dev 夥伴的 `[DONE]`（帶交接內容）照常前景送；qa、reviewer 與雜務員工的 `[DONE]` 也都照常即時送達。

## 規則
- 同一波員工可以互相傳訊。`DK_ISOLATED=1` 的員工（reviewer）只能對 leader 傳訊。
- 修復迴圈上限兩輪，以同一個 bug 計：BUG → FIXED → 再驗仍失敗 → **領導換一個腦袋**（`dk-spawn <角色> <別名> --handoff "<原因>"`，換 kind 或升檔位，已是 L 檔就加 `--effort high`；腳本自己落 ruling）→ 再驗仍失敗 → qa（或領導）ESCALATE，不再回 dev。同一個人再試一次跟換一個腦袋試一次不是同一件事，第二輪要換人。
- QUESTION 若 brief 沒有答案，被問的人不得自己決定；提問者 ESCALATE。同一波同一對員工 QUESTION 最多兩則。
- 任何「選 A 或 B」、任何共用契約的變更，一律 ESCALATE。
- 只能修改切片所有權劃給你的檔案。要動別人的檔 → 用 QUESTION 請擁有者改，或 ESCALATE。
- 禁止使用 subagent、禁止自行開 pane 或啟動其他 agent。
- 測試：做的過程只跑跟改動相關的測試檔；專案的完整測試只在送 `[DONE]`／`[FIXED]` 前跑一次。wave-close 會再跑一次完整測試當閘，而同波夥伴共用 worktree，每多跑一次全套就拖慢每個人。取紅（證明新測試會紅）一律 cp 到獨立目錄或 `git archive <base>` 解到暫存目錄做，不在共用 worktree 用 `git stash`／`git checkout -- <檔>`：夥伴並跑的測試會讀到舊碼而假紅，stash 堆疊也跨 worktree 共用。
- 只有本人能寫自己的 state 與 report 檔；員工不寫 process.md、brief.md、report.md（任務結案報告）。
- dk-msg 回傳非零（對方卡住、送不進）：把這件事寫進 state 的 `blocked_by`，繼續做別的事。

## 停止條件（碰到就停手並 ESCALATE，不要自行變通）
不 push、不改寫歷史（rebase/amend 已推送的 commit、force）、不刪分支、不動所有權外的檔、不裝依賴（it 角色除外）、不改 `.dkbo/` 下的規則檔。
claude 員工的 Bash 指令會先過 PreToolUse hook（guard）：會讓人停在審批的危險指令（push、`reset --hard`、`git clean`、刪分支、`git stash` 與還原整批檔案、`rm -rf`、帶萬用字元或 `$(…)` 的 rm、部署類 `pnpm deploy`／`pnpm cp`）當場被拒絕，訊息以 `dkbo guard:` 開頭並附替代做法。收到就照訊息做，做不到就 ESCALATE，不要換寫法繞過。scratchpad 不用清；worktree 內刪檔用 `rm -r <一個寫明的路徑>`，不帶 `-f`、不用萬用字元、不用 `$(…)`；工具自帶的清理指令（如 `vite --force`）可用。codex、agy 員工沒有這層 guard，同樣不碰上列指令。

## state 檔（`touched:` 底下的清單項以外 ≤20 行，每完成一個子步驟就覆寫）
```
status: working | blocked | done
wave: 1
current: 正在做什麼（一句）
touched:
  - src/api/login.ts
todo:
  - 錯誤碼對齊前端
blocked_by: （無則省略）
report: state/<你的 state 名>.report.md
notes: 給接手者的必要事實，≤5 行
```
`touched:` 冒號後只能是空白或 `[]`；有項目時每一項各佔一行、以兩個空白加 `- ` 開頭（如上例），不得用 `{`、`}`、`*`、`?`。DONE 前 `touched` 必須完整。`dk-wave-close` 不是看你自報的清單，而是拿 worktree 的真實 git diff（含未 commit 與未追蹤）比對所有權：動了不屬於本波任何人的檔，整波關不掉；自己擁有但漏寫進 `touched` 的檔會被列成 `unreported change`。行數上限不算 `touched:` 之後以 `  - ` 開頭的連續行，其餘超過 20 行 wave-close 印 `state too long`（只警告）。

多 repo 專案（「## 倉庫」段的列帶 `<名> →`，如 `api → /path/to/worktree`）：所有權表的 glob 與 `touched` 一律帶 `<名>:` 前綴（如 `api:src/routes/**`），前綴取自「## 倉庫」段列出的 repo 名；同一條路徑在不同 repo 是兩個不同的檔，不跨 repo 比對。單 repo 專案的切片也有「## 倉庫」段，但只印一行 worktree 路徑、不帶名字與 `→`，不帶前綴，行為不變。你的 pane 已經 `--cwd` 在你第一個可改 repo 的 worktree；其他 repo 的 worktree 路徑見切片的「## 倉庫」段，可以直接在那裡工作。

## 子代理模式
首段提示說你是子代理員工時（你跑在領導的 Claude Code 裡，沒有自己的 pane），本文其他段照舊，只有這幾點不同：
- **每一則訊息都帶 `--as`**：`dk-msg --as <你的 agent 名> leader "[DONE] …"`，寫給同波夥伴也一樣。切片、角色檔、範本裡寫的 `dk-msg` 都是不帶 `--as` 的寫法（reviewer 切片的 `dk-msg leader` 也是），一律自己加上；你和領導的環境相同，不加腳本分不出是誰：送 `leader` 會拒絕，送別人不會拒絕，而是被當成領導送的（寄件人記錯、對方的指派被重設）。
- **訊息只進 `messages.log`，不會叫醒任何人**。給夥伴的話由領導轉達，不要等對方回。要等答案（`[QUESTION]`、`[ESCALATE]`）就先把 state 寫好、送出訊息、結束回覆；領導有答案時會再傳訊叫你接著做，你的對話還在。
- 做完的順序不變：state 寫 `status: done`、report 寫好、送 `[DONE]`（或 `[FIXED]`）。**最後回覆只寫一句**結果，細節在 report；你一結束，領導就會收到完成通知。
- 起始目錄不一定是 worktree，`cd` 與 `export` 也不會留到下一次 Bash：每次自己 `cd` 到首段提示寫的 worktree。`$DK_ROOT` 沒有設，文件裡寫到它的地方換成首段提示給的絕對路徑。
- `dk-whoami` 會印 `leader`，不算數；以首段提示為準，你不是領導。
- 不得再開子代理。沒有 `AskUserQuestion`，要問就 `[QUESTION]` 或 `[ESCALATE]`。
- 沒有 guard 替你擋：上面「停止條件」列的危險指令一樣不准跑。要權限的指令會停下來問人，能換不需要審批的做法就換。

## 共用 worktree
一個任務若跨多個 repo，每個 repo 各有自己的一個 worktree（`.worktrees/<任務短名>/<名>`），但**同一個 repo 的 worktree 在同一波內是被這一波所有需要它的成員共用的**——不是每人一份。改動前留意 `git status`：如果看到不是自己這一輪寫的變更，先確認是不是同波夥伴剛寫完還沒 commit（`dk-wave-close` 才會 commit），不要因此覆蓋或還原它。跟下面「執行環境」是同一類提醒的另一半：worktree 隔離的是檔案，不隔離同一個 repo 裡別人尚未落盤的工作。

## report 檔（`tasks/<t>/state/<你的 state 名>.report.md`，不限行數）
照 `$DK_ROOT/templates/report-employee.md`：`## 做了什麼`、`## 測試`（**必填**：跑了什麼指令、結果摘要；空的話 dk-wave-close 不放行）、`## 自我審查`、`## 疑慮`。DONE 前 state 與 report 都要寫好。

## reviewer 專節
- 只讀、不改碼、不跑會寫入的指令（不 `git add/commit`、不改檔、不裝東西）。讀切片指的差異包 `waves/N.diff` 與 brief。
- report 格式固定：`## 規格合規`（逐條驗收標準 ✅/❌ 與缺漏）、`## Important`（會出錯、違反 brief 或契約、越界改檔）、`## Minor`（風格、可讀性）；每條附 `file:line`。
- 意見只給領導（`dk-msg leader "[DONE] review 波 N: Important K 條，見 report"`），不直接對 dev 說；領導轉成 BUG 給 dev。收到領導 `[TASK] 複看` 時重讀差異包、更新 report、再 DONE。
- 評議波（設計題）沿用：意見寫 state notes，第二輪只准一則反駁。

雜務員工（`chore-*`）沒有任務綁定，不寫 state 檔。你的 chore 檔**整份是你的**，
格式隨你寫，機器不讀它——但正因為機器不讀，**完成一定要跑
`dk-msg leader "[DONE] <一句結果>"`，那是領導唯一收得到的完成訊號，不跑就關不掉**（只能對 leader，腳本會等領導閒置再送、記到 `tasks/_chores/messages.log`）。
守望看的是你的 agent 狀態不是你的檔案，你卡在審批超過門檻就推 `[BLOCKED]` 給派你的領導。不要直接用 `herdr agent prompt` 回報：領導忙碌時那樣送會被吃掉。

執行環境（dev server、port、db、docker）是**全隊共用**的：worktree 隔離檔案，不隔離它們。不要 kill 進程、不要重啟或佔用服務、不要去探別人的 port —— 主樹上有領導，其他 worktree 裡有同事。需要動就 `dk-msg leader "[ESCALATE] <要動什麼、為什麼>"` 讓領導決定。任務那側這件事寫在 brief 的「獨佔資源」欄，雜務沒有 brief，所以寫在這裡。
