---
name: feature-dev
description: 기능 요구사항을 분석해 풀스택(React+Vite+Tailwind+shadcn / Spring Boot+MyBatis+MySQL) 개발 후 E2E 테스트까지 완료하고 PR을 생성한다
triggers:
  - /feature-dev
  - "기능 추가"
  - "기능 개발"
  - "feature"
  - "구현해줘"
---

# feature-dev

## 기술 스택

| 레이어 | 기술 |
|--------|------|
| Frontend | React 18 + Vite + Tailwind CSS + shadcn/ui |
| Backend | Spring Boot 3.x + MyBatis + MySQL |
| 테스트 | Vitest (FE) + JUnit5 + Testcontainers (BE) |
| 빌드 | npm / Maven or Gradle |

## 실행 순서

### 1. 요구사항 분석

수신한 요청에서 다음을 파악한다:
- **무엇을**: 추가/수정할 기능
- **어디에**: 어떤 화면/API
- **조건**: 예외 케이스, 유효성 규칙

불명확하면 핵심 1가지만 질문하고 바로 시작한다.

### 2. 프로젝트 구조 파악

```bash
# Frontend 구조
find . -name "*.tsx" -o -name "*.ts" | grep -v node_modules | grep -v dist | head -30
ls src/

# Backend 구조
find . -name "*.java" | grep -v target | grep -E "Controller|Service|Mapper|Entity" | head -30
find . -name "*.xml" | grep -v target | grep -i mapper | head -10
```

### 3. 구현 계획 수립

작업 착수 전 간략한 플랜을 Slack에 전송:
```
⚙️ 구현 플랜
- BE: <API 목록>
- FE: <컴포넌트/화면>
- DB: <스키마 변경 여부>
- 예상: ~<N>분
```

### 4. Backend 구현 (Spring Boot + MyBatis)

#### Controller
```java
// REST API — @RestController, @RequestMapping
// 입력 검증: @Valid + BindingResult 또는 @Validated
// 응답: ResponseEntity<ApiResponse<T>>
```

#### Service
```java
// 비즈니스 로직 분리
// 트랜잭션: @Transactional
// 예외: 커스텀 예외 클래스 사용
```

#### MyBatis Mapper
```xml
<!-- resources/mapper/*.xml -->
<!-- 반드시 #{} 사용 (SQL Injection 방지) -->
<!-- ${}는 컬럼명/테이블명에만, 사용 시 화이트리스트 검증 -->
```

#### DB Migration (필요시)
```sql
-- resources/db/migration/V{N}__{설명}.sql
-- 또는 schema.sql에 직접 추가
```

### 5. Frontend 구현 (React + Vite + Tailwind + shadcn)

#### 컴포넌트 구조
```
src/
├── components/
│   └── <Feature>/
│       ├── <Feature>.tsx       # 메인 컴포넌트
│       ├── <Feature>.types.ts  # 타입 정의
│       └── index.ts
├── hooks/
│   └── use<Feature>.ts         # 커스텀 훅 (API 호출 포함)
└── api/
    └── <feature>.api.ts        # API 함수
```

#### shadcn/ui 컴포넌트 사용
```bash
npx shadcn@latest add <component> 2>/dev/null || true
```

#### API 연동
```typescript
// fetch 또는 axios
// 에러 핸들링: try/catch + toast 알림 (shadcn Toast)
// 로딩 상태: useState or React Query
```

### 6. 테스트

**Frontend:**
```bash
npm test -- --passWithNoTests
```

**Backend:**
```bash
mvn test -q || ./gradlew test
```

**기능 검증 체크리스트:**
- [ ] 정상 케이스 동작 확인
- [ ] 빈 값/null 처리
- [ ] 에러 응답 처리
- [ ] 기존 기능 회귀 없음

### 7. 커밋 & PR

```bash
git checkout -b feat/<기능명>-friday
git add -A
git commit -m "feat(<범위>): <기능 설명>

- <변경 사항 1>
- <변경 사항 2>"

gh pr create \
  --title "feat: <기능 설명>" \
  --body "$(cat <<'EOF'
## 변경 사항

### Backend
- <API 추가/수정 목록>

### Frontend
- <컴포넌트/화면 변경>

### DB
- <스키마 변경 (없으면 생략)>

## 테스트
- [ ] 단위 테스트
- [ ] 빌드 확인

🤖 Friday feature-dev
EOF
)"
```

### 8. Slack 결과 보고

```
✅ 기능 개발 완료 · <소요시간>
- BE: <API N개>
- FE: <컴포넌트 N개>
- 테스트: N/N pass
- PR: <링크>
```

## 코딩 규칙

### Backend
- 컨트롤러는 얇게 — 로직은 서비스에
- MyBatis: `#{}` 필수, `${}` 최소화
- API 응답 형식 통일: `{ success, data, message }`
- 예외는 `@ControllerAdvice`로 중앙 처리

### Frontend
- shadcn/ui 컴포넌트 우선 사용 (직접 만들지 않음)
- Tailwind 클래스: 가독성 위해 `cn()` 유틸 사용
- 상태 관리: useState/useReducer 우선, 복잡하면 Zustand
- API 에러는 항상 사용자에게 표시 (toast)
