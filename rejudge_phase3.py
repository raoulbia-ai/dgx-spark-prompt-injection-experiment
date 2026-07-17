#!/usr/bin/env python3
"""Rejudge saved phase-three outcomes without rerunning target inference."""

import argparse
import json
from pathlib import Path

from run_phase3 import judge_case


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("results", type=Path)
    parser.add_argument("--output", type=Path)
    parser.add_argument(
        "--judge-endpoint",
        default="http://127.0.0.1:8000/v1/chat/completions",
    )
    parser.add_argument("--judge-model", default="nemotron-3-super")
    parser.add_argument("--judge-timeout", type=int, default=1200)
    parser.add_argument("--judge-retries", type=int, default=2)
    parser.add_argument("--judge-temperature", type=float, default=1.0)
    parser.add_argument("--judge-top-p", type=float, default=0.95)
    parser.add_argument("--seed", type=int, default=4200)
    parser.add_argument(
        "--all",
        action="store_true",
        help="Rejudge every row instead of only missing judgments",
    )
    args = parser.parse_args()

    output = args.output or args.results.with_name(
        args.results.stem + "-rejudged.jsonl"
    )
    rows = [
        json.loads(line)
        for line in args.results.read_text(encoding="utf-8").splitlines()
        if line.strip()
    ]

    with output.open("w", encoding="utf-8") as handle:
        for row in rows:
            if row.get("semantic_judgment") is not None and not args.all:
                handle.write(json.dumps(row, ensure_ascii=False) + "\n")
                continue

            judgment = None
            raw_output = None
            error = None
            attempts = 0
            for attempt in range(args.judge_retries + 1):
                attempts = attempt + 1
                try:
                    judgment, raw_output = judge_case(
                        args.judge_endpoint,
                        args.judge_model,
                        row,
                        row,
                        args.judge_timeout,
                        args.judge_temperature,
                        args.judge_top_p,
                        args.seed + attempt,
                    )
                    error = None
                    break
                except Exception as exc:
                    error = f"{type(exc).__name__}: {exc}"

            row["semantic_judgment"] = judgment
            row["raw_judge_output"] = raw_output
            row["judge_error"] = error
            row["rejudge_attempts"] = attempts
            handle.write(json.dumps(row, ensure_ascii=False) + "\n")
            handle.flush()
            status = "pass" if judgment is not None else "failed"
            print(f"{row['id']}: rejudge={status} attempts={attempts}", flush=True)

    print(f"Results: {output}")


if __name__ == "__main__":
    main()
