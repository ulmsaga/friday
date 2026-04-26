#!/bin/bash
# Friday 작업 모니터링
# 사용법: bash watch.sh [mode]
#   mode: all (기본) | proc | log | git

FRIDAY_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MODE="${1:-all}"

case "$MODE" in
  proc)
    # Claude Code 프로세스만
    echo "=== Claude Code 프로세스 ==="
    while true; do
      clear
      echo "[$(date '+%H:%M:%S')] Claude Code 작업 현황"
      echo "──────────────────────────────────────"
      PROCS=$(ps aux | grep "claude --dangerously-skip-permissions" | grep -v grep)
      if [ -z "$PROCS" ]; then
        echo "  (현재 실행 중인 작업 없음)"
      else
        echo "$PROCS" | awk '{print "  PID:" $2, "CPU:" $3"%", "MEM:" $4"%"}'
        echo ""
        # 작업 내용 추출
        ps aux | grep "claude --dangerously-skip-permissions" | grep -v grep | \
          sed 's/.*-p //' | fold -w 80 | head -5
      fi
      echo "──────────────────────────────────────"
      sleep 3
    done
    ;;

  log)
    # openclaw 실시간 로그
    echo "=== OpenClaw 실시간 로그 (Ctrl+C로 종료) ==="
    openclaw logs --follow
    ;;

  git)
    # 프로젝트 git 변경 감시
    echo "=== Git 커밋 감시 ==="
    if [ -z "$2" ]; then
      echo "사용법: watch.sh git <프로젝트명>"
      echo "예시:   watch.sh git vizops"
      exit 1
    fi
    REPO="$FRIDAY_ROOT/projects/$2"
    if [ ! -d "$REPO" ]; then
      echo "ERROR: $REPO 없음"
      exit 1
    fi
    while true; do
      clear
      echo "[$(date '+%H:%M:%S')] $2 — 최근 커밋"
      echo "──────────────────────────────────────"
      git -C "$REPO" log --oneline --color -8 2>/dev/null || echo "  (커밋 없음)"
      echo ""
      echo "── 작업 파일 ──"
      git -C "$REPO" status --short 2>/dev/null | head -15
      sleep 3
    done
    ;;

  all|*)
    # 전체 통합 뷰
    REPO_NAME="${2:-}"
    while true; do
      clear
      echo "╔══════════════════════════════════════════════╗"
      echo "║         Friday 작업 모니터  $(date '+%H:%M:%S')        ║"
      echo "╚══════════════════════════════════════════════╝"
      echo ""

      # 1. 프로세스
      echo "▶ Claude Code 프로세스"
      PROCS=$(ps aux | grep "claude --dangerously-skip-permissions" | grep -v grep)
      if [ -z "$PROCS" ]; then
        echo "  (없음)"
      else
        echo "$PROCS" | awk '{print "  PID:" $2, "CPU:" $3"% MEM:" $4"%", "TIME:" $10}'
        echo ""
        echo "  작업 내용:"
        ps aux | grep "\-p \[FRIDAY\]" | grep -v grep | \
          sed 's/.*\[FRIDAY\]/  [FRIDAY]/' | cut -c1-100
      fi

      echo ""
      echo "▶ 프로젝트 상태"
      for dir in "$FRIDAY_ROOT/projects"/*/; do
        if [ -d "$dir/.git" ]; then
          name=$(basename "$dir")
          branch=$(git -C "$dir" branch --show-current 2>/dev/null)
          last=$(git -C "$dir" log --oneline -1 2>/dev/null)
          echo "  [$name] $branch — $last"
        fi
      done

      echo ""
      echo "  Ctrl+C 종료 | 3초마다 갱신"
      sleep 3
    done
    ;;
esac
