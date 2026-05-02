# =============================================================================
# 03_night_light_zscore.R
# Week 5 - 송파구 야간조도 분석 (Z-score)
# Author: 강민준
# =============================================================================
# 목적:
#   직접 측정 불가능한 '상업 밀집도'를 야간조도라는 프록시(proxy) 변수로 정량화한다.
#
# 가설 체인:
#   상업/업무 지구는 야간 영업 간판/가로등/건물조명 집중
#   → 주거 지역 대비 야간조도 월등히 높음
#   → 높은 야간조도 = 상권 발달 + 유동인구 많음 = '고밀도 활동 구역'
#   → 불법주차 유발 요인 '상업시설 밀집도'를 대변하는 객관적 지표
#
# 핵심 의사결정:
#   - 단순 lux 값이 아닌 Z-score 사용 → 단위 다른 다른 변수들과 통합 가능
#   - 송파구 전체(27개 행정동)를 모집단으로 정규화 → 상대적 비교
# =============================================================================

# ---- 0. 라이브러리 ----------------------------------------------------------
library(sf)
library(dplyr)


# ---- 1. 야간조도 CSV 불러오기 (한글 깨짐 방지: CP949) ----------------------
raw_light <- read.csv("data/songpa_night_light.csv", fileEncoding = "CP949")


# ---- 2. 컬럼 정리 + 좌표계 변환 (GPS → EPSG:5179) --------------------------
light_sf <- raw_light %>%
  rename(
    lat = 위도.LATITUDE.,
    lon = 경도.LONGITUDE.,
    val = 조도.ILLUMINATION_lx.
  ) %>%
  st_as_sf(coords = c("lon", "lat"), crs = 4326) %>%
  st_transform(5179)


# ---- 3. 행정동 경계 ---------------------------------------------------------
dong_raw <- st_read("data/seoul_dong.geojson") %>%
  st_transform(5179)


# ---- 4. 송파구 전체(27개 행정동) 추출 - 모집단 설정 -----------------------
target_col_name <- "adm_nm"

songpa_all <- dong_raw %>%
  filter(grepl("송파구", !!sym(target_col_name)))

cat(">>> 추출된 송파구 행정동 개수:", nrow(songpa_all), "개 (약 27개여야 정상)\n")


# ---- 5. 공간 조인: 조도 포인트를 행정동에 매핑 -----------------------------
joined_data <- st_join(light_sf, songpa_all)


# ---- 6. 동별 평균 조도 + Z-score 계산 ---------------------------------------
result_all <- joined_data %>%
  st_drop_geometry() %>%
  filter(!is.na(!!sym(target_col_name))) %>%      # 송파구 밖 데이터 제거
  group_by(!!sym(target_col_name)) %>%
  summarise(
    avg_light = mean(val, na.rm = TRUE)
  ) %>%
  rename(dong_name = !!sym(target_col_name)) %>%
  mutate(
    # 송파구 27개 동 기준 Z-score → "평균 동네보다 얼마나 밝은가"
    light_z_score = as.numeric(scale(avg_light))
  )


# ---- 7. 핫스팟 3개 동 결과 추출 ---------------------------------------------
target_hotspots <- c("방이2동", "잠실본동", "가락본동")

final_hotspot_result <- result_all %>%
  filter(grepl(paste(target_hotspots, collapse = "|"), dong_name)) %>%
  arrange(desc(light_z_score))

print(">>> [최종 결과] 송파구 전체 대비 Z-score")
print(final_hotspot_result)


# ---- 8. 전체 결과 저장 ------------------------------------------------------
write.csv(result_all, "output/songpa_night_light_result.csv",
          row.names = FALSE, fileEncoding = "CP949")


# =============================================================================
# 결과:
#   순위 | 행정동       | 평균 조도(lux) | Z-score | 해석
#   ----|-------------|---------------|---------|----------------------
#    1  | 잠실본동      | 22.0          | +2.08   | 조도 밀도 최상위
#    2  | 방이2동       | 21.1          | +1.77   | 조도 밀도 상위
#    3  | 가락본동      | 17.6          | +0.63   | 평균 상회 (중간 수준)
#
# 인사이트:
#   - 잠실본동/방이2동: 늦은 시간까지 운영 상가 + 유동인구 많은 고밀도 복합 구역
#   - 가락본동: 주거 + 상업 혼재 (조도만으론 설명 부족 → 다변량 분석 필요)
#
#   가설 부분 반증 발견:
#   풍납1동(+1.59), 삼전동(+1.47)은 조도 높지만 핫스팟 아님
#   → 조도 외 다른 변수(POI, 도로구조) 추가 분석 정당화
# =============================================================================
