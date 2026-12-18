#!/usr/bin/env python3
"""Flatten a WebVTT subtitle file to plain prose on stdout.

YouTube's auto-captions roll each line forward across several cues, so naive
stripping yields every sentence 2-3 times; dropping consecutive duplicates is
what makes the output readable.
"""
import re
import sys

SKIP = ("WEBVTT", "Kind:", "Language:", "NOTE")

out, prev = [], None
for line in open(sys.argv[1], encoding="utf-8"):
    line = line.rstrip("\n")
    if "-->" in line or line.startswith(SKIP) or not line.strip():
        continue
    line = re.sub(r"<[^>]+>", "", line).strip()  # inline <c> word-timing tags
    if not line or line == prev:
        continue
    prev = line
    out.append(line)

print(" ".join(out))
