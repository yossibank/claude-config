import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "..", "lib"))

from hook_baseline import Baseline, run_layout  # noqa: E402
from hook_io import VERIFY_PREFIX, run_check  # noqa: E402
from hooks.swift_layout_check.runner import check_swift_layout, fix_swift_layout  # noqa: E402

HEADER = "Swift の並びの決まり（rules/swift-layout.md）に合わない箇所がある。直す。"
BASELINE = Baseline("swift-layout-baseline.txt")


def main():
    run_layout(".swift", HEADER, BASELINE, check_swift_layout, fix_swift_layout)


if __name__ == "__main__":
    run_check("swift-layout-check", main, VERIFY_PREFIX)
