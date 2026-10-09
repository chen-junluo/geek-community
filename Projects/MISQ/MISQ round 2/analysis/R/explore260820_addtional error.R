# 如果要慢慢增加control的结果也是不robust的
models <- list()
models[["DV: # human answers"]] <- felm(log_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      | 0 | 0 | 0, data = mydata_AI
)
models[["DV: # human answers "]] <- felm(log_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: # human answers  "]] <- felm(log_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: # human answers   "]] <- felm(log_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: human 1 quality"]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      | 0 | 0 | 0, data = mydata_answer_firstHumanAns)
models[["DV: human 1 quality "]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns)
models[["DV: human 1 quality  "]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns)
models[["DV: human 1 quality   "]] <- felm (quality ~ AI+AI:(log_textLengthCNAI_fillna + qualityAI_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_answer_firstHumanAns)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, # robust = TRUE, 
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))



# 如果要慢慢增加control的结果也是robust的，可以quality换成human1SimWithGT__claude_opus_4_7
# 缺点——AI label -> human 1 quality的结果方向反过来了。
models <- list()
models[["DV: # human answers"]] <- felm(log_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)
      | 0 | 0 | 0, data = mydata_AI
)
models[["DV: # human answers "]] <- felm(log_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: # human answers  "]] <- felm(log_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: # human answers   "]] <- felm(log_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: human 1 quality"]] <- felm (human1SimWithGT__claude_opus_4_7 ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)
      | 0 | 0 | 0, data = mydata_AI)
models[["DV: human 1 quality "]] <- felm (human1SimWithGT__claude_opus_4_7 ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)
      | dayofyear | 0 | 0, data = mydata_AI)
models[["DV: human 1 quality  "]] <- felm (human1SimWithGT__claude_opus_4_7 ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      | dayofyear | 0 | 0, data = mydata_AI)
models[["DV: human 1 quality   "]] <- felm (human1SimWithGT__claude_opus_4_7 ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask +  asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE, 
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))

# ================================================================================================================================================================================================================
#                               DV: # human answers  DV: # human answers   DV: # human answers    DV: # human answers     DV: human 1 quality  DV: human 1 quality   DV: human 1 quality    DV: human 1 quality   
# ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
# (Intercept)                      1.141 ***                                                                                 0.445 ***                                                                            
#                                 (0.008)                                                                                   (0.005)                                                                               
# AI                               0.332 ***            0.333 ***             0.247 **               0.226 **               -0.139 *             -0.141 *              -0.118 .               -0.120 .            
#                                 (0.079)              (0.084)               (0.084)                (0.083)                 (0.061)              (0.064)               (0.066)                (0.067)             
# AI:log_textLengthCNAI_fillna    -0.062 ***           -0.064 ***            -0.049 ***             -0.045 **               -0.015               -0.015                -0.014                 -0.013              
#                                 (0.013)              (0.014)               (0.014)                (0.014)                 (0.010)              (0.011)               (0.011)                (0.011)             
# AI:AISimWithOpus47_fillna       -0.062               -0.042                -0.030                 -0.038                   0.405 ***            0.399 ***             0.354 ***              0.350 ***          
#                                 (0.050)              (0.052)               (0.051)                (0.051)                 (0.033)              (0.034)               (0.034)                (0.034)             
# ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
# Num. obs.                     3603                 3603                  3603                   3603                    2685                 2685                  2685                   2685                  
# F statistic (full model)        15.326                1.479                 2.669                  2.978                  48.766                2.189                 2.796                  2.609              
# F (full model): p-value          0.000                0.000                 0.000                  0.000                   0.000                0.000                 0.000                  0.000              
# F statistic (proj model)        15.798               14.056                13.943                 10.245                  51.664               46.652                14.520                  7.915              
# F (proj model): p-value          0.000                0.000                 0.000                  0.000                   0.000                0.000                 0.000                  0.000              
# ================================================================================================================================================================================================================
# *** p < 0.001; ** p < 0.01; * p < 0.05; . p < 0.1