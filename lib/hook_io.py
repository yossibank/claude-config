import json
import os
import re
import shlex
import sys

from hook_messages import GATE_FAILED

VERIFY_PREFIX = "NG "
SEGMENT = re.compile(r"&&|\|\||;|\||\n")
SEPARATOR_CHARS = set(";&|()\n")
HIDDEN = {char: chr(0xE000 + index) for index, char in enumerate(sorted(SEPARATOR_CHARS))}
VISIBLE = {hidden: char for char, hidden in HIDDEN.items()}
EMPTY_ARGUMENT = chr(0xE100)
FILE_EDIT_TOOLS = ("Edit", "Write")
EDIT_TOOLS = (*FILE_EDIT_TOOLS, "NotebookEdit")
ASSIGNMENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
SHELL_KEYWORDS = {"!", "{", "do", "elif", "else", "if", "then", "until", "while"}
PREFIX_VALUE_OPTIONS = {
    "builtin": set(),
    "command": set(),
    "env": {"-u"},
    "exec": {"-a"},
    "nice": {"-n"},
    "nohup": set(),
    "sudo": {"-C", "-D", "-g", "-p", "-R", "-T", "-U", "-u"},
    "time": set(),
    "timeout": {"-k", "-s"},
    "xargs": {"-a", "-d", "-E", "-I", "-L", "-n", "-P", "-s"},
}
PREFIX_ARGUMENTS = {"timeout": 1}
GIT_VALUE_OPTIONS = {"-C", "-c", "--attr-source", "--config-env", "--exec-path", "--git-dir", "--namespace", "--work-tree"}


def read_payload():
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return None
    return data if isinstance(data, dict) else None


def target_paths(suffix):
    if len(sys.argv) > 1:
        paths = sys.argv[1:]
    else:
        data = read_payload()
        paths = [tool_input(data).get("file_path", "")] if data else []
    return [path for path in map(os.path.abspath, filter(None, paths)) if path.endswith(suffix) and os.path.isfile(path)]


def block(header, lines):
    print(header + "\n" + "\n".join(lines), file=sys.stderr)
    sys.exit(2)


def block_on_findings(header, paths, check):
    prefix = VERIFY_PREFIX if from_verify() else ""
    report = [f"{prefix}{path}:{n}: {m}" for path in paths for n, m in check(path)]
    if report:
        block(header, report)


def notify(message):
    print(json.dumps({"systemMessage": message}, ensure_ascii=False))


def run_gate(name, main, prefix=""):
    try:
        main()
    except Exception as error:
        print(f"{prefix}{GATE_FAILED}（{name}: {type(error).__name__}: {error}）。直すまでは CC_HOOKS_OFF={name} で外せる", file=sys.stderr)
        sys.exit(2)


def run_hook(name, main):
    try:
        main()
    except Exception as error:
        notify(f"{name} が想定外の失敗で確かめられなかった（{type(error).__name__}: {error}）")


def from_verify():
    return len(sys.argv) > 1


def run_check(name, main, prefix=""):
    if from_verify():
        run_gate(name, main, prefix)
    else:
        run_hook(name, main)


def hook_off(name):
    return name in os.environ.get("CC_HOOKS_OFF", "").split()


def tool_input(payload):
    value = payload.get("tool_input")
    return value if isinstance(value, dict) else {}


def hide_quoted_separators(command):
    out = []
    quote = None
    index = 0
    while index < len(command):
        char = command[index]
        if char == "\\" and quote != "'" and index + 1 < len(command):
            out.append(char + HIDDEN.get(command[index + 1], command[index + 1]))
            index += 2
        elif quote:
            out.append(char if char == quote else HIDDEN.get(char, char))
            quote = None if char == quote else quote
            index += 1
        elif char in "'\"":
            if command.startswith(char * 2, index):
                out.append(EMPTY_ARGUMENT)
                index += 2
            else:
                quote = char
                out.append(char)
                index += 1
        else:
            out.append(char)
            index += 1
    return "".join(out)


def restore(token):
    return "".join(VISIBLE.get(char, char) for char in token).replace(EMPTY_ARGUMENT, "")


def split_commands(command):
    lexer = shlex.shlex(hide_quoted_separators(command), posix=True, punctuation_chars="();<>|&\n")
    lexer.whitespace = " \t\r"
    lexer.whitespace_split = True
    lexer.commenters = ""
    try:
        tokens = list(lexer)
    except ValueError:
        return [part.split() for part in SEGMENT.split(command) if part.split()]
    parts = [[]]
    for token in tokens:
        if set(token) <= SEPARATOR_CHARS:
            parts.append([])
        else:
            parts[-1].append(restore(token))
    return [words for words in parts if words]


def command_words(words):
    index = 0
    while index < len(words):
        if ASSIGNMENT.match(words[index]) or words[index] in SHELL_KEYWORDS:
            index += 1
        elif os.path.basename(words[index]) in PREFIX_VALUE_OPTIONS:
            name = os.path.basename(words[index])
            index += 1
            while index < len(words) and words[index].startswith("-"):
                index += 2 if words[index] in PREFIX_VALUE_OPTIONS[name] else 1
            index += PREFIX_ARGUMENTS.get(name, 0)
        else:
            return [os.path.basename(words[index]), *words[index + 1 :]]
    return []


def git_subcommand(words):
    directories = []
    index = 1
    while index < len(words) and words[index].startswith("-"):
        if words[index] in GIT_VALUE_OPTIONS and index + 1 < len(words):
            if words[index] == "-C":
                directories.append(words[index + 1])
            index += 2
        else:
            index += 1
    return directories, words[index:]
