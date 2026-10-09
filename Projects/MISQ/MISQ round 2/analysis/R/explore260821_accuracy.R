library(dplyr)
library(ggplot2)

# ---- 1. 计算阈值（qualityAI 的中位数）----
threshold <- median(mydata_answer_firstHumanAns_isAI$qualityAI, na.rm = TRUE)
cat("Threshold (median of qualityAI):", threshold, "\n")

# ---- 2. 划分三个 group ----
mydata_answer_firstHumanAns_isAI_high <- mydata_answer_firstHumanAns %>%
  filter(AI == 1, qualityAI_fillna > 8)

mydata_answer_firstHumanAns_isAI_low <- mydata_answer_firstHumanAns %>%
  filter(AI == 1, qualityAI_fillna < 6)

mydata_answer_firstHumanAns_isnotAI <- mydata_answer_firstHumanAns %>%
  filter(AI == 0)

# ---- 3. 合并为一个带 group 标签的长表 ----
df_grouped <- bind_rows(
  mydata_answer_firstHumanAns_isAI_high %>% mutate(group = "AI High"),
  mydata_answer_firstHumanAns_isAI_low  %>% mutate(group = "AI Low"),
  mydata_answer_firstHumanAns_isnotAI   %>% mutate(group = "Not AI")
)

# 固定 group 显示顺序
df_grouped$group <- factor(df_grouped$group,
                           levels = c("Not AI", "AI Low", "AI High"))

# ---- 4. 定义 10 个 DV ----
dvs <- c("clarity_m2", "readability_m2", "accuracy_m2", "relevance_m2",
         "detail_m2", "experience_m2", "insight_m2", "innovative_m2",
         "alternative_m2", "storytelling_m2")

# ---- 5. 输出目录 ----
out_dir <- "plots"
if (!dir.exists(out_dir)) dir.create(out_dir)

# ---- 6. 循环绘图并保存 ----
for (dv in dvs) {

  # 计算每个 group 的 mean 和 sd
  summ <- df_grouped %>%
    group_by(group) %>%
    summarise(
      mean_val = mean(.data[[dv]], na.rm = TRUE),
      sd_val   = sd(.data[[dv]], na.rm = TRUE),
      .groups  = "drop"
    ) %>%
    mutate(
      ymin = mean_val - sd_val,
      ymax = mean_val + sd_val
    )

  p <- ggplot(summ, aes(x = group, y = mean_val, color = group)) +
    geom_errorbar(aes(ymin = ymin, ymax = ymax), width = 0.15, linewidth = 0.8) +
    geom_point(size = 3) +
    labs(
      title = dv,
      x = NULL,
      y = paste0("Mean +/- 1 SD of ", dv)
    ) +
    theme_bw(base_size = 13) +
    theme(legend.position = "none")

  ggsave(
    filename = file.path(out_dir, paste0(dv, ".png")),
    plot = p,
    width = 6, height = 4.5, dpi = 300
  )
}

cat("All 10 plots saved to:", normalizePath(out_dir), "\n")


# accuracy_human 1 - accuracyAI
# sort by AI accuracy, then human1-AI accuracy


mydata_AI$accuracyAI = ifelse(mydata_AI$AI == 1, mydata_AI$accuracy1Ans, NA)
# 找到mydata_answer同一个questionURL下dateID==1的样本的accuracy_m2值，合并到mydata_AI，叫做accuracyhuman1
mydata_AI <- mydata_AI %>%
  left_join(
    mydata_answer_firstHumanAns %>%
      filter(dateID == 1) %>%
      dplyr::select(questionURL, accuracy_m2) %>%
      rename(accuracyhuman1 = accuracy_m2),
    by = "questionURL"
  ) %>%
  mutate(accuracy_human_AI_delta = accuracyhuman1 - accuracyAI)

table(mydata_AI$accuracy_human_AI_delta)

#找到accuracy_human_AI_delta>=4的样本，找到他们的questionURL
mydata_AI_filtered <- mydata_AI %>%
  filter(accuracy_human_AI_delta >= 4)
mydata_AI_filtered$questionURL
