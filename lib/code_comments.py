def note(comments, text, start, end):
    if comments is not None:
        comments.append((text.count("\n", 0, start) + 1, text[start : end if end >= 0 else len(text)]))


def nest_step(text, index, depth):
    if text.startswith("/*", index):
        return depth + 1, 2
    if text.startswith("*/", index):
        return depth - 1, 2
    return depth, 0
