# Ground-Truth-Based Content Quality Measure

This note documents the construction of the ground-truth-based content quality variables used in the MISQ analysis. It is intended for methods/appendix disclosure and for handoff to another AI assistant.

## 1. Variable Identity

- Primary feature artifacts
  - `panel_factory/data/features/question_llm_ground_truth_similarity_MISQ.csv`
  - `panel_factory/data/features/question_human1_llm_ground_truth_similarity_MISQ.csv`
  - `panel_factory/data/features/question_human2_llm_ground_truth_similarity_MISQ.csv`
- Final merged panel
  - `panel_factory/data/panels/question_panel_MISQ.csv`
- Grain and merge key
  - One row per question.
  - Merge key: `questionURL`.
- Main variables
  - `AISimWithGT__claude_opus_4_7`: cosine semantic similarity between the AI-generated answer and the Claude-generated ground-truth reference answer.
  - `human1SimWithGT__claude_opus_4_7`: cosine semantic similarity between the first human answer and the same Claude-generated ground-truth reference answer.
  - `human2SimWithGT__claude_opus_4_7`: cosine semantic similarity between the second human answer and the same Claude-generated ground-truth reference answer.
  - `AISimWithGT__deepseek_v4_pro`, `human1SimWithGT__deepseek_v4_pro`, and `human2SimWithGT__deepseek_v4_pro` are constructed analogously using the DeepSeek-generated reference answer.
- Analysis-side aliases in the current R scripts
  - `AISimWithOpus47_fillna = ifelse(treatment == 1, AISimWithGT__claude_opus_4_7, 0)`.
  - `AISimWithDeepseek_fillna = ifelse(treatment == 1, AISimWithGT__deepseek_v4_pro, 0)`.
  - `SimWithOpus1Ans = ifelse(treatment == 1, AISimWithGT__claude_opus_4_7, human1SimWithGT__claude_opus_4_7)`.
  - `SimWithDeepseek1Ans = ifelse(treatment == 1, AISimWithGT__deepseek_v4_pro, human1SimWithGT__deepseek_v4_pro)`.

Interpretation: these variables measure semantic closeness to an LLM-generated reference answer for the same technical question. Higher values indicate that the observed answer is more semantically similar to the generated reference answer. The measure is not a human rating scale; it is a SentenceBERT cosine-similarity score.

## 2. Input Data

- Question universe
  - `panel_factory/data/features/question_intermediate_MISQ.csv`.
  - The source column used for the reference-answer prompt is `question_text`.
- Answer text
  - `panel_factory/data/features/full_answer_intermediate_MISQ.csv`.
  - AI answers are selected using `answer_source == "AI_answer"` and text column `answer_text`.
  - Human answers are selected using `answer_source == "human_answer"` and text column `answer_text`.
- Human-answer ordering
  - `human1` is the human answer with the smallest numeric `resp_id` within a question.
  - `human2` is the human answer with the second-smallest numeric `resp_id` within a question.
  - The scripts store `human1_selection_rule = "min_resp_id"` and `human2_selection_rule = "second_min_resp_id"`.

## 3. Ground-Truth Reference Answer Generation

For each question, the pipeline first generates a concise reference answer using an LLM. This generated answer is treated as a question-specific ground-truth benchmark for later semantic-similarity calculation.

- Prompt version
  - `v1_msq_ground_truth_reference_answer`.
- Default model selection in the generation script
  - Default model slug: `claude_opus_4_7`.
  - Default model name: `anthropic/claude-opus-4.7`.
  - Provider label in the feature file: `custom_api_base`.
  - API base used by the script: `https://claude.tokencode.fun/v1`.
- Additional model available in the current generated data
  - Model slug: `deepseek_v4_pro`.
  - Model name: `deepseek-v4-pro`.
  - Provider label: `deepseek_official`.
  - API base used by the script: `https://api.deepseek.com/v1`.
- Reserved but currently empty model columns
  - `gpt_5_5`, model name `openai/gpt-5.5`.
  - `gemini_pro_preview`, model name `google/gemini-2.5-pro-preview`.
- LLM generation parameters
  - Chat-completion request.
  - `temperature = 0`.
  - `max_tokens = 1200`.
  - request timeout controlled by `QUESTION_GROUND_TRUTH_REQUEST_TIMEOUT`, default `120` seconds.
  - maximum retries: `3`.
  - retry backoff: `2`, `4`, and `8` seconds.
  - maximum parallel workers controlled by `QUESTION_GROUND_TRUTH_MAX_WORKERS`, capped at `10`, default `10`.
- Question truncation before LLM generation
  - The prompt input is capped at `MAX_TEXT_CHARS = 6000`.
  - If `question_text` exceeds this cap, the script keeps the first 3000 characters and last 3000 characters with an omission marker in the middle.
  - This truncation is applied to the question text used to generate the reference answer, not to the answer texts used later in the SentenceBERT similarity calculation.
- Cache behavior
  - Each generated answer is cached as one JSON file per question and model.
  - Cache key format: `q_{question_id}__gt__{model_slug}`, where `question_id` is extracted from the trailing numeric segment of `questionURL`.
  - Claude cache directory: `panel_factory/data/.cache/question_ground_truth_claude_opus_4_7`.
  - DeepSeek cache directory: `panel_factory/data/.cache/question_ground_truth_deepseek_v4_pro`.
  - Human-answer similarity scripts only read these existing caches and do not call the LLM again.
- Sensitive information
  - API keys must not be disclosed in the manuscript or replication notes. Publication materials should report provider, model name, endpoint family/base URL where appropriate, prompt version, and generation parameters, but not secret keys.

Exact prompt used for reference-answer generation:

```text
你是一位技术问答社区中的资深 expert。你的任务不是聊天，也不是头脑风暴，而是为一个具体 technical question 写出 answer。

你的输出目标：
1. 回答必须直接回应 question 的核心 technical problem。
2. 回答必须给出最可能正确、最能解决这个technical问题的解决路径。
3. 如果存在多个可能方向，只保留你判断最主要、最 canonical、最能解决这个technical问题的那一个技术答案，不要并列罗列多种方案。
4. 优先给出 diagnosis、mechanism、key steps、code fix 或 configuration fix 中最关键的部分，但保持 concise。
5. 不要写思考过程，不要写推理说明，不要写“可能”“也许”“可以尝试以下几种方式”这类发散表述。
6. 不要写标题、编号、项目符号、免责声明、寒暄或总结。

请直接根据下面的 question，输出一条 concise、direct、best-effort、single-path 的 technical answer。

=== Question ===
{question_text}
```

## 4. SentenceBERT Similarity Model

- Embedding library
  - `sentence_transformers.SentenceTransformer`.
- Exact SentenceBERT model name used in all three scripts
  - `distiluse-base-multilingual-cased-v1`.
- Similarity utility
  - `sentence_transformers.util.cos_sim`.
- Version note
  - The repository does not currently contain a Python dependency lockfile or environment file recording the exact `sentence-transformers`, `transformers`, or `torch` versions used when the features were generated.
  - The model name is explicitly fixed in the feature scripts. For final replication disclosure, add the package versions from the original execution environment if they can be recovered.

## 5. Computational Procedure

For each question `i` and ground-truth model `m`:

1. Load the generated reference answer `GT_{i,m}` from cache, or generate it from `question_text_i` using the prompt and model settings above.
2. Select the observed answer text:
   - AI quality: `A_i` is the AI answer where `answer_source == "AI_answer"`.
   - First-human quality: `H1_i` is the human answer with the smallest numeric `resp_id`.
   - Second-human quality: `H2_i` is the human answer with the second-smallest numeric `resp_id`.
3. Mark `has_ground_truth__m = 1` if `GT_{i,m}` is non-missing and non-empty; otherwise mark `0`.
4. Mark `has_ai_answer = 1`, `has_human1 = 1`, or `has_human2 = 1` if the corresponding observed answer exists and has non-empty text.
5. Compute a SentenceBERT embedding for the observed answer and the generated reference answer:
   - `e_answer = SentenceBERT(answer_text)`
   - `e_GT = SentenceBERT(GT_{i,m})`
6. Compute cosine similarity:

```text
Similarity(answer, GT) = (e_answer dot e_GT) / (||e_answer|| * ||e_GT||)
```

7. Store the resulting scalar:
   - `AISimWithGT__m = Similarity(A_i, GT_{i,m})`.
   - `human1SimWithGT__m = Similarity(H1_i, GT_{i,m})`.
   - `human2SimWithGT__m = Similarity(H2_i, GT_{i,m})`.
8. If either the observed answer or the ground-truth reference answer is missing or empty, store the similarity as missing.
9. Drop the full generated reference answer text from the final feature CSV; retain audit columns:
   - `has_ground_truth__m`
   - `gt_error_reason__m`
   - `gt_provider__m`
   - `gt_prompt_version__m`
   - `gt_model_name__m`

## 6. Current Generated-Data Audit Snapshot

As of the local files inspected on 2026-08-04:

- `question_llm_ground_truth_similarity_MISQ.csv` contains `12,572` question rows.
- AI answer similarity
  - `AISimWithGT__claude_opus_4_7`: `1,757` non-missing values, mean `0.555478`, standard deviation `0.152061`.
  - `AISimWithGT__deepseek_v4_pro`: `1,713` non-missing values, mean `0.582390`, standard deviation `0.155434`.
  - `AISimWithGT__gpt_5_5` and `AISimWithGT__gemini_pro_preview`: `0` non-missing values.
- Human-answer similarity
  - `human1SimWithGT__claude_opus_4_7`: `10,487` non-missing values, mean `0.454144`, standard deviation `0.194317`.
  - `human1SimWithGT__deepseek_v4_pro`: `10,378` non-missing values, mean `0.447090`, standard deviation `0.181958`.
  - `human2SimWithGT__claude_opus_4_7`: `4,830` non-missing values, mean `0.457641`, standard deviation `0.189782`.
  - `human2SimWithGT__deepseek_v4_pro`: `4,783` non-missing values, mean `0.447846`, standard deviation `0.177979`.
- Cache timing
  - Claude reference answers in the current cache were generated between `2026-05-13T10:15:39Z` and `2026-05-13T17:21:49Z`.
  - DeepSeek reference answers in the current cache were generated between `2026-05-16T05:03:16Z` and `2026-05-17T04:44:53Z`.

## 7. Source-Code Locations

- Ground-truth generation and AI-vs-GT similarity
  - `panel_factory/src/features/build_question_llm_ground_truth_similarity_MISQ.py`.
- First-human-vs-GT similarity
  - `panel_factory/src/features/build_question_human1_llm_ground_truth_similarity_MISQ.py`.
- Second-human-vs-GT similarity
  - `panel_factory/src/features/build_question_human2_llm_ground_truth_similarity_MISQ.py`.
- Question panel merge
  - `panel_factory/src/panels/build_question_panel_MISQ.py`.
- Current analysis-side usage
  - `Projects/MISQ/MISQ round 2/analysis/R/meeting260719_finalized.R`.

