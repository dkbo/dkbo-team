# reviewer-b 複看（波 1，第 2 輪）
## 規格合規
由另一位核對。
## 上一輪的意見
- Important 1（上一波的 done 讓停手提醒消失）：已修好。`.dkbo/lib/subagent.sh:35-43` 也比對 `.spawn`；`--resume`、`--agent`、`--force`、`--abandon` 有新測試，不帶旗標的 `dk-wave-close` 我自己補跑也會提醒，已交件的 reviewer 不誤報。
- Important 2（`[DECISION]` 無聲消失）：已修好。`.dkbo/bin/dk-msg:96-99` 先記 log 再 exit 2，仍合 AC7 的「一律拒絕」；`dk-resume` 看得到；其他類型不記。
- Minor：路徑含 `&`、`--as` 短名、沒登記 id 的提醒、PROTOCOL 文字都已修好。`--abandon` 不擋開著的波：領導裁定不修。
## Important
無。
窗格模式：這次的修正只在 `dk_task_is_sub` 成立或帶 `--as` 時走新路；`dk-wave-open`、`dk-brief-review`、`lib/review.sh` 在窗格模式印的字與原來相同。
## Minor
- `.dkbo/bin/dk-msg:98`：`[DECISION]` 在長度檢查之前就寫進 log，超過 200 字也照記。現有兩個呼叫端都很短，不影響，可不改。
## 驗證
比對新舊審查包各自套在 04a619a 上的差異；新包的 bin、lib 與現在的 worktree 相同。在暫存複本跑 59 號（41 條）加自補 1 條全過，23、28 號沒有紅。沒跑整套；backend 也說修正後沒有重跑整套 `--changed`，AC14 要靠結波的測試閘補上。bash 3.2 沒有實跑。
