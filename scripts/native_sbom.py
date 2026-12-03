"""Export the resolved native source inventory from build provenance as SPDX 2.3."""
import argparse
import json
from pathlib import Path
import uuid


def make_sbom(provenance):
    application = provenance["application"]
    dependencies = provenance["dependencies"]
    if not dependencies or any(not entry["revision"] for entry in dependencies):
        raise ValueError("Native source revisions are required")
    app_url = "https://github.com/ananwanan/AnAnArchiver"
    sources = [(application["revision"], "LiteArc", application["version"], app_url)]
    sources.extend((entry["revision"], entry["name"], entry["version"], entry["url"])
                   for entry in dependencies)
    packages = []
    for index, (revision, name, version, url) in enumerate(sources):
        packages.append({
            "SPDXID": f"SPDXRef-Source-{index}", "name": name, "versionInfo": version,
            "downloadLocation": f"git+{url}@{revision}",
            "sourceInfo": f"Git revision {revision}. This inventory covers native build sources.",
            "filesAnalyzed": False, "licenseDeclared": "NOASSERTION",
            "licenseConcluded": "NOASSERTION", "copyrightText": "NOASSERTION",
        })
    return {
        "spdxVersion": "SPDX-2.3", "dataLicense": "CC0-1.0", "SPDXID": "SPDXRef-DOCUMENT",
        "name": f"LiteArc-{application['version']}-native-sources",
        "documentNamespace": f"{app_url}/spdx/native-sources/{uuid.uuid4()}",
        "creationInfo": {"created": provenance["built_at"],
                         "creators": ["Tool: LiteArc-native-sbom"]},
        "packages": packages,
        "relationships": [{"spdxElementId": "SPDXRef-DOCUMENT", "relationshipType": "DESCRIBES",
                           "relatedSpdxElement": entry["SPDXID"]} for entry in packages],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("provenance", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    provenance = json.loads(args.provenance.read_text(encoding="utf-8"))
    args.output.write_text(json.dumps(make_sbom(provenance), indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
