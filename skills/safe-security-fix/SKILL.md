---
name: safe-security-fix
description: 보안 취약점을 스캔하고 기능을 유지하면서 안전하게 수정한 뒤 PR을 생성한다
triggers:
  - /safe-security-fix
  - "보안 취약점"
  - "security fix"
  - "security scan"
---

# safe-security-fix

## 목적

코드의 보안 취약점을 자동으로 탐지하고, 기능을 깨뜨리지 않는 범위 내에서 수정한 뒤 PR을 생성한다.
수정이 불가능한 항목은 스킵하고 사유를 리포트에 남긴다.

## 실행 순서

### 1. 환경 파악
```bash
# 프로젝트 타입 확인
ls package.json pom.xml build.gradle 2>/dev/null
# 의존성 확인
cat package.json | grep -E "dependencies|devDependencies" 2>/dev/null
cat pom.xml | grep -A2 "<dependency>" 2>/dev/null | head -60
```

### 2. 보안 취약점 스캔

**Frontend (React/Vite/Node):**
```bash
npm audit --json 2>/dev/null | tee /tmp/audit-report.json
```

**Backend (Spring Boot/Maven):**
```bash
# OWASP dependency-check가 있으면 사용
mvn dependency-check:check -DfailBuildOnCVSS=7 2>/dev/null || true
# 없으면 pom.xml에서 알려진 취약 버전 패턴 검색
grep -n "version" pom.xml | head -50
```

**공통 — 코드 레벨 취약점:**
- SQL Injection: MyBatis `${}` 사용 여부 → `#{}` 로 교체
- XSS: React에서 `dangerouslySetInnerHTML` 미검증 사용
- 하드코딩 시크릿: API키, 비밀번호, 토큰이 코드에 직접 포함
- CORS 설정: `allowedOrigins("*")` 무제한 허용
- Spring Security 미설정 또는 `.permitAll()` 남용

### 3. 수정 판단 기준

| 조건 | 처리 |
|------|------|
| 의존성 업그레이드로 해결, 호환성 확인됨 | ✅ 수정 |
| 코드 패턴 변경 (SQL, XSS 등) | ✅ 수정 |
| Major 버전 업그레이드 필요 (breaking change 가능) | ⚠️ 스킵 + 사유 기록 |
| 비즈니스 로직 변경 필요 | ⚠️ 스킵 + 사유 기록 |
| 테스트 실패 유발 | ⚠️ 스킵 + 사유 기록 |

### 4. 수정 실행

```bash
# 브랜치 생성
git checkout -b chore/safe-security-fix-friday

# Frontend 패키지 취약점 수정
npm audit fix 2>/dev/null || true

# 코드 패턴 수정 (직접 편집)
# - MyBatis ${} → #{} 교체
# - 하드코딩 시크릿 → 환경변수 참조로 교체
# - CORS 설정 강화
```

### 5. 기능 검증

```bash
# Frontend
npm run build 2>/dev/null || true
npm test -- --passWithNoTests 2>/dev/null || true

# Backend
mvn test -q 2>/dev/null || ./gradlew test 2>/dev/null || true
```

테스트 실패 시 → 해당 수정 사항 롤백 후 스킵 목록에 추가.

### 6. PR 생성

```bash
git add -A
git commit -m "chore(security): apply safe-security-fix

수정: N건 / 스킵: N건
$(cat /tmp/fix-summary.txt 2>/dev/null)"

gh pr create \
  --title "chore(security): apply safe-security-fix" \
  --body "$(cat <<'EOF'
## 보안 수정 리포트

### ✅ 수정 완료
- <항목별 기재>

### ⚠️ 스킵 (수동 검토 필요)
- <항목 + 사유>

### 검증
- 빌드: ✅ / ❌
- 테스트: N/N pass

🤖 Friday safe-security-fix
EOF
)"
```

### 7. Slack 결과 보고 (필수)

PR 생성 완료 후 반드시 아래 명령으로 결과를 전송한다:

```bash
bash /Users/sclee1115/Project/Dev/friday/scripts/notify.sh \
  "$FRIDAY_CHANNEL" "$FRIDAY_REPLY_TS" \
  "✅ safe-security-fix 완료 · <소요시간>
- 수정: N건 / 스킵: N건
- PR: <링크>"
```

`$FRIDAY_CHANNEL`, `$FRIDAY_REPLY_TS`는 프롬프트에서 전달받은 값을 사용한다.

## 스킵 사유 기록 형식

```
[SKIP] <파일:라인> — <취약점 설명> — 사유: <이유>
```

예시:
```
[SKIP] pom.xml:45 — spring-boot 2.x → 3.x 업그레이드 필요 — 사유: Jakarta EE 마이그레이션 별도 작업 필요
[SKIP] UserController.java:88 — SQL 직접 조합 — 사유: 동적 쿼리 로직 변경 시 비즈니스 영향 큼, 별도 리뷰 필요
```
