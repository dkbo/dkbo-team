# hubagents-reviewer-b 報告（波 1 增量複看，差異包 2026-12-26T17:22，分工：專找漏洞與會壞掉的情況）
結論：Important 0 條、Minor 0 條。這一版只看 17:00 那版之後的改動：`.dkbo/install.sh`、`tests/unit/14_install.bats`、changes 小檔的測試數。

## 規格合規
由另一位核對（reviewer-a）。

## 歷次意見的現況
| 意見 | 判定 | 根據 |
|---|---|---|
| 複看 Minor 1：往上找 `.git` 用了帶 symlink 的路徑 | ✅ 已修 | `.dkbo/install.sh:78` 改用 `pwd -P`。重放同一情境（`link → outer/sub`，資料夾屬於別人）：不刪，印「git 查不到它的狀態」 |
| 複看 Minor 2（＝qa BUG）：斷掉的 `./CLAUDE.md` symlink 沒被認出 | ✅ 已修 | `.dkbo/install.sh:54-65` 逐段解連結。重放：不再生出 CLAUDE.md，連結原樣 |
| 首輪 Important 1、Minor 1–3 | ✅ 上一版已修 | 這次沒有改到那些判斷；相關測試照過 |
| 首輪 Minor 4、5 | ✅ 照領導裁定只補文件 | 這次沒有改動 |

## Important
無。

## Minor
無新增。累積的 Minor：切片沒有列出任何一條，無可判。

## 新程式另外試過的情況
都是多 repo，另有註明的除外；全部 exit 0。
- AGENTS.md 與 CLAUDE.md 互相指向對方：不會繞圈卡住，兩個都不動，印提醒。
- AGENTS.md 經子資料夾的連結（`docs/A.md → ../CLAUDE.md`）指到斷掉的 CLAUDE.md：認得出來，不生出檔案。
- AGENTS.md 指向別的檔（`other.md`）：不會誤認，只有 `@AGENTS.md` 的 CLAUDE.md 照常移除。
- 常見的正向連結（CLAUDE.md → AGENTS.md）：照舊保留並提醒。
- 單 repo 而 AGENTS.md 是斷掉的連結：入口行與 `@AGENTS.md` 都寫進 CLAUDE.md，依程式碼與改動前相同（AC5）。

## 測試
都在暫存目錄的新副本跑，沒有動 worktree。差異包與 worktree 的已追蹤檔比對一致。
- `14_install`：25 條，0 失敗，1 條 skip（沒有 rsync）
- `37_shellcheck`、`24_portability`：共 10 條，0 失敗
- `48_ws` 的 hubagents 條目（`-f '^hubagents'`）：16 條，0 失敗；其餘 40 條上一版跑過，這次 `dk-ws` 沒改，沒有重跑
- 整套與測試閘沒有跑；backend 報告記 821/821。
### 紅
不適用: reviewer 只讀，不寫測試
### 綠
不適用: reviewer 只讀，不寫測試
