##############################################
######## main models
##############################################
mydata_AI$has_answer_que_within7day <- ifelse(mydata_AI$answer_que_within7day > 0, 1, 0)

mydata_survival <- mydata_AI %>%
  mutate(
    nohumananswer = ifelse(answer_que==0,1,0),
    human_answer_event = 1 - nohumananswer,
    censor_time = age_que,
    wait1Resp_surv = ifelse(human_answer_event == 1, wait1Resp_original, censor_time),
    wait1Resp_surv = ifelse(wait1Resp_surv <= 0, 0.001, wait1Resp_surv),
    dayofyear = as.factor(dayofyear),
    # 需要修改
    nosecondhuman = ifelse(ifelse(treatment==1, answer_que, answer_que-1)<2,1,0),
    second_human_answer_event = 1 - nosecondhuman,
    censor_time = age_que,
    wait2Ans_original = ifelse(treatment==1, wait1Resp_original, wait2Resp_original - wait1Resp_original),
    wait2Ans_surv = ifelse(second_human_answer_event == 1, wait2Ans_original, censor_time - wait1Resp_original),
    wait2Ans_surv = ifelse(wait2Ans_surv <= 0, 0.001, wait2Ans_surv),
    dayofyear = as.factor(dayofyear)
  )
mydata_survival$surv_human_answer <- with(mydata_survival, Surv(wait1Resp_surv, human_answer_event))
mydata_survival$surv_second_answer <- with(mydata_survival, Surv(wait2Ans_surv, second_human_answer_event))
library(lfe)
library(survival)
library(texreg)
summary(mydata_survival$surv_human_answer)
summary(mydata_survival$wait2Ans_surv)






##############################################
######## new contribution main model
##############################################
models <- list()
models[["DV: any human answer within 7 days"]] <- felm(has_answer_que_within7day ~ AI
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: any human answer within 7 days "]] <- felm(has_answer_que_within7day ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m
      | dayofyear | 0 | 0, data = mydata_AI
)
models[["DV: harzard first human answer"]] <- coxph(surv_human_answer ~ AI + strata(dayofyear)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m,
      data = mydata_survival, ties = "efron"
)
models[["  "]] <- coxph(surv_human_answer ~ AI+AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)+ strata(dayofyear)
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m,
      data = mydata_survival, ties = "efron"
)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))
wordreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          file = "Projects/MISQ/MISQ round 2/analysis/outputs/explore260807_main results.docx", inline.css = FALSE, doctype = FALSE, html.tag = TRUE, head.tag = TRUE, body.tag = TRUE,
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
)
# ====================================================================================================================================================
#                               DV: any human answer within 7 days  DV: any human answer within 7 days   DV: harzard first human answer               
# ----------------------------------------------------------------------------------------------------------------------------------------------------
# AI                              -0.065 ***                           0.288 **                             -0.145 ***                       1.113 ***
#                                 (0.015)                             (0.102)                               (0.042)                         (0.314)   
# AI:log_textLengthCNAI_fillna                                        -0.062 ***                                                            -0.227 ***
#                                                                     (0.017)                                                               (0.052)   
# AI:AISimWithOpus47_fillna                                           -0.005                                                                 0.056    
#                                                                     (0.073)                                                               (0.197)   
# ----------------------------------------------------------------------------------------------------------------------------------------------------
# Num. obs.                     3613                                3603                                  3613                            3603        
# F statistic (full model)         2.502                               2.530                                                                          
# F (full model): p-value          0.000                               0.000                                                                          
# F statistic (proj model)         7.495                               7.362                                                                          
# F (proj model): p-value          0.000                               0.000                                                                          
# AIC                                                                                                    14406.318                       14331.401    
# Max. R^2                                                                                                   0.983                           0.983    
# Num. events                                                                                             2748                            2739        
# Missings                                                                                                   0                              10        
# PH test                                                                                                    0.000                           0.000    
# ====================================================================================================================================================
# *** p < 0.001; ** p < 0.01; * p < 0.05; . p < 0.1




##############################################
######## new robustness models
##############################################



##############################################
######## new H1 mechanism models
##############################################
models <- list()
models[["DV: harzard second answer"]] <- coxph(surv_second_answer ~ treatment
      + log_textLengthCN_ask + IimgNum_ask + IaNum_ask + IblockquoteNum_ask + ItableNum_ask + lingComp_score + techJargon_score + difficulty_score
      + category1 + category2 + category3 + category4 + category5 + category6 + category7 + category8 + category9
      + log_age + log_askBefore + log_resBefore + log_accumRep_ask + accumGold_ask + accumSilver_ask + accumCopper_ask + asker_acceptedBefore_allsite_1m + asker_nActivityBeforeAsk_allsite_1m + asker_nActivityBeforeResp_allsite_1m + asker_nActivityBeforeComment_allsite_1m + asker_acceptedBefore_allsite_2m + asker_nActivityBeforeAsk_allsite_2m + asker_nActivityBeforeResp_allsite_2m + asker_nActivityBeforeComment_allsite_2m + asker_acceptedBefore_allsite_3m + asker_nActivityBeforeAsk_allsite_3m + asker_nActivityBeforeResp_allsite_3m + asker_nActivityBeforeComment_allsite_3m,
      data = mydata_survival, ties = "efron"
)
print(screenreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE, robust = TRUE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
))
wordreg(models,
          stars = c(0.1, 0.05, 0.01, 0.001),
          file = "Projects/MISQ/MISQ round 2/analysis/outputs/explore260807_H1 test_harzard setup 2.docx", inline.css = FALSE, doctype = FALSE, html.tag = TRUE, head.tag = TRUE, body.tag = TRUE,
          digits = 3, dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
          include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE,
          include.groups = FALSE, single.row = FALSE,
          omit.coef = omit_pattern
)
