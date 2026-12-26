status: done
wave: 2
current: 波 2 修完：子代理 dk-resume <短名> 只看不綁；10、40、37、35、59 全綠，37 依領導 TASK 重跑仍 8/8
touched:
  - .dkbo/lib/common.sh
  - .dkbo/bin/dk-task-new
  - .dkbo/bin/dk-leader
  - .dkbo/bin/dk-resume
  - .dkbo/bin/dk-task-close
  - .dkbo/bin/dk-status
  - .dkbo/bin/dk-brief-check
  - .dkbo/install.sh
  - .dkbo/agents/dkbo-worker.md
  - .dkbo/settings.env
  - .dkbo/templates/task.env
  - .dkbo/templates/seed/settings.seed.env
  - .gitignore
  - tests/helpers.bash
  - tests/unit/01_common.bats
  - tests/unit/05_task_new.bats
  - tests/unit/10_resume.bats
  - tests/unit/12_task_close.bats
  - tests/unit/13_leader.bats
  - tests/unit/14_install.bats
  - tests/unit/16_brief_check.bats
  - tests/unit/23_leader_kind.bats
  - tests/unit/38_status.bats
  - tests/unit/59_workers_e2e.bats
  - .dkbo/hooks/dk-session
  - tests/unit/47_session_hook.bats
  - .dkbo/hooks/dk-guard
  - tests/unit/40_guard.bats
todo:
  - （無）
report: state/backend-flow.report.md
notes: 本機環境紅（基底也紅）：09 兩條、12 沒有 flock、39 三條、26 訂閱器、45 pushurl；shellcheck 用領導給的跑過、乾淨
