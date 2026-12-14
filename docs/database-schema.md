# 운명 방어대 PostgreSQL 구조

**2026-12-14 운영 DB 확인 기준** · PostgreSQL `public` 스키마

**계정에 이메일·닉네임·행동력을 저장하고, 게임 최고 기록은 계정 번호로 연결한다.** 게임 기록에 닉네임을 복사하지 않으므로 이름을 바꾸면 다음 순위 조회에 바로 반영된다.

운영 DB에 [001 로그인 구조](../db/001_login.sql)와 [002 계정 확장과 게임 기록](../db/002_account_game_records.sql)을 적용했다. 아래 관계도와 동작은 [API 및 웹 배포본 925106e](https://github.com/bluehawhy/lucky_defence/commit/925106e0f3816cdfbe579c37be77b2b958a092be)를 기준으로 한다.

## 1. 테이블과 적용 상태

| 테이블 | 한 행의 의미 | 기본 키 | 운영 DB | 정의 |
| --- | --- | --- | --- | --- |
| `ld_accounts` | 이메일 계정 하나와 닉네임·행동력 | `id` | 적용 | [001](../db/001_login.sql) · [002](../db/002_account_game_records.sql) |
| `ld_sessions` | 한 기기의 인증 요청 또는 로그인 세션 하나 | `device_hash` | 적용 | [001](../db/001_login.sql) |
| `ld_mail_limits` | 이메일 또는 IP 하나의 발송 제한 집계 | `bucket` | 적용 | [001](../db/001_login.sql) |
| `ld_game_records` | 한 계정의 최고 도달 웨이브와 그때의 생존 시간 | `account_id` | 적용 | [002](../db/002_account_game_records.sql) |

### 계정 관계도

```mermaid
erDiagram
    ld_accounts |o..o{ ld_sessions : "인증 후 계정 연결"
    ld_accounts ||--o| ld_game_records : "첫 기록 저장 시 생성"
    ld_accounts {
        bigint id PK
        text email UK
        text nickname
        smallint energy
        timestamptz energy_updated_at
        timestamptz verified_at
    }
    ld_sessions {
        bytea device_hash PK
        bigint account_id FK
        text email
        bytea link_hash UK
        timestamptz expires_at
    }
    ld_game_records {
        bigint account_id PK, FK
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
- 이메일 인증 대기 중에는 세션에 연결된 계정이 없다. 인증된 계정도 아직 전투 기록이 없으면 게임 기록 행이 없다.
- 계정을 삭제하면 외래 키의 `ON DELETE CASCADE`에 따라 연결된 세션과 게임 기록도 삭제된다. 로그아웃은 해당 기기의 세션 한 건만 삭제한다.
- `ld_mail_limits`는 가입 전에도 발송을 제한해야 하므로 계정 외래 키가 없다.

## 2. 컬럼과 제약 조건

표의 ‘필수’는 DB의 `NOT NULL` 여부다. 시각 컬럼은 모두 시간대를 포함한 PostgreSQL `timestamptz` 타입이다.

### ld_accounts · 이메일 계정

| 컬럼 | 타입 | 필수 | 기본값 및 규칙 |
| --- | --- | --- | --- |
| `id` | `bigint` | 예 | 기본 키. `GENERATED ALWAYS AS IDENTITY`로 자동 발급 |
| `email` | `text` | 예 | 고유값. API에서 소문자로 변환한 뒤 저장 |
| `verified_at` | `timestamptz` | 예 | `now()`. 같은 이메일로 다시 인증하면 갱신 |
| `nickname` | `text` | 아니요 | 002 추가. 미설정 시 `NULL`. 설정 시 1~12자이며 공백만 입력할 수 없음 |
| `energy` | `smallint` | 예 | 002 추가. 기본값 10, 허용 범위 0~10 |
| `energy_updated_at` | `timestamptz` | 아니요 | 002 추가. 행동력 회복 기준 시각. 최초 동기화 전에는 `NULL` |

이메일은 계정과 세션에 평문으로 저장된다. `verified_at`은 마지막 인증 시각이다. 최초 가입 시각을 따로 저장하는 컬럼은 없다.

- API는 이름 양끝의 공백을 제거하고 유니코드 NFC로 정규화한다. `@`와 출력할 수 없는 문자는 허용하지 않는다. 닉네임 중복은 허용하며 플레이어 번호로 구분한다.
- 닉네임이 `NULL`이면 한국어 화면에서 ‘수호대장’으로 표시한다. 이 표시명은 DB 기본값과 구분된다.

#### 행동력 회복과 차감

1. 최초 동기화에서만 기존 기기의 행동력과 회복 경과분(0~599초)을 받아 서버 시각으로 기준을 잡는다. 기존 잔량이 없으면 10개로 시작한다.
2. 프로필 동기화나 전투 시작 시 서버는 해당 계정 행을 잠그고 경과한 10분마다 1개를 더한다. 최대치는 10개다. 기기에서 보내는 잔량은 최초 동기화 이후 무시한다.
3. 전투 시작과 재시작에 각각 1개를 차감한다. 일시정지 후 계속하기는 차감하지 않는다. 잔량이 0이면 서버가 시작을 거부한다.
4. 만충 상태에서는 시간을 적립하지 않는다. 10개에서 1개를 쓰면 그 시점부터 회복을 시작한다. 10개 미만에서 추가로 사용해도 회복 중인 시간은 유지한다.

예를 들어 9개에서 6분이 지난 뒤 한 번 더 시작하면 8개가 된다. 4분 후에 다시 9개로 회복된다. DB에는 마지막 계산 결과와 회복 기준 시각을 저장하므로 다음 요청 전까지는 저장된 잔량과 화면에서 계산한 잔량이 다를 수 있다.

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

### ld_game_records · 계정별 게임 최고 기록

| 컬럼 | 타입 | 필수 | 기본값 및 규칙 |
| --- | --- | --- | --- |
| `account_id` | `bigint` | 예 | 기본 키이자 `ld_accounts.id` 외래 키. 계정당 최대 한 행 |
| `best_wave` | `integer` | 예 | 1~50. 최고 도달 웨이브 |
| `best_seconds` | `integer` | 예 | 0~86,400. 해당 기록의 누적 생존 시간(초) |

전투 기록이 없다면 API는 웨이브와 시간을 모두 0으로 반환한다. 닉네임만 저장하거나 행동력을 사용해도 0웨이브 행을 만들지 않는다. 순위는 게임 기록에 계정의 최신 닉네임을 조인해 계산한다.

### 인덱스

기본 키와 고유 제약에는 PostgreSQL이 고유 인덱스를 생성한다. 별도로 정의한 인덱스는 두 개다.

| 인덱스 | 대상과 정렬 | 용도 |
| --- | --- | --- |
| `ld_sessions_expiry` | `ld_sessions(expires_at)` | 만료 세션 정리 |
| `ld_game_records_rank_idx` | `(best_wave DESC, best_seconds DESC, account_id ASC)` | 기록 보유자 순위 조회. 002에 포함 |

## 3. API와 데이터 흐름

[인증 및 프로필 API](../api/main.py)는 요청 기기의 토큰 해시로 세션을 찾는다. 프로필 변경과 순위 조회에는 만료되지 않은 인증 완료 세션이 필요하다. 서버는 이 세션의 `account_id`로 요청자를 결정한다.

| API | 읽거나 변경하는 테이블 | 처리 내용 |
| --- | --- | --- |
| `POST /auth/email-link` | `ld_mail_limits`, `ld_sessions` | 발송 제한 확인, 대기 세션 생성, 만료 행 정리 |
| `POST /auth/verify` | `ld_sessions`, `ld_accounts` | 링크 확인, 계정 생성 또는 재인증, 세션에 계정 연결, 링크 무효화 |
| `POST /auth/status` | `ld_sessions` | 요청 기기의 인증 여부, 계정 번호, 이메일 반환 |
| `POST /auth/logout` | `ld_sessions` | 요청 기기의 세션 삭제 |
| `POST /auth/profile` | `ld_sessions`, `ld_accounts`, `ld_game_records` | 계정의 닉네임과 행동력, 게임 최고 기록 동기화 |
| `POST /auth/battle-start` | `ld_sessions`, `ld_accounts` | 행동력 회복·차감을 한 트랜잭션으로 처리하고 시작 가능 여부와 잔량 반환 |
| `POST /auth/rankings` | `ld_sessions`, `ld_accounts`, `ld_game_records` | 상위 100명과 요청자 순위 반환 |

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
4. 공개 항목은 `playerId`, `nickname`, `wave`, `seconds`, `rank`다. 이메일, 행동력, 세션 정보는 순위 응답에서 제외한다.

## 4. 서버와 기기의 저장 범위

| 데이터 | 저장 위치 | 동기화 방식 |
| --- | --- | --- |
| 인증 계정·세션 | PostgreSQL, 기기 토큰은 앱 보안 저장소 | 각 기기가 이메일 인증으로 같은 계정에 연결 |
| 닉네임 | `ld_accounts.nickname`과 기기 캐시 | 서버 이름이 비어 있을 때만 기존 기기의 유효한 이름을 가져옴. 명시적인 변경 요청은 서버 이름을 갱신 |
| 최고 도달 웨이브·생존 시간 | `ld_game_records`와 기기 캐시 | 계정 연동·복원, 최고 기록 갱신, 랭크 조회 시 더 좋은 한 쌍을 유지 |
| 행동력·회복 기준 시각 | `ld_accounts`와 기기 캐시 | 연동 계정은 서버에서 차감하고 기기는 화면에 표시할 회복량을 계산. 게스트는 기기에서만 관리 |
| 골드·경험치 | 기기 내 계정별 저장소 | 다른 기기로 전송하지 않음 |
| 게스트 기록 | 기기의 `ld.guest.` 영역 | 기기에서 처음 인증한 계정에 기존 기록이 없으면 앱이 게스트 기록을 복사 |
| 언어·음악·효과음·진동 | 기기 공통 설정 | 계정 전환 후에도 유지 |

### 적용 범위와 한계

002는 기존 계정에 세 컬럼을 추가하고 빈 게임 기록 테이블과 인덱스를 만든다. 서버가 기존 기기 기록을 직접 읽을 수 없으므로 업데이트된 앱에서 계정을 동기화한 뒤에 기록이 순위에 반영된다. 서버는 제출된 수치의 범위를 확인하며 전투를 재현해 점수를 검증하는 기능은 없다.

앱 구현은 [세션 관리](../lib/login.dart), [프로필과 기록 저장](../lib/main.dart), [랭크 화면](../lib/rankings.dart)에서 확인할 수 있다.
