# Friday

Slack 기반 AI 팀 자동화 에이전트.  
`@friday` 한 줄로 보안 수정 · 기능 개발 · 문서 생성 → PR 자동화.

---

## 아키텍처

```
Slack (@friday 멘션)
    │  WebSocket — Socket Mode (무료)
    ▼
OpenClaw Gateway  ← 로컬 자체 호스팅 (무료)
    │
    ▼
Brain — Claude Sonnet 4.6  ← Anthropic API (유료, 토큰 과금)
    │  AGENTS.md + SKILL.md 읽고 판단
    │
    ▼
exec → claude --dangerously-skip-permissions  ← Claude Code (로컬)
    │
    ├── git clone / checkout
    ├── 스킬 실행 (보안 수정 / 기능 개발 / 문서 생성)
    └── gh pr create
    │
    ▼
scripts/notify.sh → Slack 채널 직접 결과 전송
```

### 컴포넌트별 역할

| 컴포넌트 | 역할 | 비용 |
|----------|------|------|
| Slack API | 사용자 진입점, 명령 수신/결과 수신 | 무료 |
| OpenClaw | Gateway + Brain + Skills + Memory 통합 오케스트레이션 | 무료 (자체 호스팅) |
| Claude Sonnet 4.6 | Brain LLM — 의도 파악, 스킬 선택, 실행 계획 | **유료** (Anthropic API) |
| Claude Code CLI | 실제 코딩·Git 작업 수행 | 구독/API |
| GitHub API | PR 생성, 결과 저장 | 무료 |

---

## 기동 / 종료

### 시작

```bash
bash friday.sh start
```

내부 동작:
1. 중복 실행 여부 확인
2. `openclaw gateway` 백그라운드 실행
3. 최대 15초간 Slack 연결 대기
4. 연결 확인 후 상태 출력

### 종료

```bash
bash friday.sh stop
```

내부 동작:
1. `openclaw-gateway` 프로세스 탐색
2. `kill` (graceful) → 5초 대기 → 필요 시 `kill -9`

### 상태 확인

```bash
bash friday.sh status
```

출력 항목:
- 게이트웨이 실행 여부 + PID + 업타임
- Slack 채널 연결 상태 (jarvis / friday)
- 현재 실행 중인 Claude Code 작업

### 재시작

```bash
bash friday.sh restart
```

### 실시간 로그

```bash
bash friday.sh log
```

Brain의 판단 흐름, exec 호출, Slack 메시지 전송 내역 스트리밍.

---

## 모니터링 — scripts/watch.sh

작업 진행 상황을 실시간으로 확인하는 스크립트.

| 명령 | 설명 |
|------|------|
| `bash scripts/watch.sh` | 전체 통합 뷰 (기본, 3초 갱신) |
| `bash scripts/watch.sh proc` | Claude Code 프로세스만 |
| `bash scripts/watch.sh log` | OpenClaw 실시간 로그 |
| `bash scripts/watch.sh git <프로젝트명>` | 특정 repo git 커밋 감시 |

예시:

```bash
# vizops 작업 중 git 감시
bash scripts/watch.sh git vizops

# 전체 통합 뷰
bash scripts/watch.sh
```

---

## 스킬

Slack에서 `@friday` 에게 자연어로 요청하면 Brain이 스킬을 선택해 실행한다.

### safe-security-fix

보안 취약점 스캔 → 기능 유지 확인 → 수정 → 스킵 사유 기록 → PR

```
@friday https://github.com/org/repo.git clone하고 /safe-security-fix 수행해줘
```

자동 처리:
- npm audit / pom.xml 취약 패턴 스캔
- MyBatis `${}` → `#{}`, 하드코딩 시크릿 → 환경변수, CORS 중앙화 등
- breaking change 위험 항목은 스킵 + 사유 PR 본문에 기록
- 빌드/테스트 통과 확인 후 PR 생성

### feature-dev

기능 요구사항 → 풀스택 개발 → E2E 테스트 → PR

```
@friday /feature-dev 스킬로 운영장비 관리 화면에 Traceroute 기능 추가해줘
```

기술 스택:
- Frontend: React 18 + Vite + Tailwind CSS + shadcn/ui
- Backend: Spring Boot 3.x + MyBatis + MySQL

### generate-docs

코드 분석 → README / API 문서 / DB 스키마 자동 생성 → PR

```
@friday https://github.com/org/repo.git clone하고 /generate-docs 수행해줘
```

생성 문서:
- `README.md` — 프로젝트 개요, 실행 방법
- `docs/API.md` — REST API 명세 (Controller 분석)
- `docs/DATABASE.md` — DB 스키마 + Mermaid ERD

---

## 환경 설정

### .env

```bash
cp .env.example .env
# 토큰 입력
```

```
SLACK_BOT_TOKEN=xoxb-...   # Friday 봇 Bot Token
SLACK_APP_TOKEN=xapp-...   # Friday 봇 App-Level Token (Socket Mode)
```

### OpenClaw 설정

`~/.openclaw/openclaw.json` 에서 관리:

```json
{
  "channels": {
    "slack": {
      "accounts": {
        "friday": { "botToken": "...", "appToken": "..." }
      },
      "defaultAccount": "friday",
      "dmPolicy": "open",
      "groupPolicy": "open",
      "replyToMode": "off"
    }
  },
  "agents": {
    "list": [
      { "id": "friday", "workspace": "/Users/.../friday" }
    ]
  }
}
```

---

## 프로젝트 구조

```
friday/
├── friday.sh                      # 기동/종료 메인 스크립트
├── AGENTS.md                      # Brain 행동 지침 (OpenClaw가 읽음)
├── CLAUDE.md                      # Claude Code 지침 (claude CLI가 읽음)
├── SOUL.md                        # Friday 정체성
├── USER.md                        # 사용자 정보
├── TOOLS.md                       # 허용 툴 설정
├── scripts/
│   ├── notify.sh                  # Slack 결과 전송
│   └── watch.sh                   # 작업 모니터링
├── skills/
│   ├── safe-security-fix/SKILL.md
│   ├── feature-dev/SKILL.md
│   └── generate-docs/SKILL.md
├── projects/                      # clone된 작업 repo들 (gitignore)
└── memory/                        # 세션 기록 (gitignore)
```

---

## Slack 명령 흐름 예시

```
유저(Slack):  @friday https://github.com/org/lte-nms.git clone하고
              /safe-security-fix 수행해줘

Brain:        AGENTS.md + SKILL.md 로드
              → 시작 멘트 채널 전송
              → exec: claude --dangerously-skip-permissions -p "[FRIDAY] ..."

Claude Code:  git clone → 취약점 스캔 → 5개 수정 / 3개 스킵
              → chore/safe-security-fix-friday 브랜치 → PR 생성
              → scripts/notify.sh 호출

Slack:        ✅ 완료 · 8분 12초
              - 수정: 5건 / 스킵: 3건
              - PR: https://github.com/org/lte-nms/pull/142
```
