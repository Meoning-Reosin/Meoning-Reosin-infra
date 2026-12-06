# Meoning-Reosin-infra

워크크 서비스의 Azure 인프라 구성과 리소스 기록입니다.
리소스를 만들거나 지울 때마다 이 문서를 업데이트합니다.

> ⚠️ 이 레포는 public입니다. **키, 비밀번호, 연결 문자열, 개인 이메일은 절대 적지 않습니다.**

---

## 전체 구조

~~~
[사용자 휴대폰]
      │
      ▼
[프론트엔드] Next.js ── Vercel
      │  API 호출
      ▼
[백엔드] FastAPI ── ACA (ca-meoningreosin-api)
      ├─ PostgreSQL + pgvector : 장소, 해설, 벡터, 회원, 일정
      ├─ Blob Storage          : 원본 데이터(raw), 정답 사진(curated)
      ├─ Azure AI Vision       : 사진 → 벡터
      └─ Azure OpenAI          : 챗봇, 추천 문구, 문단 임베딩

[배포] GitHub Actions → Docker 빌드 → ACR → ACA
~~~

---

## 기본 정보

| 항목 | 값 |
|---|---|
| 구독 | (구독 이름) |
| 리소스 그룹 | `rg-meoningreosin-dev` |
| 기본 지역 | **West US 2** (Vision만 Korea Central) |
| 이름 규칙 | `종류약어-meoningreosin` (예: `log-meoningreosin`, `id-meoningreosin-api`) |
| 공통 태그 | `project=meoningreosin`, `env=dev`, `owner=infra` |

### 현재 상태

| 항목 | 현재 값 | 백엔드 배포 시 변경 |
|---|---|---|
| 이미지 | `mcr.microsoft.com/k8se/quickstart` (샘플) | `acrmeoningreosin.azurecr.io/storywalk-api:v0` |
| 대상 포트 | 80 | **8000** |
| CPU / 메모리 | 0.25 / 0.5 Gi | **0.5 / 1 Gi** |
| 수신 | 외부, 어디서나 허용 | 그대로 |
| 크기 조정 | 최소 0 / 최대 2 | 그대로 (시연 기간 최소 1) |
| 관리 ID | `id-meoningreosin-api` (사용자 할당) | 그대로 |
| 레지스트리 인증 | 관리 ID → `acrmeoningreosin` | 그대로 |
| 상태 프로브 | 없음 | `/health` (포트 8000) |
| 시크릿 | 없음 | `database-url` 등 추가 |

---

## Azure 리소스 목록

| # | 리소스 이름 | 종류 | 지역 | 사양 | 용도 | 생성일 | 상태 |
|---|---|---|---|---|---|---|---|
| 0 | `rg-meoningreosin-dev` | 리소스 그룹 | West US 2 | - | 전체 리소스 묶음 | 11/25 | ✅ |
| 1 | `cv-5-project` | Azure AI Vision | Korea Central | S1 | 사진 → 벡터 | 11/26 | ✅ |
| 2 | `log-meoningreosin` | Log Analytics 작업 영역 | West US 2 | 보존 30일, 일일 한도 1 GB | ACA 로그 | 11/27 | ✅ |
| 3 | `id-meoningreosin-api` | 사용자 할당 관리 ID | West US 2 | - | ACA가 ACR·Storage에 접근할 때 쓰는 신분증 | 11/27 | ✅ |
| 3-1 | `id-meoningreosin-deploy` | 사용자 할당 관리 ID | West US 2 | - | GitHub Actions 자동 배포용 신분증 | 11/29 | ✅ |
| 4 | `acrmeoningreosin` | Container Registry | West US 2 | Basic, 권한 모드 Legacy | Docker 이미지 보관 | 11/27 | ✅ |
| 5 | `cae-meoningreosin-dev` | Container Apps 환경 | West US 2 | Consumption | 앱 실행 공간 | | ✅ |
| 6 | `ca-meoningreosin-api` | Container App | West US 2 | 0~2대 (배포 시 0.5 vCPU / 1 GiB) | 백엔드 서버 | | ✅ 샘플 이미지 |
| 7 | `psql-meoningreosin-dev` | PostgreSQL Flexible Server | West US 2 | B1ms, 32 GiB, PG16 | 데이터베이스 | | ✅ DB 생성 전 |
| 8 | `stmeoningreosindev` | Storage 계정 | West US 2 | StorageV2, LRS, Hot | 원본·사진 파일 | | ✅ |
| 9 | `aoai-meoningreosin` | Azure OpenAI | West US 2 | S0 | 챗봇, 추천 문구, 임베딩 | | ✅ 모델 배포 전 |

상태: ✅ 완료 · 🔄 진행 중 · ⬜ 예정 · 🗑️ 삭제

### 자동 생성된 리소스

| 이름 | 생성 원인 | 비고 |
|---|---|---|
| (예: ME_cae-meoningreosin_...) | ACA 환경 생성 시 자동 | 삭제 금지 |

---

## 리소스 내부 구성

| 상위 리소스 | 항목 | 이름 | 비고 | 상태 |
|---|---|---|---|---|
| PostgreSQL | 데이터베이스 | `meoningreosin` | | ✅ |
| PostgreSQL | 계정 | `meoningreosin_app` | 앱 전용 |
| PostgreSQL | 계정 | (읽기 전용 계정) | 팀원 조회용 |
| PostgreSQL | 확장 | `vector` | pgvector | ✅ |
| Storage | 컨테이너 | `raw` | 받은 원본 그대로 | ✅ |
| Storage | 컨테이너 | `curated` | 장소별 정답 사진 (`place_id` 폴더) | ✅ |
| Azure OpenAI | 모델 배포 | `emb-small` | text-embedding-3-small | ✅ |
| Azure OpenAI | 모델 배포 | `chat-mini` | GPT mini | ✅ |

---

## 권한 (역할 할당)

| 대상 리소스 | 역할 | 받는 쪽 | 이유 | 상태 |
|---|---|---|---|---|
| `acrmeoningreosin` | AcrPull | `id-meoningreosin-api` | ACA가 이미지를 가져옴 | 관리자가 할당(11/27) | ✅ |
| `acrmeoningreosin` | AcrPush | `gh-meoningreosin-deploy` | GitHub Actions가 이미지를 올림 | 
| 리소스 그룹 | Contributor | `gh-meoningreosin-deploy` | GitHub Actions가 ACA를 업데이트 |
| `stmeoningreosindev` | Storage Blob Data Contributor | AI 담당 | curated 사진 업로드 |
| `stmeoningreosindev` | Storage Blob Data Reader | 적재 스크립트 실행자 | 사진 읽기 |

---

## Container App 설정

### 시크릿 (이름만 기록, 값은 ACA에만 저장)

| ACA 비밀 이름 | 환경변수 이름 | 내용 | 상태 |
|---|---|---|---|
| `database-url` | `DATABASE_URL` | DB 연결 정보 (앱 계정) | ✅ |
| `vision-key` | `AZURE_VISION_KEY` | Vision 키 | ✅ |
| `openai-key` | `AZURE_OPENAI_KEY` | OpenAI 키 | ⬜ |
| `jwt-secret` | `JWT_SECRET` | 로그인 토큰 서명 키 | ⬜ |
| `google-client-id` / `google-client-secret` | `GOOGLE_CLIENT_ID` / `GOOGLE_CLIENT_SECRET` | 구글 로그인 | ⬜ |
| `tmap-key` | `TMAP_KEY` | TMAP API 키 (사용 시) | ⬜ |
| `seoul-api-key` | `SEOUL_API_KEY` | 서울 열린데이터 키 (사용 시) | ⬜ |

> 비밀은 포털 `ca-meoningreosin-api` → 설정 → 비밀에서 등록하고, 환경변수에서 `secretref:<비밀 이름>`으로 연결합니다.
> 환경변수 이름은 백엔드 코드와 맞춥니다.

### 환경변수

| 이름 | 값 (예시) |
|---|---|
| `AZURE_VISION_ENDPOINT` | `https://cv-5-project.cognitiveservices.azure.com/` |
| `VISION_MODEL_VERSION` | `2023-04-15` |
| `AZURE_OPENAI_ENDPOINT` | `https://aoai-meoningreosin.openai.azure.com/` |
| `AZURE_OPENAI_CHAT_DEPLOYMENT` | `chat-mini` |
| `AZURE_OPENAI_EMBED_DEPLOYMENT` | `emb-small` |
| `RECOGNITION_THRESHOLD` | `0.75` |
| `ALLOWED_ORIGINS` | (프론트 주소), `http://localhost:3000` |
| `AZURE_VISION_ENDPOINT` | `https://cv-5-project.cognitiveservices.azure.com/` |
| `AZURE_OPENAI_ENDPOINT` | `https://aoai-meoningreosin.openai.azure.com/` |

---

## 주소

| 구분 | 주소 | 상태 |
|---|---|---|
| 백엔드 (ACA) | https://ca-meoningreosin-api.bluestone-a0ea8c88.westus2.azurecontainerapps.io | 샘플 이미지 (백엔드 배포 전) |
| 상태 확인 | 위 주소 + `/health` | 백엔드 배포 후 |
| 프론트 (Vercel) | 예정 | |
| ACR 로그인 서버 | `acrmeoningreosin.azurecr.io` | |

---

## 비용 관리

| 항목 | 값 |
|---|---|
| 예산 | 1,000,000원 (범위: 리소스 그룹) |
| 실제 비용 알림 | 30%, 50%, 80%, 100% |
| 예측 비용 알림 | 100% |
| 수신자 | infra 담당 |

> 예산은 **알림만 보내고 리소스를 멈추지 않습니다.**
> 비용 데이터는 최대 하루 정도 늦게 반영됩니다.

**비용 절약 규칙**
- 평소: PostgreSQL 야간 정지, ACA 최소 0대
- 시연 기간: ACA 최소 1대
- 시연 후: 데이터 백업 → 리소스 그룹 삭제

---
## 운영 방법 (시작·종료)

### 작업 시작
~~~bash
open -a Docker
cd ~/Meoning-Reosin-infra
source scripts/env.sh
./scripts/start.sh
~~~
- `start.sh`: Azure 로그인 확인 → PostgreSQL 시작(꺼져 있을 때만) → 내 IP를 DB 방화벽에 추가
- 새 터미널을 열면 변수가 사라지므로 `source scripts/env.sh`를 다시 실행

### 작업 종료
~~~bash
cd ~/Meoning-Reosin-infra
./scripts/stop.sh
~~~
- 작업이 끝나면 **반드시 PostgreSQL 중지** (중지해도 7일 뒤 자동 시작 → 주중 확인)
- 방화벽 규칙 `infra-MMDD`가 날마다 쌓이므로 가끔 정리

### 스크립트 (`scripts/`)
| 파일 | 하는 일 |
|---|---|
| `env.sh` | 리소스 이름 변수 (`RG`, `PG`, `ACR`, `APP`, `ST`, `IMAGE`) |
| `start.sh` | 작업 시작 |
| `stop.sh` | 작업 종료 |

스크립트에는 리소스 이름만 있고 비밀 값은 없습니다.

---

## GitHub ↔ Azure 연결

| 항목 | 값 |
|---|---|
| Entra 앱 | 사용자 할당 관리 ID id-meoningreosin-deploy |
| 방식 | OIDC (비밀번호 없이 로그인) |
| 연결 대상 | `Meoning-Reosin/Meoning-Reosin-backend`, `main` 브랜치 |
| GitHub Secrets | `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` |

---

## 작업 기록

| 날짜 | 내용 | 작업자 |
|---|---|---|
| 11/25 | 리소스 그룹 생성 (`rg-meoningreosin-dev`, West US 2) | infra |
| 11/26 | Azure AI Vision 생성 (Korea Central, S1) | ai |
| 11/27 | 예산 생성 및 알림 설정 (100만원, 실제 30·50·80·100%, 예측 100%) | infra |
| 11/27 | GitHub 조직 설정 (멤버 권한 Write, 보안 기능 일괄 적용, 라벨 8종) | infra |
| 11/27 | `.github` 레포 생성 (PR·이슈 템플릿, 팀 규칙 README) | infra |
| 11/27 | GitHub Projects 보드 생성 (Auto-add: backend) | infra |
| 11/27 | Log Analytics 작업 영역 생성 (`log-meoningreosin`, 보존 30일, 일일 한도 1 GB) | infra |
| 11/27 | 사용자 할당 관리 ID 생성 (`id-meoningreosin-api`) | infra |
| 11/27 | Container Registry 생성 (`acrmeoningreosin`, Basic) | infra |
| 11/27 | AcrPull 할당 요청 → 관리자가 내 계정(구독 범위)에 부여 → 관리 ID 대상으로 재요청 | infra |
| 11/27 | AcrPull 역할 할당 완료 (`acrmeoningreosin` → 관리 ID `id-meoningreosin-api`, 관리자 할당) | infra |
| 11/27 | Container Apps 환경 생성 (`cae-meoningreosin-dev`, Consumption) | infra |
| 11/27 | Container App 생성 (`ca-meoningreosin-api`, 샘플 이미지, 0~2대) | infra |
| 11/27 | PostgreSQL Flexible Server 생성 (`psql-meoningreosin-dev`, B1ms, 32 GiB, PG16) | infra |
| 11/27 | Storage 계정 생성 (`stmeoningreosindev`, StorageV2, LRS, Hot), 컨테이너 `raw`·`curated` | infra |
| 11/27 | Azure OpenAI 생성 (`aoai-meoningreosin`, S0, 모델 배포 보류) | infra |
| 11/27 | 배포용 사용자 할당 관리 ID 생성 (`id-meoningreosin-deploy`) | infra |
| 11/28 | 이전에 삭제한 VM의 잔여 리소스 5개 삭제 (NIC `vm1-meoningresion-data309`, 공용 IP `vm1-meoningresion-data-ip`, NSG `vm1-meoningresion-data-nsg`, VNet `vnet-westus3-1`, SSH 키 `vm1-meoningresion-data_key`) | infra |
| 11/29 | 운영 스크립트 추가 (`scripts/env.sh`, `start.sh`, `stop.sh`), README 이름·오타 정리 | infra |
| 11/29 | `start.sh` 방화벽 명령 인자 수정 (Azure CLI 2.93: `--server-name`, `--name`) | infra |
| 11/29 | 디스코드 GitHub 알림 채널 연결 (레포별) | infra |
| 11/30 | PostgreSQL 방화벽 (`AllowAzureServices`, 인프라 작업 IP), `azure.extensions=VECTOR` | infra |
| 11/30 | PostgreSQL DB `meoningreosin` 생성, pgvector 확장, 계정 `meoningreosin_app`(앱)·`meoningreosin_ro`(조회) | infra |
| 11/30 | ACA 비밀 `database-url` 등록 (값은 ACA에만) | infra |
| 11/30 | 역할 할당 요청 3건 (배포 ID: AcrPush·Contributor / 인프라·AI: Storage Blob Data Contributor / 앱 ID: Storage Blob Data Reader), 인프라 계정 할당 확인 | infra |
| 11/30 | ACR 이미지 저장소 `meoningreosin-api` 생성. `v0`(arm64)로 ActivationFailed → ACR Tasks(`az acr build --platform linux/amd64`)로 `v1` 빌드 | infra |
| 11/30 | ACA 첫 배포: 관리 ID 연결, 레지스트리 인증(관리 ID), 0.5 vCPU/1 GiB, `DATABASE_URL` 비밀 참조, 프로브 HTTP `/health`:8000, 이미지 `meoningreosin-api:v1` | infra |
| 11/30 | ACA 수신 대상 포트 80 → 8000 수정, `/health` 200·`/docs` 확인 | infra |
| 11/30 | infra `.gitattributes` 추가, `env.sh` 이미지 이름 `meoningreosin-api`로 변경 | infra |
| 11/30 | `start.sh` 방화벽 명령 인자 수정 (Azure CLI 2.93: `--server-name`, `--name`) | infra |
| 11/30 | ACA 비밀 `vision-key` 등록 (값은 ACA에만) | infra |
| 11/30 | ACA 프로브: liveness·readiness HTTP `/health`:8000, startup 프로브 끔 | infra |
| 11/30 | backend 배포 설정 PR 병합 (Dockerfile, `.dockerignore`, `.gitattributes`, `.editorconfig`, `deploy.sh`, CI) — 백엔드 리뷰 후 Squash merge | infra |
| 11/30 | ACR 이미지 이름 변경 `storywalk-api` → `meoningreosin-api` | infra |
| 11/30 | ACA 비밀 `jwt-secret` 등록 (값은 ACA에만) | infra |
| 11/30 | ACA 환경변수 등록 (Vision 엔드포인트·키·모델 버전, `RECOGNITION_ENGINE=stub`, `JWT_SECRET`, `COOKIE_SECURE=true`, `MAIL_MODE=console`, `CORS_ORIGINS`), Vision 키 동작 확인 | infra |
| 11/30 | backend main 기준 재배포 `meoningreosin-api:v2`, `/health`·`/api/v1/places` 200 확인 | infra |
| 11/30 | GitHub Actions 배포 워크플로 추가, OIDC 페더레이션·Secrets 설정, 배포 ID 권한 승인 후 시험 성공 | infra |
| 11/30 | backend `main` 병합 시 자동 배포 전환 | infra |
| 11/30 | backend 로컬 개발 DB `docker-compose.yml` 추가 (PostgreSQL 16 + pgvector) | infra |
| 11/30 | 레포 4개 병합 방식 Squash만 허용, 병합 후 브랜치 자동 삭제, `main-protect` 규칙 (PR 필수, 삭제·강제 push 금지) | infra |
| 11/30 | Projects 보드 연결 확인, backend 웹후크에 Workflow runs 알림 추가 | infra |
| 11/30 | `.github` README에 공용 정보, 맥·윈도우 환경, 자동 배포 안내 추가 | infra |
| 11/30 | 작업 종료 후 PostgreSQL 정지 | infra |
| 12/1 | Azure OpenAI 모델 배포 (`chat-mini`: gpt-4.1-mini, `emb-small`: text-embedding-3-small, Global Standard) | infra |
| 12/1 | PostgreSQL 시작, 방화벽에 인프라 작업 IP 등록 | infra |
| 12/1 | `meoningreosin_app`에 `public` 스키마 사용·생성 권한, `meoningreosin_ro`에 앞으로 생기는 테이블 조회 권한 부여 | infra |
| 12/1 | 작업 종료 후 PostgreSQL 정지 | infra |
| 12/2 | PostgreSQL 시작, 방화벽에 인프라 작업 IP 등록 | infra |
| 12/2 | 관리자 계정으로 `meoningreosin`에 `vector` 확장 설치 (Azure에서는 앱 계정이 `CREATE EXTENSION`을 실행할 수 없음) | infra |
| 12/2 | Alembic으로 테이블 29개 생성 (0001 장소·AI 12개, 0002 앱 17개), `axes` 3줄 입력 | infra |
| 12/2 | backend 병합 후 자동 배포 확인 (`/health` 200) | infra |
| 12/2 | places의 odii_story_ko/en 길이 확대 (0003) | infra |
| 12/2 | 기준 데이터 시드 (categories 9, places 10, place_categories 26, place_scripts 20, courses 2, course_items 10, course_categories 7) | infra |
| 12/2 | 임시 기준 데이터(places.json 10곳) 삭제 후 팀 양식의 실제 기준 데이터 시드 (장소 34곳, 해설 68건 등) | infra |
| 12/2 | Blob `curated`에 사진 2105장(학습용 2071, 썸네일 34)과 음성 68개 업로드 | ai, infra |
| 12/2 | `place_images` 2105건 등록 (is_reference TRUE 2071 / FALSE 34) | infra |
| 12/2 | `place_scripts` 음성 경로와 재생 시간 68건 반영 | infra |
| 12/2 | 작업 종료 후 PostgreSQL 정지 | infra |
| 12/3 | PostgreSQL 시작 | infra |
| 12/3 | 사진 벡터, 추천 태그 75건, 설명 문단(장소 34곳) 적재 | ai, infra |
| 12/3 | ACA 비밀 `openai-key` 등록, Azure OpenAI 환경변수와 `EMBED_MODEL_VERSION` 설정, `RECOGNITION_ENGINE`·`RECOMMEND_SCORER`를 `auto`로 변경 | infra |
| 12/3 | ACA 환경변수 `AZURE_STORAGE_ACCOUNT_URL`·`AZURE_STORAGE_CONTAINER`·`AZURE_CLIENT_ID` 추가, backend 배포 후 사진·음성 열림 확인 | infra |
| 12/3 | ACA 비밀 `oauth-token-key` 등록, `STORAGE=db` 전환, 재시작 후 데이터 유지 확인 | infra |
| 12/3 | 25~34번 장소 사진 업로드 및 등록 (`place_images` 총 2874건, 참조 2670건), `sort_order` 정리 | ai, infra |
| 12/3 | Azure AI Vision 무료 호출 한도 초과 → `cv-5-project` 요금 등급 F0 → S1 | infra |
| 12/3 | 추가 사진의 벡터 생성 완료 (참조 사진 전체) | ai, infra |
| 12/3 | 잘못 생성한 빈 리소스 그룹 `log-meoningreosin` 삭제 (Log Analytics 작업 영역은 `rg-meoningreosin-dev`에 그대로) | infra |
| 12/3 | ACA 앱 `ca-meoningreosin-moderation` 생성 (내부 전용, 0.75 vCPU/1.5 GiB, 0~1대, 샘플 이미지) | infra |
| 12/4 | PostgreSQL 시작, 새 장소 데이터(v6) 비교 확인 (DB 데이터 변경 없음) | infra |
| 12/4 | 닉네임 판정 앱(ca-meoningreosin-moderation) v2 배포: 이미지 storywalk-moderation:v2, 대상 포트 80→8100, HTTP /health 프로브 설정, 0.75 vCPU/1.5 GiB, 복제본 0~1(시연 때 최소 1). 백엔드 앱에 MODERATION_URL 추가 | infra | 
| 12/4 | Storage `stmeoningreosindev`에 비공개 컨테이너 `profiles` 추가 | infra | 
| 12/4 | `id-meoningreosin-api`에 Storage Blob Data Contributor 할당 (관리자, 구독 범위) | infra | 
| 12/5 | 배포 DB 마이그레이션 0004~0006 적용 확인 | infra |
| 12/5 | ca-meoningreosin-api에 환경변수 AZURE_PROFILE_CONTAINER 추가, 예전 프로필 사진 주소 정리 | infra |
| 12/5 | `ca-meoningreosin-moderation` 환경변수 `MODEL_FIELDS=nickname,chat` 추가 (챗봇 질문도 모델 검사) | infra |
| 12/5 | 판정 앱 이미지 `storywalk-moderation:v2` → `v2.1` 교체 (로그 설정 추가, 모델·기준값 동일) | infra |
| 12/6 | backend 시연용 데모 데이터 시드 스크립트 추가 (`scripts/seed_demo_data.py`, 백엔드 리뷰 후 Squash merge) | infra |
| 12/6 | 시연용 데모 회원 30명과 활동 데이터 적재 (장소 찜 163건, 공개 코스 51개, 코스 찜 70건, 코스 담기 102건). 데모 회원은 `terms_version='demo'`로 구분, 정리는 해당 회원 삭제로 처리 | infra |
| 12/6 | 데모 닉네임·코스 제목을 자연스러운 이름으로 변경(스크립트 수정 PR 병합) 후 배포 DB에 재적용 | infra |
| 12/6 | Storage `curated`: 옛 번호 사진 정리(불필요 파일 삭제), 새 번호 기준 대표 사진(`{place_id}/000.jpg`)과 음성(`audio/ko`·`audio/en`, 1~396번) 재업로드 | infra |
| 12/6 | 새 장소 데이터(v7 확장본) DB 적재: places 396, place_categories 788, place_scripts 792, place_operating_info 792, courses 47, course_items 359, course_categories 85, place_images 5537 | infra |
| 12/6 | 영어 운영 정보 5건 추가, 카테고리 그룹 값을 `history`로 정리 | infra |
| 12/6 | 설명 문단 2236건과 추천 태그 759건(392곳) 적재, 혼잡 구역 365곳 채움 | ai, infra |
| 12/6 | `ca-meoningreosin-api` 복제본 최소 1대로 변경 (콜드 스타트 방지), 서버 재시작 | infra |
| 12/7 | 60~396번 대표 사진의 `is_reference`를 FALSE로 수정 (참조 사진 벡터는 1~59번만 유지) | infra |
| 12/7 | 도선사(80~87번) 좌표 수정, 서버 재시작, backend 속도 개선 배포 확인 (장소 목록 약 3.1초 → 0.45초) | infra |
