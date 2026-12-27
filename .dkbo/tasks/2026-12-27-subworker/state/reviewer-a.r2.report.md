# 波 1 複看（reviewer-a）
範圍：新舊審查包的差異，只看兩條補充、AC 有沒有退步、文件與行為是否一致。在複本裡跑 59、25_docs_subworker、42、23、20、28 六個測試檔，180/180 全過；沒有跑整套，本機沒有 shellcheck 與 bash 3.2。backend 也註明修正後沒有重跑整套 `--changed`，AC14 的整套結果仍是修正前那一次。

## 規格合規
- ✅ AC7 補充：`.dkbo/bin/dk-msg` 沒帶 `--as` 送 leader 仍 exit 2；`[DECISION]` 先寫進 `messages.log` 再拒絕，其他類型不記。新測試用真的 `dk-pending` 背景送，並確認 `dk-resume` 的未讀看得到。沒有 herdr 時 `dk-pending`、`dk-ship` 不會叫到 `dk-msg`，照舊在 process.md 記 `undelivered`，不受影響。
- ✅ AC6b 補充：`.dkbo/lib/subagent.sh` 的 `dk_sub_idle` 同時比對 `.spawn` 與 `.redispatch`。state 還是上一波的 done 時，`--resume`、`--agent`、`--force`、`--abandon` 都會提醒；內容不改但回過 `[DONE]` 的算交件、不誤報。四個入口都有測試。我上一輪的 Minor 1 解掉。
- ✅ 其他 AC 沒有退步。`--as` 短名、路徑含 `&`、沒登記 id 的提醒、已結案不能再 `--run` 都有測試；窗格模式的錯誤訊息用字不變。上一輪的 Minor 2、3 也解掉。
- ✅ 所有權：新增動到的 `dk-wave-open`、`lib/review.sh` 都在 backend 的可改清單。
- ✅ 文件與行為一致：PROTOCOL 改成「送 leader 會拒絕，送別人會被當成領導送的」，與 `dk-msg` 相符；`changes/` 的 +52 等於實際條數（41＋11）。

## Important
（無）

## Minor
（無）
