"""Package and validate a clean Windows x64 Flutter Release staging directory."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import stat
import struct
import tempfile
from zipfile import BadZipFile, ZIP_DEFLATED, ZipFile


REQUIRED = {
    "LiteArc.exe", "flutter_windows.dll", "ananarchiver_c_api.dll",
    "data/app.so", "data/icudtl.dat", "README.txt",
    "msvcp140.dll", "vcruntime140.dll", "vcruntime140_1.dll", "data/flutter_assets/AssetManifest.bin", "data/flutter_assets/NOTICES.Z",
    "litearc-build/dependency-provenance.json", "litearc-build/flutter-sdk.json",
    "litearc-build/resolved-dependencies.json", "litearc-build/pubspec.lock",
}
VERSION = re.compile(r"[0-9]+\.[0-9]+\.[0-9]+-alpha\.[0-9]+")


def artifact_name(version):
    if not VERSION.fullmatch(version):
        raise ValueError("Expected a LiteArc alpha product version")
    return f"LiteArc-{version}-windows-x64-portable.zip"


def validate_path(name):
    path = PurePosixPath(name)
    if not path.parts or path.as_posix() != name or any(
        part in {"", ".", ".."} or re.search(r'[:\\<>|?*"\x00-\x1f]', part)
        or part.endswith((" ", ".")) or re.fullmatch(
            r"(?:con|prn|aux|nul|com[1-9¹²³]|lpt[1-9¹²³])(?:\..*)?", part, re.I
        ) for part in path.parts
    ) or path.is_absolute():
        raise ValueError(f"Invalid Windows package path: {name!r}")
    if any(part.casefold() in {".git", ".dart_tool", "cmakefiles"} for part in path.parts):
        raise ValueError(f"Unexpected development directory: {name!r}")
    lower = path.name.casefold()
    if lower.startswith(("qt5", "qt6", "qwindows", ".env")) or lower.endswith(
        (".pdb", ".obj", ".lib", ".ilk", ".pfx", ".p12", ".pem", ".key", ".log")
    ) or lower in {"cmakecache.txt", "flutter.bat", "dart.exe", "cl.exe"}:
        raise ValueError(f"Unexpected development, Qt, or private file: {name!r}")


def digest(stream):
    return hashlib.file_digest(stream, "sha256").hexdigest()


def verify_pe(stream, name):
    head = stream.read(64)
    if len(head) < 64 or head[:2] != b"MZ":
        raise ValueError(f"Invalid PE header: {name}")
    offset = struct.unpack_from("<I", head, 60)[0]
    if not 64 <= offset <= 1024 * 1024:
        raise ValueError(f"Invalid PE offset: {name}")
    stream.seek(offset)
    if stream.read(6) != b"PE\0\0\x64\x86":
        raise ValueError(f"Expected Windows x64 PE: {name}")


def verify(archive, version):
    if archive.name != artifact_name(version):
        raise ValueError("Archive filename does not match the requested release")
    with ZipFile(archive) as bundle:
        names = set()
        parents = set()
        hashes = {}
        for entry in bundle.infolist():
            name = entry.filename.removeprefix("LiteArc/")
            if name == entry.filename or entry.is_dir() or stat.S_ISLNK(entry.external_attr >> 16):
                raise ValueError(f"Unexpected ZIP entry: {entry.filename!r}")
            validate_path(name)
            folded = name.casefold()
            ancestors = {str(parent) for parent in PurePosixPath(folded).parents} - {"."}
            if folded in names or folded in parents or ancestors & names:
                raise ValueError(f"Conflicting Windows package path: {name!r}")
            names.add(folded)
            parents.update(ancestors)
            with bundle.open(entry) as stream:
                hashes[name] = digest(stream)
            if name.casefold().endswith((".dll", ".exe")):
                with bundle.open(entry) as stream:
                    verify_pe(stream, name)
        missing = REQUIRED - hashes.keys()
        if missing:
            raise ValueError(f"Incomplete bundle. Missing required files: {sorted(missing)}")
        if not any(path.startswith("litearc-build/licenses/") for path in hashes):
            raise ValueError("Incomplete bundle. Missing license notices.")
        with bundle.open("LiteArc/data/app.so") as stream:
            aot = stream.read(20)
        if len(aot) != 20 or aot[:6] != b"\x7fELF\x02\x01" or aot[18:20] != b"\x3e\x00":
            raise ValueError("Expected the Flutter AOT x86_64 ELF snapshot")
        manifest = json.loads(bundle.read("LiteArc/build-manifest.json"))
        if hashes.pop("build-manifest.json") is None or hashes != manifest["files"]:
            raise ValueError("Build manifest file inventory does not match the ZIP")
        native = json.loads(bundle.read("LiteArc/litearc-build/dependency-provenance.json"))
        flutter = json.loads(bundle.read("LiteArc/litearc-build/flutter-sdk.json"))
        resolution = json.loads(bundle.read("LiteArc/litearc-build/resolved-dependencies.json"))
        resolved = {entry["path"]: entry["revision"] for entry in resolution["dependencies"]}
        if not native["dependencies"] or any(
            resolved.get(entry["path"]) != entry["revision"] for entry in native["dependencies"]
        ):
            raise ValueError("Native dependency revisions differ from the replayed manifest")
        if (manifest["native"] != native or manifest["flutter"] != flutter
                or manifest["product_version"] != version or manifest["platform"] != "windows-x64"
                or manifest["configuration"] != "Release" or manifest["channel"] != "alpha"
                or native["application"]["version"] != version or native["application"]["dirty"]
                or flutter["nativeConfiguration"] != "Release"
                or flutter["architecture"].lower() not in {"amd64", "x86_64", "x64"}
                or native["qt_source"] != "disabled"):
            raise ValueError("Build provenance is inconsistent with a clean Windows x64 Flutter Release")
    return {"schema_version": 1, "archive": archive.name, "sha256": file_digest(archive),
            "verified_files": len(hashes)}


def file_digest(path):
    with path.open("rb") as stream:
        return digest(stream)


def package(source, output, version):
    output.mkdir(parents=True, exist_ok=True)
    target = output / artifact_name(version)
    if not source.is_dir():
        raise ValueError(f"Release staging directory does not exist: {source}")
    candidates = {}
    for path in sorted(source.rglob("*")):
        name = path.relative_to(source).as_posix()
        info = path.lstat()
        if path.is_symlink() or getattr(info, "st_file_attributes", 0) & 0x400:
            raise ValueError(f"Unexpected link in Release staging: {name}")
        if path.is_dir():
            continue
        validate_path(name)
        if not stat.S_ISREG(info.st_mode) or name == "build-manifest.json":
            raise ValueError(f"Unexpected staged file: {name}")
        candidates[name] = path

    native = json.loads(candidates["litearc-build/dependency-provenance.json"].read_bytes())
    flutter = json.loads(candidates["litearc-build/flutter-sdk.json"].read_bytes())
    manifest = {"schema_version": 1, "product_version": version, "platform": "windows-x64",
                "configuration": "Release", "channel": "alpha", "native": native,
                "flutter": flutter, "files": {name: file_digest(path) for name, path in candidates.items()}}
    manifest_bytes = (json.dumps(manifest, indent=2) + "\n").encode("utf-8")
    with tempfile.TemporaryDirectory(dir=output) as work:
        staged = Path(work) / target.name
        with ZipFile(staged, "w", compression=ZIP_DEFLATED) as bundle:
            for name, path in candidates.items():
                bundle.write(path, f"LiteArc/{name}")
            bundle.writestr("LiteArc/build-manifest.json", manifest_bytes)
        report = verify(staged, version)
        staged.replace(target)

    (output / "build-manifest.json").write_bytes(manifest_bytes)
    (output / "SHA256SUMS.txt").write_text(f"{report['sha256']}  {target.name}\n", encoding="utf-8")
    (output / "release-validation.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--version", required=True)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--stage", type=Path, help="Trusted clean build staging directory")
    mode.add_argument("--verify", type=Path, help="Validate an existing candidate ZIP")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    try:
        if args.verify:
            report = verify(args.verify, args.version)
            expected = f"{report['sha256']}  {args.verify.name}"
            sums = args.verify.with_name("SHA256SUMS.txt").read_text(encoding="utf-8")
            if expected not in sums.splitlines():
                raise ValueError("SHA256SUMS.txt does not match the ZIP")
            external = args.verify.with_name("build-manifest.json").read_bytes()
            with ZipFile(args.verify) as bundle:
                if external != bundle.read("LiteArc/build-manifest.json"):
                    raise ValueError("External build manifest differs from the archived copy")
            print(json.dumps(report, indent=2))
        elif args.output:
            package(args.stage, args.output, args.version)
        else:
            parser.error("--stage requires --output")
    except (BadZipFile, KeyError, OSError, ValueError) as error:
        parser.exit(1, f"Portable validation failed: {error}\n")


if __name__ == "__main__":
    main()
