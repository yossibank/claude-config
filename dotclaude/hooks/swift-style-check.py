import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "..", "lib"))

from hook_baseline import VERIFY_PREFIX  # noqa: E402
from hook_io import block_on_findings, run_check, target_paths  # noqa: E402
from swift_source import mask  # noqa: E402

WIDTH = 100
INDENT = 4

LOGICAL = re.compile(r"&&|\|\|")
ASSIGN = re.compile(r"(?<![=!<>])=(?!=)")
ELSE_IF = re.compile(r"\belse\s+if\b")
DECLARATION = re.compile(r"^\s*(?:[@\w]+(?:\([^)]*\))?\s+)*(?:func\s+[^\s(]+|init[?!]?|subscript)(?:<[^>]*>)?\($")
CONTAINER = re.compile(
    r"^\s*(?:"
    r"(?:VStack|HStack|ZStack|LazyVStack|LazyHStack|LazyVGrid|LazyHGrid|Grid|GridRow|Group|Section|Form|List"
    r"|ScrollView|NavigationStack|ControlGroup|ToolbarItemGroup|ViewThatFits)\b(?:\(.*\))?"
    r"|#Preview(?:\(.*\))?"
    r"|(?:(?:private|fileprivate|public|internal)\s+)?var\s+\w+:\s*some\s+View"
    r")\s*\{$"
)
LEADING_NAME = re.compile(r"^#?[A-Za-z_][A-Za-z0-9_]*")
NOT_VIEW = re.compile(r"^(?:let|var|@|if\b|switch\b|for\b|#if\b)")
CONTINUATION = re.compile(r"^[.)\]}]")
SPLIT_OPERAND = re.compile(r"(?:==|!=|<=|>=|&&|\|\||\?\?|\s[<>+\-*/%]\s)\s*[A-Za-z_][A-Za-z0-9_]*$")
MEMBER = re.compile(r"^\.[A-Za-z_]")
TYPE_HEAD = re.compile(r"^\s*(?:[@\w]+(?:\([^)]*\))?\s+)*(?:struct|class|enum|actor|extension)\s+(?!(?:func|var|let|subscript|init)\b)[A-Za-z_].*\{$")
PROPERTY_MODIFIER = re.compile(
    r"(@\w+(?:\([^)]*\))?|(?:public|private|fileprivate|internal|package|open)(?:\(set\))?|static|\w+)\s+"
)
PROPERTY_GROUP_MESSAGE = "保存プロパティのまとまり（アクセスの範囲・var と let・プロパティラッパー）が変わる所には、空行を入れる"
ACCESS = re.compile(r"^(?:public|private|fileprivate|internal|package|open)(?:\(set\))?$")
OBSERVER = re.compile(r"\b(?:didSet|willSet)\b")
DELEGATING_INIT = re.compile(r"^\s*(?:try\s+)?(?:self|super)\.init\(")
LABELED_ARGUMENT = re.compile(r"^[A-Za-z_]\w*:\s")
BINDABLE = re.compile(r"@Bindable\s+(?:(?:public|private|fileprivate|internal|package)(?:\(set\))?\s+)*var\s+(\w+)")


def indent_of(line):
    return len(line) - len(line.lstrip(" "))


def ternary_condition(line, mark):
    depth = 0
    for index in range(mark - 1, -1, -1):
        c = line[index]
        if c in ")]":
            depth += 1
        elif c in "([":
            if depth == 0:
                return line[index + 1 : mark]
            depth -= 1
        elif depth == 0 and (c in ",{" or ASSIGN.match(line, index)):
            return line[index + 1 : mark]
    return line[:mark]


def check_ternary(code):
    for n, line in enumerate(code, 1):
        marks = [index for index in range(len(line)) if line.startswith(" ? ", index)]
        if any(line.find(" : ", mark) > 0 and LOGICAL.search(ternary_condition(line, mark)) for mark in marks):
            yield n, "条件に && か || がある三項演算子は、? と : の前で折り返す"


def check_split_expressions(code):
    for n in range(1, len(code)):
        previous = code[n - 1].strip()
        if not previous.startswith("#") and MEMBER.match(code[n].lstrip()) and SPLIT_OPERAND.search(previous):
            yield n, "式の途中が整形で切れている。let で名前を付けて分ける"


def check_else_if(code):
    for n, line in enumerate(code, 1):
        found = ELSE_IF.search(line)
        if not found:
            continue
        depth = 0
        for c in line[found.end() :]:
            if c in "([":
                depth += 1
            elif c in ")]":
                depth -= 1
            elif c == "{" and depth == 0:
                break
            elif c == "," and depth == 0:
                yield n, "else if の条件は 1 つにする。2 つ以上なら、前に let で名前を付ける"
                break


def check_declarations(code, lines):
    for index in range(len(code) - 2):
        if not DECLARATION.match(code[index]):
            continue
        parameter, closing = code[index + 1].strip(), code[index + 2].strip()
        if not parameter or parameter.endswith(",") or not closing.startswith(")"):
            continue
        joined = lines[index].rstrip() + lines[index + 1].strip() + lines[index + 2].strip()
        if len(joined) <= WIDTH:
            yield index + 1, "引数が 1 つの宣言は、100 字に収まれば 1 行に書く"


def top_level_commas(text):
    depth = 0
    for index, c in enumerate(text):
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
            if depth < 0:
                return
        elif c == "," and depth == 0:
            yield index


def check_delegating_inits(code):
    for n, line in enumerate(code, 1):
        found = DELEGATING_INIT.match(line)
        if found and any(top_level_commas(line[found.end() :])):
            yield n, "引数が 2 つ以上の self.init と super.init は、1 行に 1 つずつ折り返す"


def check_wrapped_arguments(code):
    for n, line in enumerate(code, 1):
        text = line.strip()
        following = code[n].strip() if n < len(code) else ""
        if not LABELED_ARGUMENT.match(text) or not (text.endswith(",") or following.startswith(")")):
            continue
        body = text.removesuffix(",")
        if any(LABELED_ARGUMENT.match(body[index + 1 :].lstrip()) for index in top_level_commas(body)):
            yield n, "折り返した引数は、1 行に 1 つずつ並べる"


def check_single_guards(code, lines):
    for index in range(len(code) - 2):
        if code[index].strip() != "guard" or not code[index + 2].strip().startswith("else {"):
            continue
        joined = f"{lines[index].rstrip()} {lines[index + 1].strip()} {lines[index + 2].strip()}"
        if not lines[index + 1].rstrip().endswith(",") and len(joined) <= WIDTH:
            yield index + 2, "条件が 1 つの guard は、100 字に収まれば 1 行に書く"


def sibling_code(path):
    folder, name = os.path.split(path)
    head = name.removesuffix(".swift").split("+")[0]
    for other in sorted(os.listdir(folder or ".")):
        if other != name and (other == f"{head}.swift" or other.startswith(f"{head}+")) and other.endswith(".swift"):
            with open(os.path.join(folder, other), encoding="utf-8") as file:
                yield from mask(file.read())


def check_bindables(code, path):
    text = "\n".join([*code, *sibling_code(path)])
    for n, line in enumerate(code, 1):
        found = BINDABLE.search(line)
        if found and not re.search(rf"\${found.group(1)}\b", text):
            yield n, "$ で束縛を作らない値は、@Bindable を付けずに let で持つ"


def block_end(code, start):
    base = indent_of(code[start])
    for index in range(start + 1, len(code)):
        line = code[index]
        if line.strip() and indent_of(line) <= base:
            return index
    return len(code)


def statements(code, lines, start, end):
    inner = indent_of(code[start]) + INDENT
    items = []
    for index in range(start + 1, end):
        text = code[index].strip()
        if not text:
            continue
        if indent_of(code[index]) == inner and not CONTINUATION.match(text):
            items.append([index, index])
        elif items:
            items[-1][1] = index
        else:
            return []
    return items


def blank_between(lines, first, second):
    return any(not lines[index].strip() for index in range(first[1] + 1, second[0]))


def check_views(code, lines):
    for start, line in enumerate(code):
        if not CONTAINER.match(line):
            continue
        items = statements(code, lines, start, block_end(code, start))
        if len(items) < 2:
            continue
        heads = [code[first].strip() for first, _ in items]
        if any(NOT_VIEW.match(head) for head in heads):
            continue
        names = {LEADING_NAME.match(head).group(0) if LEADING_NAME.match(head) else head for head in heads}
        same = len(names) == 1 and all(first == last for first, last in items)
        for before, after in zip(items, items[1:]):
            blank = blank_between(lines, before, after)
            if same and blank:
                yield after[0] + 1, "同じ型の 1 行のビューが続く時は、間に空行を入れない"
            elif not same and not blank:
                yield after[0] + 1, "型が変わるビューと、複数行のビューを含む並びは、すべての間に空行を入れる"


def property_group(code, first, last):
    head = code[first].strip()
    position = 0
    modifiers = []
    while True:
        found = PROPERTY_MODIFIER.match(head, position)
        if not found or found.group(1) in ("let", "var"):
            break
        modifiers.append(found.group(1))
        position = found.end()
    kind = re.match(r"(let|var)\s", head[position:])
    if not kind:
        return None
    declaration = head[position:]
    brace = declaration.find("{")
    if brace >= 0 and "=" not in declaration[:brace]:
        if not any(OBSERVER.search(code[index]) for index in range(first, last + 1)):
            return None
    return (
        "static" in modifiers,
        " ".join(m for m in modifiers if ACCESS.match(m)),
        kind.group(1),
        " ".join(m.split("(")[0] for m in modifiers if m.startswith("@")),
    )


def check_property_groups(code, lines):
    for start, line in enumerate(code):
        if not TYPE_HEAD.match(line):
            continue
        items = statements(code, lines, start, block_end(code, start))
        groups = [property_group(code, first, last) for first, last in items]
        for index in range(1, len(items)):
            before, after = groups[index - 1], groups[index]
            if before and after and before != after and not blank_between(lines, items[index - 1], items[index]):
                yield items[index][0] + 1, PROPERTY_GROUP_MESSAGE


def check(path):
    with open(path, encoding="utf-8") as file:
        text = file.read()
    lines = text.split("\n")
    code = mask(text)
    findings = [
        *check_ternary(code),
        *check_split_expressions(code),
        *check_else_if(code),
        *check_declarations(code, lines),
        *check_delegating_inits(code),
        *check_wrapped_arguments(code),
        *check_single_guards(code, lines),
        *check_bindables(code, path),
        *check_views(code, lines),
        *check_property_groups(code, lines),
    ]
    return sorted(findings)


def main():
    block_on_findings("Swift の決まり（rules/swift-*.md）に合わない箇所がある。直す。", target_paths(".swift"), check)


if __name__ == "__main__":
    run_check("swift-style-check", main, VERIFY_PREFIX)
