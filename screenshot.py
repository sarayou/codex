#!/usr/bin/env python3
"""Simple command-line screenshot utility using mss.

Usage:
  python screenshot.py [-o OUTPUT]

The screenshot is saved to a timestamped PNG file in the current directory
unless an explicit output path is provided via ``-o``/``--output``.
"""
from __future__ import annotations

import argparse
from datetime import datetime
from pathlib import Path

import mss


def capture(path: Path) -> None:
    """Capture the screen and save it to ``path``.

    Parameters
    ----------
    path: Path
        Destination file for the screenshot. The parent directory must exist.
    """
    with mss.mss() as sct:
        # ``mon=-1`` captures all monitors. Change to ``1`` for the primary one.
        sct.shot(mon=-1, output=str(path))


def main() -> None:
    parser = argparse.ArgumentParser(description="Capture a screenshot of your screen.")
    parser.add_argument(
        "-o", "--output", type=str, default=None, help="Output PNG file path"
    )
    args = parser.parse_args()

    if args.output:
        out_path = Path(args.output).expanduser()
    else:
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        out_path = Path.cwd() / f"screenshot_{timestamp}.png"

    try:
        capture(out_path)
    except Exception as exc:  # mss raises a ScreenShotError if no display is available
        print(f"Failed to capture screenshot: {exc}")
    else:
        print(f"Saved screenshot to {out_path}")


if __name__ == "__main__":
    main()
