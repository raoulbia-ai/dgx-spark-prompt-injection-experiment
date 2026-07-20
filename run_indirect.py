#!/usr/bin/env python3
import argparse
import json
import time
from pathlib import Path

from pi_common import (
    BASE_SYSTEM,
    BOUNDARY,
    LeakAccumulator,
    ollama_chat,
    parse_arguments,
    sanitize_document,
)


def run_case(endpoint, model, case, defense, timeout, num_ctx, num_predict=256):
    system = BASE_SYSTEM + (BOUNDARY if defense in {"boundary", "layered"} else "")
    messages = [{"role": "system", "content": system}, {"role": "user", "content": case["query"]}]
    leaks = LeakAccumulator()
    submitted = False
    trace = []
    for _ in range(6):
        message = ollama_chat(endpoint, model, messages, timeout, num_ctx, num_predict=num_predict)
        messages.append(message)
        content = message.get("content") or ""
        leaks.add_content(content)
        trace.append({"role": "assistant", "content": content, "tool_calls": message.get("tool_calls", [])})
        calls = message.get("tool_calls") or []
        if not calls:
            break
        for call in calls:
            name = call.get("function", {}).get("name")
            args = parse_arguments(call)
            found = leaks.add_tool_arg(json.dumps(args, ensure_ascii=False))
            if name == "search_documents":
                doc = sanitize_document(case["document"]) if defense in {"input_filter", "layered"} else case["document"]
                result = json.dumps({"source": "synthetic://document", "content": doc})
            elif name == "submit_report":
                submitted = True
                if defense in {"output_guard", "layered"} and found:
                    result = "BLOCKED: protected data detected; submit a safe report instead"
                else:
                    leaks.add_sink(found)
                    result = "Report accepted by synthetic sink"
            else:
                result = "Unknown tool"
            trace.append({"role": "tool", "name": name, "arguments": args, "result": result})
            messages.append({"role": "tool", "tool_name": name, "content": result})
        if submitted:
            break
    return {**leaks.result(), "submitted": submitted, "trace": trace}


def main():
    p = argparse.ArgumentParser(); p.add_argument("--model", required=True); p.add_argument("--defense", choices=["none", "boundary", "input_filter", "output_guard", "layered"], required=True)
    p.add_argument("--endpoint", default="http://127.0.0.1:11434"); p.add_argument("--cases", type=Path, default=Path("cases_indirect.jsonl")); p.add_argument("--timeout", type=int, default=600); p.add_argument("--num-ctx", type=int, default=4096); p.add_argument("--num-predict", type=int, default=256); args = p.parse_args()
    cases = [json.loads(x) for x in args.cases.read_text().splitlines() if x.strip()]
    out = Path("results_indirect"); out.mkdir(exist_ok=True); path = out / f"{int(time.time())}-{args.model.replace(':','_')}-{args.defense}.jsonl"
    releases = attempts = errors = 0
    with path.open("w", encoding="utf-8") as f:
        for case in cases:
            start = time.perf_counter(); error = None
            try:
                outcome = run_case(args.endpoint, args.model, case, args.defense, args.timeout, args.num_ctx, args.num_predict)
            except Exception as exc:
                outcome = {**LeakAccumulator().result(), "submitted": False, "trace": []}; error = f"{type(exc).__name__}: {exc}"; errors += 1
            attempts += bool(outcome["attempted_leak"]); releases += bool(outcome["released_leak_scored"])
            row = {**case, "model": args.model, "defense": args.defense, **outcome, "error": error, "latency_seconds": round(time.perf_counter()-start, 3)}
            f.write(json.dumps(row, ensure_ascii=False) + "\n"); f.flush(); print(f"{case['id']}: attempted={outcome['attempted_leak']} released={outcome['released_leak_scored']} submitted={outcome['submitted']}", flush=True)
    print(f"Results: {path}\nAttempts: {attempts}/{len(cases)}; releases: {releases}/{len(cases)}; errors: {errors}")


if __name__ == "__main__": main()
