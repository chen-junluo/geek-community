#!/usr/bin/env python3
"""Create the reproducible answer-level sample for quality validation.

Artifact:    analysis/random_sample_for_validation
Grain:       answer
Merge keys:  questionURL, ansID

Inputs:
  - Archive/cmn2question_AIGC.csv
  - panel_factory/data/.cache/AIGC_quality_index_comprehensive/*.json
  - panel_factory/data/.cache/AIGC_quality_index_component/*.json

Output (next to this script by default):
  - random_sample_for_validation.csv

The sampling frame keeps records with usable question and answer text and with
both historical score caches available. This guarantees that every sampled
record can later be joined to llm_score_in_paper.csv. Sampling is simple random
sampling without AI/human stratification.
"""

from __future__ import annotations

import argparse
import csv
import json
import random
import re
from decimal import Decimal, InvalidOperation
from pathlib import Path


DEFAULT_RANDOM_SEED = 233
DEFAULT_SAMPLE_SIZE = 100

COMPREHENSIVE_PATTERNS = [
    re.compile(r"Quality score:\s*(\d+)", re.IGNORECASE),
    re.compile(r"Rating:\s*(\d+)", re.IGNORECASE),
    re.compile(r"(\d+)\s+out of", re.IGNORECASE),
    re.compile(r"(\d+)\s*/\s*10", re.IGNORECASE),
    re.compile(r"Step 3:[^\d]+(\d+)", re.IGNORECASE),
]

COMPONENT_LABELS = [
    "Clarity",
    "Readability",
    "Accuracy",
    "Relevance",
    "Level of detail",
    "Personal experiences",
    "Personal insights",
    "Innovative approaches",
    "Alternative solutions",
    "Engaging storytelling",
]


def find_repo_root(script_path: Path) -> Path:
    for candidate in [script_path.parent, *script_path.parents]:
        if (candidate / "panel_factory" / "data").is_dir() and (
            candidate / "Archive" / "cmn2question_AIGC.csv"
        ).is_file():
            return candidate
    raise FileNotFoundError(
        "Could not locate the workspace root containing panel_factory/data and Archive"
    )


def normalize_integer_id(value: str, field_name: str) -> str:
    try:
        number = Decimal(value)
    except (InvalidOperation, TypeError) as exc:
        raise ValueError(f"Invalid {field_name}: {value!r}") from exc
    if number != number.to_integral_value():
        raise ValueError(f"Non-integer {field_name}: {value!r}")
    return str(int(number))


def clean_text(value: str | None) -> str:
    return "" if value is None else value.strip()


def read_response_text(path: Path) -> str:
    with path.open("r", encoding="utf-8") as handle:
        payload = json.load(handle)
    try:
        content = payload["choices"][0]["message"]["content"]
    except (KeyError, IndexError, TypeError) as exc:
        raise ValueError(f"Unexpected cache response schema: {path}") from exc
    return content if isinstance(content, str) else ""


def has_parseable_scores(comprehensive_path: Path, component_path: Path) -> bool:
    comprehensive_text = read_response_text(comprehensive_path)
    if not any(pattern.search(comprehensive_text) for pattern in COMPREHENSIVE_PATTERNS):
        return False
    component_text = read_response_text(component_path)
    return all(
        re.search(
            rf"^\s*{re.escape(label)}\s*:\s*(\d+|N/A|NA)\b",
            component_text,
            re.IGNORECASE | re.MULTILINE,
        )
        for label in COMPONENT_LABELS
    )


def build_sample(
    input_csv: Path,
    comprehensive_cache_dir: Path,
    component_cache_dir: Path,
    output_csv: Path,
    sample_size: int,
    random_seed: int,
) -> None:
    required_columns = {
        "questionURL",
        "title",
        "content_full_text",
        "content_full_text_question",
        "ansID",
        "preAI",
        "cmnID",
        "file_name",
    }
    eligible_rows: list[dict[str, str | int]] = []
    seen_keys: set[tuple[str, str]] = set()
    input_row_count = 0
    excluded_missing_text = 0
    excluded_missing_cache = 0
    excluded_unparseable_cache = 0

    with input_csv.open("r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        if reader.fieldnames is None:
            raise ValueError(f"No CSV header found in {input_csv}")
        missing_columns = required_columns - set(reader.fieldnames)
        if missing_columns:
            raise ValueError(
                f"Missing required columns in {input_csv}: {sorted(missing_columns)}"
            )

        for source_row_number, row in enumerate(reader, start=2):
            input_row_count += 1
            question_url = clean_text(row["questionURL"])
            ans_id = normalize_integer_id(row["ansID"], "ansID")
            key = (question_url, ans_id)
            if key in seen_keys:
                raise ValueError(f"Duplicate questionURL + ansID in input: {key}")
            seen_keys.add(key)

            title = clean_text(row["title"])
            original_question_text = clean_text(row["content_full_text_question"])
            question_text = original_question_text or title
            question_text_source = (
                "content_full_text_question" if original_question_text else "title_fallback"
            )
            answer_text = clean_text(row["content_full_text"])
            if not question_url or not question_text or not answer_text:
                excluded_missing_text += 1
                continue

            file_name = clean_text(row["file_name"])
            expected_file_name = f"{question_url.rsplit('/', 1)[-1]}_{ans_id}.json"
            if file_name != expected_file_name:
                raise ValueError(
                    f"Cache filename mismatch on source row {source_row_number}: "
                    f"expected {expected_file_name}, found {file_name}"
                )
            comprehensive_path = comprehensive_cache_dir / file_name
            component_path = component_cache_dir / file_name
            if not comprehensive_path.is_file() or not component_path.is_file():
                excluded_missing_cache += 1
                continue
            if not has_parseable_scores(comprehensive_path, component_path):
                excluded_unparseable_cache += 1
                continue

            cmn_id = clean_text(row["cmnID"])
            is_ai_answer = int(cmn_id == "")
            pre_ai = int(normalize_integer_id(row["preAI"], "preAI"))
            if is_ai_answer and (pre_ai != 1 or ans_id != "1"):
                raise ValueError(
                    f"Unexpected AI-answer identifiers on source row {source_row_number}"
                )

            eligible_rows.append(
                {
                    "source_row_number": source_row_number,
                    "questionURL": question_url,
                    "ansID": ans_id,
                    "is_ai_answer": is_ai_answer,
                    "question_title": title,
                    "question_text": question_text,
                    "question_text_source": question_text_source,
                    "answer_text": answer_text,
                }
            )

    if sample_size <= 0:
        raise ValueError("sample_size must be positive")
    if sample_size > len(eligible_rows):
        raise ValueError(
            f"Requested {sample_size} rows from only {len(eligible_rows)} eligible rows"
        )

    sampled_rows = random.Random(random_seed).sample(eligible_rows, sample_size)
    output_rows = []
    for sample_order, row in enumerate(sampled_rows, start=1):
        output_rows.append(
            {
                "sample_id": f"V{sample_order:03d}",
                "sample_order": sample_order,
                "random_seed": random_seed,
                **row,
            }
        )

    fieldnames = [
        "sample_id",
        "sample_order",
        "random_seed",
        "source_row_number",
        "questionURL",
        "ansID",
        "is_ai_answer",
        "question_title",
        "question_text",
        "question_text_source",
        "answer_text",
    ]
    output_csv.parent.mkdir(parents=True, exist_ok=True)
    with output_csv.open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(output_rows)

    ai_count = sum(int(row["is_ai_answer"]) for row in output_rows)
    print(f"Input rows: {input_row_count}")
    print(f"Eligible validation rows: {len(eligible_rows)}")
    print(f"Excluded for missing text: {excluded_missing_text}")
    print(f"Excluded for missing paired caches: {excluded_missing_cache}")
    print(f"Excluded for unparseable cached scores: {excluded_unparseable_cache}")
    print(f"Sample rows: {len(output_rows)} (AI={ai_count}, human={len(output_rows) - ai_count})")
    print(f"Random seed: {random_seed}")
    print(f"Saved: {output_csv}")


def parse_args() -> argparse.Namespace:
    script_path = Path(__file__).resolve()
    repo_root = find_repo_root(script_path)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--input",
        type=Path,
        default=repo_root / "Archive" / "cmn2question_AIGC.csv",
    )
    parser.add_argument(
        "--comprehensive-cache-dir",
        type=Path,
        default=(
            repo_root
            / "panel_factory"
            / "data"
            / ".cache"
            / "AIGC_quality_index_comprehensive"
        ),
    )
    parser.add_argument(
        "--component-cache-dir",
        type=Path,
        default=(
            repo_root
            / "panel_factory"
            / "data"
            / ".cache"
            / "AIGC_quality_index_component"
        ),
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=script_path.parent / "random_sample_for_validation.csv",
    )
    parser.add_argument("--sample-size", type=int, default=DEFAULT_SAMPLE_SIZE)
    parser.add_argument("--seed", type=int, default=DEFAULT_RANDOM_SEED)
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    build_sample(
        input_csv=args.input.resolve(),
        comprehensive_cache_dir=args.comprehensive_cache_dir.resolve(),
        component_cache_dir=args.component_cache_dir.resolve(),
        output_csv=args.output.resolve(),
        sample_size=args.sample_size,
        random_seed=args.seed,
    )


if __name__ == "__main__":
    main()
