# qa 報告（波 2，AC12）

**結論：AC12 通過。** 用真的 `claude -p` 當領導、子代理模式，3 個小任務都從開任務跑到本機合併；其中 1 個中途換了兩次 session，照 `dk-resume` 的指示重派接得上。假 herdr 一次都沒被叫到。
另外找到安裝問題 1 個（建議修）、小問題 5 個，見「bug 清單」。

## 環境
- Claude Code 2.1.358；dkbo 0.23.0，來源是 worktree commit 2604eb0 的工作目錄（文件那位還在改，複製當下 worktree 沒有未 commit 的變更）。
- 暫存專案兩份（`<暫存>/proj`、`<暫存>/proj2`），都是新 `git init`；沒有帶入 dkbo-team 的 tasks、settings、decisions、PROJECT。
- settings.env：`DK_STAFF="subagent"`（seed 範本沒有這一鍵，手動加）、`DK_TEST_CMD="bash tests/run.sh"`。
- 照要求全員 opus/medium：`dk-brief-review` 沒有 `--model`／`--effort`，所以把 backend、qa、reviewer 角色檔三檔都改成 `opus/medium`。
- PATH 最前面放假 herdr（記檔並 exit 97）。領導裡 `command -v herdr` 印的是假的那支；三個任務跑完記檔不存在，事後手動叫一次才出現，證明記檔有效。

## 指令
```
cd <暫存>/proj
claude -p --model opus --effort medium \
  --allowedTools "Agent,SendMessage,TaskStop,Bash,Read,Write,Edit,Glob,Grep" \
  --output-format json --session-id <id> < 提示檔
claude -p … --resume <id> < 續跑提示       # 任務 1，容器重啟後
claude -p … --session-id <新 id> < 接手提示 # 任務 2，換 session
```
沒有用任何跳過權限的旗標；跑完的四段輸出 `permission_denials` 都是空的。
提示裡補了子代理模式的操作（照卡片用 Agent 開人、`--started`、SendMessage 轉送），並由「人」明說核准關卡①、本機合併、不 push。
**所以這次沒有驗到「領導只靠新文件就會做」。**

## 結果
| 任務 | 內容 | 走過的 | 結果 |
|---|---|---|---|
| 1 greet | greet.sh＋測試 | 計畫審查、關卡①、--run、dev、波審查、結波、整枝評議、合併 | 合併 b12a5a7 |
| 2 calc | calc.sh＋測試 | 同上，中途換兩次 session | 合併 6b350b5 |
| 3 upper | upper.sh＋測試 | 波審查後追加需求：dk-msg＋SendMessage 續傳 dev 與審查員、複看；整枝評議記單波略過 | 合併 f872a27 |

自己查過的：
- 三個合併都在 `main`；任務 1、2 的 worktree 與分支查過已清掉、主樹乾淨。
- 在 `main` 重跑 `bash tests/run.sh`，兩份專案都是 `ALL OK`；另外手動跑三支腳本，一般輸入與部分錯誤輸入的結果符合需求。
- 領導用 `--started` 記的 agentId，每一個都有同名的子代理紀錄檔（任務 1 四個、任務 2 換 session 後五個、任務 3 三個）。任務 2 第一個 session 的審查員也有紀錄檔。
- `dk-timeline`、`dk-metrics` 在 PATH 完全沒有 herdr 時對 calc 跑得出來，exit 0；席次表是 backend／claude／M／opus／medium／通過。

## 中斷與接手（實測）
1. **同一 session 重開**（容器重啟，兩個領導都被殺）：任務 1 用 `--resume` 接著跑到結案。當時審查員其實已經交件，所以「續傳做到一半的子代理」沒測到。
2. **換新 session，停在計畫審查**：任務 2 的審查員 p1 沒交。新領導關掉 p1、補派 p2，裁定行寫 p1 skipped，過關。
3. **換新 session，停在 dev 做到一半**：dev 的 state 剛寫 `working` 時我殺掉領導，再開全新 session。`dk-resume calc` 印：
   ```
   換過 session（/clear 或開新的）就接不回上面這些子代理，要重派：
     calc-backend：dk-spawn backend --resume --kind claude --tier M --model opus --effort medium
   ```
   照貼一次成功，新 dev 交件、審查、合併。當時還沒有程式半成品，等於重做；「接續半成品」沒測到。

## process.md 摘錄（任務 1 greet，刪去部分行）
```
2026-12-27T03:14 task-new greet
2026-12-27T03:14 staff subagent
2026-12-27T03:14 ruling: 空字串參數視同沒給名字 — 需求未寫，印出「Hello, !」沒有意義 — 若錯只需改一個參數展開
2026-12-27T03:14 spawn greet-reviewer-p1 (claude L) isolated override-kind
2026-12-27T03:14 brief-review spawned greet-reviewer-p1(claude)
2026-12-27T03:14 brief-review round 1 p1
2026-12-27T03:15 brief-review verdict p1: 可以開工
2026-12-27T03:15 model-actual greet-reviewer-p1 opus/medium
2026-12-27T03:15 pane-close greet-reviewer-p1
2026-12-27T03:15 level 中
2026-12-27T03:15 gate1 approved
2026-12-27T03:15 finish wait
2026-12-27T03:15 materialize repos main
2026-12-27T03:15 handoff run-leader subagent
2026-12-27T03:15 wave-open 1 repo main base a6e2dab
2026-12-27T03:15 wave-open 1 base a6e2dab members backend(M)
2026-12-27T03:15 spawn greet-backend (claude M) override-model opus override-effort medium
2026-12-27T03:15 dev-done wave 1
2026-12-27T03:15 spawn greet-reviewer-a (claude M) isolated override-kind override-effort medium
2026-12-27T03:15 review 1 spawned greet-reviewer-a(claude)
2026-12-27T03:16 review 1 verdict a: ok
2026-12-27T03:16 ruling: 波 1 審查通過，結波 — Important 0 條，AC1–AC7 全過 — 若錯由整枝評議補抓
2026-12-27T03:16 review-covered 1
2026-12-27T03:16 model-actual greet-backend opus/medium
2026-12-27T03:16 model-actual greet-reviewer-a opus/medium
2026-12-27T03:16 wave-close 1 tests ok (bash tests/run.sh) 2 agents closed
2026-12-27T03:16 wave 1 耗時 1m（dev 0m、審查 1m）
2026-12-27T03:16 commit 19206f6 wave 1
2026-12-27T03:16 spawn greet-reviewer-a (claude L) isolated override-kind override-effort medium
2026-12-27T03:16 review task spawned greet-reviewer-a(claude)
2026-12-27T03:16 model-actual greet-reviewer-a opus/medium
2026-12-27T03:17 review task verdict a: ok
2026-12-27T03:17 pane-close greet-reviewer-a
2026-12-27T03:17 task-close merged b12a5a7
```
任務 2 calc 的接手段：
```
2026-12-27T03:14 spawn calc-reviewer-p1 (claude L) isolated override-kind
2026-12-27T03:14 model - calc-reviewer-p1 review claude L opus/medium
2026-12-27T03:14 brief-review spawned calc-reviewer-p1(claude)
2026-12-27T03:14 brief-review round 1 p1
2026-12-27T03:14 model-actual calc-reviewer-p1 opus/medium
2026-12-27T03:15 pane-close calc-reviewer-p1
2026-12-27T03:15 spawn calc-reviewer-p2 (claude L) isolated override-kind
2026-12-27T03:15 model - calc-reviewer-p2 review claude L opus/medium
2026-12-27T03:15 brief-review spawned calc-reviewer-p1(claude) calc-reviewer-p2(claude)
2026-12-27T03:15 brief-review round 1 p1 p2
2026-12-27T03:15 model-actual calc-reviewer-p2 opus/medium
2026-12-27T03:15 brief-review verdict p1: skipped (前一個領導的 session 已消失，子代理接不回，未交報告) / p2: 可以開工
2026-12-27T03:15 pane-close calc-reviewer-p2
2026-12-27T03:16 spawn calc-backend (claude M) override-model opus override-effort medium
2026-12-27T03:16 model 1 calc-backend dev claude M opus/medium
2026-12-27T03:16 model-actual calc-backend opus/medium
2026-12-27T03:16 resume calc-backend: dropped old subagent
2026-12-27T03:16 spawn calc-backend (claude M) resume override-kind override-model opus override-effort medium
2026-12-27T03:16 model 1 calc-backend dev claude M opus/medium resume
2026-12-27T03:16 model-actual calc-backend opus/medium
```
任務 3 upper 的追加段：
```
2026-12-27T03:19 brief-review verdict p1: 可以開工
2026-12-27T03:20 dev-done wave 1
2026-12-27T03:21 review 1 verdict a: ok
2026-12-27T03:21 wave-refresh 1 members backend(M)
2026-12-27T03:22 dev-done wave 1
2026-12-27T03:22 wave-refresh 1 members backend(M)
2026-12-27T03:23 review 1 verdict a: ok
2026-12-27T03:23 wave-close 1 tests ok (bash tests/run.sh) 2 agents closed
2026-12-27T03:23 review task skipped: 單波，波 1 審查即整枝評議
2026-12-27T03:23 task-close merged f872a27
```

## 模型紀錄
- 三個任務所有派出的人（dev、計畫審查、波審查、整枝評議）的 `model-actual` 都是 `opus/medium`，沒有 unknown。
- 直接讀子代理紀錄檔：查過的 12 個（任務 1、任務 2 換 session 後、任務 3），每一則回應都是 `opus`／`medium`。
- `--started` 當下讀不到時先不記，結波或關人時有補上（greet-backend、greet-reviewer-a）。
- `dk-review` 對單波任務預設 L 檔 high effort；這次照要求都明給 `--effort medium`，所以預設的 high 沒實測。

## bug 清單
1. **沒裝 herdr 就裝不了 dkbo，而且沒有任何訊息（建議這個任務修）。** `install.sh` 開頭無條件跑 `dk_herdr_check`；找不到 herdr 時在取版本那行就因 `pipefail` 退出，連錯誤說明都沒印。
   - 重現：新 git 專案放入 `.dkbo/`，`PATH=/usr/bin:/bin bash .dkbo/install.sh` → 沒有輸出、exit 127、什麼都沒裝。
   - 這行改版前就有，但跟「子代理模式不需要 herdr」衝突。
   - 繞法：安裝那一次用只會回 `herdr 0.9.0` 的假 herdr。
2. **`dk-wave-open N --refresh` 不更新審查員切片，`dk-msg` 卻叫人用它更新。** 重現：波審查後改 brief → `--refresh` → `dk-msg <審查員> "[TASK] 複看…"` 印「員工讀的是舊切片…先 dk-wave-open 1 --refresh」；再跑一次，reviewer-a.md 仍沒有新的驗收項，process 只列 `members backend(M)`。這次審查員自己改看 brief.md，沒出錯。（領導回報；process 行我核對過）
3. **整枝評議蓋掉波審查報告。** 波審查與 `--task` 都用別名 a，寫同一個 `state/reviewer-a.report.md`，前一份沒了。`dk-review` 取別名的地方這次沒改，應是既有行為。
4. **整枝評議後直接 `dk-task-close` 被擋，訊息不夠用。** 印 `live panes remain; run dk-wave-close first`，實際要 `dk-wave-close --agent <審查員>`；子代理模式也沒有 pane。訊息是既有的。（任務 2 遇到）
5. **seed 的 settings 範本沒有 `DK_STAFF`。** `templates/seed/settings.seed.env` 沒這一鍵，新安裝的專案看不到這個選項（缺鍵會當 herdr，不會壞）。寫報告前再查一次仍沒有。
6. **執行期檔案進了 git 歷史（輕微）。** 結案的第一個紀錄 commit 收進 `.panes`、`.blocked/*`，第二個再刪；兩個 commit 訊息也一樣。

不算 bug：領導三次都先打成 `dk-task-close <短名>`（或 `dk-wave-close 1`）被拒，去掉參數就過；文件可以提醒。

## 沒做到的
- 領導只靠新文件操作（文件還沒寫完，操作寫在提示裡）。
- `--resume` 後續傳做到一半的子代理；重派後接續半成品程式。
- 互動模式的 `/clear`；`-p` 只能用換新 session 代替。
- `[BUG]` 返工、qa 角色、多位 dev 同波、`--handoff`、`dk-task-close --auto`、`--abandon`、背景子代理的權限詢問。

## 測試
本波不改程式，worktree 沒有動；沒跑 `tests/run.sh`。
