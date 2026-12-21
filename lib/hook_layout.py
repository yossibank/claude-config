import re
import subprocess

FINDING = re.compile(r"^(.*?):(\d+): (.*)$")
RUN_TIMEOUT = 600
CHUNK = 200


def chunks(paths):
    for start in range(0, len(paths), CHUNK):
        yield paths[start : start + CHUNK]


def run_chunk(name, base, arguments):
    result = subprocess.run([*base, *arguments], capture_output=True, encoding="utf-8", errors="replace", timeout=RUN_TIMEOUT)
    if result.returncode != 0:
        raise RuntimeError(f"{name} が終了コード {result.returncode} で終わった:\n" + result.stderr[-2000:])
    return result


def run(name, base, paths):
    findings = {}
    for chunk in chunks(paths):
        result = run_chunk(name, base, chunk)
        for line in result.stdout.splitlines():
            found = FINDING.match(line)
            if found:
                findings.setdefault(found.group(1), []).append((int(found.group(2)), found.group(3)))
    return findings


def fix(name, base, paths):
    for chunk in chunks(paths):
        run_chunk(name, base, ["--fix", *chunk])
