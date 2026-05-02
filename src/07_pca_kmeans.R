# =============================================================================
# 07_pca_kmeans.R
# Week 8 - 5대 환경요인 통합 클러스터링 (PCA + K-means)
# Author: 이원재
# =============================================================================
# 목적:
#   이전 주차들의 결과물을 통합해 송파구 27개 행정동의 공간 정체성을 도출.
#
# 입력 변수 (5개 + 종속변수 1개, 모두 Z-score 정규화 완료):
#   - dong_poi_density_z       : POI 밀도 (Week 7)
#   - Z_Road_Density           : 도로 밀도 (Week 4)
#   - Z_Back_Road_Ratio        : 이면도로 비율 (Week 4)
#   - Z_Intersection_Density   : 교차로 밀도 (Week 4)
#   - light_z_score            : 야간조도 (Week 5)
#   - dong_illegal_count_z     : 불법주차 단속 건수 (종속변수)
#
# 분석 기법:
#   1. PCA로 5차원 → 2차원 축약
#   2. K-means로 4개 클러스터 분류
#   3. 각 클러스터의 정체성을 boxplot으로 비교
# =============================================================================

# ---- 0. 라이브러리 ----------------------------------------------------------
library(dplyr)
library(ggplot2)


# ---- 1. 통합 데이터 불러오기 -----------------------------------------------
# 모든 주차 결과를 행정동 단위로 통합한 결과
df <- read.csv("output/Songpa_Full_Clustering_Result.csv")


# ---- 2. PCA용 변수 선택 ----------------------------------------------------
features <- df %>%
  select(
    dong_poi_density_z,
    Z_Road_Density,
    Z_Back_Road_Ratio,
    Z_Intersection_Density,
    light_z_score
  )


# ---- 3. PCA 수행 -----------------------------------------------------------
pca_res <- prcomp(features, center = FALSE, scale. = FALSE)
# (이미 Z-score 정규화 완료이므로 center/scale 불필요)

summary(pca_res)
print(pca_res$rotation)  # 각 변수의 PC 기여도 (loadings)


# ---- 4. PCA 결과를 dong_summary에 결합 -------------------------------------
df$PC1 <- pca_res$x[, 1]
df$PC2 <- pca_res$x[, 2]


# ---- 5. K-means 클러스터링 (k=4) -------------------------------------------
set.seed(123)
km_res <- kmeans(
  x       = features,
  centers = 4,
  nstart  = 20
)

df$Cluster <- km_res$cluster


# ---- 6. PCA + K-means 시각화 -----------------------------------------------
ggplot(df, aes(x = PC1, y = PC2, color = factor(Cluster), label = dong_name)) +
  geom_point(size = 4, alpha = 0.85) +
  geom_text(vjust = -1, size = 3) +
  stat_ellipse(aes(group = factor(Cluster)), level = 0.7, linetype = "dashed") +
  scale_color_brewer(palette = "Set1", name = "Cluster") +
  labs(
    title    = "송파구 5대 환경요인 클러스터링",
    subtitle = "POI · 도로 · 이면도로 · 교차로 · 조도 (PCA + K-means)",
    x        = "PC1 (종합 복잡도, 상권/교통 중심성)",
    y        = "PC2 (공간 구조: 이면도로 vs 계획도시)"
  ) +
  theme_minimal(base_size = 14)


# ---- 7. 클러스터별 환경 변수 boxplot 비교 ---------------------------------
df_long <- df %>%
  select(Cluster,
         dong_illegal_count_z,
         dong_poi_density_z,
         light_z_score,
         Z_Back_Road_Ratio,
         Z_Intersection_Density,
         Z_Road_Density) %>%
  tidyr::pivot_longer(
    cols      = -Cluster,
    names_to  = "variable",
    values_to = "value"
  )

ggplot(df_long, aes(x = variable, y = value, fill = factor(Cluster))) +
  geom_boxplot(alpha = 0.7) +
  geom_hline(yintercept = 0, linetype = "dashed", color = "gray40") +
  scale_fill_brewer(palette = "Set1", name = "클러스터") +
  labs(
    title    = "클러스터별 환경 변수 특성 비교 (Z-Score)",
    subtitle = "0보다 높으면 송파구 평균 이상, 낮으면 평균 이하",
    x        = "환경 변수",
    y        = "표준화 점수 (Z-Score)"
  ) +
  theme_minimal(base_size = 13) +
  theme(axis.text.x = element_text(angle = 30, hjust = 1))


# ---- 8. 결과 저장 -----------------------------------------------------------
write.csv(df, "output/Songpa_Full_Clustering_Result.csv", row.names = FALSE)


# =============================================================================
# PCA 결과 해석 (단순 차원축소를 넘어 비즈니스 의미 부여):
#   PC1 = 도시 복잡도 / 상권 중심성
#     양: 잠실본동, 송파1동, 문정1동 (POI↑, 도로↑, 교차로↑, 조도↑)
#     음: 잠실2/3/4/7동, 오륜동 (대단지 아파트 + 녹지)
#
#   PC2 = 공간 구조적 특성 (이면도로 vs 계획도시)
#     양: 장지동, 위례동, 오륜동 (계획도로, 열린 형태)
#     음: 풍납1·2동, 마천동, 거여동 (이면도로, 닫힌 형태)
#
# 4개 클러스터:
#   🔴 Cluster 1 = 상권 중심 불법주차 Hotspot ⭐
#                  (불법주차↑↑, POI↑↑, 조도↑↑, 이면도로 비율 낮음)
#                  → 핫스팟 3곳(잠실본동/방이2동/가락본동)이 모두 여기 속함
#   🟣 Cluster 4 = 오밀조밀 주거 밀집 (교차로↑↑, 단속 평균)
#   🟢 Cluster 2 = 도로망 발달 (도로↑, 이면↑, 단속↓)
#   🔵 Cluster 3 = 대단지 아파트 Safe Zone (모두 평균 이하)
#
# 결정적 발견:
#   4주차 KDE로 도출한 핫스팟 3개가 5개 환경요인 통합 분석에서도
#   동일한 클러스터로 묶임 → 핫스팟이 우연이 아닌 구조적 특성의 결과임을 증명.
# =============================================================================
