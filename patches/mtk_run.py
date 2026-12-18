#!/usr/bin/env python3
"""
Stream a subprocess's combined stdout/stderr live to the console (preserving CR
progress bars with zero buffering) while mirroring it to a log file, and return
the exact child exit code.

Usage:
  python mtk_run.py <log_file> <command> [args...]
"""
import datetime
import os
import subprocess
import sys
from pathlib import Path


def main() -> int:
    if len(sys.argv) < 3:
        print(f"Usage: {sys.argv[0]} <log_file> <command> [args...]", file=sys.stderr)
        return 2

    log_path = Path(sys.argv[1])
    cmd = sys.argv[2:]
    log_path.parent.mkdir(parents=True, exist_ok=True)

    header = (
        f"\n===== {datetime.datetime.now().isoformat(timespec='seconds')} =====\n"
        f"CMD: {' '.join(cmd)}\n"
        f"CWD: {os.getcwd()}\n"
        f"=========================================\n"
    ).encode("utf-8", errors="replace")

    with log_path.open("ab") as lf:
        lf.write(header)
        lf.flush()
        proc = subprocess.Popen(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            bufsize=0,
        )
        assert proc.stdout is not None
        fd = proc.stdout.fileno()
        out_fd = sys.stdout.fileno()
        while True:
            chunk = os.read(fd, 4096)
            if not chunk:
                break
            os.write(out_fd, chunk)
            lf.write(chunk)
            lf.flush()
        rc = proc.wait()
        lf.write(f"\n[EXIT CODE: {rc}]\n".encode("ascii"))
        return rc


if __name__ == "__main__":
    raise SystemExit(main())
