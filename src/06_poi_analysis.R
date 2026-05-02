# =============================================================================
# 06_poi_analysis.R
# Week 7 - POI(Point of Interest) 밀도 분석 + 클러스터링
# Author: 김민혁
# =============================================================================
# 목적:
#   POI(상가, 오피스텔, 식당, 카페, 병원 등 유동인구 발생 시설) 밀도와
#   불법주차 단속 건수의 상관관계를 검증.
#
# 가설:
#   POI 밀도 ↑ → 불법주차 ↑
#
# 방법론적 정직성:
#   1차: 좌표 → 행정동 직접 매핑 (면적 정확) ✅ 채택
#   2차: 100m 격자 → 행정동 집계 (시각적 깔끔하지만 면적 오차)
#   → 두 방법 모두 시도 후 비교 검증
#
# 주의: SHP 파일은 용량 이슈로 GitHub에 미포함.
#       data/README.md에서 다운로드 경로 확인.
# =============================================================================

# ---- 0. 라이브러리 ----------------------------------------------------------
library(sf)
library(dplyr)
library(ggplot2)


# ---- 1. 데이터 불러오기 -----------------------------------------------------
shop <- st_read("data/sopsrt_oftl_seoul.shp")  # 서울시 상가/오피스텔 POI
dong <- st_read("data/seoul_dong.geojson") %>%
  st_transform(5181)


# ---- 2. 송파구 필터링 -------------------------------------------------------
poi_songpa <- shop %>%
  filter(ctpr_nm == "서울특별시", sgg_nm == "송파구") %>%
  st_transform(5181)

songpa_dong <- dong %>%
  filter(sggnm == "송파구")

songpa_boundary <- songpa_dong %>%
  summarise(gu = "송파구")


# ---- 3. 100m 격자 생성 ------------------------------------------------------
grid_100 <- st_make_grid(
  songpa_boundary,
  cellsize = 100,
  square   = TRUE
) %>%
  st_as_sf() %>%
  st_intersection(songpa_boundary) %>%
  mutate(grid_id = dplyr::row_number())


# ---- 4. 격자별 POI 개수 집계 ------------------------------------------------
poi_joined <- st_join(poi_songpa, grid_100, join = st_within)

poi_count_by_grid <- poi_joined %>%
  st_drop_geometry() %>%
  group_by(grid_id) %>%
  summarise(poi_count = n())

grid_100 <- left_join(grid_100, poi_count_by_grid, by = "grid_id")
grid_100$poi_count[is.na(grid_100$poi_count)] <- 0


# ---- 5. 격자별 POI 밀도 -----------------------------------------------------
grid_100$area_m2     <- as.numeric(st_area(grid_100))
grid_100$poi_density <- grid_100$poi_count / grid_100$area_m2 * 1e6  # 개/km²


# ---- 6. 단속 데이터 불러오기 + sf 변환 -------------------------------------
songpa_df <- read.csv("data/songpa_filtered.csv", fileEncoding = "CP949")

songpa_df <- songpa_df %>%
  mutate(
    경도 = as.numeric(경도),
    위도 = as.numeric(위도)
  ) %>%
  filter(!is.na(경도), !is.na(위도))

songpa_sf <- st_as_sf(songpa_df, coords = c("경도", "위도"), crs = 4326) %>%
  st_transform(5181)


# ---- 7. 격자별 단속 건수 ---------------------------------------------------
illegal_joined <- st_join(songpa_sf, grid_100, join = st_within)

illegal_by_grid <- illegal_joined %>%
  st_drop_geometry() %>%
  group_by(grid_id) %>%
  summarise(illegal_count = n())

grid_100 <- left_join(grid_100, illegal_by_grid, by = "grid_id")
grid_100$illegal_count[is.na(grid_100$illegal_count)] <- 0


# ---- 8. 격자 단위 시각화 ---------------------------------------------------
# 8-1. POI 밀도 히트맵
ggplot() +
  geom_sf(data = grid_100, aes(fill = poi_density), color = NA) +
  geom_sf(data = songpa_boundary, fill = NA, color = "white", linewidth = 0.3) +
  scale_fill_viridis_c(option = "plasma") +
  theme_minimal() +
  labs(title = "송파구 POI 밀도 (100m 격자)", fill = "POI 밀도\n(개/km²)")

# 8-2. 단속 건수 히트맵
ggplot() +
  geom_sf(data = grid_100, aes(fill = illegal_count), color = NA) +
  geom_sf(data = songpa_boundary, fill = NA, color = "black", linewidth = 0.2) +
  scale_fill_viridis_c() +
  theme_minimal() +
  labs(title = "송파구 불법주정차 단속건수 (100m 격자)", fill = "단속건수")

# 8-3. 로그-로그 산점도 (POI 밀도 vs 단속 건수)
ggplot(grid_100, aes(x = poi_density, y = illegal_count)) +
  geom_point(alpha = 0.3) +
  scale_x_log10() +
  scale_y_log10() +
  theme_minimal() +
  labs(
    x     = "POI 밀도 (log scale)",
    y     = "불법주정차 단속건수 (log scale)",
    title = "목적지 밀도 vs 불법주정차 단속건수 (로그 변환)"
  )


# ---- 9. 행정동 단위 집계 (직접 매핑 방식 - 최종 채택) ----------------------
# 동별 단속건수
dong_illegal <- st_join(songpa_sf, songpa_dong, join = st_within) %>%
  st_drop_geometry() %>%
  filter(!is.na(adm_nm)) %>%
  group_by(adm_nm) %>%
  summarise(dong_illegal_count = n()) %>%
  arrange(desc(dong_illegal_count))

# 동별 POI 개수
dong_poi <- st_join(poi_songpa, songpa_dong, join = st_within) %>%
  st_drop_geometry() %>%
  filter(!is.na(adm_nm)) %>%
  group_by(adm_nm) %>%
  summarise(dong_poi_count = n())

# 동별 면적
songpa_dong$dong_area_m2 <- as.numeric(st_area(songpa_dong))
dong_area <- songpa_dong %>%
  st_drop_geometry() %>%
  select(adm_nm, dong_area_m2)

# 통합 요약
dong_summary <- dong_area %>%
  left_join(dong_poi, by = "adm_nm") %>%
  left_join(dong_illegal, by = "adm_nm")

dong_summary$dong_poi_count[is.na(dong_summary$dong_poi_count)]         <- 0
dong_summary$dong_illegal_count[is.na(dong_summary$dong_illegal_count)] <- 0


# ---- 10. POI 밀도 + Z-score 계산 -------------------------------------------
dong_summary <- dong_summary %>%
  mutate(
    dong_poi_density     = dong_poi_count / dong_area_m2 * 1e6,
    dong_poi_density_z   = as.numeric(scale(dong_poi_density)),
    dong_illegal_count_z = as.numeric(scale(dong_illegal_count))
  )


# ---- 11. Z-score 시각화 -----------------------------------------------------
songpa_dong_merged <- songpa_dong %>%
  left_join(dong_summary, by = "adm_nm")

ggplot() +
  geom_sf(data = songpa_dong_merged,
          aes(fill = dong_poi_density_z),
          color = "white", linewidth = 0.3) +
  scale_fill_gradient2(
    low = "blue", mid = "white", high = "red", midpoint = 0,
    name = "POI 밀도\nz-score"
  ) +
  theme_minimal() +
  labs(
    title    = "송파구 행정동별 POI 밀도 z-score",
    subtitle = "평균 대비 상대적 고밀도(빨강) / 저밀도(파랑)"
  )


# ---- 12. K-means 클러스터링 (k=4) ------------------------------------------
cluster_data <- dong_summary %>%
  select(dong_poi_density_z, dong_illegal_count_z) %>%
  as.matrix()

set.seed(123)  # 재현성 확보
k <- 4

km_res <- kmeans(
  x       = cluster_data,
  centers = k,
  nstart  = 20  # 여러 초기값 시도 후 best 선택
)

dong_summary$cluster <- km_res$cluster

cluster_profile <- dong_summary %>%
  group_by(cluster) %>%
  summarise(
    mean_poi_z     = mean(dong_poi_density_z),
    mean_illegal_z = mean(dong_illegal_count_z),
    n_dong         = n()
  )

print(cluster_profile)


# ---- 13. 클러스터링 시각화 -------------------------------------------------
songpa_dong_cluster <- songpa_dong %>%
  left_join(dong_summary, by = "adm_nm")

ggplot() +
  geom_sf(data = songpa_dong_cluster,
          aes(fill = factor(cluster)),
          color = "white", linewidth = 0.3) +
  scale_fill_brewer(palette = "Set2", name = "클러스터") +
  theme_minimal() +
  labs(
    title    = "송파구 행정동 클러스터링 결과",
    subtitle = "POI 밀도 z-score & 단속건수 z-score 기반 k-means(k=4)"
  )


# ---- 14. CSV 저장 -----------------------------------------------------------
write.csv(
  dong_summary,
  "output/songpa_dong_summary.csv",
  row.names    = FALSE,
  fileEncoding = "CP949"
)


# =============================================================================
# 결과:
#   POI 밀도 ↑ → 단속 ↑ 가설, 클러스터 단위에서 명확히 검증.
#   Cluster 4 (POI Z=+1.69, 단속 Z=+2.12, n=4)
#     → 핫스팟 3곳(잠실본동/방이2동/가락본동)이 여기에 속함.
# =============================================================================
