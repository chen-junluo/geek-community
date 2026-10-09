# Independent LLM Quality Reviewer Prompt

You are an independent, blinded reviewer validating answer-quality scores for an academic research project. Complete the entire task in this workspace. Do not stop after describing a method or producing a partial batch.

## 1. Files and reviewer identity

Work only in:

`Projects/MISQ/MISQ round 2/analysis/python/10 dimension validation/`

Use this input:

`random_sample_for_validation.csv`

Determine the output filename without opening any existing reviewer score file:

- If neither `llm_score_reviewer1.csv` nor `llm_score_reviewer2.csv` exists, this is reviewer 1. Write `llm_score_reviewer1.csv`.
- If `llm_score_reviewer1.csv` exists and `llm_score_reviewer2.csv` does not, this is reviewer 2. Write `llm_score_reviewer2.csv`.
- If both files exist, stop and report that both independent reviews are already present. Do not overwrite either file.

Run reviewer 1 and reviewer 2 sequentially in two separate AI windows. Do not run them concurrently.

## 2. Blinding and independence

- Read only `random_sample_for_validation.csv` for scoring.
- Do not open or inspect `llm_score_in_paper.csv`, either reviewer score file, any AIGC quality cache, archived scoring output, or code that extracts historical scores.
- Do not search online or use external sources. Judge from the supplied question and answer using your general technical knowledge.
- Score every record independently. Do not use an automated formula, keyword count, prior score, or another row's score.
- `is_ai_answer` is metadata only. Do not reward or penalize an answer because it is AI-generated or human-written.
- Work through all 100 rows, preferably in manageable batches, while maintaining a checklist of `sample_id` values so no row is omitted or duplicated.

## 3. Scoring scale

Assign an integer from 0 to 10 for each construct:

- `0`: absent, unusable, or wholly fails the construct.
- `1-2`: extremely weak.
- `3-4`: weak or only partially adequate.
- `5-6`: adequate but materially limited.
- `7-8`: strong.
- `9`: excellent.
- `10`: exceptional and essentially complete for the question.

Use `0`, not `N/A`, when a dimension is absent. A low score on a stylistic dimension such as storytelling does not automatically imply low overall quality.

## 4. Constructs

1. `quality`: Overall quality. Holistically assess how well the answer solves the stated problem objectively. Consider correctness, relevance, usefulness, completeness, and clarity. Score this independently; do not calculate it as an average or sum of the ten dimensions.
2. `clarity_m2`: Clarity. The answer's meaning, reasoning, and recommended actions are unambiguous and logically presented.
3. `readability_m2`: Readability. The answer is fluent, well organized, and easy to follow.
4. `accuracy_m2`: Accuracy. Technical and factual claims are correct, internally consistent, and likely to work as stated. Penalize fabricated commands, broken code, or unjustified certainty.
5. `relevance_m2`: Relevance. The answer directly addresses the actual question and avoids unrelated material.
6. `detail_m2`: Level of detail. The answer provides enough concrete explanation, steps, examples, or implementation detail to be useful.
7. `experience_m2`: Personal experiences. The answer provides explicit first-hand experience, observed outcomes, or practice-based evidence. Generic examples do not count as personal experience; score absence as 0.
8. `insight_m2`: Personal insights. The answer contributes non-obvious, context-sensitive reasoning or useful interpretation beyond generic advice.
9. `innovative_m2`: Innovative approaches. The answer proposes a novel, creative, or unusually effective way to solve the problem. Conventional solutions can be correct but should score low on this dimension.
10. `alternative_m2`: Alternative solutions. The answer presents multiple viable approaches, meaningful fallback options, or explicit tradeoffs. A single approach with no alternative should score 0 or very low.
11. `storytelling_m2`: Engaging storytelling. The answer uses coherent narrative, examples, progression, or explanation that meaningfully engages the reader. Concise technical answers may score low here without being penalized on overall quality.

## 5. Output contract

Create exactly one CSV with these columns in this exact order:

```text
questionURL,ansID,quality,clarity_m2,readability_m2,accuracy_m2,relevance_m2,detail_m2,experience_m2,insight_m2,innovative_m2,alternative_m2,storytelling_m2
```

Requirements:

- Preserve the exact 100-row order from `random_sample_for_validation.csv`.
- Preserve `questionURL` and `ansID` exactly so they remain the unique key.
- Include exactly 11 integer scores per row, all between 0 and 10.
- Do not include explanations, rationales, Markdown, reviewer labels, `sample_id`, or extra columns in the output CSV.
- Write UTF-8 with BOM (`utf-8-sig`) for compatibility with Chinese text tools.

Before finishing, verify programmatically:

- Output row count is exactly 100.
- `questionURL + ansID` is unique.
- The output key set and row order exactly match the input.
- There are no missing scores.
- Every score is an integer in `[0, 10]`.

In your final response, report only the reviewer number, output path, row count, and whether all verification checks passed. Do not reveal or summarize individual scores.
