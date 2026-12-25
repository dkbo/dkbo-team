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

## 先出 beta（改到派工、合併、推送、升級或 BOSS 時）

長期分支只有 `master`；beta 與正式版都是 `master` 上的 tag，不另開分支。

1. 只把 `.dkbo/VERSION` 改成 `x.y.z-beta.N` 並 commit。README 的 `VER=` 與 `CHANGELOG.md` 不動，照抄安裝指令的人裝到的仍是正式版。
2. `tools/changelog-release x.y.z-beta.N --tests <N>`：檢查同正式版，只把那一節印到 stdout（貼進 GitHub 的 pre-release 說明），不寫檔、不刪小檔。
3. 打 tag `vx.y.z-beta.N`。試用的產品跑 `dk-ws upgrade`；修了問題就出 `beta.N+1`。
4. 在真的 herdr 上跑完一個完整任務沒問題，才照上一節出 `x.y.z`；裝了 beta 的產品用 `dk-ws upgrade` 就升得上去。

## 出版要同一個 commit 收的斷言

有些 `tests/unit/*.bats` 用 `/^## Unreleased/` 取 CHANGELOG 的 Unreleased 節來斷言條目。出版後那一節不存在，這些斷言會讀不到。`tools/changelog-release` 最後會在 stderr 列出這些 `<檔>:<行>`（排除 `42_changelog_release.bats`）；出版要在**同一個 commit** 把它們改指新版本節，或確認它們仍成立。

新任務的文件斷言一律透過 `tests/helpers.bash` 的 `changes_text <任務資料夾名> <錨字>` 讀自己的條目：小檔還在就讀小檔，出版之後小檔不在了，改讀 `CHANGELOG.md` 裡含錨字的最舊一個版本節，所以出版後不必改。
