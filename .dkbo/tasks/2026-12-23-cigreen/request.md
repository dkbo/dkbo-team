# CI 修綠 — 需求原文

## 人的原話（2026-12-23，依序）

> 2 小範圍的部分也需要自動處理到結束的，例如我會說，開始自動修 issue

領導提議第一批先修 CI，問「要我現在就開始自動修，第一批先修 CI 嗎？」。人回：

> 自動修issue

另外人說過：

> 之後不需要看畫面了

## 領導查到的現況（不是人的話）

- GitHub Actions 在 master 的 `shellcheck` 與 `bats` 兩個 job 都紅：a478669、8adbf0e、9c9f78e 三次推送都是；上一次全綠是 60053b9（2026-10-24）。CI 記錄檔要登入，看不到。
- 本機仿 CI（淺層 clone、無 herdr 環境、PATH 有 shellcheck 0.12.0）跑 `tests/run.sh`：1139 條只紅 1 條，`37_shellcheck.bats`「全域約束的檔案集合 shellcheck 零警告」。
- shellcheck 0.12.0 對 CI 的檔案集合有 12 條：SC2337 十一條（pipefail 下 `… | grep -q` 有競態）、SC2329 一條（函式只經 trap 呼叫，誤報）。0.9.0 是 0 條。推測是 runner 映像升級了 shellcheck。
  - SC2337：dk-brief-review:94、116；dk-spawn:96、176；dk-task-close:152、321；dk-task-new:36、54、60；dk-watch:19、136
  - SC2329：dk-msg:265（`queue_leave`）
- BACKLOG 兩條順手一起：`.github/workflows/ci.yml` 的 shellcheck 清單沒有 `tools/changelog-release` 與 `hooks/dk-guard`；`25_docs_policy` 的全形括號配對斷言在 `LC_ALL=C` 下會紅。
