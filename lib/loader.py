import functools
import importlib.util
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOTCLAUDE = os.path.join(ROOT, "dotclaude")


def load_module(path):
    name = os.path.splitext(os.path.basename(path))[0].replace("-", "_")
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


@functools.cache
def load_hook(name):
    return load_module(os.path.join(DOTCLAUDE, "hooks", f"{name}.py"))
