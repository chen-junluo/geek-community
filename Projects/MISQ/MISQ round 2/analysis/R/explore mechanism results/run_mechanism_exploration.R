suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(lfe)
  library(texreg)
})

script_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
if (length(script_arg) != 1) stop("Run this file with Rscript")
script_path <- normalizePath(gsub("~\\+~", " ", sub("^--file=", "", script_arg)))
script_dir <- dirname(script_path)
repo_root <- script_dir
while (!file.exists(file.path(repo_root, ".git"))) {
  parent <- dirname(repo_root)
  if (parent == repo_root) stop("Could not locate repository root")
  repo_root <- parent
}

source(file.path(script_dir, "mechanism_preprocessing.R"))
registry_path <- file.path(script_dir, "mechanism_registry.csv")
registry_all <- read_csv(registry_path, show_col_types = FALSE) %>% arrange(order)
registry <- registry_all

required_registry <- c(
  "spec_id", "indicator_var", "indicator_label", "outcome_var", "outcome_label",
  "split_method", "threshold_family", "boundary_rule", "design", "enabled", "order"
)
if (!all(required_registry %in% names(registry))) stop("Registry columns are incomplete")
if (anyDuplicated(registry$spec_id) || anyDuplicated(registry$order)) stop("Registry IDs and order must be unique")
if (!all(registry$split_method %in% c("median", "mean", "quartile", "quintile", "high_zero"))) stop("Invalid split_method")
if (!all(registry$boundary_rule %in% c("inclusive", "strict"))) stop("Invalid boundary_rule")
if (!all(registry$design %in% c("subgroup", "interaction"))) stop("Invalid design")
if (!all(registry$threshold_family[registry$split_method == "high_zero"] %in% c("median", "mean"))) stop("high_zero requires median or mean threshold_family")
registry <- registry %>% filter(enabled)
spec_filter <- trimws(Sys.getenv("MECHANISM_SPEC_IDS", ""))
if (nzchar(spec_filter)) registry <- registry %>% filter(spec_id %in% trimws(strsplit(spec_filter, ",", fixed = TRUE)[[1]]))
execution_start <- Sys.time()
data_root <- Sys.getenv("MECHANISM_DATA_ROOT", repo_root)
prepared <- prepare_mechanism_data(data_root)
analysis_question <- prepared$analysis_question
controls <- c(
  "log_textLengthCN_ask", "IimgNum_ask", "IaNum_ask", "IblockquoteNum_ask", "ItableNum_ask",
  "lingComp_score", "techJargon_score", "difficulty_score", paste0("category", 1:9),
  "log_age", "log_askBefore", "log_resBefore", "log_accumRep_ask", "accumGold_ask",
  "accumSilver_ask", "accumCopper_ask", paste0("asker_acceptedBefore_allsite_", 1:3, "m"),
  unlist(lapply(1:3, function(m) paste0("asker_nActivityBefore", c("Ask", "Resp", "Comment"), "_allsite_", m, "m")))
)
omit_pattern <- paste(controls, collapse = "|")
base_terms <- c("AI", "AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna)", controls)
report <- character()
failures <- character()
warnings_seen <- character()
audit <- list()
formulas_seen <- character()

add_report <- function(...) report <<- c(report, ...)
checksum <- function(path) unname(tools::md5sum(path))
add_report(
  "REGISTRY-DRIVEN MECHANISM EXPLORATION",
  paste("Timestamp:", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
  paste("Git HEAD:", tryCatch(system2("git", c("-C", repo_root, "rev-parse", "HEAD"), stdout = TRUE), error = function(e) "unavailable")),
  paste("Git status:", paste(tryCatch(system2("git", c("-C", repo_root, "status", "--short"), stdout = TRUE), error = function(e) "unavailable"), collapse = "; ")),
  paste("Question data MD5:", checksum(prepared$metadata$question_path)),
  paste("Answer data MD5:", checksum(prepared$metadata$answer_path)),
  paste("Tag data MD5:", checksum(prepared$metadata$tag_path)),
  paste("Registry MD5:", checksum(registry_path)),
  paste("R:", R.version.string),
  paste("Packages:", paste(vapply(c("readr", "dplyr", "lfe", "texreg"), function(x) paste0(x, "=", as.character(packageVersion(x))), character(1)), collapse = ", ")),
  "", "FROZEN REGISTRY", paste(capture.output(print(registry_all, n = Inf, width = Inf)), collapse = "\n"), ""
)

for (i in seq_len(nrow(registry))) {
  spec <- registry[i, ]
  tryCatch(withCallingHandlers({
    model_vars <- unique(c(spec$outcome_var, spec$indicator_var, "AI", "log_textLengthCNAI_fillna", "AISimWithOpus47_fillna", controls, "dayofyear"))
    missing_vars <- setdiff(model_vars, names(analysis_question))
    if (length(missing_vars)) stop("Missing model variables: ", paste(missing_vars, collapse = ", "))
    eligible <- analysis_question[complete.cases(analysis_question[, model_vars]), , drop = FALSE]
    x <- eligible[[spec$indicator_var]]
    if (!length(x)) stop("No exact-model complete cases")

    if (spec$split_method == "median") cuts <- median(x)
    if (spec$split_method == "mean") cuts <- mean(x)
    if (spec$split_method == "quartile") cuts <- quantile(x, c(.25, .75), names = FALSE)
    if (spec$split_method == "quintile") cuts <- quantile(x, c(.20, .80), names = FALSE)
    if (spec$split_method == "high_zero") {
      cuts <- if (spec$threshold_family == "median") median(x) else mean(x)
    }

    if (spec$split_method %in% c("median", "mean")) {
      low <- x < cuts[1]
      high <- if (spec$boundary_rule == "inclusive") x >= cuts[1] else x > cuts[1]
    } else if (spec$split_method %in% c("quartile", "quintile")) {
      low <- if (spec$boundary_rule == "inclusive") x <= cuts[1] else x < cuts[1]
      high <- if (spec$boundary_rule == "inclusive") x >= cuts[2] else x > cuts[2]
    } else {
      low <- x == 0
      high <- if (spec$boundary_rule == "inclusive") x >= cuts[1] else x > cuts[1]
    }
    if (any(low & high)) stop("Invalid split: high/low overlap")
    if (!any(low) || !any(high)) stop("Invalid split: empty high or low group")
    eligible$group <- factor(ifelse(high, "high", ifelse(low, "low", NA_character_)), levels = c("low", "high"))
    split_data <- eligible[!is.na(eligible$group), , drop = FALSE]

    rhs <- paste(base_terms, collapse = " + ")
    models_to_print <- list()
    if (spec$design == "subgroup") {
      formula_text <- paste0(spec$outcome_var, " ~ ", rhs, " | dayofyear | 0 | 0")
      model_formula <- as.formula(formula_text)
      models_to_print[["Low"]] <- felm(model_formula, data = split_data[split_data$group == "low", , drop = FALSE])
      models_to_print[["High"]] <- felm(model_formula, data = split_data[split_data$group == "high", , drop = FALSE])
      formulas_seen <- c(formulas_seen, paste(spec$spec_id, "Low/High:", formula_text))
    } else {
      formula_text <- paste0(spec$outcome_var, " ~ AI * group + AI:(log_textLengthCNAI_fillna + AISimWithOpus47_fillna) + ", paste(controls, collapse = " + "), " | dayofyear | 0 | 0")
      models_to_print[["Pooled interaction"]] <- felm(as.formula(formula_text), data = split_data)
      formulas_seen <- c(formulas_seen, paste(spec$spec_id, "Pooled:", formula_text))
    }

    cutoff_ties <- sum(x %in% cuts)
    strict_excluded_ties <- if (spec$boundary_rule == "strict") sum((x %in% cuts) & !low & !high) else 0
    inequality <- if (spec$split_method %in% c("median", "mean")) {
      if (spec$boundary_rule == "inclusive") "low: x < c; high: x >= c" else "low: x < c; high: x > c"
    } else if (spec$split_method %in% c("quartile", "quintile")) {
      if (spec$boundary_rule == "inclusive") "low: x <= c_low; high: x >= c_high" else "low: x < c_low; high: x > c_high"
    } else {
      if (spec$boundary_rule == "inclusive") "low: x == 0; high: x >= c" else "low: x == 0; high: x > c"
    }
    cat("\nRUN", spec$spec_id, "|", spec$indicator_label, "->", spec$outcome_label,
        "| split", spec$split_method, spec$threshold_family, "|", spec$boundary_rule,
        "| cutoffs", paste(signif(cuts, 8), collapse = ","), "| low/high/excluded",
        sum(low), sum(high), sum(!low & !high), "\n")
    audit[[length(audit) + 1]] <- paste(
      spec$spec_id, "eligible=", nrow(eligible), "low=", sum(low), "high=", sum(high),
      "middle_excluded=", sum(!low & !high), "cutoff=", paste(signif(cuts, 8), collapse = ","),
      "cutoff_ties=", cutoff_ties, "strict_excluded_cutoff_ties=", strict_excluded_ties,
      "retained_low_share=", signif(sum(low) / nrow(eligible), 6), "retained_high_share=", signif(sum(high) / nrow(eligible), 6),
      "boundary=", spec$boundary_rule, "semantics=", inequality
    )
    table_text <- capture.output(print(screenreg(
      models_to_print, stars = c(0.1, 0.05, 0.01, 0.001), digits = 3,
      dcolumn = TRUE, threeparttable = TRUE, fontsize = "tiny",
      include.fstatistic = TRUE, include.adjrs = FALSE, include.rsquared = FALSE,
      robust = TRUE, include.groups = FALSE, single.row = FALSE, omit.coef = omit_pattern
    )))
    cat(paste(table_text, collapse = "\n"), "\n")
    add_report(paste0("RUN ", spec$spec_id, " [SUCCESS]"), paste(table_text, collapse = "\n"), "")
  }, warning = function(w) {
    warnings_seen <<- c(warnings_seen, paste(spec$spec_id, conditionMessage(w)))
    invokeRestart("muffleWarning")
  }), error = function(e) {
    failures <<- c(failures, paste(spec$spec_id, "[FAILED]", conditionMessage(e)))
    add_report(paste0("RUN ", spec$spec_id, " [FAILED]"), "Model table unavailable", "")
  })
}

execution_end <- Sys.time()
git_sha <- tryCatch(system2("git", c("-C", repo_root, "rev-parse", "HEAD"), stdout = TRUE), error = function(e) "unavailable")
git_dirty <- length(tryCatch(system2("git", c("-C", repo_root, "status", "--porcelain"), stdout = TRUE), error = function(e) "unavailable")) > 0
summary_section <- c(
  "RUN SUMMARY", paste("Execution start:", format(execution_start, "%Y-%m-%d %H:%M:%S %Z")),
  paste("Execution end:", format(execution_end, "%Y-%m-%d %H:%M:%S %Z")), paste("Git SHA:", git_sha), paste("Git dirty:", git_dirty),
  paste("Configured enabled/total:", nrow(registry), "/", nrow(registry_all)), paste("Success:", length(audit)),
  paste("Failed:", length(failures)), "Skipped: 0",
  paste("Question input:", prepared$metadata$question_path, checksum(prepared$metadata$question_path)),
  paste("Answer input:", prepared$metadata$answer_path, checksum(prepared$metadata$answer_path)),
  paste("Tag input:", prepared$metadata$tag_path, checksum(prepared$metadata$tag_path)),
  paste("Registry input:", registry_path, checksum(registry_path)), paste("R:", R.version.string),
  paste("Packages:", paste(vapply(c("readr", "dplyr", "lfe", "texreg"), function(x) paste0(x, "=", as.character(packageVersion(x))), character(1)), collapse = ", ")), ""
)
registry_section <- c("FROZEN REGISTRY + FORMULAS", paste(capture.output(print(registry_all, n = Inf, width = Inf)), collapse = "\n"), formulas_seen, "")
audit_section <- c("SPLIT AUDIT", unlist(audit), "")
model_section <- c("MODEL TABLES", report[grep("^RUN ", report):length(report)], "")
failure_section <- c("FAILURES / WARNINGS", if (length(failures)) failures else "Failures: None", if (length(warnings_seen)) warnings_seen else "Warnings: None")
final_report <- c(summary_section, registry_section, audit_section, model_section, failure_section)
output_dir <- file.path(repo_root, "Projects/MISQ/MISQ round 2/analysis/outputs")
if (!dir.exists(output_dir)) dir.create(output_dir, recursive = TRUE)
listing_before <- list.files(output_dir, all.files = TRUE)
report_path <- file.path(output_dir, paste0("mechanism_exploration_", format(Sys.time(), "%Y%m%d_%H%M%S"), ".txt"))
writeLines(c(paste("Output listing before:", paste(listing_before, collapse = "; ")), final_report), report_path)
listing_after <- list.files(output_dir, all.files = TRUE)
if (length(setdiff(listing_after, listing_before)) != 1 || !basename(report_path) %in% setdiff(listing_after, listing_before)) stop("Output isolation check failed")
cat("Report:", report_path, "\n")
