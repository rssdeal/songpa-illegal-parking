# 📂 Data 폴더

> 분석에 사용된 모든 데이터의 출처와 다운로드 안내

GitHub 저장소 용량 제약으로 **원본 데이터는 이 폴더에 포함되어 있지 않습니다**.
아래 링크에서 직접 다운로드하여 `data/` 폴더에 위치시킨 후 코드를 실행해주세요.

---

## 🗂️ 필요한 데이터 파일

| 파일명 | 설명 | 출처 |
|--------|------|------|
| `songpa_filtered.csv` | 송파구 불법주정차 단속 정보 (위경도) | [서울 열린데이터광장](https://data.seoul.go.kr/) |
| `seoul_dong.geojson` | 서울 행정동 경계 | [서울 열린데이터광장](https://data.seoul.go.kr/) |
| `MOCT_LINK.shp` | 국가표준노드링크 (도로 링크) | [국가교통정보센터](https://www.its.go.kr/nodelink/nodelinkRef) |
| `MOCT_NODE.shp` | 국가표준노드링크 (교차로 노드) | [국가교통정보센터](https://www.its.go.kr/nodelink/nodelinkRef) |
| `songpa_building.csv` | 송파구 건축물대장 | [건축행정시스템 세움터](https://www.eais.go.kr/) |
| `songpa_cctv.csv` | 송파구 CCTV 위치 | [공공데이터포털](https://www.data.go.kr/) |
| `songpa_night_light.csv` | 송파구 야간조도 | [공공데이터포털](https://www.data.go.kr/) |
| `sopsrt_oftl_seoul.shp` | 서울시 상가/오피스텔 POI | [소상공인시장진흥공단](http://www.semas.or.kr/) |

---

## 🔧 인코딩 주의사항

| 파일 | 인코딩 |
|------|--------|
| `songpa_building.csv` | UTF-8-BOM |
| `songpa_filtered.csv` | CP949 |
| `songpa_night_light.csv` | CP949 |
| `songpa_cctv.csv` | CP949 |

---

## 🗺️ 좌표계 안내

원본 데이터는 대부분 EPSG:4326(WGS84)이며, 분석 시 다음과 같이 변환합니다:

- **EPSG:5179** (Korea Central Belt 2010) — 거리/면적 계산 정확도
- **EPSG:5181** (Korea Central Belt TM) — 일부 분석에서 사용

좌표계 변환은 R 코드 내 `st_transform()` 함수로 처리됩니다.

---

## 📦 폴더 구조 (다운로드 후)

```
data/
├── README.md                    # 이 파일
├── songpa_filtered.csv
├── seoul_dong.geojson
├── MOCT_LINK.shp                # + .dbf, .shx, .prj 함께 필요
├── MOCT_NODE.shp                # + .dbf, .shx, .prj 함께 필요
├── songpa_building.csv
├── songpa_cctv.csv
├── songpa_night_light.csv
└── sopsrt_oftl_seoul.shp        # + 부속 파일들
```

> **TIP**: SHP 파일은 단독으로 작동하지 않습니다. 같은 이름의 `.dbf`, `.shx`, `.prj` 파일을 함께 다운로드해 같은 폴더에 두어야 합니다.
