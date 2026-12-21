FONT = '-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif'


def write_svg(out, svg, summary):
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(svg, encoding="utf-8")
    print(f"OK {out}（{summary}）")
