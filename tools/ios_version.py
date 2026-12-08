#!/usr/bin/env python3
"""Prints VERSION and BUILD from iosApp/project.yml, the single source of truth.

In GitHub Actions the values are also exported to the following steps.
"""
import os
import re
from pathlib import Path

project = (Path(__file__).resolve().parents[1] / "iosApp/project.yml").read_text(encoding="utf-8")
version = re.search(r'^\s*MARKETING_VERSION: "([^"]+)"', project, re.M).group(1)
build = re.search(r'^\s*CURRENT_PROJECT_VERSION: "([^"]+)"', project, re.M).group(1)
lines = f"VERSION={version}\nBUILD={build}\n"
print(lines, end="")
if os.environ.get("GITHUB_ENV"):
    with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as env:
        env.write(lines)
