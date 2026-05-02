# =============================================================================
# 01_kde_hotspot.R
# Week 4 - 송파구 불법주정차 KDE(Kernel Density Estimation) 핫스팟 도출
# Author: 이원재
# =============================================================================
# 목적:
#   서울시 불법주정차 단속 데이터를 송파구로 필터링한 뒤,
#   Kernel Density Estimation으로 핫스팟을 도출한다.
#
# 트러블슈팅:
#   - 주소 문자열(char) 기반 필터링은 "올림픽로"처럼 여러 구에 걸친 도로명에서 실패.
#   - "올림픽로 88"처럼 구 정보 누락된 행 다수 발생.
#   - → 위/경도 좌표 기반 공간 필터링(st_intersection)으로 전환.
# =============================================================================

# ---- 0. 라이브러리 ----------------------------------------------------------
library(spatstat)
library(sf)
library(dplyr)
library(stars)
library(ggplot2)
library(viridis)

# ---- 1. 데이터 불러오기 -----------------------------------------------------
# pts: 송파구 불법주차 단속 포인트 (위경도)
# songpa_poly: 송파구 행정구역 폴리곤
# dong: 서울시 행정동 경계 (송파구 행정동만 추출 시 사용)
# (실제 파일 경로는 환경에 맞게 수정)
# pts <- st_read("data/songpa_filtered.geojson")
# songpa_poly <- st_read("data/songpa_boundary.geojson")
dong <- st_read("data/seoul_dong.geojson", quiet = TRUE)


# ---- 2. 좌표계 통일 (EPSG:5179, Korea Central Belt 2010) -------------------
pts_proj         <- st_transform(pts, 5179)
songpa_poly_proj <- st_transform(songpa_poly, 5179)


# ---- 3. spatstat 윈도우 + 포인트 패턴 생성 ---------------------------------
coords <- st_coordinates(pts_proj)
win    <- as.owin(songpa_poly_proj)
p      <- ppp(x = coords[, 1], y = coords[, 2], window = win)


# ---- 4. Kernel Density Estimation ------------------------------------------
# sigma: bandwidth (100~300m 범위 실험 후 200m 채택)
# eps: 출력 해상도 (작을수록 선명)
# edge: 경계 보정
kde <- density.ppp(
  p,
  sigma = 200,
  eps   = 20,
  edge  = TRUE
)


# ---- 5. stars → data.frame 변환 (ggplot 호환) ------------------------------
kde_stars <- st_as_stars(kde)
kde_df    <- as.data.frame(kde_stars, xy = TRUE)
colnames(kde_df) <- c("x", "y", "density")


# ---- 6. 시각화: KDE 핫스팟 맵 ----------------------------------------------
ggplot() +
  geom_raster(data = kde_df, aes(x = x, y = y, fill = density), alpha = 0.85) +
  scale_fill_viridis(option = "inferno", direction = 1) +
  geom_sf(data = songpa_poly_proj, fill = NA, color = "white", size = 0.5) +
  coord_sf() +
  labs(
    title = "송파구 불법주정차 커널밀도 핫스팟",
    fill  = "밀도",
    x     = "경도 (EPSG:5179)",
    y     = "위도 (EPSG:5179)"
  ) +
  theme_minimal(base_size = 14)


# ---- 7. 행정동 라벨 오버레이 ------------------------------------------------
songpa_dong <- dong %>%
  filter(grepl("송파구", SIG_KOR_NM))

songpa_dong_centroids <- songpa_dong %>%
  st_transform(5179) %>%
  mutate(centroid = st_centroid(geometry)) %>%
  mutate(
    cx        = st_coordinates(centroid)[, 1],
    cy        = st_coordinates(centroid)[, 2],
    dong_name = SUBD_NAME  # 컬럼명은 파일에 따라 변경 필요
  )

ggplot() +
  geom_raster(data = kde_df, aes(x = x, y = y, fill = density), alpha = 0.9) +
  scale_fill_viridis(option = "inferno") +
  geom_sf(data = st_transform(songpa_dong, 5179),
          fill = NA, color = "white", size = 0.3) +
  geom_text(
    data = songpa_dong_centroids,
    aes(x = cx, y = cy, label = dong_name),
    size = 3, color = "white", fontface = "bold"
  ) +
  labs(
    title = "송파구 불법주정차 KDE + 행정동 라벨",
    fill  = "밀도"
  ) +
  theme_minimal(base_size = 14)


# =============================================================================
# 결과:
#   상위 3개 핫스팟 행정동 = 방이2동, 잠실본동, 가락본동
#   → 이후 주차의 모든 분석은 이 3개 동을 중심으로 진행
# =============================================================================
