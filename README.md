# 🚗 송파구 불법주차 데이터 분석

> **"불법주차는 도시 공간 구조의 문제다"**
> R 기반 공간 데이터 분석으로 송파구 핫스팟의 구조적 원인을 규명하고 정량적 솔루션을 도출

[![R](https://img.shields.io/badge/R-4.x-276DC3?style=flat&logo=r&logoColor=white)](https://www.r-project.org/)
[![Spatial](https://img.shields.io/badge/Spatial-Analysis-2E7D32?style=flat)]()
[![Status](https://img.shields.io/badge/Status-Completed-success?style=flat)]()
[![Org](https://img.shields.io/badge/Org-RSSdeal-blueviolet?style=flat)](https://github.com/rssdeal)

---

## 📌 프로젝트 개요

서울시 불법주정차 단속 데이터 + 도로망(MOCT) + POI + 야간조도 + 토지용도 엔트로피를 통합해
**송파구 핫스팟 3곳(잠실본동/방이2동/가락본동)의 공통 구조를 PCA + K-means + ANOVA로 통계적으로 증명**하고
IoT 기반 솔루션을 제안한 프로젝트입니다.

- **소속**: 홍익대학교 데이터사이언스 1팀
- **기간**: 8주
- **사용 언어**: R
- **분석 단위**: 송파구 27개 행정동

---

## 🎯 핵심 결과

### 통계적 검증
```
ANOVA 결과: F = 5.93, p = 0.0038
→ 클러스터(공간 유형)별 불법주차 건수에 통계적으로 유의미한 차이 존재
```

### 솔루션 도입 시 기대 효과 (Cluster 1 타겟)

| 지표 | AS-IS | TO-BE | 변화 |
|------|-------|-------|------|
| 연간 불법주차 (건) | 7,621 | **4,496** | **-41%** |
| 주차 탐색 시간 (분) | 20 | **10** | **-50%** |
| 주차면 회전율 (회) | 2.5 | **3.0** | **+20%** |

---

## 📁 프로젝트 구조

```
songpa-illegal-parking/
├── README.md                          # 이 파일
├── .gitignore
├── data/
│   └── README.md                      # 데이터 출처 + 다운로드 안내
├── src/
│   ├── 01_kde_hotspot.R               # Week 4: KDE 핫스팟 도출
│   ├── 02_road_features.R             # Week 4: 도로 Feature Engineering
│   ├── 03_night_light_zscore.R        # Week 5: 야간조도 분석
│   ├── 04_cctv_density.R              # Week 5: CCTV 밀도 분석
│   ├── 05_entropy_analysis.R          # Week 6: 토지용도 엔트로피
│   ├── 06_poi_analysis.R              # Week 7: POI 밀도 + 클러스터링
│   ├── 07_pca_kmeans.R                # Week 8: 통합 PCA + K-means
│   └── 08_anova_test.R                # Week 8: ANOVA + 시뮬레이션
├── output/
│   ├── songpa_dong_summary.csv
│   ├── songpa_entropy_by_dong.csv
│   ├── songpa_night_light_result.csv
│   ├── songpa_cctv_zscore.csv
│   ├── road_analysis_result.csv
│   └── Songpa_Full_Clustering_Result.csv
└── docs/
    └── final_presentation.pdf
```

---

## 🔬 분석 파이프라인

```
[문제 정의: 불법주차 = 도시 공간 구조의 문제]
            ↓
Week 4 ── KDE 핫스팟 도출 (잠실본동/방이2동/가락본동)
        + 도로 데이터 Feature Engineering
            ↓
Week 5 ── 야간조도 (활동 강도) + CCTV (단속 인프라)
        → 핫스팟별 다른 처방 필요 발견
            ↓
Week 6 ── 토지용도 엔트로피 (수평·수직 2축)
        → 단일 지표 한계 인식, 다변량 분석 정당화
        + 주차장 부족 가설 기각 (확보율 138.9%)
            ↓
Week 7 ── POI 밀도 + 격자/직접매핑 방법론 비교
        + K-means (k=4) 가설 검증
            ↓
Week 8 ── 5대 환경요인 통합 (PCA + K-means)
        + One-way ANOVA 검정 (F=5.93, p<0.004)
            ↓
[결론] 회전율 관리 솔루션 + 정책 이전 가능성 검토
```

---

## 💡 분석의 차별화 포인트

### 1. 2축 엔트로피 정의 (학부생 수준 차별화)
기존 연구는 동 단위 수평 엔트로피만 측정하지만, 본 프로젝트는 **건물 내부 층별 용도 변화를 측정하는 수직 엔트로피를 면적 가중평균으로 추가 정의**.

수식:
```
H = -Σ(P_j × log(P_j))
```

### 2. 정책 이전 가능성(Policy Transferability) 검토
솔루션 제안에서 그치지 않고 인용 사례의 공간 구조와 송파구 Cluster 1의 유사성을 검증:

| 인용 사례 | 공간 특성 | Cluster 1 유사성 |
|-----------|-----------|------------------|
| 부천시 공유주차 실증사업 | 상업+주거 복합형 | ✅ |
| 은평구 주차공유면 1위 | 노후 주거+상권 혼재 | ✅ |
| 서울시 IoT 센서 일반 | 도시 평균 환경 | ✅ |

### 3. 방법론 비교 검증
POI 분석 시 두 가지 방법을 모두 시도하고 비교 후 채택:
- 1차: 좌표 → 행정동 직접 매핑 (면적 정확) ✅ 채택
- 2차: 100m 격자 → 행정동 집계 (시각적 깔끔하지만 면적 오차)

### 4. 가설 반증을 분석 확장의 근거로 활용
엔트로피 가설이 핫스팟 3곳 중 가락본동에서 안 맞는 것을 인지 → 단일 지표 한계 인정 → 다변량 분석으로 정당화.

---

## 📊 주차별 핵심 내용

<details>
<summary><b>Week 4 — KDE 핫스팟 + 도로 Feature Engineering</b></summary>

- **트러블슈팅**: 도로명 문자열 필터링 실패 → 위경도 공간 필터링 전환
- **메모리 최적화**: 전국 도로 114,450건 → SQL query로 서울권만 로드
- **파생변수 3종**:
  - 도로 밀도 = TotalRoadLength / Area
  - 이면도로 비율 = BackRoadLength / TotalRoadLength × 100
  - 교차로 밀도 = NodeCount / Area

코드: [`src/01_kde_hotspot.R`](src/01_kde_hotspot.R), [`src/02_road_features.R`](src/02_road_features.R)
</details>

<details>
<summary><b>Week 5 — 야간조도 + CCTV 밀도</b></summary>

- **프록시 변수**: 직접 측정 불가능한 '상업 밀집도'를 야간조도로 대체
- **핵심 인사이트**: 같은 핫스팟이어도 처방이 달라야 함

| 핫스팟 | CCTV Z-score | 진단 |
|--------|--------------|------|
| 가락본동 | +1.49 | 🔴 단속의 한계 |
| 방이2동 | +0.37 | 🟡 인프라 부족 |
| 잠실본동 | -0.03 | ⚫ 단속 사각지대 |

코드: [`src/03_night_light_zscore.R`](src/03_night_light_zscore.R), [`src/04_cctv_density.R`](src/04_cctv_density.R)
</details>

<details>
<summary><b>Week 6 — 토지용도 엔트로피 (2축)</b></summary>

- **수평 엔트로피**: 동 단위 용도 다양성
- **수직 엔트로피**: 건물 내부 층별 용도 변화 (면적 가중평균)
- **결과**: 4분면 분류 (고수평/고수직 = 문정/방이/석촌)
- **가설 반증**: 가락본동이 엔트로피 최하위인데 핫스팟 → 단일 지표 한계
- **부가 검증**: 주차장 확보율 138.9% → "물리적 부족" 가설 기각

코드: [`src/05_entropy_analysis.R`](src/05_entropy_analysis.R)
</details>

<details>
<summary><b>Week 7 — POI 밀도 + 클러스터링</b></summary>

- **POI 정의**: 상가, 오피스텔, 식당, 카페, 병원 등 유동인구 발생 시설
- **방법론 비교**: 격자 기반 vs 행정동 직접 매핑 → 후자 채택
- **K-means (k=4)**: Cluster 4 (POI Z=+1.69, 단속 Z=+2.12) = 핫스팟

코드: [`src/06_poi_analysis.R`](src/06_poi_analysis.R)
</details>

<details>
<summary><b>Week 8 — 통합 PCA + K-means + ANOVA</b></summary>

**PCA 결과 해석** (단순 차원축소를 넘어 비즈니스 의미 부여):

| 축 | 의미 |
|----|------|
| PC1 | 도시 복잡도 / 상권 중심성 |
| PC2 | 공간 구조적 특성 (이면도로 vs 계획도시) |

**K-means 4개 클러스터**:

| 클러스터 | 별칭 | 특징 |
|----------|------|------|
| 🔴 Cluster 1 | 상권 중심 불법주차 Hotspot | 핫스팟 3곳 |
| 🟣 Cluster 4 | 오밀조밀 주거 밀집 | 교차로 밀도↑↑ |
| 🟢 Cluster 2 | 도로망 발달 지역 | 도로↑, 단속↓ |
| 🔵 Cluster 3 | 대단지 아파트 Safe Zone | 모두 평균 이하 |

**ANOVA 검정**:
```
F_critical (α=0.05) = 3.028
F_statistic         = 5.9268
p-value             = 0.0037756
→ H₀ 기각 (클러스터 간 차이 유의)
```

코드: [`src/07_pca_kmeans.R`](src/07_pca_kmeans.R), [`src/08_anova_test.R`](src/08_anova_test.R)
</details>

---

## 💡 최종 결론 & 솔루션

### 핵심 인사이트
> **불법주차는 도로가 좁아서가 아니라, 도로 용량 대비 상권(POI) 수요가 폭발적이고 야간 활동(조도)이 많아 외부 유입 차량이 끊이지 않기 때문이다.**

→ 물리적 주차장 확충이 아닌 **회전율 관리**가 핵심

### 3가지 솔루션 (Cluster 1 타겟)

| 솔루션 | 효과 | 근거 |
|--------|------|------|
| AI 기반 스마트 단속 | 회전율 +20% | KOTI 한국교통연구원 |
| IoT 공유주차 | 불법주차 -41% | 서울시 공유주차 실증사업 |
| 스마트 로딩존 | 탐색시간 -50% | 국토부 IoT 센서 도입 결과 |

---

## 🛠️ 사용 기술

### 공간 분석
- `sf` — Simple Features for spatial data
- `spatstat` — Kernel Density Estimation
- `stars` — Spatiotemporal arrays

### 데이터 처리
- `dplyr`, `tidyr` — Data manipulation
- `stringr` — 정규식 처리

### 시각화
- `ggplot2` + `viridis` + `RColorBrewer`

### 통계 기법
- Z-score 표준화 / PCA / K-means / One-way ANOVA

### 좌표계
- EPSG:4326 (WGS84) → EPSG:5179/5181 (Korea Central Belt)

---

## 🚀 실행 방법

```r
# 1. 패키지 설치
install.packages(c("sf", "spatstat", "stars", "dplyr", "ggplot2",
                   "viridis", "stringr", "tidyr", "jsonlite"))

# 2. 작업 디렉토리 설정
setwd("path/to/songpa-illegal-parking")

# 3. 데이터 다운로드 (data/README.md 참고)

# 4. 순서대로 실행
source("src/01_kde_hotspot.R")
source("src/02_road_features.R")
source("src/03_night_light_zscore.R")
source("src/04_cctv_density.R")
source("src/05_entropy_analysis.R")
source("src/06_poi_analysis.R")
source("src/07_pca_kmeans.R")
source("src/08_anova_test.R")
```

---

## 📚 데이터 출처

- 서울시 불법주정차 단속 정보 (서울 열린데이터광장)
- 국가교통DB MOCT_LINK / MOCT_NODE
- 송파구 야간조도 (공공데이터포털)
- 송파구 건축물대장 (건축행정시스템 세움터)
- 서울시 상가/오피스텔 정보 (소상공인시장진흥공단)
- 송파구 통계연보

자세한 다운로드 경로는 [`data/README.md`](data/README.md) 참고.

---

## 👥 팀 구성

| 이름 | 역할 |
|------|------|
| **이원재** (소프트웨어융합학과 / 산업데이터공학과 복수전공) | 도로 Feature Engineering, 통합 PCA + K-means, ANOVA 검정, 정책 이전 가능성 검토, 최종 시뮬레이션 |
| **강민준** (소프트웨어융합학과) | 야간조도 분석, CCTV 밀도 분석, ANOVA 시각화 |
| **김민혁** (소프트웨어융합학과 / 산업데이터공학과 복수전공) | POI 데이터 분석, 격자 집계, 클러스터링 |
| **황재준** (소프트웨어융합학과) | 토지용도 엔트로피 분석, 주차장 확보율 분석 |

---

## 📬 Contact

- Organization: [@rssdeal](https://github.com/rssdeal)
- 이원재 Portfolio: [https://wonjae1230.github.io/](https://wonjae1230.github.io/)

---

## 📜 License

MIT License — 자유롭게 활용/수정 가능
