"""Derive candidate EMG ENV thresholds from labelled REST and ACTIVE CSV traces.

This tool never fabricates sensor readings. It only calculates candidates from
user-supplied captures and refuses to suggest thresholds when percentile bands
overlap or there is insufficient separation.
"""
from __future__ import annotations

import argparse
import csv
import json
import math
from pathlib import Path


def load_env_values(path: Path) -> list[int]:
    with path.open(newline="", encoding="utf-8-sig") as stream:
        reader = csv.DictReader(stream)
        fields = reader.fieldnames or []
        column = "emg_env" if "emg_env" in fields else "env" if "env" in fields else None
        if column is None:
            raise ValueError(f"{path}: expected an 'emg_env' or 'env' column")
        values = []
        for row_number, row in enumerate(reader, start=2):
            try:
                value = int(row[column])
            except (TypeError, ValueError) as exc:
                raise ValueError(f"{path}:{row_number}: invalid ENV value") from exc
            if not 0 <= value <= 4095:
                raise ValueError(f"{path}:{row_number}: ENV must be in the 12-bit ADC range 0..4095")
            values.append(value)
    if len(values) < 20:
        raise ValueError(f"{path}: need at least 20 ENV samples; found {len(values)}")
    return values


def percentile(values: list[int], pct: float) -> int:
    ordered = sorted(values)
    index = max(0, min(len(ordered) - 1, math.ceil((pct / 100.0) * len(ordered)) - 1))
    return ordered[index]


def median(values: list[int]) -> int:
    return percentile(values, 50)


def analyse(rest: list[int], active: list[int]) -> dict:
    rest_p95 = percentile(rest, 95)
    active_p10 = percentile(active, 10)
    result = {
        "rest_samples": len(rest),
        "rest_median": median(rest),
        "rest_p95": rest_p95,
        "active_samples": len(active),
        "active_median": median(active),
        "active_p10": active_p10,
        "separated": active_p10 > rest_p95,
        "candidate_activation_threshold": None,
        "candidate_release_threshold": None,
    }
    gap = active_p10 - rest_p95
    if gap >= 2:
        activation = rest_p95 + (gap + 1) // 2
        release = rest_p95 + gap // 3
        if release > 0 and activation > release:
            result["candidate_activation_threshold"] = activation
            result["candidate_release_threshold"] = release
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rest", required=True, type=Path, help="CSV captured during quiet rest")
    parser.add_argument("--active", required=True, type=Path, help="CSV captured during silently mouthed attempts")
    args = parser.parse_args()
    result = analyse(load_env_values(args.rest), load_env_values(args.active))
    print(json.dumps(result, indent=2))
    if result["candidate_activation_threshold"] is None:
        print("NO_RELIABLE_THRESHOLD: percentile ranges overlap or are too close; do not enter arbitrary values.")
    else:
        print("Candidate only; repeat with multiple placements/sessions and validate on the ESP32 before deployment.")
        print("UtteranceConfig activation ENV threshold:", result["candidate_activation_threshold"])
        print("UtteranceConfig release threshold:", result["candidate_release_threshold"])


if __name__ == "__main__":
    main()
