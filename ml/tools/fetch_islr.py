"""Download the Google ISLR (Kaggle "asl-signs") landmark files for our signs.

Kaggle's per-file download API is rate limited to a few files a minute, and
the full dataset is a 40 GB zip. So this script asks Kaggle once for the
full zip's storage URL, reads only the zip's table of contents (the central
directory at its end) with HTTP range requests, and then fetches only the
byte ranges of the parquet files of our signs (about 270 KB each).

Needs train.csv in the target folder and a Kaggle key in
~/.kaggle/kaggle.json; the competition rules must have been accepted on
kaggle.com. Files that already exist are skipped, so the script can be
stopped and run again.

Downloads go through curl because Python's own TLS stack fails behind the
network's certificate interception (CLAUDE.md section 9).

Usage:
    ml/.venv/Scripts/python.exe -I ml/tools/fetch_islr.py [--signs hello,bye]
"""

from __future__ import annotations

import argparse
import csv
import io
import json
import struct
import subprocess
import sys
import threading
import zipfile
import zlib
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

# Kaggle sign names for the SignVoice vocabulary (plan section 3).
SIGNS = ("hello", "thankyou", "please", "yes", "no", "water", "bye", "sick")

DOWNLOAD_ALL = (
    "https://www.kaggle.com/api/v1/competitions/data/download-all/asl-signs"
)
ROOT = Path(__file__).resolve().parents[1] / "data" / "external" / "asl-signs"
PARQUET_MAGIC = b"PAR1"
LOCAL_HEADER = struct.Struct("<4sHHHHHIIIHH")


def kaggle_auth() -> str:
    key_file = Path.home() / ".kaggle" / "kaggle.json"
    data = json.loads(key_file.read_text(encoding="utf-8"))
    return f"{data['username']}:{data['key']}"


class RemoteZip:
    """Byte ranges of the dataset zip, fetched with curl."""

    def __init__(self, auth: str) -> None:
        self._auth = auth
        self._lock = threading.Lock()
        self._url = self._fresh_url()
        self.size = self._total_size()

    def _fresh_url(self) -> str:
        result = subprocess.run(
            [
                "curl", "-sS", "-u", self._auth, "-o", "NUL",
                "-w", "%{redirect_url}", DOWNLOAD_ALL,
            ],
            capture_output=True,
            text=True,
            check=True,
        )
        url = result.stdout.strip()
        if not url.startswith("https://"):
            raise RuntimeError("Kaggle did not return a download URL")
        return url

    def _total_size(self) -> int:
        head = self._curl(["-r", "0-0", "-D", "-", "-o", "NUL"]).decode()
        for line in head.splitlines():
            if line.lower().startswith("content-range:"):
                return int(line.rsplit("/", 1)[1])
        raise RuntimeError("No content range in the storage reply")

    def _curl(self, extra: list[str]) -> bytes:
        command = ["curl", "-sS", "--retry", "3", "-f", *extra]
        result = subprocess.run([*command, self._url], capture_output=True)
        if result.returncode != 0:
            # The signed URL expires after a while: get a new one once.
            with self._lock:
                self._url = self._fresh_url()
            result = subprocess.run(
                [*command, self._url], capture_output=True, check=True,
            )
        return result.stdout

    def read(self, start: int, length: int) -> bytes:
        data = self._curl(["-r", f"{start}-{start + length - 1}"])
        if len(data) != length:
            raise RuntimeError(f"Short read at {start}: {len(data)}/{length}")
        return data


class _RangeFile(io.RawIOBase):
    """Just enough of a file for zipfile to read the central directory."""

    def __init__(self, remote: RemoteZip) -> None:
        self._remote = remote
        self._pos = 0

    def seekable(self) -> bool:
        return True

    def readable(self) -> bool:
        return True

    def seek(self, offset: int, whence: int = 0) -> int:
        base = {0: 0, 1: self._pos, 2: self._remote.size}[whence]
        self._pos = base + offset
        return self._pos

    def tell(self) -> int:
        return self._pos

    def read(self, n: int = -1) -> bytes:
        if n is None or n < 0:
            n = self._remote.size - self._pos
        n = min(n, self._remote.size - self._pos)
        if n <= 0:
            return b""
        data = self._remote.read(self._pos, n)
        self._pos += n
        return data


def extract(remote: RemoteZip, info: zipfile.ZipInfo) -> bytes:
    """Fetches one member with a single range request.

    The local header's name and extra field come before the data; their
    length is only known from the header itself, so the request takes a
    margin that covers the usual name and zip64 extra field.
    """
    margin = LOCAL_HEADER.size + len(info.filename) + 256
    length = min(margin + info.compress_size, remote.size - info.header_offset)
    blob = remote.read(info.header_offset, length)
    fields = LOCAL_HEADER.unpack(blob[:LOCAL_HEADER.size])
    name_len, extra_len = fields[9], fields[10]
    start = LOCAL_HEADER.size + name_len + extra_len
    raw = blob[start:start + info.compress_size]
    if len(raw) != info.compress_size:
        raw = remote.read(info.header_offset + start, info.compress_size)
    if info.compress_type == zipfile.ZIP_STORED:
        return raw
    if info.compress_type == zipfile.ZIP_DEFLATED:
        return zlib.decompress(raw, -15)
    raise RuntimeError(f"Unsupported compression {info.compress_type}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--signs", default=",".join(SIGNS))
    parser.add_argument("--per-sign", type=int, default=0,
                        help="at most this many clips per sign (0: all)")
    parser.add_argument("--workers", type=int, default=6)
    args = parser.parse_args()
    signs = set(args.signs.split(","))

    with (ROOT / "train.csv").open(newline="", encoding="utf-8") as f:
        rows = [r for r in csv.DictReader(f) if r["sign"] in signs]
    if args.per_sign:
        taken: dict[str, int] = {}
        kept = []
        for r in rows:
            if taken.get(r["sign"], 0) < args.per_sign:
                taken[r["sign"]] = taken.get(r["sign"], 0) + 1
                kept.append(r)
        rows = kept
    todo = [r["path"] for r in rows if not (ROOT / r["path"]).exists()]
    print(f"{len(rows)} files wanted, {len(todo)} still to fetch", flush=True)
    if not todo:
        return 0

    remote = RemoteZip(kaggle_auth())
    print(f"zip is {remote.size / 1e9:.1f} GB; reading its index", flush=True)
    with zipfile.ZipFile(_RangeFile(remote)) as z:
        index = {info.filename: info for info in z.infolist()}
    print(f"index has {len(index)} entries", flush=True)

    def fetch(rel_path: str) -> str:
        info = index.get(rel_path)
        if info is None:
            return "missing from zip"
        data = extract(remote, info)
        if data[:4] != PARQUET_MAGIC:
            return "not a parquet file"
        target = ROOT / rel_path
        target.parent.mkdir(parents=True, exist_ok=True)
        partial = target.with_suffix(".part")
        partial.write_bytes(data)
        partial.replace(target)
        return "ok"

    failed = 0
    with ThreadPoolExecutor(max_workers=args.workers) as pool:
        jobs = {pool.submit(fetch, p): p for p in todo}
        for done, job in enumerate(as_completed(jobs), start=1):
            try:
                status = job.result()
            except Exception as error:  # noqa: BLE001 - report and go on
                status = str(error)
            if status != "ok":
                failed += 1
                print(f"failed {jobs[job]}: {status}", flush=True)
            if done % 200 == 0:
                print(f"{done}/{len(todo)}, {failed} failed", flush=True)
    print(f"finished: {len(todo) - failed} fetched, {failed} failed", flush=True)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
