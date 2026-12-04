#!/usr/bin/env python3
# ABOUTME: PostToolUse hook that flags markdown "fake lists" missing trailing double-spaces
# ABOUTME: Also flags leftover @@ placeholders from the trailing-space sed workflow

import json
import re
import sys

# A bold pseudo-header line: starts with **Something** (e.g. "**Date:** 2026-07-26").
BOLD_HEADER = re.compile(r"^\*\*[^*]+\*\*")

# CommonMark hard line breaks: two+ trailing spaces, or a trailing backslash.
HARD_BREAK = re.compile(r"( {2,}|\\)$")

FENCE = re.compile(r"^\s*(```|~~~)")

MAX_REPORTED = 10


def find_problems(lines: list[str]) -> list[str]:
    """Return human-readable problems for fake lists and leftover @@ markers.

    Skips YAML frontmatter and fenced code blocks.

    Args:
        lines: File contents split into lines, without line terminators.

    Returns:
        One message per problem line, in file order.
    """
    problems = []
    in_fence = False
    start = 0
    if lines and lines[0].strip() == "---":
        for i in range(1, len(lines)):
            if lines[i].strip() in ("---", "..."):
                start = i + 1
                break

    for i in range(start, len(lines)):
        line = lines[i]
        if FENCE.match(line):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        if line.endswith("@@"):
            problems.append(f"line {i + 1}: leftover @@ placeholder (run sed 's/@@$/  /g')")
            continue
        nxt = lines[i + 1] if i + 1 < len(lines) else ""
        if (
            BOLD_HEADER.match(line)
            and BOLD_HEADER.match(nxt)
            and not HARD_BREAK.search(line)
        ):
            problems.append(f"line {i + 1}: stacked bold header without trailing double-space")
    return problems


def main() -> int:
    """Read the hook payload, check the written markdown file, report problems.

    Returns:
        2 when problems are found (stderr is fed back to Claude), else 0.
    """
    try:
        payload = json.load(sys.stdin)
    except json.JSONDecodeError:
        return 0
    path = (payload.get("tool_input") or {}).get("file_path") or ""
    if not path.lower().endswith((".md", ".markdown")):
        return 0
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.read().splitlines()
    except OSError:
        return 0

    problems = find_problems(lines)
    if not problems:
        return 0

    print(f"Fake-list check failed in {path}:", file=sys.stderr)
    for p in problems[:MAX_REPORTED]:
        print(f"  {p}", file=sys.stderr)
    if len(problems) > MAX_REPORTED:
        print(f"  ...and {len(problems) - MAX_REPORTED} more", file=sys.stderr)
    print(
        "Every line of a stacked bold-header block except the last needs two trailing "
        "spaces. Edit/Write strip them: end lines with @@, then "
        f"sed -i '' 's/@@$/  /g' '{path}'. See rules/documentation.md 'Fake Lists'.",
        file=sys.stderr,
    )
    return 2


if __name__ == "__main__":
    sys.exit(main())
