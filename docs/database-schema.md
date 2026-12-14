# 운명 방어대 PostgreSQL 구조

**2026-12-14 운영 DB 확인 기준** · PostgreSQL `public` 스키마 · [설계 기준 커밋 93ed7b5](https://github.com/bluehawhy/lucky_defence/commit/93ed7b5527d6fdb60e52d93977263a4a946c6db6)

운영 DB에는 이메일 로그인에 필요한 테이블 세 개가 있다. **닉네임과 최고 기록을 저장할 `ld_player_profiles`는 아직 운영 DB에 없다.** 아래 프로필 동기화와 순위 집계는 두 번째 마이그레이션 및 해당 API와 앱을 배포한 뒤의 동작이다.

## 1. 테이블과 적용 상태

| 테이블 | 한 행의 의미 | 기본 키 | 운영 DB | 정의 |
| --- | --- | --- | --- | --- |
| `ld_accounts` | 인증한 이메일 계정 하나 | `id` | 적용 | [001](../db/001_login.sql) |
| `ld_sessions` | 한 기기의 인증 요청 또는 로그인 세션 하나 | `device_hash` | 적용 | [001](../db/001_login.sql) |
| `ld_mail_limits` | 이메일 또는 IP 하나의 발송 제한 집계 | `bucket` | 적용 | [001](../db/001_login.sql) |
| `ld_player_profiles` | 한 계정의 공개 닉네임과 최고 기록 한 쌍 | `account_id` | 미적용 | [002](../db/002_player_profiles.sql) |

### 계정 관계도

```mermaid
erDiagram
    ld_accounts |o..o{ ld_sessions : "인증 후 계정 연결"
    ld_accounts ||--o| ld_player_profiles : "첫 동기화 시 생성"
    ld_accounts {
        bigint id PK
        text email UK
        timestamptz verified_at
    }
    ld_sessions {
        bytea device_hash PK
        bigint account_id FK
        text email
        bytea link_hash UK
        timestamptz expires_at
    }
    ld_player_profiles {
        bigint account_id PK, FK
        text nickname
        integer best_wave
        integer best_seconds
    }
    ld_mail_limits {
        bytea bucket PK
        timestamptz started_at
        integer sent
    }
```

- 같은 이메일로 여러 기기를 인증하면 각 세션이 같은 `ld_accounts.id`를 참조한다. 순위표의 플레이어 번호도 이 값이다.
- 이메일 인증 대기 중에는 세션에 연결된 계정이 없다. 인증 후에도 첫 프로필 동기화 전까지는 계정에 프로필이 없을 수 있다.
- 계정을 삭제하면 외래 키의 `ON DELETE CASCADE`에 따라 연결된 세션과 프로필도 삭제된다. 로그아웃은 해당 기기의 세션 한 건만 삭제한다.
- `ld_mail_limits`는 가입 전에도 발송을 제한해야 하므로 계정 외래 키가 없다.

## 2. 컬럼과 제약 조건

표의 ‘필수’는 DB의 `NOT NULL` 여부다. 시각 컬럼은 모두 시간대를 포함한 PostgreSQL `timestamptz` 타입이다.

### ld_accounts · 이메일 계정

| 컬럼 | 타입 | 필수 | 기본값 및 규칙 |
| --- | --- | --- | --- |
| `id` | `bigint` | 예 | 기본 키. `GENERATED ALWAYS AS IDENTITY`로 자동 발급 |
| `email` | `text` | 예 | 고유값. API에서 소문자로 변환한 뒤 저장 |
| `verified_at` | `timestamptz` | 예 | `now()`. 같은 이메일로 다시 인증하면 갱신 |

이메일은 계정과 세션에 평문으로 저장된다. `verified_at`은 마지막 인증 시각이다. 최초 가입 시각을 따로 저장하는 컬럼은 없다.

### ld_sessions · 기기 인증과 로그인

| 컬럼 | 타입 | 필수 | 기본값 및 규칙 |
| --- | --- | --- | --- |
| `device_hash` | `bytea` | 예 | 기본 키. 기기 토큰의 SHA-256 해시 |
| `email` | `text` | 예 | 인증 링크를 요청한 이메일 |
| `account_id` | `bigint` | 아니요 | `ld_accounts.id` 참조. 인증 대기 중에는 `NULL` |
| `link_hash` | `bytea` | 아니요 | 고유값. 일회용 링크 토큰의 SHA-256 해시 |
| `code_hash` | `bytea` | 아니요 | 링크 토큰과 네 자리 코드를 이어 붙인 값의 SHA-256 해시 |
| `attempts` | `smallint` | 예 | 기본값 0. 인증과 세션 조회 조건은 5 미만 |
| `created_at` | `timestamptz` | 예 | `now()` |
| `expires_at` | `timestamptz` | 예 | 발급 시각에서 15분 후. 인증하면 인증 시각에서 30일 후로 갱신 |

DB의 `CHECK` 제약은 다음 두 상태만 허용한다.

| 상태 | account_id | link_hash | code_hash |
| --- | --- | --- | --- |
| 인증 대기 | `NULL` | 값 있음 | 값 있음 |
| 인증 완료 | 값 있음 | `NULL` | `NULL` |

현재 API는 링크 토큰만으로 인증한다. 네 자리 코드를 입력받거나 `attempts`를 증가시키는 처리는 없다. 만료된 세션은 조회 시 거부하고, 다음 인증 링크 요청 때 만료 행을 정리한다.

### ld_mail_limits · 인증 메일 발송 제한

| 컬럼 | 타입 | 필수 | 기본값 및 규칙 |
| --- | --- | --- | --- |
| `bucket` | `bytea` | 예 | 기본 키. 이메일 또는 IP에 구분 접두어를 붙인 값의 SHA-256 해시 |
| `started_at` | `timestamptz` | 예 | `now()`. 집계 시작 시각 |
| `last_sent` | `timestamptz` | 예 | `now()`. 마지막으로 발송 요청을 허용한 시각 |
| `sent` | `integer` | 예 | 기본값 1. 허용된 요청 수 |

최초 요청부터 한 시간 동안 이메일당 최대 5회, IP당 최대 60회까지 허용한다. 같은 이메일에는 60초 간격을 둔다. 실제 메일 발송 전에 집계하므로 발송에 실패한 요청도 한도에 포함된다.

### ld_player_profiles · 닉네임과 최고 기록 (002 적용 후)

| 컬럼 | 타입 | 필수 | 기본값 및 규칙 |
| --- | --- | --- | --- |
| `account_id` | `bigint` | 예 | 기본 키이자 `ld_accounts.id` 외래 키. 계정당 최대 한 행 |
| `nickname` | `text` | 아니요 | 미설정 시 `NULL`. 설정 시 1~12자이며 공백만 입력할 수 없음 |
| `best_wave` | `integer` | 예 | 기본값 0. 범위 0~50. 최고 도달 웨이브 |
| `best_seconds` | `integer` | 예 | 기본값 0. 범위 0~86,400. 해당 기록의 누적 생존 시간(초) |

- `best_wave = 0`이면 `best_seconds`도 0이어야 한다. 이 행은 순위 집계에서 제외한다.
- API는 이름 양끝의 공백을 제거하고 유니코드 NFC로 정규화한다. `@`와 출력할 수 없는 문자는 허용하지 않는다. 닉네임 중복은 허용하며 플레이어 번호로 구분한다.
- 닉네임이 `NULL`이면 한국어 화면에서 ‘수호대장’으로 표시한다. 이 표시명은 DB 기본값과 구분된다.

### 인덱스

기본 키와 고유 제약에는 PostgreSQL이 고유 인덱스를 생성한다. 별도로 정의한 인덱스는 두 개다.

| 인덱스 | 대상과 정렬 | 용도 |
| --- | --- | --- |
| `ld_sessions_expiry` | `ld_sessions(expires_at)` | 만료 세션 정리 |
| `ld_player_profiles_rank_idx` | `(best_wave DESC, best_seconds DESC, account_id ASC)` 중 `best_wave > 0` | 기록 보유자 순위 조회. 002에 포함 |

## 3. API와 데이터 흐름

[인증 및 프로필 API](../api/main.py)는 요청 기기의 토큰 해시로 세션을 찾는다. 프로필 변경과 순위 조회에는 만료되지 않은 인증 완료 세션이 필요하다. 서버는 이 세션의 `account_id`로 요청자를 결정한다.

| API | 읽거나 변경하는 테이블 | 처리 내용 |
| --- | --- | --- |
| `POST /auth/email-link` | `ld_mail_limits`, `ld_sessions` | 발송 제한 확인, 대기 세션 생성, 만료 행 정리 |
| `POST /auth/verify` | `ld_sessions`, `ld_accounts` | 링크 확인, 계정 생성 또는 재인증, 세션에 계정 연결, 링크 무효화 |
| `POST /auth/status` | `ld_sessions` | 요청 기기의 인증 여부, 계정 번호, 이메일 반환 |
| `POST /auth/logout` | `ld_sessions` | 요청 기기의 세션 삭제 |
| `POST /auth/profile` | `ld_sessions`, `ld_player_profiles` | 닉네임과 최고 기록을 동기화하고 서버가 채택한 값을 반환 |
| `POST /auth/rankings` | `ld_sessions`, `ld_player_profiles` | 상위 100명과 요청자 순위 반환 |

### 최고 기록을 선택하는 예시

웨이브와 시간은 같은 전투에서 나온 한 쌍으로 저장한다. 아래 각 행은 같은 서버 기록에서 시작한다.

| 서버 기록 | 들어온 기록 | 최종 기록 | 이유 |
| --- | --- | --- | --- |
| 18웨이브 · 11분 40초 | 19웨이브 · 11분 20초 | 19웨이브 · 11분 20초 | 더 높은 웨이브와 그때의 시간을 함께 저장 |
| 18웨이브 · 11분 40초 | 18웨이브 · 12분 5초 | 18웨이브 · 12분 5초 | 같은 웨이브에서 더 오래 생존 |
| 18웨이브 · 11분 40초 | 17웨이브 · 13분 | 18웨이브 · 11분 40초 | 더 낮은 웨이브는 기존 기록 유지 |

### 랭크 조회 규칙

1. 기록이 있는 계정만 웨이브 내림차순, 생존 시간 내림차순으로 정렬한다. 별도 순위 테이블이나 전투별 이력은 저장하지 않는다.
2. 두 값이 같으면 `RANK()`로 공동 순위를 매긴다. 두 명이 공동 1위면 그다음은 3위다. 동점자끼리는 플레이어 번호가 작은 순으로 표시한다.
3. `entries`는 `ROW_NUMBER()` 기준 상위 100행이다. 100번째 자리에서 동점이 발생해도 목록은 최대 100명이다. `me`에는 목록 밖의 내 순위도 반환하며 기록이 없으면 `null`이다.
4. 공개 항목은 `playerId`, `nickname`, `wave`, `seconds`, `rank`다. 이메일과 세션 정보는 순위 응답에서 제외한다.

## 4. 서버와 기기의 저장 범위

| 데이터 | 002와 앱·API 배포 후 저장 위치 | 동기화 방식 |
| --- | --- | --- |
| 인증 계정·세션 | PostgreSQL, 기기 토큰은 앱 보안 저장소 | 각 기기가 이메일 인증으로 같은 계정에 연결 |
| 닉네임 | 계정 프로필과 기기 캐시 | 서버 이름이 비어 있을 때만 기존 기기의 유효한 이름을 가져옴. 명시적인 변경 요청은 서버 이름을 갱신 |
| 최고 도달 웨이브·생존 시간 | 계정 프로필과 기기 캐시 | 계정 연동·복원, 최고 기록 갱신, 랭크 조회 시 더 좋은 한 쌍을 유지 |
| 골드·경험치·행동력과 회복 시각 | 기기 내 계정별 저장소 | 다른 기기로 전송하지 않음 |
| 게스트 기록 | 기기의 `ld.guest.` 영역 | 기기에서 처음 인증한 계정에 기존 기록이 없으면 앱이 게스트 기록을 복사 |
| 언어·음악·효과음·진동 | 기기 공통 설정 | 계정 전환 후에도 유지 |

### 적용 범위와 한계

002를 실행하면 빈 프로필 테이블과 인덱스가 생긴다. 서버가 기존 기기 기록을 직접 읽을 수 없으므로 업데이트된 앱에서 계정을 동기화한 뒤에 기록이 순위에 반영된다. 서버는 제출된 수치의 범위를 확인하며 전투를 재현해 점수를 검증하는 기능은 없다.

앱 구현은 [세션 관리](../lib/login.dart), [프로필과 기록 저장](../lib/main.dart), [랭크 화면](../lib/rankings.dart)에서 확인할 수 있다.
