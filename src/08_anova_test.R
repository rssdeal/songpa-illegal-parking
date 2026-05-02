# =============================================================================
# 08_anova_test.R
# Week 8 - One-way ANOVA 가설검정 + 솔루션 효과 시뮬레이션
# Author: 강민준 / 이원재
# =============================================================================
# 목적:
#   K-means가 4개로 분류한 클러스터 분류가 통계적으로 의미있는지 ANOVA로 검증.
#   추가로 솔루션 도입 시 효과 시뮬레이션 시각화.
#
# 가설:
#   H₀: 클러스터별 불법주차 건수 평균에 차이가 없다
#   H₁: 적어도 한 클러스터의 평균은 다르다
# =============================================================================

# ---- 0. 라이브러리 ----------------------------------------------------------
if (!require("ggplot2")) install.packages("ggplot2")
if (!require("dplyr"))   install.packages("dplyr")
if (!require("tidyr"))   install.packages("tidyr")

library(ggplot2)
library(dplyr)
library(tidyr)


# ===== Part 1. ANOVA 가설검정 ================================================

# ---- 1. 데이터 로드 ---------------------------------------------------------
df <- read.csv("output/Songpa_Full_Clustering_Result.csv")
df$Cluster <- as.factor(df$Cluster)


# ---- 2. ANOVA 모델 적합 -----------------------------------------------------
anova_model   <- aov(dong_illegal_count ~ Cluster, data = df)
anova_summary <- summary(anova_model)


# ---- 3. 통계량 추출 ---------------------------------------------------------
f_stat <- anova_summary[[1]][["F value"]][1]
df1    <- anova_summary[[1]][["Df"]][1]      # 집단 간 자유도
df2    <- anova_summary[[1]][["Df"]][2]      # 집단 내 자유도

alpha  <- 0.05
f_crit <- qf(1 - alpha, df1, df2)            # 임계값 (95% 지점)
p_val  <- anova_summary[[1]][["Pr(>F)"]][1]


# ---- 4. 결과 리포트 출력 ---------------------------------------------------
cat("\n================ [분석 결과 리포트] ================\n")
cat("1. 가설 검정 유형 : 일원분산분석 (One-way ANOVA)\n")
cat("2. 자유도(df)     : 집단 간 =", df1, ", 집단 내 =", df2, "\n")
cat("----------------------------------------------------\n")
cat("[Step 2] 임계값 (기준선)         :", round(f_crit, 4), "\n")
cat("[Step 3] 검정통계량 (실제 관측값) :", round(f_stat, 4), "\n")
cat("         (유의확률 P-value       :", format.pval(p_val, digits = 5), ")\n")
cat("----------------------------------------------------\n")
cat("[Step 4] 최종 결론:\n")

if (f_stat > f_crit) {
  cat("  >> 귀무가설 기각 (Reject H0)\n")
  cat("  >> 결론: 공간 유형(Cluster)에 따라 불법주정차 건수에 '유의미한 차이'가 있습니다.\n")
} else {
  cat("  >> 귀무가설 채택 (Fail to reject H0)\n")
  cat("  >> 결론: 통계적으로 유의미한 차이가 없습니다.\n")
}
cat("====================================================\n")


# ---- 5. F-분포 시각화 -------------------------------------------------------
x_max  <- max(f_crit, f_stat) + 5
x_vals <- seq(0, x_max, length.out = 1000)
y_vals <- df(x_vals, df1, df2)

plot_data <- data.frame(x = x_vals, y = y_vals)
y_peak    <- max(y_vals)

g <- ggplot(plot_data, aes(x = x, y = y)) +
  geom_line(size = 1, color = "#333333") +
  # 기각역 영역
  geom_area(data = subset(plot_data, x >= f_crit),
            aes(y = y), fill = "#FF6B6B", alpha = 0.6) +
  # 임계값 (파란 점선)
  geom_vline(xintercept = f_crit, linetype = "dashed", color = "blue", size = 1) +
  # 검정통계량 (빨간 실선)
  geom_vline(xintercept = f_stat, linetype = "solid", color = "red", size = 1.2) +
  # 라벨
  annotate("text", x = f_crit, y = y_peak * 0.9,
           label = paste("임계값 (기준)\n", round(f_crit, 2)),
           color = "blue", vjust = 0, hjust = -0.1, fontface = "bold", size = 4) +
  annotate("segment", x = f_stat, xend = f_stat,
           y = y_peak * 0.5, yend = y_peak * 0.65,
           color = "red", arrow = arrow(length = unit(0.2, "cm"))) +
  annotate("text", x = f_stat, y = y_peak * 0.7,
           label = paste("검정통계량 (결과)\n", round(f_stat, 2)),
           color = "red", vjust = 0, hjust = 0.5, fontface = "bold", size = 5) +
  annotate("text", x = f_crit + 1, y = y_peak * 0.1,
           label = "기각역\n(차이가 유의미한 구간)",
           color = "#D32F2F", hjust = 0, fontface = "bold") +
  labs(
    title    = "공간 특성별 불법주정차 차이 검정 (ANOVA)",
    subtitle = paste("검정 결과: P-value <", format.pval(p_val, digits = 3),
                     " (매우 유의함)"),
    x        = "F-값 (분산비)",
    y        = "확률밀도"
  ) +
  theme_minimal(base_family = "sans") +
  theme(
    plot.title    = element_text(face = "bold", size = 18, hjust = 0.5),
    plot.subtitle = element_text(size = 13, hjust = 0.5, color = "#555555"),
    axis.text     = element_text(size = 11),
    axis.title    = element_text(size = 12, face = "bold"),
    panel.grid.minor = element_blank()
  )

print(g)


# ===== Part 2. 솔루션 효과 시뮬레이션 (Realistic Target) ====================

# ---- 6. 시뮬레이션 데이터 생성 ---------------------------------------------
real_illegal_count <- 7621  # Cluster 1의 실제 불법주차 건수

simulation_data <- data.frame(
  Metric = c("1. 연간 불법주차 (건)", "2. 주차 탐색 시간 (분)", "3. 주차면 회전율 (회)"),

  # AS-IS (현재 상태)
  AS_IS = c(real_illegal_count, 20, 2.5),

  # TO-BE (현실적 목표치 반영)
  # 근거:
  #   - 불법주차: 41% 감소 (서울시 공유주차 실증사업)
  #   - 탐색시간: 50% 단축 (국토부 IoT 센서 도입)
  #   - 회전율:   20% 증가 (KOTI 한국교통연구원)
  TO_BE = c(round(real_illegal_count * (1 - 0.41), 0),
            10,
            3.0),

  Change = c("-41%", "-10분", "+20%")
)


# ---- 7. wide → long 변환 ---------------------------------------------------
plot_data_sim <- simulation_data %>%
  pivot_longer(cols = c("AS_IS", "TO_BE"),
               names_to = "State", values_to = "Value") %>%
  mutate(State = factor(State, levels = c("AS_IS", "TO_BE")))


# ---- 8. AS-IS / TO-BE 비교 시각화 ------------------------------------------
p_sim <- ggplot(plot_data_sim, aes(x = State, y = Value, fill = State)) +
  geom_bar(stat = "identity", width = 0.6, alpha = 0.9) +

  # 절대값 (막대 위)
  geom_text(aes(label = format(Value, big.mark = ",")),
            vjust = -0.5, size = 5, fontface = "bold") +

  # 변화율 (막대 안, TO-BE만)
  geom_text(data = subset(plot_data_sim, State == "TO_BE"),
            aes(label = simulation_data$Change, y = Value * 0.5),
            color = "white", size = 4.5, fontface = "bold") +

  facet_wrap(~Metric, scales = "free_y") +
  scale_fill_manual(values = c("AS_IS" = "gray70", "TO_BE" = "#4E84C4")) +

  labs(
    title    = "스마트 솔루션 도입 기대효과 (Realistic Target)",
    subtitle = "국내 스마트시티 실증 사업 결과를 반영한 현실적 목표치",
    x = "", y = ""
  ) +
  theme_minimal(base_size = 15) +
  theme(
    legend.position = "none",
    strip.text      = element_text(size = 13, face = "bold"),
    plot.title      = element_text(hjust = 0.5, face = "bold"),
    plot.subtitle   = element_text(hjust = 0.5, color = "gray50"),
    axis.text.y     = element_blank(),
    panel.grid      = element_blank()
  )

print(p_sim)


# =============================================================================
# 최종 결과:
#
#   ANOVA 검정:
#     F_critical (α=0.05) = 3.028
#     F_statistic         = 5.9268
#     p-value             = 0.0037756
#     → F_stat > F_crit, p < 0.05 → H₀ 기각
#     → 클러스터(공간 유형)별 불법주차 건수에 유의미한 차이 있음
#
#   시뮬레이션 (Cluster 1 타겟):
#     - 연간 불법주차:  7,621건 → 4,496건 (-41%)
#     - 주차 탐색 시간: 20분    → 10분    (-50%)
#     - 주차면 회전율:  2.5회   → 3.0회   (+20%)
#
# 정책 이전 가능성(Policy Transferability) 검토:
#   인용 사례(부천시/은평구/서울시)가 모두 송파구 Cluster 1과 같은
#   '상업·주거 복합형 도시 구조'에서 검증된 결과 → 유사 효과 기대 가능
#   단, 동일 효과 보장은 아니며 사전 시범사업(pilot) 필요.
# =============================================================================
