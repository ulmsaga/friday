# Friday

Slack 기반 AI 팀 자동화 에이전트.
`@friday` 한 줄로 보안 수정 · 기능 개발 · 문서 생성 → PR 자동화.

## 아키텍처

```
Slack (@friday 멘션)
    ↓
OpenClaw Gateway  (자체 호스팅)
    ↓
Brain — Claude Sonnet 4.6  (Anthropic API)
    ↓
exec → claude --dangerously-skip-permissions  (Claude Code)
    ↓
Git clone → 작업 → PR 생성
    ↓
scripts/notify.sh → Slack 결과 전송
```

## 스킬

| 스킬 | Slack 명령 예시 |
|------|----------------|
| `safe-security-fix` | `@friday https://github.com/org/repo.git clone하고 /safe-security-fix 수행해줘` |
| `feature-dev` | `@friday /ipems-frontend-feature 스킬로 운영장비 관리에 Traceroute 기능 추가해줘` |
| `generate-docs` | `@friday https://github.com/org/repo.git clone하고 /generate-docs 수행해줘` |

## 시작 / 종료

```bash
# 시작
openclaw gateway

# 상태 확인
openclaw channels status

# 종료
kill $(pgrep openclaw-gateway)
```

## 모니터링 — scripts/watch.sh

작업 진행 상황을 실시간으로 확인하는 스크립트.

### 전체 통합 뷰 (기본)

```bash
bash scripts/watch.sh
```

3초마다 갱신. Claude Code 프로세스 + 프로젝트 git 상태를 한 화면에 표시.

### Claude Code 프로세스만

```bash
bash scripts/watch.sh proc
```

`[FRIDAY]` 태그로 실행 중인 claude 프로세스의 PID, CPU, 작업 내용 표시.

### OpenClaw 실시간 로그

```bash
bash scripts/watch.sh log
```

Brain의 판단 흐름, exec 호출, Slack 메시지 전송 내역 스트리밍.
(pairing 에러가 뜨면: `openclaw approvals approve <device-id>`)

### 특정 프로젝트 git 감시

```bash
bash scripts/watch.sh git <프로젝트명>
```

예시:
```bash
bash scripts/watch.sh git vizops
```

3초마다 최근 커밋 + 변경 파일 목록 갱신.

## 환경 변수

`.env.example` 복사 후 토큰 입력:

```bash
cp .env.example .env
```

```
SLACK_BOT_TOKEN=xoxb-...   # Friday 봇 Bot Token
SLACK_APP_TOKEN=xapp-...   # Friday 봇 App-Level Token (Socket Mode)
```

## OpenClaw 설정

`~/.openclaw/openclaw.json` 에서 관리:
- friday 에이전트 워크스페이스: `/Users/sclee1115/Project/Dev/friday`
- 모델: `anthropic/claude-sonnet-4-6`
- Slack 계정: `accounts.friday`

## 프로젝트 구조

```
friday/
├── AGENTS.md          # Brain 행동 지침 (OpenClaw가 읽음)
├── CLAUDE.md          # Claude Code 지침 (claude CLI가 읽음)
├── SOUL.md            # Friday 정체성
├── USER.md            # 사용자 정보
├── TOOLS.md           # 허용 툴 설정
├── scripts/
│   ├── notify.sh      # Slack 결과 전송
│   └── watch.sh       # 작업 모니터링
├── skills/
│   ├── safe-security-fix/SKILL.md
│   ├── feature-dev/SKILL.md
│   └── generate-docs/SKILL.md
└── projects/          # clone된 작업 repo들 (gitignore)
```
