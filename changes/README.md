# changes/ — CHANGELOG 小檔

本倉的 CHANGELOG 不再由每個任務往 `## Unreleased` 節裡塞條目（並跑的任務會在同一個位置撞出機械式衝突）。
改成一個任務一個小檔，出版時由 `tools/changelog-release` 合成一個版本節。

## 小檔格式

一個任務一個 `changes/<任務資料夾名>.md`，雜務 `changes/<YYYY-MM-DD>-chore-<slug>.md`；`changes/README.md` 是說明、不參與合成；小檔沒有標題，非空行只能是 `- ` 開頭的條目或兩格空白縮排的續行／子條目；條目前綴沿用既有慣例（`feat(<範圍>):`、`fix(<範圍>):`、`docs(<範圍>):`、`test:`、`升級（<主題>）：`）；至多一條 `- 測試：+<M>（<檔> <條數>、…）`，不寫總數。

## 出版

```
tools/changelog-release <版本> --tests <N> [--date YYYY-MM-DD] [--dry-run]
```

- 先升 `.dkbo/VERSION` 與 README 的 `VER=`；`<版本>` 要等於 `.dkbo/VERSION`，`CHANGELOG.md` 還不能有 `## <版本>` 節。
- `--tests <N>` 是出版後 `tests/run.sh` 的 bats 總條數（出版前自己跑一次填進去；腳本不跑測試）。
- 新節標題 `## <版本> — <日期>`（日期預設今天），放在 `# Changelog` 標題區之後、所有 `## ` 節之前；內容依序是既有 `## Unreleased` 節的條目、各小檔（檔名排序）的條目（兩者都先去掉 `- 測試：` 行），最後一行 `- 測試：<N> bats（+<差值>；<任務短名> +<M>：<該小檔測試行括號內的文字>；…）`。差值是 `<N>` 減上一版節的測試條數；沒有任何小檔測試行時寫 `（+<差值>；無小檔測試明細）`。
- 合成後 `## Unreleased` 節與已合成的小檔都會被刪掉，`changes/README.md` 保留。
- 只動 `CHANGELOG.md` 與 `changes/` 的小檔；不 commit、不打 tag、不連網。`--dry-run` 把合成後的整份 CHANGELOG 印到 stdout，不寫檔、不刪檔。
- 這些情況一律 exit 1 且不改任何檔：`.dkbo/VERSION` 不等於 `<版本>`、已有 `## <版本>` 節、`--tests` 缺或不是整數、`--tests` 小於上一版、找不到上一個版本節的 `- 測試：<N> bats` 行、沒有任何 Unreleased 條目也沒有任何小檔、小檔有 `- ` 與兩格縮排以外的非空行（印出檔名與行號）、小檔有兩條以上的 `- 測試：` 行或測試行沒有 `+<M>`。

## 分支與自動發布

長期分支兩條：`beta`（平常開發，PR 都開到這裡）與 `master`（正式版）。版號由 CI 算，PR 不改 `.dkbo/VERSION` 與 `CHANGELOG.md`，只附一個小檔；有 `- feat` 升中間位，否則升最後一位。

| 時機 | CI 做什麼 |
|---|---|
| PR 合進 `beta`、快速檢測綠 | 打 `vx.y.z-beta.N`、開 pre-release |
| 在 Actions 對 `beta` 執行 `prepare-release` | 開 `release/x.y.z` 到 `master` 的 PR，版號、README、CHANGELOG 都改好 |
| 發布 PR 合進 `master`、測試綠 | 打 `vx.y.z`、開 Release，再把 `master` 自動合回 `beta` |

- 完整測試只在往正式版的路上跑：`release/*`、`hotfix/*`、`master`、到 `master` 的 PR、`v*` tag。
- 到 `beta` 的 PR 跑精簡版 `tests/run.sh --changed <base>`：固定的快速檢查，加上提到被改檔案的測試檔；動到 `tests/helpers.bash`、`tests/stub/`、`tests/run.sh` 就是整套。合進 `beta` 後只跑 shellcheck 與版本測試就出 pre-release。
- 想先測整套：本機跑 `tests/run.sh`（結波與結案跑的是 `tests/run.sh --changed origin/beta`），或在 Actions 對開發分支手動執行 `ci`。
- 本機怎麼交付：`settings.env` 設 `DK_PR_BASE="beta"`，在工作分支上做事，`dk-ship deliver "<原話>"` 開 PR 進 `beta`；`dk-ship auto-deliver on "<原話>"` 之後結案自動交付（見 `.dkbo/README.md` 的「PR 交付」）。
- 緊急修正：從 `master` 開 `hotfix/<名稱>`，修好並附小檔（只能是修正，不能有 `- feat`），推上去後對那個分支執行 `prepare-release`。合進 `master` 之後同樣自動發布、自動合回 `beta`。
- 自動合回有衝突，或 `beta` 有分支保護時，`beta` 不動，改開一個 `sync/…` 的 PR 等人處理。
- 發布 PR 與 `sync/…` PR 都用一般合併，不要 squash。
- `beta` 分支上的 `.dkbo/VERSION` 一直是上一個正式版，beta 版號只在 tag 指的那個 commit 裡；README 的安裝指令因此一直指向正式版。
- 裝 beta：`git clone --branch vx.y.z-beta.N`。裝了 beta 的產品之後用 `dk-ws upgrade` 升得到正式版。
- 本機手動出版照上一節；工具在 `tools/release`，用法見檔頭。

## 出版要同一個 commit 收的斷言

有些 `tests/unit/*.bats` 用 `/^## Unreleased/` 取 CHANGELOG 的 Unreleased 節來斷言條目。出版後那一節不存在，這些斷言會讀不到。`tools/changelog-release` 最後會在 stderr 列出這些 `<檔>:<行>`（排除 `42_changelog_release.bats`）；出版要在**同一個 commit** 把它們改指新版本節，或確認它們仍成立。

新任務的文件斷言一律透過 `tests/helpers.bash` 的 `changes_text <任務資料夾名> <錨字>` 讀自己的條目：小檔還在就讀小檔，出版之後小檔不在了，改讀 `CHANGELOG.md` 裡含錨字的最舊一個版本節，所以出版後不必改。
