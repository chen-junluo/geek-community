#!/usr/bin/env python3
"""Calculate reliability for the 11 quality variables across four rating sources.

Artifact:    analysis/validation_reliability
Grain:       quality variable
Merge keys:  variable

Inputs (next to this script by default):
  - llm_score_in_paper.csv
  - llm_score_reviewer1.csv
  - llm_score_reviewer2.csv
  - llm_score_reviewer3.csv

Output (next to this script by default):
  - validation_reliability.csv

Cronbach's alpha reports internal consistency across the four rating sources.
ICC(2,1) and ICC(2,k) report two-way random-effects absolute agreement for a
single rating and the average of all four ratings, respectively.
"""

from __future__ import annotations

import argparse
from itertools import combinations
from pathlib import Path

import numpy as np
import pandas as pd


KEY_COLUMNS = ["questionURL", "ansID"]
SCORE_LABELS = {
    "quality": "Overall quality",
    "clarity_m2": "Clarity",
    "readability_m2": "Readability",
    "accuracy_m2": "Accuracy",
    "relevance_m2": "Relevance",
    "detail_m2": "Level of detail",
    "experience_m2": "Personal experiences",
    "insight_m2": "Personal insights",
    "innovative_m2": "Innovative approaches",
    "alternative_m2": "Alternative solutions",
    "storytelling_m2": "Engaging storytelling",
}
SCORE_COLUMNS = list(SCORE_LABELS)
RATER_NAMES = ["paper", "reviewer1", "reviewer2", "reviewer3"]


def normalize_ans_id(series: pd.Series, source_name: str) -> pd.Series:
    numeric = pd.to_numeric(series, errors="coerce")
    if numeric.isna().any() or not np.allclose(numeric, np.round(numeric)):
        raise ValueError(f"{source_name}: ansID must contain nonmissing integers")
    return numeric.astype("int64")


def load_scores(path: Path, source_name: str) -> pd.DataFrame:
    if not path.is_file():
        raise FileNotFoundError(f"Missing {source_name} score file: {path}")
    data = pd.read_csv(path, encoding="utf-8-sig", low_memory=False)
    required_columns = KEY_COLUMNS + SCORE_COLUMNS
    missing_columns = set(required_columns) - set(data.columns)
    if missing_columns:
        raise ValueError(
            f"{source_name}: missing required columns {sorted(missing_columns)}"
        )

    data = data[required_columns].copy()
    data["questionURL"] = data["questionURL"].astype("string").str.strip()
    if data["questionURL"].isna().any() or data["questionURL"].eq("").any():
        raise ValueError(f"{source_name}: questionURL contains missing values")
    data["ansID"] = normalize_ans_id(data["ansID"], source_name)
    if data.duplicated(KEY_COLUMNS).any():
        duplicated = data.loc[data.duplicated(KEY_COLUMNS, keep=False), KEY_COLUMNS]
        raise ValueError(
            f"{source_name}: duplicate questionURL + ansID keys: "
            f"{duplicated.head(5).to_dict('records')}"
        )

    for variable in SCORE_COLUMNS:
        score = pd.to_numeric(data[variable], errors="coerce")
        if score.isna().any():
            raise ValueError(
                f"{source_name}: {variable} contains missing/non-numeric scores"
            )
        if not np.allclose(score, np.round(score)):
            raise ValueError(f"{source_name}: {variable} must contain integer scores")
        if not score.between(0, 10).all():
            raise ValueError(
                f"{source_name}: {variable} contains scores outside [0, 10]"
            )
        data[variable] = score.astype("int64")
    return data


def require_matching_keys(
    reference: pd.DataFrame, comparison: pd.DataFrame, name: str
) -> None:
    reference_keys = list(reference[KEY_COLUMNS].itertuples(index=False, name=None))
    comparison_keys = list(comparison[KEY_COLUMNS].itertuples(index=False, name=None))
    if set(reference_keys) != set(comparison_keys):
        missing = list(set(reference_keys) - set(comparison_keys))[:5]
        extra = list(set(comparison_keys) - set(reference_keys))[:5]
        raise ValueError(
            f"{name}: key set differs from llm_score_in_paper.csv; "
            f"missing={missing}, extra={extra}"
        )


def cronbach_alpha(ratings: np.ndarray) -> float:
    n_raters = ratings.shape[1]
    total_score = ratings.sum(axis=1)
    total_variance = np.var(total_score, ddof=1)
    if np.isclose(total_variance, 0):
        return np.nan
    rater_variances = np.var(ratings, axis=0, ddof=1)
    return float(
        n_raters
        / (n_raters - 1)
        * (1 - rater_variances.sum() / total_variance)
    )


def icc_two_way_random_absolute(ratings: np.ndarray) -> tuple[float, float]:
    """Return ICC(2,1) and ICC(2,k) using the Shrout-Fleiss ANOVA form."""
    n_subjects, n_raters = ratings.shape
    grand_mean = ratings.mean()
    subject_means = ratings.mean(axis=1)
    rater_means = ratings.mean(axis=0)

    ss_subjects = n_raters * np.sum((subject_means - grand_mean) ** 2)
    ss_raters = n_subjects * np.sum((rater_means - grand_mean) ** 2)
    residuals = (
        ratings
        - subject_means[:, None]
        - rater_means[None, :]
        + grand_mean
    )
    ss_error = np.sum(residuals**2)

    ms_subjects = ss_subjects / (n_subjects - 1)
    ms_raters = ss_raters / (n_raters - 1)
    ms_error = ss_error / ((n_subjects - 1) * (n_raters - 1))

    denominator_single = (
        ms_subjects
        + (n_raters - 1) * ms_error
        + n_raters * (ms_raters - ms_error) / n_subjects
    )
    denominator_average = ms_subjects + (ms_raters - ms_error) / n_subjects
    icc_single = (
        np.nan
        if np.isclose(denominator_single, 0)
        else (ms_subjects - ms_error) / denominator_single
    )
    icc_average = (
        np.nan
        if np.isclose(denominator_average, 0)
        else (ms_subjects - ms_error) / denominator_average
    )
    return float(icc_single), float(icc_average)


def safe_correlation(left: np.ndarray, right: np.ndarray) -> float:
    if np.isclose(np.var(left), 0) or np.isclose(np.var(right), 0):
        return np.nan
    return float(np.corrcoef(left, right)[0, 1])


def build_reliability_table(
    paper_path: Path,
    reviewer1_path: Path,
    reviewer2_path: Path,
    reviewer3_path: Path,
    output_path: Path,
) -> pd.DataFrame:
    score_paths = {
        "paper": paper_path,
        "reviewer1": reviewer1_path,
        "reviewer2": reviewer2_path,
        "reviewer3": reviewer3_path,
    }
    scores = {
        source_name: load_scores(path, source_name)
        for source_name, path in score_paths.items()
    }
    paper = scores["paper"]
    for source_name in RATER_NAMES[1:]:
        require_matching_keys(paper, scores[source_name], source_name)
        scores[source_name] = paper[KEY_COLUMNS].merge(
            scores[source_name], on=KEY_COLUMNS, how="left", validate="one_to_one"
        )

    rows: list[dict[str, str | int | float]] = []
    for variable in SCORE_COLUMNS:
        ratings = np.column_stack(
            [
                scores[source_name][variable].to_numpy(dtype=float)
                for source_name in RATER_NAMES
            ]
        )
        icc_single, icc_average = icc_two_way_random_absolute(ratings)
        rater_scores = {
            source_name: ratings[:, index]
            for index, source_name in enumerate(RATER_NAMES)
        }
        row: dict[str, str | int | float] = {
            "variable": variable,
            "construct": SCORE_LABELS[variable],
            "n": len(ratings),
            "n_raters": len(RATER_NAMES),
        }
        for source_name in RATER_NAMES:
            source_scores = rater_scores[source_name]
            row[f"{source_name}_mean"] = source_scores.mean()
            row[f"{source_name}_sd"] = source_scores.std(ddof=1)
        row.update(
            {
                "cronbach_alpha": cronbach_alpha(ratings),
                "icc_2_1_absolute_agreement": icc_single,
                "icc_2_k_absolute_agreement": icc_average,
            }
        )
        for left_name, right_name in combinations(RATER_NAMES, 2):
            left_scores = rater_scores[left_name]
            right_scores = rater_scores[right_name]
            row[f"corr_{left_name}_{right_name}"] = safe_correlation(
                left_scores, right_scores
            )
            row[f"mae_{left_name}_{right_name}"] = np.mean(
                np.abs(left_scores - right_scores)
            )
        rows.append(row)

    result = pd.DataFrame(rows)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    result.to_csv(
        output_path, index=False, encoding="utf-8-sig", float_format="%.6f"
    )
    print(f"Matched validation rows: {len(paper)}")
    print(f"Variables evaluated: {len(result)}")
    print(f"Saved: {output_path}")
    return result


def parse_args() -> argparse.Namespace:
    script_path = Path(__file__).resolve()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--paper",
        type=Path,
        default=script_path.parent / "llm_score_in_paper.csv",
    )
    parser.add_argument(
        "--reviewer1",
        type=Path,
        default=script_path.parent / "llm_score_reviewer1.csv",
    )
    parser.add_argument(
        "--reviewer2",
        type=Path,
        default=script_path.parent / "llm_score_reviewer2.csv",
    )
    parser.add_argument(
        "--reviewer3",
        type=Path,
        default=script_path.parent / "llm_score_reviewer3.csv",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=script_path.parent / "validation_reliability.csv",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    try:
        build_reliability_table(
            paper_path=args.paper.resolve(),
            reviewer1_path=args.reviewer1.resolve(),
            reviewer2_path=args.reviewer2.resolve(),
            reviewer3_path=args.reviewer3.resolve(),
            output_path=args.output.resolve(),
        )
    except (FileNotFoundError, ValueError) as exc:
        raise SystemExit(f"ERROR: {exc}") from exc


if __name__ == "__main__":
    main()
