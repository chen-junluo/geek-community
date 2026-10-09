
##################################################################### 2 split

summary(mydata_AI_isAI$ans1_ans2_similarity) # mean = 0.4201, median = 0.4253


mydata_AI <- mydata_AI %>% mutate(
    ans1_ans2_similarity_high = ifelse(ans1_ans2_similarity>0.4315, 1, 0)
)
# 提取ans1_ans2_similarity_high == 1的样本的questionURL，然后据此筛选mydata_answer_firstHumanAns得到mydata_answer_firstHumanAns_high
# 对应地也得到low的sample
questionURL_high <- mydata_AI %>%
  filter(ans1_ans2_similarity_high == 1) %>%
  pull(questionURL) %>%
  unique()

questionURL_low <- mydata_AI %>%
  filter(ans1_ans2_similarity_high == 0) %>%
  pull(questionURL) %>%
  unique()

mydata_answer_firstHumanAns_high <- mydata_answer_firstHumanAns %>%
  filter(questionURL %in% questionURL_high)

mydata_answer_firstHumanAns_low <- mydata_answer_firstHumanAns %>%
  filter(questionURL %in% questionURL_low)

mydata_answer_firstHumanAns_isAI_high <- mydata_answer_firstHumanAns_high %>%
  filter(AI == 1)

mydata_answer_firstHumanAns_isAI_low <- mydata_answer_firstHumanAns_low %>%
  filter(AI == 1)

models <- list()
models[["high"]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns_isAI_high)
models[["low"]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns_isAI_low)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))
# =================================================
#                               high      low      
# -------------------------------------------------
# AI                                               
                                                 
# AI:log_textLengthCNAI_fillna    0.102    -0.315  
#                                (0.216)   (0.202) 
# AI:qualityAI_fillna             0.082     0.105 .
#                                (0.060)   (0.056) 
# -------------------------------------------------
# Num. obs.                     649       626      
# F statistic (full model)        1.085     0.991  
# F (full model): p-value         0.250     0.522  
# F statistic (proj model)        1.284     1.132  
# F (proj model): p-value         0.110     0.263  
# =================================================
# *** p < 0.001; ** p < 0.01; * p < 0.05; . p < 0.1





##################################################################### 3 split


summary(mydata_AI_isAI$ans1_ans2_similarity) # mean = 0.4201, median = 0.4253


mydata_AI <- mydata_AI %>% mutate(
    ans1_ans2_similarity_high = ifelse(ans1_ans2_similarity>0.5535, 1, 0),
    ans1_ans2_similarity_medium = ifelse(ans1_ans2_similarity>0.3152 & ans1_ans2_similarity<0.5535, 1, 0),
    ans1_ans2_similarity_low = ifelse(ans1_ans2_similarity<0.3152, 1, 0),
)
# 提取ans1_ans2_similarity_high == 1的样本的questionURL，然后据此筛选mydata_answer_firstHumanAns得到mydata_answer_firstHumanAns_high
# 对应地也得到low的sample
questionURL_high <- mydata_AI %>%
  filter(ans1_ans2_similarity_high == 1) %>%
  pull(questionURL) %>%
  unique()
questionURL_medium <- mydata_AI %>%
  filter(ans1_ans2_similarity_medium == 1) %>%
  pull(questionURL) %>%
  unique()
questionURL_low <- mydata_AI %>%
  filter(ans1_ans2_similarity_low == 1) %>%
  pull(questionURL) %>%
  unique()


mydata_answer_firstHumanAns_high <- mydata_answer_firstHumanAns %>%
  filter(questionURL %in% questionURL_high)
mydata_answer_firstHumanAns_medium <- mydata_answer_firstHumanAns %>%
  filter(questionURL %in% questionURL_medium)
mydata_answer_firstHumanAns_low <- mydata_answer_firstHumanAns %>%
  filter(questionURL %in% questionURL_low)

mydata_answer_firstHumanAns_isAI_high <- mydata_answer_firstHumanAns_high %>%
  filter(AI == 1)
mydata_answer_firstHumanAns_isAI_medium <- mydata_answer_firstHumanAns_medium %>%
  filter(AI == 1)
mydata_answer_firstHumanAns_isAI_low <- mydata_answer_firstHumanAns_low %>%
  filter(AI == 1)

models <- list()
models[["high"]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns_isAI_high)
models[["medium"]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns_isAI_medium)
models[["low"]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns_isAI_low)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))


##################################################################### replicate

mydata_answer_firstHumanAns_isAI <- mydata_answer_firstHumanAns %>%
  filter(AI == 1)
models <- list()
models[["high"]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns_isAI)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))



##################################################################### 2 split

summary(mydata_AI_isAI$ans1_ans2_similarity) # mean = 0.4201, median = 0.4253


mydata_AI <- mydata_AI %>% mutate(
    ans1_ans2_similarity_high = ifelse(ans1_ans2_similarity>0.3125, 1, 0),
    ans1_ans2_similarity_low = ifelse(ans1_ans2_similarity<0.5535, 1, 0)
)
# 提取ans1_ans2_similarity_high == 1的样本的questionURL，然后据此筛选mydata_answer_firstHumanAns得到mydata_answer_firstHumanAns_high
# 对应地也得到low的sample
questionURL_high <- mydata_AI %>%
  filter(ans1_ans2_similarity_high == 1) %>%
  pull(questionURL) %>%
  unique()

questionURL_low <- mydata_AI %>%
  filter(ans1_ans2_similarity_low == 1) %>%
  pull(questionURL) %>%
  unique()

mydata_answer_firstHumanAns_high <- mydata_answer_firstHumanAns %>%
  filter(questionURL %in% questionURL_high)

mydata_answer_firstHumanAns_low <- mydata_answer_firstHumanAns %>%
  filter(questionURL %in% questionURL_low)

mydata_answer_firstHumanAns_isAI_high <- mydata_answer_firstHumanAns_high %>%
  filter(AI == 1)

mydata_answer_firstHumanAns_isAI_low <- mydata_answer_firstHumanAns_low %>%
  filter(AI == 1)

models <- list()
models[["high"]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns_isAI_high)
models[["low"]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns_isAI_low)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))
# ==================================================
#                               high       low      
# --------------------------------------------------
# AI                                                
                                                  
# AI:log_textLengthCNAI_fillna    0.029     -0.218  
#                                (0.193)    (0.157) 
# AI:qualityAI_fillna             0.091 .    0.090 .
#                                (0.048)    (0.047) 
# --------------------------------------------------
# Num. obs.                     958        956      
# F statistic (full model)        0.964      1.090  
# F (full model): p-value         0.615      0.221  
# F statistic (proj model)        1.311      1.304  
# F (proj model): p-value         0.093      0.097  
# ==================================================
# *** p < 0.001; ** p < 0.01; * p < 0.05; . p < 0.1





summary(mydata_answer_firstHumanAns_isAI$quality)
summary(mydata_answer_firstHumanAns_isAI$qualityAI)







# high: median split similarity high low 比较接近另起炉灶？
# =================================================
#                               high      low      
# -------------------------------------------------
# AI                                               
                                                 
# AI:log_textLengthCNAI_fillna    0.102    -0.315  
#                                (0.216)   (0.202) 
# AI:qualityAI_fillna             0.082     0.105 .
#                                (0.060)   (0.056) 
# -------------------------------------------------
# Num. obs.                     649       626      
# F statistic (full model)        1.085     0.991  
# F (full model): p-value         0.250     0.522  
# F statistic (proj model)        1.284     1.132  
# F (proj model): p-value         0.110     0.263  
# =================================================
# *** p < 0.001; ** p < 0.01; * p < 0.05; . p < 0.1

# high: remove low, low: remove high “抄袭”fromR2
# ==================================================
#                               high       low      
# --------------------------------------------------
# AI                                                
                                                  
# AI:log_textLengthCNAI_fillna    0.029     -0.218  
#                                (0.193)    (0.157) 
# AI:qualityAI_fillna             0.091 .    0.090 .
#                                (0.048)    (0.047) 
# --------------------------------------------------
# Num. obs.                     958        956      
# F statistic (full model)        0.964      1.090  
# F (full model): p-value         0.615      0.221  
# F statistic (proj model)        1.311      1.304  
# F (proj model): p-value         0.093      0.097  
# ==================================================
# *** p < 0.001; ** p < 0.01; * p < 0.05; . p < 0.1







mydata_AI <- mydata_AI %>% mutate(
    SimWithAccept1Ans = ifelse(treatment == 1, AISimWithAccept, human1SimWithAccept),
    SimWithOpus1Ans = ifelse(treatment == 1, AISimWithGT__claude_opus_4_7, human1SimWithGT__claude_opus_4_7),
    SimWithOpus2Ans = ifelse(treatment == 1, human1SimWithGT__claude_opus_4_7, human2SimWithGT__claude_opus_4_7),
    SimWithDeepseek1Ans = ifelse(treatment == 1, AISimWithGT__deepseek_v4_pro, human1SimWithGT__deepseek_v4_pro)
)
models <- list()
models[["AI group"]] <- felm (ans1_ans2_similarity ~ log_textLengthCN1Ans + quality1Ans
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI_isAI
)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))
hist(mydata_AI_isAI$ans1_ans2_similarity)




summary(mydata_AI_isAI$quality1Ans)
mydata_AI_isAI <- mydata_AI_isAI %>% mutate(
    highqualityAI = ifelse(quality1Ans>7.102, 1, 0)
)
mydata_AI_isAI_high <- mydata_AI_isAI %>% filter (highqualityAI == 1)
mydata_AI_isAI_low <- mydata_AI_isAI %>% filter (highqualityAI == 0)


models <- list()
models[["AI high"]] <- felm (ans1_ans2_similarity ~ log_textLengthCN1Ans + quality1Ans
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI_isAI_high
)
models[["AI low"]] <- felm (ans1_ans2_similarity ~ log_textLengthCN1Ans + quality1Ans
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI_isAI_low
)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))





