#!/usr/bin/env python3
"""Extract the 11 answer-quality scores currently used for validation.

Artifact:    analysis/llm_score_in_paper
Grain:       answer
Merge keys:  questionURL, ansID

Inputs:
  - random_sample_for_validation.csv
  - panel_factory/data/.cache/AIGC_quality_index_comprehensive/*.json
  - panel_factory/data/.cache/AIGC_quality_index_component/*.json

Output (next to this script by default):
  - llm_score_in_paper.csv

The output contains one overall score (`quality`) from the comprehensive cache
and ten dimension scores (`*_m2`) from the component cache. The component
cache's separate overall score (`quality_m2`) is intentionally excluded so the
output has exactly 11 score variables. As in the current panel builders,
component N/A values are coded as zero. Output rows and row order exactly match
the validation sample; missing or unparseable scores cause a hard failure.
"""

from __future__ import annotations

import argparse
import csv
import json
import re
from collections import OrderedDict
from decimal import Decimal, InvalidOperation
from pathlib import Path
from typing import Any


COMPREHENSIVE_PATTERNS = [
    re.compile(r"Quality score:\s*(\d+)", re.IGNORECASE),
    re.compile(r"Rating:\s*(\d+)", re.IGNORECASE),
    re.compile(r"(\d+)\s+out of", re.IGNORECASE),
    re.compile(r"(\d+)\s*/\s*10", re.IGNORECASE),
    re.compile(r"Step 3:[^\d]+(\d+)", re.IGNORECASE),
]

COMPONENT_DIMENSIONS = OrderedDict(
    [
        ("Clarity", "clarity_m2"),
        ("Readability", "readability_m2"),
        ("Accuracy", "accuracy_m2"),
        ("Relevance", "relevance_m2"),
        ("Level of detail", "detail_m2"),
        ("Personal experiences", "experience_m2"),
        ("Personal insights", "insight_m2"),
        ("Innovative approaches", "innovative_m2"),
        ("Alternative solutions", "alternative_m2"),
        ("Engaging storytelling", "storytelling_m2"),
    ]
)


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


def read_response_text(path: Path) -> str:
    with path.open("r", encoding="utf-8") as handle:
        payload: dict[str, Any] = json.load(handle)
    try:
        content = payload["choices"][0]["message"]["content"]
    except (KeyError, IndexError, TypeError) as exc:
        raise ValueError(f"Unexpected cache response schema: {path}") from exc
    if not isinstance(content, str) or not content.strip():
        raise ValueError(f"Empty cache response content: {path}")
    return content


def validate_score(score: int, variable: str, path: Path) -> int:
    if not 0 <= score <= 10:
        raise ValueError(f"Out-of-range {variable}={score} in {path}")
    return score


def extract_comprehensive_quality(text: str, path: Path) -> int:
    for pattern in COMPREHENSIVE_PATTERNS:
        match = pattern.search(text)
        if match:
            return validate_score(int(match.group(1)), "quality", path)
    raise ValueError(f"Could not parse comprehensive quality score from {path}")


def extract_component_score(text: str, label: str, variable: str, path: Path) -> int:
    pattern = re.compile(
        rf"^\s*{re.escape(label)}\s*:\s*(\d+|N/A|NA)\b",
        re.IGNORECASE | re.MULTILINE,
    )
    match = pattern.search(text)
    if not match:
        raise ValueError(f"Could not parse {variable} from {path}")
    raw_score = match.group(1)
    score = int(raw_score) if raw_score.isdigit() else 0
    return validate_score(score, variable, path)


def extract_scores(
    input_csv: Path,
    comprehensive_cache_dir: Path,
    component_cache_dir: Path,
    output_csv: Path,
) -> None:
    required_columns = {"questionURL", "ansID"}
    output_rows: list[dict[str, str | int]] = []
    seen_keys: set[tuple[str, str]] = set()
    input_row_count = 0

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
            question_url = row["questionURL"].strip()
            ans_id = normalize_integer_id(row["ansID"], "ansID")
            key = (question_url, ans_id)
            if key in seen_keys:
                raise ValueError(f"Duplicate questionURL + ansID in input: {key}")
            seen_keys.add(key)

            file_name = f"{question_url.rsplit('/', 1)[-1]}_{ans_id}.json"
            comprehensive_path = comprehensive_cache_dir / file_name
            component_path = component_cache_dir / file_name
            if not comprehensive_path.is_file():
                raise FileNotFoundError(
                    f"Missing comprehensive cache for sample row {source_row_number}: "
                    f"{comprehensive_path}"
                )
            if not component_path.is_file():
                raise FileNotFoundError(
                    f"Missing component cache for sample row {source_row_number}: "
                    f"{component_path}"
                )

            comprehensive_text = read_response_text(comprehensive_path)
            component_text = read_response_text(component_path)
            comprehensive_quality = extract_comprehensive_quality(
                comprehensive_text, comprehensive_path
            )

            output_row: dict[str, str | int] = {
                "questionURL": question_url,
                "ansID": ans_id,
                "quality": comprehensive_quality,
            }
            for label, variable in COMPONENT_DIMENSIONS.items():
                output_row[variable] = extract_component_score(
                    component_text, label, variable, component_path
                )
            output_rows.append(output_row)

    if not output_rows:
        raise ValueError("No complete paired cache records were extracted")
    if len(output_rows) != input_row_count:
        raise AssertionError(
            f"Output row count {len(output_rows)} does not match sample row count "
            f"{input_row_count}"
        )

    fieldnames = ["questionURL", "ansID", "quality", *COMPONENT_DIMENSIONS.values()]
    output_csv.parent.mkdir(parents=True, exist_ok=True)
    with output_csv.open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(output_rows)

    print(f"Validation sample rows: {input_row_count}")
    print(f"Score rows written: {len(output_rows)}")
    print("Sample and score key order: identical")
    print(f"Saved: {output_csv}")


def parse_args() -> argparse.Namespace:
    script_path = Path(__file__).resolve()
    repo_root = find_repo_root(script_path)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--input",
        type=Path,
        default=script_path.parent / "random_sample_for_validation.csv",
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
        default=script_path.parent / "llm_score_in_paper.csv",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    extract_scores(
        input_csv=args.input.resolve(),
        comprehensive_cache_dir=args.comprehensive_cache_dir.resolve(),
        component_cache_dir=args.component_cache_dir.resolve(),
        output_csv=args.output.resolve(),
    )


if __name__ == "__main__":
    main()
