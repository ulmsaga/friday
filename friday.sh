#!/bin/bash
# Friday 기동/종료 관리 스크립트
# 사용법: bash friday.sh [start|stop|status|restart|log]

FRIDAY_ROOT="$(cd "$(dirname "$0")" && pwd)"
PID_FILE="/tmp/friday.pid"
LOG_FILE="/tmp/openclaw/openclaw-$(date +%Y-%m-%d).log"

# ── 색상 ──────────────────────────────────────
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

ok()   { echo -e "${GREEN}✅ $1${NC}"; }
err()  { echo -e "${RED}❌ $1${NC}"; }
info() { echo -e "${CYAN}ℹ️  $1${NC}"; }
warn() { echo -e "${YELLOW}⚠️  $1${NC}"; }

# ── 프로세스 확인 ──────────────────────────────
is_running() {
  pgrep -f "openclaw-gateway" > /dev/null 2>&1
}

get_pid() {
  pgrep -f "openclaw-gateway" | head -1
}

# ── start ──────────────────────────────────────
cmd_start() {
  echo ""
  echo "🦾 Friday 시작 중..."

  if is_running; then
    warn "이미 실행 중입니다 (PID: $(get_pid))"
    cmd_status
    return 0
  fi

  # 게이트웨이 백그라운드 실행
  nohup openclaw gateway > /tmp/friday-gateway.log 2>&1 &
  GW_PID=$!
  echo "$GW_PID" > "$PID_FILE"
  info "openclaw gateway 시작 (PID: $GW_PID)"

  # 연결 확인 (최대 15초 대기)
  echo -n "  Slack 연결 대기 중"
  for i in $(seq 1 15); do
    sleep 1
    echo -n "."
    STATUS=$(openclaw channels status 2>/dev/null)
    if echo "$STATUS" | grep -q "friday.*running"; then
      echo ""
      ok "Friday 기동 완료"
      echo ""
      echo "$STATUS" | grep -E "friday|jarvis" | sed 's/^/  /'
      echo ""
      return 0
    fi
  done

  echo ""
  warn "Slack 연결 확인 불가 — 게이트웨이는 실행 중"
  info "잠시 후 'bash friday.sh status' 로 확인하세요"
}

# ── stop ───────────────────────────────────────
cmd_stop() {
  echo ""
  echo "🛑 Friday 종료 중..."

  if ! is_running; then
    warn "실행 중인 Friday가 없습니다"
    return 0
  fi

  PID=$(get_pid)
  info "종료 시도 (PID: $PID)"
  kill "$PID" 2>/dev/null

  # graceful 종료 대기 (최대 5초)
  for i in $(seq 1 5); do
    sleep 1
    if ! is_running; then
      ok "Friday 종료 완료"
      rm -f "$PID_FILE"
      return 0
    fi
  done

  # 강제 종료
  warn "강제 종료 중..."
  kill -9 "$PID" 2>/dev/null
  sleep 1
  rm -f "$PID_FILE"
  ok "Friday 강제 종료 완료"
}

# ── status ─────────────────────────────────────
cmd_status() {
  echo ""
  echo "📊 Friday 상태"
  echo "──────────────────────────────────────"

  if is_running; then
    PID=$(get_pid)
    UPTIME=$(ps -p "$PID" -o etime= 2>/dev/null | tr -d ' ')
    ok "게이트웨이 실행 중 (PID: $PID, 업타임: $UPTIME)"
  else
    err "게이트웨이 중지됨"
  fi

  echo ""
  echo "  Slack 채널 연결:"
  openclaw channels status 2>/dev/null | grep -E "friday|jarvis|Slack" | sed 's/^/  /' || \
    warn "  채널 상태 확인 불가"

  echo ""
  echo "  실행 중인 작업:"
  JOBS=$(ps aux | grep "claude --dangerously-skip-permissions" | grep -v grep)
  if [ -z "$JOBS" ]; then
    info "  (없음)"
  else
    echo "$JOBS" | awk '{print "  PID:" $2, "CPU:" $3"%", $11, $12}' | cut -c1-80
  fi
  echo ""
}

# ── restart ────────────────────────────────────
cmd_restart() {
  cmd_stop
  sleep 2
  cmd_start
}

# ── log ────────────────────────────────────────
cmd_log() {
  echo ""
  info "OpenClaw 실시간 로그 (Ctrl+C 종료)"
  echo "──────────────────────────────────────"
  openclaw logs --follow
}

# ── 메인 ───────────────────────────────────────
case "${1:-status}" in
  start)   cmd_start   ;;
  stop)    cmd_stop    ;;
  status)  cmd_status  ;;
  restart) cmd_restart ;;
  log)     cmd_log     ;;
  *)
    echo ""
    echo "사용법: bash friday.sh [명령]"
    echo ""
    echo "  start    Friday 기동"
    echo "  stop     Friday 종료"
    echo "  status   상태 확인"
    echo "  restart  재시작"
    echo "  log      실시간 로그"
    echo ""
    ;;
esac
