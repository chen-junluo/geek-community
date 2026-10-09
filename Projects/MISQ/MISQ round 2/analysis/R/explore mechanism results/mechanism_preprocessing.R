suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(stringr)
  library(tidyr)
  library(lubridate)
})

#' @param data_path CSV 文件路径
#' @param tag_path 标签分类文件路径
#' @param ai_start AI 时期开始日期
#' @param ai_end AI 时期结束日期
#' @param full_start 完整数据开始日期
#' @return 包含两个 DataFrame 的列表：mydata_AI 和 mydata_AI_full
load_and_process_data <- function(
    data_path = "panel_factory/data/panels/question_panel_MISQ.csv",#"/Users/dylanchen/Library/CloudStorage/OneDrive-Personal/data/geek-community/result/result_question_robustness_LLM.csv",
    tag_path = "panel_factory/data/raw/tagName_classified_GBK.csv",
    ai_start = as.Date("2023-09-13"),
    ai_end = as.Date("2024-12-30"),
    full_start = as.Date("2022-01-01")
) {
  
  # ========== 1. 读取原始数据 ==========
  mydata <- read_csv(data_path)
  
  # ========== 2. 变量派生 ==========
  mydata <- update_data_fields(mydata)
  mydata <- calculate_time_info(mydata, "askTime", "")
  mydata$age_que <- as.integer(as.Date(mydata$crawldate) - as.Date(mydata$askTime))
  
  # ========== 3. 标签分类处理 ==========
  tag_df <- read.csv(tag_path, header = TRUE, sep = ",", 
                     encoding = "GB18030", stringsAsFactors = FALSE)
  tag_df$tagName <- replace_na(tag_df$tagName, "NA")
  
  mydata$tagName <- str_extract(mydata$tagURL, "(?<=/t/).*(?=/questions)")
  mydata$tagName <- URLdecode(mydata$tagName)
  mydata <- left_join(mydata, tag_df, by = "tagName")
  
  # ========== 4. 分类虚拟变量 ==========
  category_names <- c(
    "Web and Mobile Development",
    "Software Design and Architecture", 
    "DevOps and Cloud Computing",
    "Databases",
    "Computer Networks and Systems",
    "Data Science and Machine Learning",
    "Development Tools and Environment",
    "Programming Languages",
    "Career and Professional Development",
    "Other"
  )
  
  for (i in seq_along(category_names)) {
    mydata[[paste0("category", i)]] <- as.integer(mydata$category == category_names[i])
  }
  mydata$allCategory <- rowSums(mydata[, paste0("category", 1:10)], na.rm = TRUE)
  
  # ========== 5. 按日期筛选分成两个 DataFrame ==========
  mydata_AI <- mydata %>%
    filter(askTime >= ai_start & askTime <= ai_end)
  
  mydata_AI_full <- mydata %>%
    filter(askTime >= full_start)
  
  # ========== 6. 返回结果 ==========
  list(
    mydata_AI = mydata_AI,
    mydata_AI_full = mydata_AI_full,
    mydata_AI_isAI = mydata_AI %>% filter(preAI == 1),
    mydata_AI_isnotAI = mydata_AI %>% filter(preAI != 1)
  )
}


#' 字段更新函数（精简版）
update_data_fields <- function(df) {
  
  # ----- 平方项 -----
  df$geekAsk_squared <- df$geekAsk^2
  
  # ----- 活动日志变换 -----
  activity_cols <- c("nActivityBeforeAsk", "nActivityBeforeResp", 
                     "nActivityBeforeComment", "nActivityBefore")
  for (col in activity_cols) {
    df[[paste0("In", gsub("^n", "", col))]] <- log(df[[col]] + 1)
  }
  
  # ----- 指示变量（>0 则为1） -----
  indicator_cols <- c(
    "imgNum_ask", "inlinecodeNum_ask", "interlinecodeNum_ask", 
    "boldNum_ask", "italicNum_ask", "liNum_ask", "aNum_ask", 
    "blockquoteNum_ask", "hrNum_ask", "tableNum_ask",
    "interlinecodeNum_sumResp", "aNum_sumResp", 
    "nFollowup_sumResp", "nAddKnow_sumResp",
    "nActivityBeforeAsk", "nActivityBeforeResp", "nActivityBeforeComment", 
    "nActivityBefore", "nPayback", "nPaybackAsk", "nPaybackResp", 
    "nPaybackComment", "nPaybackCommentAsker", "nPaybackCommentResponder", 
    "nPaybackCommentOthers", "nComment_sumResp", "nCommentAsker_sumResp", 
    "nCommentResponder_sumResp", "nCommentOthers_sumResp", 
    "nAt_sumResp", "nAtAsker_sumResp", "nAtResponder_sumResp", "nAtOthers_sumResp"
  )
  for (col in indicator_cols) {
    df[[paste0("I", col)]] <- as.integer(df[[col]] > 0)
  }
  df$Ihiddenanswer_que <- as.integer(df$hiddenanswer_que > 0)
  
  # ----- 格式分类 -----
  df$codeFormatAsk <- df$IinlinecodeNum_ask + df$IinterlinecodeNum_ask
  df$textFormatAsk <- df$IliNum_ask + df$IboldNum_ask + df$IitalicNum_ask
  df$layoutFormatAsk <- df$IhrNum_ask + df$IblockquoteNum_ask + df$ItableNum_ask
  df$additionalInfo <- df$IaNum_ask + df$IimgNum_ask
  df$noaccept_gt1Resp <- as.integer(df$accepted_gt1Resp == 0)
  
  # ----- log(x+1) 变换：批量处理 -----
  log_transform_cols <- list(
    # 等待时间相关
    wait1Resp_original = 1, wait2Resp_original = 1, wait3Resp_original = 1,
    waitAccepted_original = 1, wait1Ans_original = 1, wait2Ans_original = 1, 
    wait3Ans_original = 1, deltawait2Ans_original = 1, deltawait3Ans_original = 1,
    wait1Resp = 1, wait2Resp = 1, wait3Resp = 1, waitAccepted = 1,
    wait1Ans = 1, wait2Ans = 1, wait3Ans = 1, deltawait2Ans = 1, deltawait3Ans = 1,
    # 徽章/声望相关
    badgeBefore_1Resp = 1, acceptedBefore_1Resp = 1,
    accumGold1Ans = 1, accumSilver1Ans = 1, accumCopper1Ans = 1,
    accumRep_ask = 4, accumGold_ask = 1, accumSilver_ask = 1, accumCopper_ask = 1,
    # 响应内容相关
    codeLength_sumResp = 1, textLengthCN_sumResp = 1, textLength_sumResp = 1,
    answer_que = 1, liNum_sumResp = 1, hiddenanswer_que = 1,
    # 专家/资深相关
    masterTop5pct_sumResp = 1, masterTop10pct_sumResp = 1, 
    masterTop15pct_sumResp = 1, masterTop20pct_sumResp = 1,
    seniorTop5pct_sumResp = 1, seniorTop10pct_sumResp = 1,
    seniorTop15pct_sumResp = 1, seniorTop20pct_sumResp = 1,
    preferdiscussTop5pct_sumResp = 1, preferdiscussTop10pct_sumResp = 1,
    preferdiscussTop15pct_sumResp = 1, preferdiscussTop20pct_sumResp = 1,
    # 其他
    commentOthersBefore_sumResp = 1, rookieRespNum_sumResp = 1, ageAvg_sumResp = 1,
    neglikeRespNum_sumResp = 1, nolikeRespNum_sumResp = 1,
    # 回馈相关
    nPayback = 1, nPaybackAsk = 1, nPaybackResp = 1, nPaybackComment = 1,
    nPaybackCommentAsker = 1, nPaybackCommentResponder = 1, nPaybackCommentOthers = 1,
    nActivityBeforeAsk = 1, nActivityBeforeResp = 1, 
    nActivityBeforeComment = 1, nActivityBefore = 1,
    # 评论/互动相关
    interlinecodeNum_sumResp = 1, aNum_sumResp = 1, nComment_sumResp = 1,
    nCommentAsker_sumResp = 1, nCommentResponder_sumResp = 1,
    nCommentOthers_sumResp = 2, nAt_sumResp = 1, nAtAsker_sumResp = 1,
    nAtResponder_sumResp = 1, nAtOthers_sumResp = 4,
    nFollowup_sumResp = 1, nAddKnow_sumResp = 1,
    # gt1Resp 相关
    answer_gt1Resp = 1, hiddenanswer_gt1Resp = 1,
    masterTop5pct_gt1Resp = 1, seniorTop5pct_gt1Resp = 1,
    codeLength_gt1Resp = 1, textLengthCN_gt1Resp = 1, textLength_gt1Resp = 1,
    # 2Ans 相关
    codeLength_2Ans = 1, textLength_2Ans = 1, textLengthCN_2Ans = 1,
    accepted_2Ans = 1, hiddenanswer_2Ans = 1, answer_2Ans = 1,
    masterTop5pct_2Ans = 1, masterTop10pct_2Ans = 1, 
    masterTop15pct_2Ans = 1, masterTop20pct_2Ans = 1,
    seniorTop5pct_2Ans = 1, seniorTop10pct_2Ans = 1,
    seniorTop15pct_2Ans = 1, seniorTop20pct_2Ans = 1,
    # 提问相关
    textLengthCN_ask = 1, codeLength_ask = 1, badgeBefore = 1,
    age = 1, askBefore = 1, resBefore = 1, acceptedBefore = 1,
    format1Ans = 1, textLengthCN1Ans = 1, textLength1Ans = 1, codeLength1Ans = 1,
    badgeBefore1Ans = 1, badgeBefore2Ans = 1, 
    acceptedBefore1Ans = 1, accepted1Ans = 1, accepted2Ans = 1,
    views_que = 1
  )
  
  for (col_name in names(log_transform_cols)) {
    offset <- log_transform_cols[[col_name]]
    df[[paste0("log_", col_name)]] <- log(df[[col_name]] + offset)
  }
  
  # 特殊列名处理（带数字开头或特殊字符）
  special_log_cols <- c(
    "1likeRespNum_sumResp", "3likeRespNum_sumResp", "5likeRespNum_sumResp",
    "7likeRespNum_sumResp", "10likeRespNum_sumResp",
    "0mdRespNum_sumResp", "1mdRespNum_sumResp", "2mdRespNum_sumResp",
    "3mdRespNum_sumResp", "4mdRespNum_sumResp", "5mdRespNum_sumResp"
  )
  for (col in special_log_cols) {
    df[[paste0("log_", col)]] <- log(df[[col]] + 1)
  }
  
  # badgeBefore_1Resp 特殊处理（无 +1）
  df$log_badgeBefore_1Resp <- log(df$badgeBefore_1Resp)
  
  # gt1Resp 的 Top10/15/20 使用 Top5 的值（保持原逻辑）
  for (pct in c("10", "15", "20")) {
    df[[paste0("log_masterTop", pct, "pct_gt1Resp")]] <- log(df$masterTop5pct_gt1Resp + 1)
    df[[paste0("log_seniorTop", pct, "pct_gt1Resp")]] <- log(df$seniorTop5pct_gt1Resp + 1)
  }
  
  # ----- 其他变量 -----
  df$response1Resp <- 1 - df$noresponse1Resp
  
  # ----- accepted 区间变量处理 -----
  accepted_ranges <- c(
    "0-inf", "0-100", "101-200", "201-300", "301-400", "401-500",
    "501-600", "601-700", "701-800", "801-900", "901-1000",
    "1001-1100", "1101-1200", "1201-1300", "1301-1400", "1401-inf",
    "0-5", "6-55", "56-290", "291-1500"
  )
  for (rng in accepted_ranges) {
    col_name <- paste0("accepted", rng, "_sumResp")
    df[[col_name]] <- ifelse(is.na(df[[col_name]]), 0, df[[col_name]])
    df[[paste0("log_", col_name)]] <- log(df[[col_name]] + 1)
  }
  
  return(df)
}


#' 时间信息计算函数
calculate_time_info <- function(df, askTime_col, suffix = "") {
  
  
  unique_years <- unique(year(as.Date(df[[askTime_col]])))
  
  df %>%
    mutate(
      !!paste0("year", suffix) := format(as.Date(.data[[askTime_col]]), "%Y"),
      !!paste0("monthofyear", suffix) := as.Date(format(as.Date(.data[[askTime_col]]), "%Y-%m-01")),
      !!paste0("dayofyear", suffix) := as.Date(format(as.Date(.data[[askTime_col]]), "%Y-%m-%d")),
      !!paste0("weekofyear", suffix) := floor_date(.data[[paste0("dayofyear", suffix)]], unit = "weeks"),
      !!paste0("weekofmonth", suffix) := week(.data[[paste0("dayofyear", suffix)]]) - 
        week(floor_date(.data[[paste0("dayofyear", suffix)]], unit = "month")) + 1,
      !!paste0("isWeekend", suffix) := as.integer(wday(.data[[paste0("dayofyear", suffix)]]) %in% c(1, 7))
    )
}


prepare_mechanism_data <- function(
    repo_root,
    question_path = file.path(repo_root, "panel_factory/data/panels/question_panel_MISQ.csv"),
    answer_path = file.path(repo_root, "panel_factory/data/panels/answer_panel_MISQ.csv"),
    tag_path = file.path(repo_root, "panel_factory/data/raw/tagName_classified_GBK.csv")
) {
  question_result <- load_and_process_data(
    data_path = question_path,
    tag_path = tag_path
  )

  analysis_question <- question_result$mydata_AI %>%
    mutate(
      treatment = preAI,
      AI = treatment,
      nohumananswer = ifelse(answer_que == 0, 1, 0),
      qualityAI_fillna = ifelse(treatment == 1, quality1Ans, 0),
      log_textLengthCNAI_fillna = ifelse(treatment == 1, log_textLengthCN1Ans, 0),
      AISimWithAccept_fillna = ifelse(treatment == 1, AISimWithAccept, 0),
      AISimWithOpus47_fillna = ifelse(treatment == 1, AISimWithGT__claude_opus_4_7, 0),
      AISimWithDeepseek_fillna = ifelse(treatment == 1, AISimWithGT__deepseek_v4_pro, 0),
      ans1_ans2_similarity = ifelse(treatment == 1, ai_human1_similarity, human1_human2_similarity),
      answer_que_within7day_other = ifelse(treatment == 0, pmax(answer_que_within7day - 1, 0), answer_que_within7day),
      log_answer_que_within7day_other = log(answer_que_within7day_other + 1),
      has_other_answer = ifelse(answer_que_within7day_other > 0, 1, 0),
      SimWithAccept1Ans = ifelse(treatment == 1, AISimWithAccept, human1SimWithAccept),
      SimWithOpus1Ans = ifelse(treatment == 1, AISimWithGT__claude_opus_4_7, human1SimWithGT__claude_opus_4_7),
      SimWithDeepseek1Ans = ifelse(treatment == 1, AISimWithGT__deepseek_v4_pro, human1SimWithGT__deepseek_v4_pro)
    )

  first_human_reputation <- read_csv(answer_path, show_col_types = FALSE) %>%
    filter(cmnTimeID == 1, !is.na(acceptedBefore_within_all)) %>%
    transmute(
      questionURL,
      acceptedBefore_within_all_firsthuman = acceptedBefore_within_all
    )

  if (anyDuplicated(first_human_reputation$questionURL)) {
    stop("First-human reputation feature is not unique by questionURL")
  }
  if (anyDuplicated(analysis_question$questionURL)) {
    stop("Canonical analysis_question is not unique by questionURL")
  }

  analysis_question <- analysis_question %>%
    left_join(first_human_reputation, by = "questionURL")

  list(
    analysis_question = analysis_question,
    metadata = list(
      question_path = normalizePath(question_path),
      answer_path = normalizePath(answer_path),
      tag_path = normalizePath(tag_path),
      n_question = nrow(analysis_question),
      n_reputation_matched = sum(!is.na(analysis_question$acceptedBefore_within_all_firsthuman)),
      ai_start = "2023-09-13",
      ai_end = "2024-12-30"
    )
  )
}
