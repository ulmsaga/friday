---
name: generate-docs
description: 코드를 분석해 API 문서, README, 아키텍처 다이어그램 등을 자동 생성하고 PR을 만든다
triggers:
  - /generate-docs
  - "문서 작성"
  - "문서 생성"
  - "docs"
  - "README"
---

# generate-docs

## 목적

코드베이스를 분석해 실제 코드 기준의 정확한 문서를 생성한다.
작성 후 PR로 남겨서 팀이 리뷰할 수 있게 한다.

## 생성 문서 종류

| 문서 | 대상 | 생성 조건 |
|------|------|-----------|
| `README.md` | 프로젝트 루트 | 항상 |
| `docs/API.md` | Backend API | Controller 파일 존재 시 |
| `docs/DATABASE.md` | DB 스키마 | Mapper/Entity 파일 존재 시 |
| `docs/ARCHITECTURE.md` | 시스템 구조 | 규모 있는 프로젝트 |

## 실행 순서

### 1. 프로젝트 파악

```bash
# 전체 구조
find . -type f | grep -v -E "node_modules|.git|target|dist|build" | head -50

# 기술 스택 확인
cat package.json 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); print(list(d.get('dependencies',{}).keys()))" 2>/dev/null
cat pom.xml 2>/dev/null | grep -E "<artifactId>" | head -20
```

### 2. README.md 생성

포함 내용:
- 프로젝트 개요 (코드에서 추론)
- 기술 스택
- 로컬 실행 방법 (package.json scripts / maven goals 기반)
- 환경 변수 목록 (`.env.example` 또는 `application.yml` 기반)
- 디렉토리 구조

```bash
# 실행 스크립트 확인
cat package.json | python3 -c "import sys,json; d=json.load(sys.stdin); [print(k,v) for k,v in d.get('scripts',{}).items()]" 2>/dev/null
cat src/main/resources/application.yml 2>/dev/null | head -40
```

### 3. API 문서 생성 (docs/API.md)

Spring Boot Controller 파일 분석:
```bash
find . -name "*Controller.java" | grep -v target | xargs grep -l "@RestController\|@Controller"
```

각 Controller에서 추출:
- `@RequestMapping` 기본 경로
- 메서드별: HTTP 메서드, 경로, 파라미터, 반환 타입
- `@RequestBody`, `@PathVariable`, `@RequestParam` 파싱

출력 형식:
```markdown
## POST /api/users

사용자를 생성한다.

**Request Body**
| 필드 | 타입 | 필수 | 설명 |
|------|------|------|------|
| username | String | ✅ | 사용자명 |

**Response** `201 Created`
...
```

### 4. DB 스키마 문서 (docs/DATABASE.md)

MyBatis Mapper XML 또는 Entity 클래스에서 추출:
```bash
find . -name "*.xml" | grep -i mapper | grep -v target
find . -name "*.java" | grep -E "Entity|Domain" | grep -v target
find . -name "schema.sql" -o -name "*.sql" | grep -v target
```

ERD 텍스트 다이어그램 포함 (Mermaid):
```markdown
\`\`\`mermaid
erDiagram
  USER {
    bigint id PK
    varchar username
  }
\`\`\`
```

### 5. 브랜치 & PR

```bash
git checkout -b docs/generate-docs-friday
git add docs/ README.md
git commit -m "docs: auto-generate project documentation

- README.md 업데이트
- API.md 생성 (N개 엔드포인트)
- DATABASE.md 생성"

gh pr create \
  --title "docs: auto-generate project documentation" \
  --body "$(cat <<'EOF'
## 생성된 문서

- `README.md` — 프로젝트 개요, 실행 방법
- `docs/API.md` — REST API 명세
- `docs/DATABASE.md` — DB 스키마 + ERD

> 코드 기반 자동 생성. 부정확한 내용은 PR 코멘트로 알려주세요.

🤖 Friday generate-docs
EOF
)"
```

### 6. Slack 결과 보고

```
✅ 문서 생성 완료 · <소요시간>
- README.md ✅
- API.md: N개 엔드포인트
- DATABASE.md: N개 테이블
- PR: <링크>
```
