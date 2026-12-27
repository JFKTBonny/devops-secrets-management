"""Load required settings and fail fast if any are missing.

Each setting is read from NAME, or from the file that NAME_FILE points to.
Values are never printed.
"""

import os
import sys
from pathlib import Path

REQUIRED = ("DB_USER", "DB_PASSWORD", "API_KEY")


def read_setting(name):
    file_path = os.environ.get(f"{name}_FILE")
    if file_path:
        try:
            return Path(file_path).read_text(encoding="utf-8").strip() or None
        except OSError as error:
            print(f"{name}_FILE cannot be read: {error.strerror}", file=sys.stderr)
            return None
    return os.environ.get(name) or None


def main():
    settings = {name: read_setting(name) for name in REQUIRED}
    missing = [name for name, value in settings.items() if value is None]

    for name in REQUIRED:
        print(f"{name:<12} {'missing' if name in missing else 'set'}")

    if missing:
        print(f"Refusing to start, missing: {', '.join(missing)}", file=sys.stderr)
        return 1
    print("Configuration OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
