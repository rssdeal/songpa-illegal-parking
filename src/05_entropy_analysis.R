# =============================================================================
# 05_entropy_analysis.R
# Week 6 - 토지용도 엔트로피 분석 (수평 + 수직 2축)
# Author: 황재준
# =============================================================================
# 목적:
#   토지 혼합도(엔트로피)와 불법주차의 관계를 검증.
#
# 차별화 포인트:
#   기존 연구는 동 단위 수평 엔트로피만 측정.
#   본 프로젝트는 건물 내부 층별 용도 변화를 측정하는
#   '수직 엔트로피'를 면적 가중평균으로 추가 정의.
#
# 수식:
#   H = -∑(P_j × log(P_j))
#   여기서 P_j는 용도 j의 면적 비율
#
# 가설 반증 (학술적 정직성):
#   엔트로피 가설이 핫스팟 3곳 중 가락본동과 일치하지 않음.
#   → 단일 지표 한계 인정 → 다변량 분석(POI/도로/조도)로 확장.
# =============================================================================

# ---- 0. 라이브러리 ----------------------------------------------------------
if (!requireNamespace("stringr", quietly = TRUE)) install.packages("stringr")
library(stringr)


# ---- 1. 건축물대장 데이터 로드 (UTF-8-BOM 인코딩) --------------------------
file_path <- "data/songpa_building.csv"
df_raw <- read.csv(file_path, fileEncoding = "UTF-8-BOM", stringsAsFactors = FALSE)


# ---- 2. 컬럼 자동 탐색 (데이터셋마다 컬럼명 미세하게 다른 문제 회피) -----
addr_col <- "도로명대지위치"

use_candidates <- names(df_raw)[grepl("주용|용도", names(df_raw))]
if (length(use_candidates) == 0) stop("주용도 컬럼을 찾을 수 없습니다.")
use_col <- use_candidates[1]

area_candidates <- names(df_raw)[grepl("면적|㎡|m\\^2|m2|m²", names(df_raw))]
if (length(area_candidates) == 0) stop("면적 컬럼을 찾을 수 없습니다.")
area_col <- area_candidates[1]

floor_candidates <- names(df_raw)[grepl("층|floor", names(df_raw))]
floor_col <- if (length(floor_candidates) > 0) floor_candidates[1] else NA


df <- df_raw


# ---- 3. 행정동 추출 (정규식) ------------------------------------------------
# "송파구" 키워드 후 [가-힣]+동 패턴 매칭
addr <- as.character(df[[addr_col]])
addr[is.na(addr)] <- ""

after_songpa <- str_replace(addr, ".*송파구", "")
dong <- str_extract(after_songpa, "[가-힣]+동")

# fallback: 마지막 동 후보
dong_any_list <- str_extract_all(addr, "[가-힣]+동")
dong_any <- sapply(dong_any_list, function(x) if (length(x) == 0) NA_character_ else tail(x, 1))
dong <- ifelse(!is.na(dong) & dong != "", dong, dong_any)
dong <- str_trim(gsub("\\s+", "", dong))
dong[dong == ""] <- NA_character_
df$dong <- dong


# ---- 4. 형 변환 + 결측 제거 ------------------------------------------------
df[[area_col]] <- as.numeric(gsub(",", "", as.character(df[[area_col]])))
df[[use_col]]  <- as.character(df[[use_col]])
if (!is.na(floor_col)) df[[floor_col]] <- as.character(df[[floor_col]])

df <- df[!is.na(df$dong) & df$dong != "", , drop = FALSE]
df <- df[!is.na(df[[use_col]]) & df[[use_col]] != "", , drop = FALSE]
df <- df[!is.na(df[[area_col]]), , drop = FALSE]


# ---- 5. 엔트로피 함수 정의 --------------------------------------------------
entropy <- function(p) {
  p <- p[p > 0]
  if (length(p) == 0) return(0)
  -sum(p * log(p))
}


# ---- 6. 수평 엔트로피 (행정동 단위) ----------------------------------------
h_list <- by(df, df$dong, function(sub) {
  t <- tapply(sub[[area_col]], sub[[use_col]], sum, na.rm = TRUE)
  if (sum(t, na.rm = TRUE) <= 0) return(0)
  p <- t / sum(t, na.rm = TRUE)
  entropy(p)
})

h_df <- data.frame(
  dong_name    = names(h_list),
  H_horizontal = as.numeric(h_list),
  stringsAsFactors = FALSE,
  row.names = NULL
)


# ---- 7. 수직 엔트로피 (건물 단위 → 행정동 면적 가중평균) ------------------
# 면적 가중평균을 쓰는 이유:
#   단순 평균은 작은 부속건물도 큰 건물과 동등 취급해 왜곡 발생.
#   면적 가중은 건물의 실제 영향력을 반영.
df$building_addr <- as.character(df[[addr_col]])

b_list <- by(df, df$building_addr, function(sub) {
  t <- tapply(sub[[area_col]], sub[[use_col]], sum, na.rm = TRUE)
  tot_area <- sum(sub[[area_col]], na.rm = TRUE)
  if (tot_area <= 0) {
    return(c(H_building = 0, total_area = 0,
             dong = ifelse(length(unique(sub$dong)) > 0, unique(sub$dong)[1], NA)))
  }
  p <- t / sum(t, na.rm = TRUE)
  c(H_building = entropy(p),
    total_area = tot_area,
    dong       = unique(sub$dong)[1])
})

b_mat <- do.call(rbind, b_list)
b_df  <- data.frame(
  building_addr = rownames(b_mat),
  H_building    = as.numeric(b_mat[, "H_building"]),
  total_area    = as.numeric(b_mat[, "total_area"]),
  dong          = as.character(b_mat[, "dong"]),
  stringsAsFactors = FALSE
)
rownames(b_df) <- NULL

# 행정동 단위로 집계: 면적 가중평균
v_agg <- by(b_df, b_df$dong, function(sub) {
  if (nrow(sub) == 0) return(NA)
  sum(sub$H_building * sub$total_area, na.rm = TRUE) / sum(sub$total_area, na.rm = TRUE)
})

v_df <- data.frame(
  dong_name  = names(v_agg),
  H_vertical = as.numeric(v_agg),
  stringsAsFactors = FALSE,
  row.names = NULL
)


# ---- 8. 결과 병합 + Z-score 계산 -------------------------------------------
res <- merge(h_df, v_df, by = "dong_name", all = TRUE)
res$H_horizontal[is.na(res$H_horizontal)] <- 0
res$H_vertical[is.na(res$H_vertical)]     <- 0

res$Z_H_horizontal <- (res$H_horizontal - mean(res$H_horizontal, na.rm = TRUE)) /
                     sd(res$H_horizontal, na.rm = TRUE)
res$Z_H_vertical   <- (res$H_vertical - mean(res$H_vertical, na.rm = TRUE)) /
                     sd(res$H_vertical, na.rm = TRUE)


# ---- 9. 결과 저장 -----------------------------------------------------------
write.csv(res, "output/songpa_entropy_by_dong.csv", row.names = FALSE)
print(res)


# =============================================================================
# 4분면 분류 결과:
#   고수평 + 고수직 → 문정동, 방이동, 석촌동 (용도 혼합 최상)
#   고수평 + 저수직 → 강동, 마천동, 삼전동, 송파동, 오금동
#   저수평 + 고수직 → 신천동, 잠실동, 장지동
#   저수평 + 저수직 → 가락동, 거여동, 탄천동, 풍납동 (혼합도 최하)
#
# 핫스팟 일치 여부:
#   - 잠실본동(신천/잠실 = 저수평+고수직) ⚠️ 부분 일치
#   - 방이2동(방이동 = 고수평+고수직)     ✅ 일치
#   - 가락본동(가락동 = 저수평+저수직)    ❌ 완전 불일치
#
# 결론:
#   엔트로피는 '구조적 가능성'을 보여줄 뿐, 실제 활동/방문을 직접 설명 못 함.
#   → 다음 단계: POI 밀도 + 도로망 + 야간조도로 다변량 분석 확장
#
# 부가 검증:
#   주차장 확보율 138.9% (송파구) → "물리적 부족" 가설 기각
# =============================================================================
