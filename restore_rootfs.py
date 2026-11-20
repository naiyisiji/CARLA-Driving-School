#!/usr/bin/env python3
import json
import posixpath
import tarfile
from pathlib import Path, PurePosixPath


RESTORE_ROOT = Path("/home/nasky")


def checked_member(member, destination):
    """Keep original internal links without extracting through link aliases."""
    relative = PurePosixPath(member.name)
    target = Path(destination).joinpath(*relative.parts)
    if relative.is_absolute() or ".." in relative.parts or not target.is_relative_to(RESTORE_ROOT):
        raise SystemExit(f"Unsafe archive member: {member.name}")
    if target.parent.resolve() != target.parent or target.is_symlink():
        raise SystemExit(f"Archive member would write through a link: {member.name}")
    if not (member.isreg() or member.isdir() or member.issym() or member.islnk()):
        raise SystemExit(f"Unsupported archive member type: {member.name}")

    if member.issym() or member.islnk():
        base = str(target.parent) if member.issym() else destination
        linked = Path(posixpath.normpath(posixpath.join(base, member.linkname)))
        if not linked.is_relative_to(RESTORE_ROOT) or not linked.resolve().is_relative_to(RESTORE_ROOT):
            raise SystemExit(f"Archive link leaves /home/nasky: {member.name} -> {member.linkname}")
        if member.islnk() and (linked.parent.resolve() != linked.parent or linked.is_symlink()):
            raise SystemExit(f"Archive hard link would alias a symbolic link: {member.name}")
    return member.replace(mode=member.mode & 0o777, uid=None, gid=None, uname=None, gname=None)


def main():
    bundle = Path("/tmp/p123")
    manifest = json.loads((bundle / "environment-manifest.json").read_text(encoding="utf-8"))
    with tarfile.open(bundle / "artifacts-rootfs.tar.gz", "r|gz") as archive:
        archive.extractall("/", filter=checked_member)

    module = Path(manifest["carla_python_module"])
    conda = Path(manifest["conda_prefix"])
    pythonpath = ""
    if not module.is_relative_to(conda):
        egg = next((parent for parent in module.parents if parent.suffix == ".egg"), None)
        pythonpath = str(egg if egg is not None else module.parent.parent)
    marker = RESTORE_ROOT / ".p123_carla_pythonpath"
    if marker.is_symlink():
        raise SystemExit(f"Cannot write CARLA import path through a link: {marker}")
    marker.write_text(pythonpath + "\n", encoding="utf-8")
    print("P123_ROOTFS_RESTORED_TO_ORIGINAL_ABSOLUTE_PATHS")
    print("P123_CARLA_PYTHONPATH:", pythonpath or "(inside Conda environment)")


if __name__ == "__main__":
    main()
