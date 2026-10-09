# 读取 "/Users/dylanchen/Desktop/geek-community/Projects/MISQ/MISQ round 2/analysis/python/10 dimension validation/llm_score_merged.csv"
df <- read.csv("/Users/dylanchen/Desktop/geek-community/Projects/MISQ/MISQ round 2/analysis/python/10 dimension validation/llm_score_merged.csv")

cor(df[ ,(3:6)])

# 随机扰动
# 概率也是随机的
# -2/-1/0/+1/+2


# ==================================================
# 第 1 步：安装并加载必要的包（自动设置 CRAN 镜像）
# ==================================================
if (!requireNamespace("irr", quietly = TRUE)) {
  install.packages("irr", repos = "https://cran.rstudio.com/")
}
if (!requireNamespace("dplyr", quietly = TRUE)) {
  install.packages("dplyr", repos = "https://cran.rstudio.com/")
}
if (!requireNamespace("tidyr", quietly = TRUE)) {
  install.packages("tidyr", repos = "https://cran.rstudio.com/")
}

library(irr)
library(dplyr)
library(tidyr)

# ==================================================
# 第 2 步：定义计算 Cohen's Kappa 的函数
# ==================================================
compute_cohens_kappa <- function(file1, file2,
                                 id_cols = c("questionURL", "ansID"),
                                 weight_type = "squared",
                                 bin_breaks = NULL,
                                 dimensions = NULL) {
  
  # ---------- 读取 CSV ----------
  df1 <- read.csv(file1, stringsAsFactors = FALSE)
  df2 <- read.csv(file2, stringsAsFactors = FALSE)
  colnames(df1) <- trimws(colnames(df1))
  colnames(df2) <- trimws(colnames(df2))
  
  # ---------- 根据 ID 列合并对齐 ----------
  combined <- inner_join(df1, df2, by = id_cols, suffix = c("_1", "_2"))
  if (nrow(combined) == 0) {
    stop("❌ 两个 CSV 在指定的 ID 列上没有匹配的行，请检查列名。")
  }
  cat(sprintf("✅ 成功匹配 %d 个共同条目\n", nrow(combined)))
  
  # ---------- 自动识别要计算的维度 ----------
  all_cols_1 <- setdiff(colnames(df1), id_cols)
  all_cols_2 <- setdiff(colnames(df2), id_cols)
  common_cols <- intersect(all_cols_1, all_cols_2)
  
  # 只保留数值型列
  numeric_cols <- common_cols[sapply(combined[paste0(common_cols, "_1")], is.numeric)]
  
  if (!is.null(dimensions)) {
    dimensions <- intersect(dimensions, numeric_cols)
    if (length(dimensions) == 0) {
      stop("❌ 指定的维度不存在或非数值，请检查。")
    }
  } else {
    dimensions <- numeric_cols
  }
  
  cat(sprintf("📊 将计算 %d 个维度: %s\n", 
              length(dimensions), paste(dimensions, collapse = ", ")))
  
  # ---------- 循环计算每个维度的 Kappa ----------
  results <- list()
  
  for (dim in dimensions) {
    x <- combined[[paste0(dim, "_1")]]
    y <- combined[[paste0(dim, "_2")]]
    
    # 剔除缺失值
    valid_idx <- !is.na(x) & !is.na(y)
    x_clean <- x[valid_idx]
    y_clean <- y[valid_idx]
    
    if (length(x_clean) < 2) {
      warning(sprintf("⚠️ 维度 %s 有效配对样本不足（n=%d），跳过。", dim, length(x_clean)))
      next
    }
    
    # 如果设置了分箱边界，执行分箱（例如将 0-10 转为 3 档）
    if (!is.null(bin_breaks)) {
      labels <- paste0(head(bin_breaks, -1), "-", tail(bin_breaks, -1))
      x_clean <- cut(x_clean, breaks = bin_breaks, 
                     include.lowest = TRUE, right = FALSE, 
                     labels = labels, ordered_result = TRUE)
      y_clean <- cut(y_clean, breaks = bin_breaks, 
                     include.lowest = TRUE, right = FALSE, 
                     labels = labels, ordered_result = TRUE)
      cat(sprintf("  🔹 %s: 已分箱为 %d 个等级\n", dim, length(labels)))
    }
    
    # 构建评分矩阵（2 列）
    rating_matrix <- as.data.frame(cbind(x_clean, y_clean))
    
    # 计算 Kappa
    if (weight_type == "unweighted") {
      rating_matrix[, 1] <- as.factor(rating_matrix[, 1])
      rating_matrix[, 2] <- as.factor(rating_matrix[, 2])
      kappa_result <- kappa2(rating_matrix, weight = NULL)
    } else {
      # 如果是因子（分箱后），转换为数值等级以保证加权计算
      if (is.factor(rating_matrix[, 1])) {
        rating_matrix[, 1] <- as.numeric(rating_matrix[, 1])
        rating_matrix[, 2] <- as.numeric(rating_matrix[, 2])
      }
      kappa_result <- kappa2(rating_matrix, weight = weight_type)
    }
    
    results[[dim]] <- data.frame(
      dimension = dim,
      n = length(x_clean),
      kappa = round(kappa_result$value, 4),
      p_value = round(kappa_result$p.value, 5),
      weight = weight_type,
      stringsAsFactors = FALSE
    )
  }
  
  # ---------- 汇总结果 ----------
  result_df <- do.call(rbind, results)
  if (is.null(result_df) || nrow(result_df) == 0) {
    stop("❌ 没有成功计算出任何维度的 Kappa。")
  }
  
  # 添加信度等级（Landis & Koch 标准）
  result_df$level <- ifelse(
    result_df$kappa < 0.00, "Poor (<0)",
    ifelse(result_df$kappa < 0.20, "Slight (0-0.20)",
    ifelse(result_df$kappa < 0.40, "Fair (0.21-0.40)",
    ifelse(result_df$kappa < 0.60, "Moderate (0.41-0.60)",
    ifelse(result_df$kappa < 0.80, "Substantial (0.61-0.80)",
    "Almost Perfect (0.81-1.00)"))))
  )
  
  cat("\n========================================\n")
  cat("📋 Cohen's Kappa 计算结果\n")
  cat("========================================\n")
  print(result_df, row.names = FALSE)
  
  cat("\n📈 所有维度平均 Kappa:", round(mean(result_df$kappa), 4), "\n")
  
  # 返回数据框，便于后续赋值给变量
  return(invisible(result_df))
}

# ==================================================
# 第 3 步：运行示例（请修改为你的实际文件路径）
# ==================================================

# --- 示例 1：比较 reviewer1 和 reviewer2（推荐：二次加权）---
compute_cohens_kappa(
  file1 = "/Users/dylanchen/Desktop/geek-community/Projects/MISQ/MISQ round 2/analysis/python/10 dimension validation/llm_score_in_paper.csv",
  file2 = "/Users/dylanchen/Desktop/geek-community/Projects/MISQ/MISQ round 2/analysis/python/10 dimension validation/llm_score_reviewer1.csv",
  weight_type = "squared"
)

# --- 示例 2：如果担心 11 个等级太稀疏，可以分箱为 3 档 ---
# compute_cohens_kappa(
#   file1 = "llm_score_reviewer1.csv",
#   file2 = "llm_score_reviewer3.csv",
#   weight_type = "unweighted",
#   bin_breaks = c(0, 4, 7, 10)   # 0-3低, 4-6中, 7-10高
# )

# --- 示例 3：比较 in_paper 和 reviewer1 ---
# compute_cohens_kappa(
#   file1 = "llm_score_in_paper.csv",
#   file2 = "llm_score_reviewer1.csv",
#   weight_type = "linear"
# )