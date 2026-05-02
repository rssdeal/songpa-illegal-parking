# =============================================================================
# 02_road_features.R
# Week 4 - 도로 데이터 Feature Engineering
# Author: 이원재
# =============================================================================
# 목적:
#   국가교통DB(MOCT_LINK, MOCT_NODE)로부터 도로망 데이터를 가져와
#   3개의 파생변수(도로 밀도, 이면도로 비율, 교차로 밀도)를 정의한다.
#
# 파생변수 정의:
#   1. 도로 밀도(Road Density)        = TotalRoadLength / Area
#   2. 이면도로 비율(Back Road Ratio) = (BackRoadLength / TotalRoadLength) × 100
#   3. 교차로 밀도(Intersection Density) = NodeCount / Area
#
# 메모리 최적화 트릭:
#   전국 도로 데이터(114,450건)를 모두 읽으면 메모리 부족 발생.
#   → SQL query로 LINK_ID가 '1'로 시작하는 서울권만 필터링해서 로드.
# =============================================================================

# ---- 0. 라이브러리 ----------------------------------------------------------
library(sf)
library(dplyr)
library(ggplot2)
library(jsonlite)


# ---- 1. 한글 깨짐 방지 (Windows 환경) --------------------------------------
if (Sys.info()["sysname"] == "Windows") {
  theme_set(theme_grey(base_family = "Malgun Gothic"))
}


# ---- 2. 행정동 이름 컬럼 설정 (geojson 파일에 따라 변경 필요) --------------
target_col_name <- "adm_nm"


# ---- 3. 도로 링크 데이터 (MOCT_LINK.shp) -----------------------------------
# 메모리 최적화: 서울권역(LINK_ID가 '1'로 시작)만 SQL로 필터링
link_path <- "data/MOCT_LINK.shp"
my_road_data <- st_read(
  link_path,
  query = "SELECT * FROM MOCT_LINK WHERE LINK_ID LIKE '1%'"
) %>% st_transform(5179)


# ---- 4. 행정동 경계 데이터 --------------------------------------------------
dong_raw <- st_read("data/seoul_dong.geojson") %>%
  st_transform(5179)


# ---- 5. 분석 대상 3개 동 추출 (이름 포함 검색으로 불일치 해결) -------------
target_dongs   <- c("방이2동", "잠실본동", "가락본동")
search_pattern <- paste(target_dongs, collapse = "|")

my_towns <- dong_raw %>%
  filter(grepl(search_pattern, !!sym(target_col_name))) %>%
  mutate(area_km2 = as.numeric(st_area(.)) / 1e6)  # 면적 km²

cat(">>> 추출된 동 개수:", nrow(my_towns), "개 (3개가 정상)\n")


# ---- 6. 교차로 노드 데이터 (MOCT_NODE.shp) ---------------------------------
node_path <- "data/MOCT_NODE.shp"
node_data <- st_read(node_path) %>%
  st_transform(5179)


# ---- 7. 공간 연산 -----------------------------------------------------------
# 7-1. 동별 도로 자르기 (Clipping)
town_roads <- st_intersection(my_road_data, my_towns)

# 7-2. 동별 교차로 자르기
town_nodes <- st_intersection(node_data, my_towns)


# ---- 8. 도로 통계 계산 ------------------------------------------------------
road_stat <- town_roads %>%
  st_drop_geometry() %>%
  mutate(len_m = as.numeric(st_length(town_roads))) %>%
  group_by(!!sym(target_col_name)) %>%
  summarise(
    total_road_km = sum(len_m) / 1000,
    # 이면도로: 차로수(LANES) ≤ 2
    back_road_km  = sum(len_m[LANES <= 2], na.rm = TRUE) / 1000
  )


# ---- 9. 교차로 개수 ---------------------------------------------------------
node_stat <- town_nodes %>%
  st_drop_geometry() %>%
  count(!!sym(target_col_name), name = "node_count")


# ---- 10. 최종 데이터 합치기 + 파생변수 계산 -------------------------------
final_result <- my_towns %>%
  st_drop_geometry() %>%
  select(!!sym(target_col_name), area_km2) %>%
  left_join(road_stat, by = target_col_name) %>%
  left_join(node_stat, by = target_col_name) %>%
  mutate(
    intersection_density = node_count / area_km2,                    # 개/km²
    road_density         = total_road_km / area_km2,                 # km/km²
    back_road_ratio      = (back_road_km / total_road_km) * 100      # %
  )

print(">>> [분석 결과] ==============================")
print(final_result)


# ---- 11. 시각화 (동별 도로망) ----------------------------------------------
plot_list <- unique(my_towns[[target_col_name]])

for (dong_name in plot_list) {
  current_town <- subset(my_towns, get(target_col_name) == dong_name)
  current_roads_plot <- town_roads[grepl(dong_name, town_roads[[target_col_name]]), ]

  p <- ggplot() +
    geom_sf(data = current_town, fill = "#F0F0F0", color = "black", size = 0.8) +
    # 주요 도로 (회색)
    geom_sf(data = subset(current_roads_plot, LANES > 2),
            color = "gray60", size = 0.8, alpha = 0.7) +
    # 이면 도로 (빨간색 강조)
    geom_sf(data = subset(current_roads_plot, LANES <= 2),
            color = "#FF4500", size = 0.4) +
    ggtitle(paste(dong_name, "도로망 분석")) +
    theme_void() +
    theme(plot.title = element_text(hjust = 0.5, size = 15, face = "bold"))

  print(p)
}


# ---- 12. 결과 저장 (CSV + JSON, 프론트엔드용) ------------------------------
write.csv(final_result, "output/road_analysis_result.csv", row.names = FALSE)

json_output <- toJSON(final_result, pretty = TRUE)
write(json_output, "output/road_analysis_result.json")


# =============================================================================
# 결과 요약 (3개 핫스팟 동):
#   - 가락본동:  교차로 27.6/km², 이면도로 65.9% (가장 복잡한 골목 구조)
#   - 잠실본동:  교차로 21.1/km², 이면도로 66.1%
#   - 방이2동:   교차로 10.4/km², 이면도로 46.1% (상대적으로 단순)
# =============================================================================
