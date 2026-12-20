import re

INDENT = 4


def indent_of(line):
    return len(line) - len(line.lstrip(" "))


def block_end(code, start):
    base = indent_of(code[start])
    for index in range(start + 1, len(code)):
        line = code[index]
        if line.strip() and indent_of(line) <= base:
            return index
    return len(code)


def statements(code, start, end, continuation):
    inner = indent_of(code[start]) + INDENT
    items = []
    for index in range(start + 1, end):
        text = code[index].strip()
        if not text:
            continue
        if indent_of(code[index]) == inner and not continuation.match(text):
            items.append([index, index])
        elif items:
            items[-1][1] = index
        else:
            return []
    return items


def blank_between(lines, first, second):
    return any(not lines[index].strip() for index in range(first[1] + 1, second[0]))


def check_spacing(code, lines, items, rule):
    if len(items) < 2:
        return
    heads = [code[first].strip() for first, _ in items]
    if any(rule["excluded"].match(head) for head in heads):
        return
    names = {found.group(0) if (found := rule["leading"].match(head)) else head for head in heads}
    same = len(names) == 1 and all(first == last for first, last in items)
    for before, after in zip(items, items[1:]):
        blank = blank_between(lines, before, after)
        if same and blank:
            yield after[0] + 1, rule["same"]
        elif not same and not blank:
            yield after[0] + 1, rule["different"]
