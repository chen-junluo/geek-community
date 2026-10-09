library(dplyr)
library(tidyr)
library(lfe)

similarity_long <- mydata_AI %>%
  mutate(
    C_H1H2 = ifelse(treatment == 0, human1_human2_similarity, NA_real_),
    T_AIH1 = ifelse(treatment == 1, ai_human1_similarity, NA_real_),
    T_AIH2 = ifelse(treatment == 1, ai_human2_similarity, NA_real_),
    T_H1H2 = ifelse(treatment == 1, human1_human2_similarity, NA_real_)
  ) %>%
  pivot_longer(
    cols = c(C_H1H2, T_AIH1, T_AIH2, T_H1H2),
    names_to = "pair_type",
    values_to = "similarity"
  ) %>%
  filter(!is.na(similarity)) %>%
  mutate(
    pair_type = factor(
      pair_type,
      levels = c("C_H1H2", "T_H1H2", "T_AIH1", "T_AIH2")
    )
  )


models <- list()
models[["DV: similarity"]] <- felm(
  similarity ~ pair_type
    + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask
    + lingComp_score + techJargon_score + difficulty_score
    + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
    + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask
    + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m
    + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m
    + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
  | dayofyear
  | 0
  | questionURL,
  data = similarity_long
)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
          ))

