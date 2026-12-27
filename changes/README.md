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
| 發布 PR 合進 `master`、測試綠（同一份內容已整套通過就不重跑） | 打 `vx.y.z`、開 Release，再把 `master` 自動合回 `beta` |

- 完整測試在每個 PR（含到 `beta` 的）與往正式版的路上跑，分 8 份、每份同時跑機器核心數個測試檔。往正式版的路上，同一份內容（同一個 git tree）原則上只跑一次。要不要跳過由 `tools/ci-dedupe` 判斷，查不到、查詢失敗或有疑問都照跑：

  | 在哪裡 | 跑不跑整套 |
  |---|---|
  | `release/*`、`hotfix/*` 分支（推送或手動執行） | 一定跑。`prepare-release` 開的 PR 不會自己觸發 CI，所以它會指名跑 `release/*` 那次 |
  | `release/*`、`hotfix/*` 到 `master` 的 PR | 合併後的內容與分支相同，而且分支那次正在跑或已整套通過，就跳過；其他情況（含 fork、分支那次失敗或取消、`master` 比分支新）照跑 |
  | 推送到 `master` | 同一份內容已整套通過就跳過，直接發布；否則照跑，綠了才發布 |
  | `v*` tag、在 Actions 對分支手動執行 `ci`（含 `master`，`beta` 除外） | 一定跑 |

- PR 因為「分支那次正在跑」而跳過時，PR 自己會先綠。合併前要看分支那次也綠；還沒跑完就合併，`master` 會重跑整套。
- 整套通過的證明是那次 CI 每一份 `bats` 都有「整套 bats 跑完且全綠」這個步驟；被跳過的沒有，不算數；PR 那次的紀錄不收（它測的是合併後的內容）。同一份內容後來又有一次失敗（一樣新也算），先前的證明就作廢、照跑；失敗在前、之後綠了，仍可跳過。每一份跳過或照跑的理由（含那次的連結）印在 CI log。
- `hotfix/*` 跑完 `prepare-release` 後，`release/*` 多了版號與 CHANGELOG，內容不同，所以兩個分支各跑一次整套。
- 到 `beta` 的 PR 也跑整套。合進 `beta` 後只跑 shellcheck 與版本測試就出 pre-release。
- 本機精簡版 `tests/run.sh --changed <base>`：固定的快速檢查，加上提到被改檔案的測試檔；動到 `tests/helpers.bash`、`tests/stub/`、`tests/run.sh` 就是整套。
- 想先測整套：本機跑 `tests/run.sh --jobs "$(nproc)"`（結波與結案跑的是 `tests/run.sh --changed origin/beta`），或在 Actions 對開發分支手動執行 `ci`。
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
