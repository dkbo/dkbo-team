# 本機成果走 PR 交付 — 需求原文

## 人的原話（2026-12-25～26，依序）

> 我應該已經有更新了你拉取一下

（人用雲端 session 做了 PR #1–#8，倉庫改成 `beta`／`master` 兩條長期分支：平常改動開 PR 進 `beta`，版號與發布交給 GitHub Actions，不直接推。）

領導建議：「讓這台的 dkbo 也照新規則走，任務做完自動開 PR 進 `beta`，由 GitHub 跑測試，綠了再合。這樣這台和雲端就能一起開發，互不衝突，這台也不用再花半小時跑測試。」並問要不要開這個任務。人回：

> 開這個任務，一路做到好

## 現況（領導查到的，不是人的話）

- 現在的 `dk-ship push` 只推主分支、只認 `origin/HEAD`（`master`）；`dk-ship pr` 是「一個任務一個 PR」，而且任務不能先在本機合併，任務紀錄（`.dkbo/tasks/`、INDEX、BACKLOG）沒有進 PR 的路，只能留在本機主分支，下次就分岔。
- 雲端 session 的實際做法：主樹停在自己的工作分支，任務照舊在本機合併進它，紀錄也 commit 在它上面，再把工作分支開 PR 進 `beta`，用一般合併。PR #7、#8 就是這樣來的。
- 這台主樹已切到工作分支 `host/vps`（從 `origin/beta` 開出）。
- `tools/pr-policy`：進 `beta` 的 PR 要附 `changes/` 小檔、不得改 `.dkbo/VERSION` 與 `CHANGELOG.md`；只有任務紀錄的改動不必附。
- `tests/run.sh --changed <base>` 看的是 `<base>...HEAD`，看不到還沒 commit 的改動；`dk-wave-close` 的測試閘是在 commit 之前跑。
- 這台有 `gh` 但還沒登入；真的開 PR 要等人登入之後。
- 之前有一次差點把本機的私有專案名隨任務紀錄推上公開倉，是人工發現的。
