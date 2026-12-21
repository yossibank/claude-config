import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "..", "lib"))

from hook_baseline import Baseline, run_layout  # noqa: E402
from hook_io import VERIFY_PREFIX, run_check  # noqa: E402
from hooks.kotlin_layout_check.runner import check_kotlin_layout, fix_kotlin_layout  # noqa: E402

HEADER = "Kotlin の並びの決まり（rules/kotlin-layout.md）に合わない箇所がある。直す。"
BASELINE = Baseline("kotlin-layout-baseline.txt")


def main():
    run_layout(".kt", HEADER, BASELINE, check_kotlin_layout, fix_kotlin_layout)


if __name__ == "__main__":
    run_check("kotlin-layout-check", main, VERIFY_PREFIX)
