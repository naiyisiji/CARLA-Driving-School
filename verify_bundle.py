#!/usr/bin/env python3
"""Check a copied environment bundle without extracting its assets."""

import gzip
import hashlib
import json
import re
import sys
import tarfile
import zlib
from pathlib import Path, PurePosixPath


CORE_FILES = {
    ".dockerignore", "Dockerfile", "artifacts-rootfs.tar.gz", "apt-runtime-packages.txt",
    "apt-runtime-versions.json", "build-image.sh", "collect-results.sh", "conda-linux-64-explicit.txt",
    "entrypoint.sh", "environment-manifest.json", "load-image.sh", "miniforge.sha256",
    "pip-requirements.txt", "restore_rootfs.py", "run-server.sh", "run-shell.sh", "verify_bundle.py",
}


def sha256(path):
    with path.open("rb") as file:
        digest = hashlib.sha256()
        for block in iter(lambda: file.read(4 * 1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def safe_path(name):
    path = PurePosixPath(name)
    if not path.parts or path.is_absolute() or ".." in path.parts or "\\" in name:
        raise ValueError(f"Unsafe relative path: {name!r}")
    return path


def verify_archive(archive, required_members):
    required = set(required_members)
    found = set()
    with gzip.open(archive, "rb") as stream, tarfile.open(fileobj=stream, mode="r:") as tar:
        for member in tar:
            relative = safe_path(member.name)
            if relative.parts[:2] != ("home", "nasky") or len(relative.parts) < 3:
                raise ValueError(f"Unexpected archive path: {relative}")
            if not (member.isfile() or member.isdir() or member.issym() or member.islnk()):
                raise ValueError(f"Unsupported archive member: {relative}")
            name = relative.as_posix()
            if name in found:
                raise ValueError(f"Duplicate archive member: {name}")
            found.add(name)
            if member.isfile() or member.islnk():
                required.discard(name)

        # tarfile stops on the first zero header. Require the second and read through the gzip CRC.
        if stream.tell() != tar.offset + 512 or stream.read(512) != bytes(512):
            raise ValueError("Missing TAR end blocks")
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            if block.count(0) != len(block):
                raise ValueError("Unexpected data after the TAR end blocks")
    if required:
        raise ValueError("Required archive members missing: " + ", ".join(sorted(required)[:25]))


def verify_bundle(root):
    root = root.resolve(strict=True)
    records = {}
    for line in (root / "BUNDLE_SHA256SUMS").read_text(encoding="utf-8").splitlines():
        digest, sep, name = line.partition("  ")
        if not sep or not re.fullmatch(r"[0-9a-f]{64}", digest):
            raise ValueError("Invalid BUNDLE_SHA256SUMS record")
        relative = safe_path(name)
        name = relative.as_posix()
        path = root.joinpath(*relative.parts)
        if name in records or not path.is_file() or path.resolve() != path:
            raise ValueError(f"Missing, duplicate or linked bundle file: {name}")
        records[name] = digest
    missing = CORE_FILES.difference(records)
    if missing:
        raise ValueError("Unlisted bundle files: " + ", ".join(sorted(missing)))
    for name, expected in records.items():
        if sha256(root / name) != expected:
            raise ValueError(f"SHA-256 mismatch: {name}")

    manifest = json.loads((root / "environment-manifest.json").read_text(encoding="utf-8"))
    installer = manifest["files"]["miniforge"]
    if installer not in records:
        raise ValueError("The Miniforge installer is missing from BUNDLE_SHA256SUMS")
    wheels = {p.relative_to(root).as_posix() for p in (root / "pip-wheelhouse").iterdir()}
    if wheels != {name for name in records if name.startswith("pip-wheelhouse/")}:
        raise ValueError("The wheelhouse differs from BUNDLE_SHA256SUMS")
    required = manifest["required_archive_members"]
    if not isinstance(required, list) or not required or not all(isinstance(name, str) for name in required):
        raise ValueError("The environment manifest needs a nonempty archive member list")
    verify_archive(root / "artifacts-rootfs.tar.gz", required)


if __name__ == "__main__":
    try:
        verify_bundle(Path(__file__).resolve().parent)
    except (OSError, EOFError, ValueError, KeyError, TypeError, tarfile.TarError, zlib.error) as error:
        print(f"P123_VERIFY_ERROR: {error}", file=sys.stderr)
        sys.exit(2)
    print("P123_BUNDLE_VERIFIED")
