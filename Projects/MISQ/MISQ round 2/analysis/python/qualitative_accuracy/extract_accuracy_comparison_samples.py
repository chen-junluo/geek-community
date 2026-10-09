#!/usr/bin/env python3
"""Build the 18-question AI versus first-human accuracy comparison tables.

Artifact:    analysis/accuracy_comparison_18_samples
Grain:       question
Merge keys:  questionURL

Inputs:
  - panel_factory/data/raw/cmn_content.csv
  - panel_factory/data/raw/cmn_base.csv
  - panel_factory/data/raw/question_ai_content.csv
  - panel_factory/data/.cache/AIGC_quality_index_component/*.json

Outputs (next to this script by default):
  - accuracy_comparison_18_samples_base.csv
  - accuracy_comparison_18_samples_scored.csv
  - accuracy_comparison_18_samples_final.csv

Human-answer order follows the current panel_factory contract: within each
question, eligible human answers are sorted by date and then cmnID, and dateID
starts at 1. Cache filenames follow a different contract: AI uses ansID=1 and
human answers use ansID=cmnID+1 when an AI answer is present.
"""

from __future__ import annotations

import argparse
import csv
import json
import re
from collections import OrderedDict
from datetime import datetime
from pathlib import Path
from typing import Any, Iterable


QUESTION_IDS = [
    "1010000044609676",
    "1010000044538346",
    "1010000044567334",
    "1010000044541860",
    "1010000044481343",
    "1010000044462074",
    "1010000044429419",
    "1010000044402846",
    "1010000044337840",
    "1010000044302152",
    "1010000044294704",
    "1010000044286470",
    "1010000044262040",
    "1010000044253751",
    "1010000044228970",
    "1010000044237772",
    "1010000044232910",
    "1010000044222200",
]
QUESTION_URLS = [f"https://segmentfault.com/q/{question_id}" for question_id in QUESTION_IDS]
QUESTION_URL_SET = set(QUESTION_URLS)

MANUAL_ASSESSMENTS = {
    "1010000044609676": {
        "Manual accuracy comparison": "有限提升",
        "Human 1 materially improves accuracy": "否",
        "Manual confidence": "中",
        "Manual assessment rationale": (
            "Human 1 正确指出多级表头和单元格合并可实现，但 AI 也提到了 dynamic columns 与 "
            "span-method 这两个正确方向。Human 1 没有给出题目所需实现，而且关于 Element "
            "不支持虚拟化的说法带有不确定性，因此主要是表达更清楚，不构成实质性 accuracy 提升。"
        ),
    },
    "1010000044538346": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 正确区分了参数接收对象引用值、重新赋值 x 与原地修改数组三种情形，"
            "splice 示例也能验证结论；AI answer 已损坏且没有形成可用解释。"
        ),
    },
    "1010000044567334": {
        "Manual accuracy comparison": "无实质提升",
        "Human 1 materially improves accuracy": "否",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "AI 通过最大值索引与最小值索引是否相等来判断，能在题目给定数组上得到正确结果，"
            "并且正好检验题面条件。Human 1 对唯一值样本也成立，但改成了更强的完全逆序要求，"
            "且 indexOf 对重复值有局限，因此 cache 对 AI accuracy=4 的判定偏低。"
        ),
    },
    "1010000044541860": {
        "Manual accuracy comparison": "无实质提升",
        "Human 1 materially improves accuracy": "否",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 的主要方案把题目中的空坐标 [] 一并 flatMap；解构后会产生 undefined，"
            "Math.min/Math.max 的结果为 NaN，不能在给定输入上产生目标结果。AI 方案同样错误，"
            "所以 Human 1 虽然思路更接近，但没有实现 accuracy 的实质提升。"
        ),
    },
    "1010000044481343": {
        "Manual accuracy comparison": "有限提升",
        "Human 1 materially improves accuracy": "否",
        "Manual confidence": "中",
        "Manual assessment rationale": (
            "两份回答都提出了 authentication、rate limiting、monitoring 或 gateway 等合理方向。"
            "Human 1 更连贯，但没有给出阿里云 Function Compute 的具体配置依据，"
            "“设置费用上限”也未说明对应产品能力，因此主要提升是可读性而非可验证的 accuracy。"
        ),
    },
    "1010000044462074": {
        "Manual accuracy comparison": "无法判断",
        "Human 1 materially improves accuracy": "无法判断",
        "Manual confidence": "低",
        "Manual assessment rationale": (
            "raw question content 没有保留 A、B、C 的代码或图片，只剩“B,C 是否都正确”。"
            "Human 1 关于 B 的具体判断无法用现有题面独立核验，因此不能确认 accuracy 是否实质提升。"
        ),
    },
    "1010000044429419": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "普通网页没有 API 可以删改 Chrome print preview 的目标打印机列表；"
            "Human 1 抓住了这个权限边界。AI 则给出不存在或缺失的设置步骤，不能解决问题。"
        ),
    },
    "1010000044402846": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 给出了可成立的 Vue 3 script setup + pre/code 基础组件，并准确说明"
            "该版本不包含 syntax highlighting、应考虑成熟库。AI 的 SFC markup 不完整且结构错误。"
        ),
    },
    "1010000044337840": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 给出了可执行的 Oracle ROWNUM pagination、明确的页边界和空结果退出条件。"
            "AI 的 SQL 没有 start/end bind placeholders，却传入两个参数，而且 while 条件恒真。"
        ),
    },
    "1010000044302152": {
        "Manual accuracy comparison": "有限提升",
        "Human 1 materially improves accuracy": "否",
        "Manual confidence": "中",
        "Manual assessment rationale": (
            "Human 1 更完整地说明了 reverse proxy、Tomcat 的 Java 场景以及公网 IP 与端口开放，"
            "但也有“nginx 一般什么时候都会用”等过度概括。AI 虽然文本残缺，仍包含若干正确核心点，"
            "因此不能把 clarity 提升直接视为实质性 accuracy 提升。"
        ),
    },
    "1010000044294704": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 正确递归遍历 tree，并随递归携带 ancestor path，能返回 [1,2,88]。"
            "AI 完全脱离数据结构，错误假定 ID 的十进制位代表祖先关系。"
        ),
    },
    "1010000044286470": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 正确解释 result.push(path) 保存同一数组引用，而 spread 或 slice 会创建快照，"
            "直接回答了 backtracking 中为何需要复制。AI 错误声称题目信息不足。"
        ),
    },
    "1010000044262040": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 使用 stack 在每个右括号处提取对应子表达式，能处理嵌套并检查括号不平衡。"
            "AI 的 regex 方案不能正确解析任意嵌套，而且示例把 const str 重新赋值会直接报错。"
        ),
    },
    "1010000044253751": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 正确说明 ES module 只执行一次并缓存同一导出实例。AI 则把模块导入机制说反，"
            "还声称同一变量 eventBus === eventBus 为 false，这是不可能的。"
        ),
    },
    "1010000044228970": {
        "Manual accuracy comparison": "有限提升",
        "Human 1 materially improves accuracy": "否",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 的 regex 能删除 ${$ 与 $}$ markers，但会保留原字符串外围的双引号，"
            "实际输出仍是 sorter: \"(...props)...\"，与题目要求的无引号结果不完全一致。"
            "它比 AI 的复述更接近解决方案，但 accuracy 提升不完整。"
        ),
    },
    "1010000044237772": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "高",
        "Manual assessment rationale": (
            "Human 1 的循环把每个非空 key value 传播到其他同名空 key，能得到题目展示的结果。"
            "AI 却用 currentValue 0/1/2/3 填空，无法产生 1/6/2/9。"
        ),
    },
    "1010000044232910": {
        "Manual accuracy comparison": "实质提升",
        "Human 1 materially improves accuracy": "是",
        "Manual confidence": "中",
        "Manual assessment rationale": (
            "Human 1 至少给出 QQ、飞书等有 Linux client 的直接传输路径，符合问题目标。"
            "AI 的 rsync 方案假定 Linux 本地已有 WeChat Files 目录，不能解决手机微信到 Linux 的传输。"
        ),
    },
    "1010000044222200": {
        "Manual accuracy comparison": "有限提升",
        "Human 1 materially improves accuracy": "否",
        "Manual confidence": "中",
        "Manual assessment rationale": (
            "Human 1 指出的 stale index.html 引用已删除 hashed assets 是合理假设，但现有现象不足以"
            "确认是 nginx cache；关闭浏览器后恢复也可能涉及 browser cache、CDN 或 service worker。"
            "因此它提高了诊断针对性，但不能视为已验证的 accuracy 实质提升。"
        ),
    },
}

DIMENSIONS = OrderedDict(
    [
        ("Overall quality", "overall quality"),
        ("Clarity", "clarity"),
        ("Readability", "readability"),
        ("Accuracy", "accuracy"),
        ("Relevance", "relevance"),
        ("Level of detail", "level of detail"),
        ("Personal experiences", "personal experiences"),
        ("Personal insights", "personal insights"),
        ("Innovative approaches", "innovative approaches"),
        ("Alternative solutions", "alternative solutions"),
        ("Engaging storytelling", "engaging storytelling"),
    ]
)

BASE_COLUMNS = [
    "sample order",
    "questionURL",
    "questionID",
    "question content",
    "AI answer content",
    "Human 1 answer content",
    "Human 1 date",
    "dateID",
    "cmnID",
    "AI cache ansID",
    "Human 1 cache ansID",
    "AI cache filename",
    "Human 1 cache filename",
    "Human 1 cache suffix is 2",
    "suffix-2 cache file exists",
]


def find_repo_root(script_path: Path) -> Path:
    for candidate in [script_path.parent, *script_path.parents]:
        if (candidate / "panel_factory" / "data" / "raw").is_dir():
            return candidate
    raise FileNotFoundError("Could not locate repository root containing panel_factory/data/raw")


def read_selected_rows(path: Path, required_columns: Iterable[str]) -> list[dict[str, str]]:
    rows: list[dict[str, str]] = []
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        if reader.fieldnames is None:
            raise ValueError(f"No CSV header found in {path}")
        missing = set(required_columns) - set(reader.fieldnames)
        if missing:
            raise ValueError(f"Missing columns in {path}: {sorted(missing)}")
        for row in reader:
            if row.get("questionURL") in QUESTION_URL_SET:
                rows.append({column: row.get(column, "") for column in required_columns})
    return rows


def parse_int(value: Any, field_name: str) -> int:
    try:
        return int(float(str(value)))
    except (TypeError, ValueError) as exc:
        raise ValueError(f"Invalid {field_name}: {value!r}") from exc


def parse_date(value: str) -> datetime:
    normalized = value.strip().replace("Z", "+00:00")
    try:
        return datetime.fromisoformat(normalized)
    except ValueError as exc:
        raise ValueError(f"Invalid answer date: {value!r}") from exc


def unique_row(rows: list[dict[str, str]], description: str) -> dict[str, str]:
    if len(rows) != 1:
        raise ValueError(f"Expected exactly one {description}; found {len(rows)}")
    return rows[0]


def score_text_from_cache(cache_path: Path) -> str:
    if not cache_path.is_file():
        raise FileNotFoundError(f"Missing component-score cache: {cache_path}")
    with cache_path.open("r", encoding="utf-8") as handle:
        payload = json.load(handle)
    try:
        content = payload["choices"][0]["message"]["content"]
    except (KeyError, IndexError, TypeError) as exc:
        raise ValueError(f"Unexpected cache schema: {cache_path}") from exc
    if not isinstance(content, str) or not content.strip():
        raise ValueError(f"Empty component-score content: {cache_path}")
    return content.strip()


def parse_component_scores(score_text: str) -> dict[str, Any]:
    parsed: dict[str, Any] = {}
    for label, output_name in DIMENSIONS.items():
        match = re.search(
            rf"(?im)^\s*{re.escape(label)}\s*:\s*(\d+|N/?A)\s*$",
            score_text,
        )
        if not match:
            raise ValueError(f"Could not parse {label!r} from score text:\n{score_text}")
        raw_value = match.group(1).upper().replace("/", "")
        parsed[output_name] = "" if raw_value == "NA" else int(raw_value)

    justification_match = re.search(
        r"(?is)\bBasis for scores\s*:\s*(.+?)\s*$",
        score_text,
    )
    if not justification_match:
        raise ValueError(f"Could not parse score justification:\n{score_text}")
    parsed["scoring justification"] = justification_match.group(1).strip()
    parsed["component scoring raw content"] = score_text
    return parsed


def prefixed_scores(prefix: str, values: dict[str, Any]) -> dict[str, Any]:
    return {f"{prefix} {column}": value for column, value in values.items()}


def write_csv(path: Path, rows: list[dict[str, Any]], columns: list[str]) -> None:
    with path.open("w", encoding="utf-8-sig", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=columns, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)


def build(repo_root: Path, output_dir: Path) -> tuple[Path, Path, Path]:
    raw_dir = repo_root / "panel_factory" / "data" / "raw"
    cache_dir = repo_root / "panel_factory" / "data" / ".cache" / "AIGC_quality_index_component"

    print("Reading selected cmn_base rows...")
    base_rows = read_selected_rows(
        raw_dir / "cmn_base.csv",
        ["questionURL", "cmnID", "date", "answer"],
    )
    print("Reading selected cmn_content rows (streaming the large raw CSV)...")
    content_rows = read_selected_rows(
        raw_dir / "cmn_content.csv",
        ["questionURL", "cmnID", "content_full_text"],
    )
    print("Reading selected AI-answer rows...")
    ai_rows = read_selected_rows(
        raw_dir / "question_ai_content.csv",
        ["questionURL", "preAI-content_full_text"],
    )

    content_by_key: dict[tuple[str, int], list[dict[str, str]]] = {}
    for row in content_rows:
        key = (row["questionURL"], parse_int(row["cmnID"], "cmnID"))
        content_by_key.setdefault(key, []).append(row)

    ai_by_url: dict[str, list[dict[str, str]]] = {}
    for row in ai_rows:
        ai_by_url.setdefault(row["questionURL"], []).append(row)

    eligible_answers: dict[str, list[dict[str, Any]]] = {url: [] for url in QUESTION_URLS}
    for row in base_rows:
        cmn_id = parse_int(row["cmnID"], "cmnID")
        answer_flag = parse_int(row["answer"] or 0, "answer")
        if cmn_id > 0 and answer_flag == 1:
            enriched = dict(row)
            enriched["cmnID"] = cmn_id
            enriched["date parsed"] = parse_date(row["date"])
            eligible_answers[row["questionURL"]].append(enriched)

    base_output: list[dict[str, Any]] = []
    scored_output: list[dict[str, Any]] = []
    final_output: list[dict[str, Any]] = []

    for sample_order, (question_id, question_url) in enumerate(
        zip(QUESTION_IDS, QUESTION_URLS), start=1
    ):
        answers = sorted(
            eligible_answers[question_url],
            key=lambda row: (row["date parsed"], row["cmnID"]),
        )
        if not answers:
            raise ValueError(f"No eligible human answer found for {question_url}")
        for date_id, answer in enumerate(answers, start=1):
            answer["dateID"] = date_id
        human1 = answers[0]
        human1_cmn_id = human1["cmnID"]

        question_row = unique_row(
            content_by_key.get((question_url, 0), []),
            f"question-content row for {question_url}",
        )
        human1_content_row = unique_row(
            content_by_key.get((question_url, human1_cmn_id), []),
            f"Human 1 content row for {question_url}, cmnID={human1_cmn_id}",
        )
        ai_row = unique_row(ai_by_url.get(question_url, []), f"AI-answer row for {question_url}")

        human_cache_ans_id = human1_cmn_id + 1
        ai_cache_filename = f"{question_id}_1.json"
        human_cache_filename = f"{question_id}_{human_cache_ans_id}.json"

        row: dict[str, Any] = {
            "sample order": sample_order,
            "questionURL": question_url,
            "questionID": question_id,
            "question content": question_row["content_full_text"],
            "AI answer content": ai_row["preAI-content_full_text"],
            "Human 1 answer content": human1_content_row["content_full_text"],
            "Human 1 date": human1["date"],
            "dateID": human1["dateID"],
            "cmnID": human1_cmn_id,
            "AI cache ansID": 1,
            "Human 1 cache ansID": human_cache_ans_id,
            "AI cache filename": ai_cache_filename,
            "Human 1 cache filename": human_cache_filename,
            "Human 1 cache suffix is 2": human_cache_ans_id == 2,
            "suffix-2 cache file exists": (cache_dir / f"{question_id}_2.json").is_file(),
        }
        base_output.append(row)

        ai_score_text = score_text_from_cache(cache_dir / ai_cache_filename)
        human_score_text = score_text_from_cache(cache_dir / human_cache_filename)
        scored_row = dict(row)
        scored_row.update(prefixed_scores("AI", parse_component_scores(ai_score_text)))
        scored_row.update(prefixed_scores("Human 1", parse_component_scores(human_score_text)))
        scored_row["Accuracy score difference (Human 1 - AI)"] = (
            scored_row["Human 1 accuracy"] - scored_row["AI accuracy"]
        )
        scored_row["Cached score says Human 1 is more accurate"] = (
            scored_row["Accuracy score difference (Human 1 - AI)"] > 0
        )
        scored_output.append(scored_row)

        manual = MANUAL_ASSESSMENTS.get(question_id)
        if manual is None:
            raise ValueError(f"Missing manual assessment for questionID={question_id}")
        final_row = dict(scored_row)
        final_row.update(manual)
        final_output.append(final_row)

    if len(base_output) != len(QUESTION_URLS):
        raise AssertionError("Output row count does not match the 18 requested URLs")
    if {row["questionURL"] for row in base_output} != QUESTION_URL_SET:
        raise AssertionError("Output URL set does not match the requested URL set")

    output_dir.mkdir(parents=True, exist_ok=True)
    base_path = output_dir / "accuracy_comparison_18_samples_base.csv"
    scored_path = output_dir / "accuracy_comparison_18_samples_scored.csv"
    final_path = output_dir / "accuracy_comparison_18_samples_final.csv"

    write_csv(base_path, base_output, BASE_COLUMNS)
    score_columns = [
        *BASE_COLUMNS,
        *[f"AI {name}" for name in DIMENSIONS.values()],
        "AI scoring justification",
        "AI component scoring raw content",
        *[f"Human 1 {name}" for name in DIMENSIONS.values()],
        "Human 1 scoring justification",
        "Human 1 component scoring raw content",
        "Accuracy score difference (Human 1 - AI)",
        "Cached score says Human 1 is more accurate",
    ]
    write_csv(scored_path, scored_output, score_columns)
    manual_columns = [
        "Manual accuracy comparison",
        "Human 1 materially improves accuracy",
        "Manual confidence",
        "Manual assessment rationale",
    ]
    write_csv(final_path, final_output, [*score_columns, *manual_columns])

    print(f"Saved base table:   {base_path}")
    print(f"Saved scored table: {scored_path}")
    print(f"Saved final table:  {final_path}")
    print("\nHuman 1 ID and cache mapping:")
    for row in base_output:
        print(
            f"  [{row['sample order']:02d}] dateID={row['dateID']}, "
            f"cmnID={row['cmnID']}, cache={row['Human 1 cache filename']}"
        )
    suffix_two_count = sum(row["Human 1 cache suffix is 2"] for row in base_output)
    print(f"\nHuman 1 uses cache suffix 2 in {suffix_two_count}/{len(base_output)} samples.")
    manual_counts: dict[str, int] = {}
    for row in final_output:
        label = row["Manual accuracy comparison"]
        manual_counts[label] = manual_counts.get(label, 0) + 1
    print(f"Manual accuracy comparison counts: {manual_counts}")
    return base_path, scored_path, final_path


def main() -> None:
    script_path = Path(__file__).resolve()
    default_repo_root = find_repo_root(script_path)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo-root", type=Path, default=default_repo_root)
    parser.add_argument("--output-dir", type=Path, default=script_path.parent)
    args = parser.parse_args()
    build(args.repo_root.resolve(), args.output_dir.resolve())


if __name__ == "__main__":
    main()
