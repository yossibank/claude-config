import os
import sys
import urllib.parse

sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "..", "..", "..", "lib"))

from store_api import LOW_RATING, PAGES, EmptyReviewFeed, ReviewPageError, clean, itunes_json, reason, require_app_id, review_pages  # noqa: E402
from dates import month_of  # noqa: E402
from script_io import Failure, fail, require_month, run_main  # noqa: E402


LOOKUP = "https://itunes.apple.com/lookup"


def ratings(app, month):
    require_app_id(app)
    try:
        results = itunes_json(f"{LOOKUP}?{urllib.parse.urlencode({'id': app, 'country': 'jp'})}")["results"]
    except Exception as error:
        raise Failure(f"評価を読めなかった: {reason(error)}") from error
    if not results:
        raise Failure(f"アプリが見つからない: {app}")

    info = results[0]
    reviews = 0
    low = 0
    notice = ""
    pages = 0
    older = False

    try:
        for entries in review_pages(app):
            pages += 1
            for entry in entries:
                updated = month_of(entry["updated"]["label"])
                if updated < month:
                    older = True
                elif updated == month:
                    reviews += 1
                    low += int(entry["im:rating"]["label"]) <= LOW_RATING
            if older:
                break
        if not older and pages == PAGES:
            notice = f"レビューは新しい順に {PAGES} ページ（上限）までしか読めない。{month} の分を数え切れていないかもしれない"
    except ReviewPageError as error:
        if error.page == 1:
            raise Failure(f"レビューを読めなかった: {reason(error.cause)}") from error
        notice = error.notice
    except EmptyReviewFeed:
        reviews = low = None
        notice = "レビューの RSS が 1 ページ目から空だった。レビューが無いか、RSS が返していない"

    fields = [
        clean(info["trackName"]),
        f"{info.get('averageUserRating', 0):.1f}",
        str(info.get("userRatingCount", 0)),
        "—" if reviews is None else str(reviews),
        "—" if low is None else str(low),
    ]
    return fields, notice


def main():
    usage = "使い方: fetch-ratings.py <アプリの ID> <YYYY-MM>"
    if len(sys.argv) < 3:
        fail(usage)

    app, month = sys.argv[1], require_month(sys.argv[2], usage)

    fields, notice = ratings(app, month)
    if notice:
        print(notice, file=sys.stderr)
    print("\t".join(fields))


if __name__ == "__main__":
    run_main(main)
