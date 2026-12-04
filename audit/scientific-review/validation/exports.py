"""Check the replay and export artifacts captured from the running app."""
import csv
import hashlib
import io
import json
import pathlib
import zipfile

root = pathlib.Path(__file__).parent
checks = {}
for path in ("scenario-bundle.zip", "browser-project.json", "browser-replayed.csv",
             "browser-report.html", "browser-report.pdf", "browser-user-guide.html"):
    checks[path] = hashlib.sha256((root/path).read_bytes()).hexdigest()
with zipfile.ZipFile(root/"scenario-bundle.zip") as bundle:
    rows = list(csv.DictReader(io.StringIO(bundle.read("manifest.csv").decode())))
    assert all(hashlib.md5(bundle.read(row["file"])).hexdigest()==row["md5"] for row in rows)
    checks["scenario_manifest_verified_members"] = len(rows)
project=json.loads((root/"browser-project.json").read_text())
assert project["workflow"]=="fixed_sample_size" and abs(project["parameters"]["effect"]-.5)<1e-14
with (root/"browser-replayed.csv").open() as file:
    rows = {r["metric"]:r["value"] for r in csv.DictReader(file)}
assert rows["n_per_arm"]=="64" and rows["n_total"]=="128"
checks["replayed_metrics"] = rows
assert (root/"browser-report.pdf").read_bytes().startswith(b"%PDF")
assert "Methodological provenance" in (root/"browser-report.html").read_text()
print(json.dumps(checks,indent=2))
