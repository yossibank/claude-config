import os
import sys
from pathlib import Path

sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "..", "..", "..", "lib"))

from script_io import fail, finish, run_main  # noqa: E402

LIMITS = {
    "name.txt": 30,
    "subtitle.txt": 30,
    "keywords.txt": 100,
    "promotional_text.txt": 170,
    "description.txt": 4000,
    "release_notes.txt": 4000,
    "support_url.txt": 255,
    "privacy_url.txt": 255,
}
OPTIONAL = {"promotional_text.txt", "release_notes.txt"}


def check_file(name, raw, limit):
    if raw is None:
        return None if name in OPTIONAL else f"NG {name} が無い"
    text = raw.strip()
    count = len(text)
    if not text and name not in OPTIONAL:
        return f"NG {name} が空"
    if count > limit:
        return f"NG {name} が {count} 字（上限 {limit}）"
    if name.endswith("_url.txt") and not text.startswith("https://"):
        return f"NG {name} が https:// で始まらない"
    return f"OK {name} {count}/{limit}"


def check_keywords(text):
    words = text.strip().split(",")
    if "\n" in text.strip():
        yield "NG keywords.txt に改行がある。1 行にカンマで区切って書く"
    if any(w != w.strip() for w in words):
        yield "NG keywords.txt のカンマの前後に空白がある。字数の無駄になる"
    if "、" in text or "，" in text:
        yield "NG keywords.txt は半角のカンマで区切る"
    if text.strip() and any(not w.strip() for w in words):
        yield "NG keywords.txt に空の語がある"


def check_folder(folder):
    texts = {}
    for name, limit in LIMITS.items():
        path = os.path.join(folder, name)
        texts[name] = Path(path).read_text(encoding="utf-8") if os.path.exists(path) else None
        line = check_file(name, texts[name], limit)
        if line:
            yield line
    if texts["keywords.txt"] is not None:
        yield from check_keywords(texts["keywords.txt"])


def main():
    if len(sys.argv) < 2:
        fail("使い方: check-listing.py <掲載情報のフォルダ>")

    finish(check_folder(sys.argv[1]))


if __name__ == "__main__":
    run_main(main)
