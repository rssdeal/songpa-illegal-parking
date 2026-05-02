# =============================================================================
# 04_cctv_density.R
# Week 5 - 송파구 CCTV 밀도 분석 (단속 인프라 평가)
# Author: 강민준
# =============================================================================
# 목적:
#   핫스팟 3개 동의 CCTV 밀도를 분석하여 단속 인프라 부족 여부를 판단한다.
#
# 핵심 인사이트 (이 프로젝트의 가장 강력한 결과 중 하나):
#   같은 핫스팟이어도 처방이 달라야 한다.
#     - 가락본동: CCTV ↑↑ + 단속 ↑↑ = "단속의 한계"
#     - 방이2동:  CCTV ~  + 단속 ↑↑ = "인프라 부족"
#     - 잠실본동: CCTV ↓  + 단속 ↑↑ = "단속 사각지대 (Blind Spot)"
#
# 핵심 의사결정:
#   - CCTV 개수가 아닌 밀도(개/km²)로 정규화 → 면적 큰 동이 유리하지 않게
#   - left_join + ifelse(is.na, 0, ...) → CCTV 0개 동을 NA가 아닌 실제 0으로
# =============================================================================

# ---- 0. 라이브러리 ----------------------------------------------------------
library(sf)
library(dplyr)


# ---- 1. CCTV 데이터 불러오기 ------------------------------------------------
raw_cctv <- read.csv("data/songpa_cctv.csv", fileEncoding = "CP949")


# ---- 2. 컬럼 정리 + 좌표 변환 ----------------------------------------------
cctv_data <- raw_cctv %>%
  rename(
    lon = 경도,
    lat = 위도
  ) %>%
  filter(!is.na(lon) & !is.na(lat))

cctv_sf <- st_as_sf(cctv_data, coords = c("lon", "lat"), crs = 4326) %>%
  st_transform(5179)


# ---- 3. 행정동 지도 + 면적 계산 --------------------------------------------
dong_raw <- st_read("data/seoul_dong.geojson") %>%
  st_transform(5179)

target_col_name <- "adm_nm"

songpa_all <- dong_raw %>%
  filter(grepl("송파구", !!sym(target_col_name))) %>%
  mutate(area_km2 = as.numeric(st_area(.)) / 1e6)


# ---- 4. 공간 조인: CCTV 포인트를 행정동에 매핑 -----------------------------
joined_data <- st_join(cctv_sf, songpa_all)


# ---- 5. 동별 CCTV 개수 ------------------------------------------------------
cctv_count <- joined_data %>%
  st_drop_geometry() %>%
  filter(!is.na(!!sym(target_col_name))) %>%
  count(!!sym(target_col_name), name = "cctv_n")


# ---- 6. 밀도 + Z-score 계산 -------------------------------------------------
# left_join 사용: CCTV 0개 동도 결과에 포함시키기 위함
final_cctv_result <- songpa_all %>%
  st_drop_geometry() %>%
  select(!!sym(target_col_name), area_km2) %>%
  left_join(cctv_count, by = target_col_name) %>%
  mutate(
    cctv_n       = ifelse(is.na(cctv_n), 0, cctv_n),  # NA → 0
    cctv_density = cctv_n / area_km2,                  # 개/km²
    cctv_z_score = as.numeric(scale(cctv_density))
  ) %>%
  rename(dong_name = !!sym(target_col_name)) %>%
  arrange(desc(cctv_z_score))

print(">>> [최종 결과] 송파구 CCTV 밀도 Z-score")
print(final_cctv_result)


# ---- 7. 핫스팟 3개 동 진단 결과 (수동 정리) --------------------------------
diagnosis <- data.frame(
  hotspot     = c("가락본동", "방이2동", "잠실본동"),
  illegal     = c("Hotspot", "Hotspot", "Hotspot 1위"),
  cctv_z      = c(1.49, 0.37, -0.03),
  diagnosis   = c(
    "단속의 한계 (CCTV 많아도 못 막음)",
    "인프라 부족 (단속 폭발인데 CCTV 평균)",
    "단속 사각지대 (최악인데 CCTV 평균 미만)"
  )
)
print(diagnosis)


# ---- 8. 결과 저장 -----------------------------------------------------------
write.csv(final_cctv_result, "output/songpa_cctv_zscore.csv",
          row.names = FALSE, fileEncoding = "CP949")


# =============================================================================
# 결정적 인사이트:
#   "같은 핫스팟이어도 동마다 다른 처방이 필요하다"
#
#   - 가락본동: 회전율 관리 + 운영 효율화
#   - 방이2동:  CCTV 추가 설치 + AI 단속
#   - 잠실본동: 즉시 CCTV 확충 (가장 시급)
#
# 단순 분석가가 아닌 컨설팅적 사고로 확장된 결과.
# =============================================================================
