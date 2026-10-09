library(dplyr)

# 1) 从 mydata_answer_firstHumanAns 里取出 questionURL 和 quality，用于 merge
#    （只保留 merge 需要的两列，避免同名列冲突）
first_hum_quality <- mydata_answer_firstHumanAns %>%
  dplyr::select(questionURL, Y = quality)

# 2) 基于 mydata_AI 构造新的 df
df <- mydata_AI %>%
  mutate(
    S = as.integer(answer_que >= 1),   # firstanswerabsence indicator: answer_que == 1
    D = AI,                            # 原本的 AI 改名为 D
    Q = qualityAI                     # qualityAI 改名为 Q
  ) %>%
  left_join(first_hum_quality, by = "questionURL")  # 把 human 1 quality merge 过来，命名为 Y
  
  
models <- list()
models[["DV: # human answers"]] <- felm(log_answer_que_within7day ~ AI
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: # human answers "]] <- felm(log_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: human 1 quality"]] <- felm (quality ~ AI
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns)
models[["DV: human 1 quality "]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))


# ======================================================
# Lee Bounds for a binary treatment with sample selection
# ======================================================

# Function to compute Lee bounds for a binary treatment T
# Data must contain:
#   Y  : outcome (NA if not selected)
#   S  : selection indicator (1 = observed, 0 = missing)
#   T  : binary treatment (0/1)
# Assumes monotonicity: S(1) >= S(0) (treatment increases selection)
lee_bounds_binary <- function(data) {
  # data 必须包含列：Y（可能有 NA）、S（原始选择指示）、T（二元处理，0/1）
  # 将“完整观测”定义为 S==1 且 Y 非缺失
  data$S_complete <- as.integer(data$S == 1 & !is.na(data$Y))
  
  # 计算原始完整观测概率
  p1_orig <- mean(data$S_complete[data$T == 1], na.rm = TRUE)
  p0_orig <- mean(data$S_complete[data$T == 0], na.rm = TRUE)
  
  # 检查是否满足单调性：p1 >= p0
  if (is.na(p1_orig) || is.na(p0_orig) || p1_orig == 0 || p0_orig == 0) {
    warning("某组中没有完整观测，无法计算 Lee bounds。")
    return(c(lower = NA, upper = NA))
  }
  
  swapped <- FALSE
  if (p1_orig < p0_orig) {
    # 不满足单调性，交换处理组
    swapped <- TRUE
    data$T_swap <- 1 - data$T
    p1 <- mean(data$S_complete[data$T_swap == 1], na.rm = TRUE)
    p0 <- mean(data$S_complete[data$T_swap == 0], na.rm = TRUE)
    # 现在应满足 p1 >= p0
    if (p1 < p0) {
      warning("交换后仍不满足单调性，可能数据存在问题。")
      return(c(lower = NA, upper = NA))
    }
  } else {
    p1 <- p1_orig
    p0 <- p0_orig
    data$T_swap <- data$T  # 不交换
  }
  
  p_ratio <- p0 / p1  # <= 1
  if (p_ratio > 1) {
    warning("p0/p1 > 1 仍未解决。")
    return(c(lower = NA, upper = NA))
  }
  
  # 使用交换后的处理变量进行分析
  obs <- data[data$S_complete == 1, ]
  y1 <- obs$Y[obs$T_swap == 1]
  y0 <- obs$Y[obs$T_swap == 0]
  
  if (length(y1) == 0 || length(y0) == 0) {
    warning("某组中完整观测数为 0，无法计算 Lee bounds。")
    return(c(lower = NA, upper = NA))
  }
  
  mean_y1 <- mean(y1)
  mean_y0 <- mean(y0)
  
  y1_sorted <- sort(y1)
  n1 <- length(y1_sorted)
  
  n_keep <- floor(p_ratio * n1)
  if (n_keep < 1) n_keep <- 1
  if (n_keep > n1) n_keep <- n1
  
  # 下界：保留最低的 n_keep 个观测
  lower_trimmed <- y1_sorted[1:n_keep]
  lower_bound_swap <- mean(lower_trimmed) - mean_y0
  
  # 上界：保留最高的 n_keep 个观测
  upper_trimmed <- y1_sorted[(n1 - n_keep + 1):n1]
  upper_bound_swap <- mean(upper_trimmed) - mean_y0
  
  if (swapped) {
    # 交换后得到的是 Y(0) - Y(1) 的界限，取负并交换上下界
    lower_original <- -upper_bound_swap
    upper_original <- -lower_bound_swap
    return(c(lower = lower_original, upper = upper_original))
  } else {
    return(c(lower = lower_bound_swap, upper = upper_bound_swap))
  }
}


# ======================================================
# Approach A: Dichotomize Q within D=1
# ======================================================

# Subset to treated (D=1)
df_treat <- df[df$D == 1, ]
df_treat <- df_treat[!is.na(df_treat$Q), ]

# Define binary T: 1 = high Q (above median), 0 = low Q
median_Q <- median(df_treat$Q, na.rm = TRUE)
df_treat$T <- as.numeric(df_treat$Q > median_Q)

# Compute Lee bounds for T (high vs low quality) among treated
bounds_A <- lee_bounds_binary(df_treat)
cat("\nApproach A (dichotomized Q):\n")
cat("Lower bound on ATE (high vs low Q):", bounds_A["lower"], "\n")
cat("Upper bound on ATE (high vs low Q):", bounds_A["upper"], "\n")

# Scale by difference in average Q between high and low groups
Q_high <- mean(df_treat$Q[df_treat$T == 1], na.rm = TRUE)
Q_low  <- mean(df_treat$Q[df_treat$T == 0], na.rm = TRUE)
delta_Q <- Q_high - Q_low
cat("Average Q high:", Q_high, " low:", Q_low, " difference:", delta_Q, "\n")

beta2_bounds_A <- bounds_A / delta_Q
cat("Bounds for beta2 (slope):\n")
cat("Lower:", beta2_bounds_A["lower"], "\n")
cat("Upper:", beta2_bounds_A["upper"], "\n")

# ======================================================
# Approach B: Compare each Q bin vs. control (D=0)
# ======================================================

# Define bins of Q among treated (e.g., terciles)
n_bins <- 3
probs <- seq(0, 1, length.out = n_bins + 1)
bin_edges <- quantile(df_treat$Q, probs = probs, na.rm = TRUE)
# Assign each treated observation to a bin
df_treat$Q_bin <- cut(df_treat$Q, breaks = bin_edges, include.lowest = TRUE, labels = FALSE)

# For each bin, compare treated in that bin to all controls
results_B <- data.frame(bin = integer(), Q_mid = numeric(), lower = numeric(), upper = numeric())

for (b in 1:n_bins) {
  in_bin <- !is.na(df_treat$Q_bin) & df_treat$Q_bin == b
  
  df_bin <- rbind(
    df_treat[in_bin, c("Y", "S", "D")],
    df[df$D == 0, c("Y", "S", "D")]
  )
  df_bin$T <- c(rep(1, sum(in_bin)), rep(0, sum(df$D == 0)))
  
  bounds_b <- lee_bounds_binary(df_bin)
  
  Q_mid <- mean(df_treat$Q[in_bin], na.rm = TRUE)
  
  if (anyNA(bounds_b)) {
    results_B <- rbind(results_B, data.frame(bin = b, Q_mid = Q_mid, lower = NA, upper = NA))
  } else {
    results_B <- rbind(results_B, data.frame(bin = b, Q_mid = Q_mid, lower = bounds_b["lower"], upper = bounds_b["upper"]))
  }
}

cat("\nApproach B (binned Q vs control):\n")
print(results_B)

# Estimate slope of bounds vs Q (simple OLS on bounds)
lm_lower <- lm(lower ~ Q_mid, data = results_B)
lm_upper <- lm(upper ~ Q_mid, data = results_B)
cat("\nSlope of lower bound vs Q:", coef(lm_lower)["Q_mid"], "\n")
cat("Slope of upper bound vs Q:", coef(lm_upper)["Q_mid"], "\n")

# Alternatively, difference between extreme bins
if (n_bins >= 2) {
  diff_lower <- results_B$lower[n_bins] - results_B$lower[1]
  diff_upper <- results_B$upper[n_bins] - results_B$upper[1]
  diff_Q <- results_B$Q_mid[n_bins] - results_B$Q_mid[1]
  cat("\nBeta2 bounds from extreme bins:\n")
  cat("Lower:", diff_lower / diff_Q, "\n")
  cat("Upper:", diff_upper / diff_Q, "\n")
}



# merge 3 bounds into 1
# 找到 Q 最小和最大的 bin
idx_low  <- which.min(results_B$Q_mid)
idx_high <- which.max(results_B$Q_mid)

Q_low  <- results_B$Q_mid[idx_low]
Q_high <- results_B$Q_mid[idx_high]

lower_low  <- results_B$lower[idx_low]
upper_low  <- results_B$upper[idx_low]
lower_high <- results_B$lower[idx_high]
upper_high <- results_B$upper[idx_high]

# 计算 β₂ 的界限
beta2_lower <- (lower_high - upper_low) / (Q_high - Q_low)
beta2_upper <- (upper_high - lower_low) / (Q_high - Q_low)

# 输出结果
cat("\n最终 β₂ 的 Lee 界限（基于极端 bin）:\n")
cat("下界:", beta2_lower, "\n")
cat("上界:", beta2_upper, "\n")

