Important 1 條

# reviewer-b 第 2 輪複看（波 1 返工）
## 規格合規
由另一位核對。上一輪三條 Important 逐條重跑重現步驟：
- 1（`--run` 中斷後假成功）✅ 修好。鉤子跑到一半砍掉，重跑會收掉重切、exit 0，接著 `dk-wave-open 1` 成功。留有未追蹤的檔時報錯、不刪，訊息寫了怎麼處理。
- 2（沒帶身分就能越權）⚠ 大部分修好。返工單列的指令都擋得住；含絕對路徑、`bash <路徑>`、`bash -c`、前面接 `cd` 或 `export`、放在 `if`／`for` 裡的寫法。同類的 `dk-boss` 等漏了，見下面 Important。
- 3（重派沒提醒停舊人）✅ 修好。`--handoff` 先印「先用 TaskStop 停掉舊的 old1，確認停了再派」，process 改記 `replaced subagent old1`。腳本停不了子代理，領導沒照做時兩人並存仍會發生，SUBAGENTS.md 已寫明。
- 誤擋：試了 15 種正常寫法（grep、cat、echo、commit 訊息提到指令名、`bash -n`、`dk-pending list`、照派工檔帶身分的 dk-msg 等），全部放行。

## Important
1. **guard 名單漏了 `dk-boss`、`dk-ws`、`dk-verify`** — `.dkbo/hooks/dk-guard` 的 `_sub_dk`；對照 `.dkbo/bin/dk-boss:804`、`.dkbo/bin/dk-ws:28`、`.dkbo/bin/dk-verify:16`
   - 觸發：這三支跟上一輪那幾支一樣，只靠 `DK_AGENT` 認員工。子代理沒帶身分跑 `dk-boss answer`、`dk-boss grant`、`dk-ws remote`、`dk-ws upgrade`，就會被當成人。
   - 後果：`dk-boss answer`／`grant` 就是 `dk-pending answer`／`grant` 的跨產品版，擋了一扇門、旁邊那扇沒關。只有機器上用了 BOSS 層才碰得到。
   - 已重現：帶 `agent_id` 的 `dk-boss answer 1A`、`dk-boss grant …`、`dk-ws remote x`，guard 都 exit 0。直接跑 `dk-boss answer 1A`：有 `DK_AGENT` 被擋；沒有就越過員工檢查，停在題號格式錯。我沒有備 BOSS 夾具，沒跑到真的寫入。
   - 建議：名單補 `dk-boss`（`status`、`pending` 除外）、`dk-ws`（`list`、`check` 除外）、`dk-verify`；AC10 與 SUBAGENTS.md 的名單一起補。可加一條測試：凡是 `bin/` 裡用 `DK_AGENT` 擋員工的腳本，都要在 guard 名單裡，之後新增才不會再漏。

## Minor
1. `.dkbo/bin/dk-leader` 的 `sub_clear`：會無聲刪掉被 gitignore 的檔。它用 `git status --porcelain` 判斷有沒有東西會不見，看不到 ignored 檔，而 `git worktree remove` 會一起刪。已重現：半成品 worktree 裡放一個 ignored 的 `.env`，重跑後不見、沒有提示。要有人在中斷與重跑之間放檔才會遇到。建議刪之前用 `git status --ignored` 列出來印一行，或把舊 worktree 改名留著。
2. 同一支：不核對那個 worktree 是不是 dkbo 切的。多 repo 只切到第一個就被砍時，後面 repo 的路徑還沒驗過；那裡若剛好是人自己的 worktree（別的分支），會被當半成品收掉，分支留著、ignored 檔不見。已重現；路徑要剛好相同，機率很低。建議收之前確認它的 HEAD 是 `refs/heads/dk/<短名>`，不是就報錯。
3. 同一支的鎖：依賴鉤子留下的常駐程式會一直拿著鎖。只在「上一次被砍」加上「鉤子起過 daemon」時發生：重跑一直回「還在跑，等它結束」，daemon 停了才解開（已重現，停掉後重跑成功）。正常跑完的不受影響，因為先看備妥沒才看鎖。建議訊息加一句怎麼找出拿著鎖的行程（例：`fuser <鎖檔>`）。
4. `.dkbo/hooks/dk-guard`：還有幾種寫法擋不到，實測都 exit 0：`nice dk-ship …`、`setsid dk-ship …`、`2>&1 dk-ship …`、`. /p/dk-ship …`、`P=/p/dk-ship; $P …`、`bash -o pipefail /p/dk-ship …`。檔頭註明 guard 不是安全邊界、已列 `eval` 與 `xargs`，這幾種沒列。前三種好補，其餘寫進已知限制即可。

## 測試
沒有跑專案的測試檔。重現都在 mktemp 夾具裡跑（腳本在 `/tmp/rvb`），沒有改 worktree、主樹或它們的 git 狀態。沒有起真的子代理。
