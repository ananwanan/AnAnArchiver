# LiteArc third-party notices

The application repository has no confirmed project-wide license at the F6
starting revision. The maintainer must confirm rights to release the application
code and branding and add an authorized LICENSE. A permissive license such as MIT
or Apache-2.0, or a GPL-family license, requires an explicit owner decision and
review of contributor and dependency obligations.

The Flutter native runner collects notices from the resolved source checkouts.
Use the candidate's `litearc-build/dependency-provenance.json` and
`litearc-build/resolved-dependencies.json` to review the selected libarchive,
zlib, bzip2, xz/liblzma, LZ4, Zstandard, Expat, Mbed TLS, and nested sources.
Unicode data generation and terms are documented in
[third_party/README.md](third_party/README.md). Flutter icon terms are in
[assets/icons/LICENSE.txt](frontend/flutter/assets/icons/LICENSE.txt).

Pending distribution review covers Flutter framework and Engine notices,
bundled Dart and ICU data, Flutter packages and their native transitive
dependencies, Rust crates linked by plugins, MSVC redistributables, fonts,
and branding. Reconcile source licenses and notices against the actual candidate
payload and toolchain. Record exceptions and corresponding source obligations.

`scripts/native_sbom.py` exports the native source inventory from the recorded
build provenance. Add the Flutter, plugin, toolchain runtime and assets inventory
and scan the exact resolved versions before distributing a candidate.
