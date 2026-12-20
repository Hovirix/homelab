#!/usr/bin/env python3

import datetime
import fcntl
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from html import escape
from pathlib import Path

DIR = Path(".artifacts/security")
SEVERITIES = ("CRITICAL", "HIGH", "MEDIUM", "LOW", "UNKNOWN")
POLICY = "Block introduced, unexcepted, fixable HIGH/CRITICAL findings; inherited findings remain backlog."
REGISTRIES = {"ghcr": "ghcr.io", "docker": "docker.io"}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(text):
    return hashlib.sha256(text.encode()).hexdigest()


def write_json(path, data):
    path.write_text(json.dumps(data, indent=2) + "\n")


def git(*args):
    return subprocess.check_output(["git", *args], text=True)


def parse_platform(paths):
    if not paths:
        return []
    return json.loads(
        subprocess.check_output(
            ["conftest", "parse", "--combine", "--parser", "hcl2", *paths],
            text=True,
        )
    )


def platform_config(revision=None):
    if revision is None:
        return parse_platform(sorted(Path("platform").glob("*.tf")))
    tree = f"{revision}:platform"
    paths = sorted(
        name
        for name in git("ls-tree", "--name-only", "-z", tree).split("\0")
        if name.endswith(".tf")
    )
    with tempfile.TemporaryDirectory() as temporary:
        directory = Path(temporary)
        for name in paths:
            (directory / name).write_text(git("show", f"{tree}/{name}"))
        return parse_platform([directory / name for name in paths])


def inventory(files):
    locals_by_name = {}
    for file in files:
        for block in file["contents"].get("locals", []):
            for name, value in block.items():
                locals_by_name.setdefault(name, []).append(value)

    deployments = {}
    for file in files:
        source = f"platform/{Path(file['path']).name}"
        instances = file["contents"].get("resource", {}).get("incus_instance", {})
        for name, blocks in instances.items():
            target = f"incus_instance.{name}"
            require(
                len(blocks) == 1 and target not in deployments,
                f"Duplicate workload: {target}",
            )
            image = blocks[0].get("image")
            require(isinstance(image, str), f"Missing image: {target}")
            local = re.fullmatch(r"\$\{local\.([A-Za-z_][A-Za-z0-9_-]*)\}", image)
            if local:
                values = locals_by_name.get(local[1], [])
                require(
                    len(values) == 1 and isinstance(values[0], str),
                    f"Unresolved image: {target}",
                )
                image = values[0]
            if image.startswith("images:"):
                continue
            remote, _, ref = image.partition(":")
            require(remote in REGISTRIES and ref, f"Unsupported image: {target}")
            deployments[target] = {
                "target": target,
                "source": source,
                "image": f"{REGISTRIES[remote]}/{ref}",
            }
    return deployments


def prepare_scan():
    mode = os.environ.get("SECURITY_MODE", "full")
    require(mode in ("pr", "full"), f"Unknown security mode: {mode}")
    commit = git("rev-parse", "HEAD").strip()
    base = ""
    previous = {}
    if mode == "pr":
        reference = os.environ.get("SECURITY_BASE_REF")
        require(reference, "PR scans require SECURITY_BASE_REF")
        base = git("merge-base", "HEAD", reference).strip()
        previous = inventory(platform_config(base))

    current = inventory(platform_config())
    require(current or previous, "No OCI workloads found")
    changed = set()
    if base:
        changed.update(
            git("diff", "--name-only", "--no-renames", "-z", base, "--").split("\0")
        )
        untracked = git(
            "ls-files",
            "--others",
            "--exclude-standard",
            "-z",
            "--",
            "security/ignore",
            os.environ["TRIVY_CONFIG"],
        )
        changed.update(untracked.split("\0"))
    config_changed = os.environ["TRIVY_CONFIG"] in changed
    deployments, images, exceptions = [], set(), []
    for target, deployment in sorted(current.items()):
        ignore = Path(f"security/ignore/{target}.yaml")
        existing = str(ignore) if ignore.exists() or ignore.is_symlink() else None
        if existing:
            exceptions.append(existing)
        old_image = previous.get(target, {}).get("image")
        exceptions_changed = str(ignore) in changed
        if old_image == deployment["image"] and not (
            config_changed or exceptions_changed
        ):
            continue
        deployments.append(
            {
                **deployment,
                "base_image": old_image,
                "ignore": existing,
                "exceptions_changed": exceptions_changed,
            }
        )
        images.add(deployment["image"])
        if old_image:
            images.add(old_image)
    return {
        "commit": commit,
        "base": base,
        "mode": mode,
        "deployments": deployments,
        "removed": [
            {key: deployment[key] for key in ("target", "source", "image")}
            for target, deployment in sorted(previous.items())
            if target not in current
        ],
        "exceptions": exceptions,
        "images": sorted(images),
    }


def trivy(*args, **kwargs):
    return subprocess.run(["trivy", *args], check=True, **kwargs)


def database_version():
    version = json.loads(
        trivy("--version", "--format", "json", capture_output=True).stdout
    )
    return {key: version[key] for key in ("Version", "VulnerabilityDB", "JavaDB")}


def scan(manifest):
    write_json(DIR / "manifest.json", manifest)
    for exception in manifest["exceptions"]:
        validate_exception(Path(exception))
    if not manifest["images"]:
        return {}
    trivy("image", "--download-db-only")
    trivy("image", "--download-java-db-only")
    database = database_version()
    write_json(DIR / "database.json", database)
    reports = {}
    for image in manifest["images"]:
        output = DIR / "json/images" / f"{digest(image)}.json"
        print(f"Scanning {image}", flush=True)
        trivy(
            "image",
            "--scanners",
            "vuln",
            "--skip-db-update",
            "--skip-java-db-update",
            "--ignorefile",
            "/dev/null",
            "--exit-code",
            "0",
            "--list-all-pkgs",
            "--severity",
            ",".join(SEVERITIES),
            "--ignore-unfixed=false",
            "--format",
            "json",
            "--output",
            str(output),
            image,
        )
        reports[image] = load_report(output, image)
    require(database == database_version(), "Scanner databases changed during scanning")
    return reports


def validate_exception(path):
    parsed = json.loads(
        subprocess.check_output(
            [
                "yq",
                "-o=json",
                '{"file": ., "expiry_tags": [.vulnerabilities[] | .expired_at | tag]}',
                str(path),
            ],
            text=True,
        )
    )
    data = parsed["file"]
    require(
        isinstance(data, dict) and set(data) == {"vulnerabilities"},
        f"Invalid exception file: {path}",
    )
    require(
        isinstance(data["vulnerabilities"], list),
        f"Expected vulnerability list: {path}",
    )
    for entry, expiry_tag in zip(
        data["vulnerabilities"], parsed["expiry_tags"], strict=True
    ):
        allowed = {"id", "owner", "statement", "expired_at", "paths", "purls"}
        require(
            isinstance(entry, dict) and not set(entry) - allowed,
            f"Invalid exception: {path}",
        )
        for field in ("id", "owner", "statement"):
            require(
                isinstance(entry.get(field), str) and entry[field].strip(),
                f"Missing {field}: {path}",
            )
        date = entry.get("expired_at")
        require(
            expiry_tag == "!!timestamp"
            and isinstance(date, str)
            and re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}", date),
            f"Expected an unquoted YYYY-MM-DD exception date: {path}",
        )
        require(
            datetime.date.fromisoformat(date)
            > datetime.datetime.now(datetime.UTC).date(),
            f"Expired exception: {path}",
        )
        for field in ("paths", "purls"):
            values = entry.get(field, [])
            require(isinstance(values, list), f"Invalid {field}: {path}")
            require(
                all(isinstance(value, str) and value.strip() for value in values),
                f"Invalid {field}: {path}",
            )


def package_version(package):
    version = package.get("Version", "")
    if package.get("Release"):
        version += f"-{package['Release']}"
    if package.get("Epoch"):
        version = f"{package['Epoch']}:{version}"
    return version


def load_report(path, image):
    data = json.loads(path.read_text())
    require(
        data.get("SchemaVersion") == 2
        and data.get("ArtifactType") == "container_image",
        f"Invalid scan: {path}",
    )
    require(data.get("ArtifactName") == image, f"Wrong scanned image: {path}")
    require(
        re.fullmatch(
            r"sha256:[a-f0-9]{64}", data.get("Metadata", {}).get("ImageID", "")
        ),
        f"Missing image ID: {path}",
    )
    results = data.setdefault("Results", [])
    require(isinstance(results, list), f"Invalid scan results: {path}")
    for result in results:
        require(
            result.get("Class") in ("os-pkgs", "lang-pkgs")
            and result.get("Target")
            and result.get("Type"),
            f"Invalid package target: {path}",
        )
        inventory = result.setdefault("Packages", [])
        require(isinstance(inventory, list), f"Invalid package inventory: {path}")
        packages = {
            (package["Name"], package_version(package)) for package in inventory
        }
        package_ids = {
            (package["ID"], package["Name"])
            for package in inventory
            if package.get("ID")
        }
        for vuln in result.get("Vulnerabilities", []):
            require(
                vuln.get("VulnerabilityID") and vuln.get("Severity") in SEVERITIES,
                f"Invalid finding: {path}",
            )
            require(
                vuln.get("PkgName") and vuln.get("InstalledVersion"),
                f"Incomplete finding: {path}",
            )
            require(
                (vuln["PkgID"], vuln["PkgName"]) in package_ids
                if vuln.get("PkgID")
                else (vuln["PkgName"], vuln["InstalledVersion"]) in packages,
                f"Finding missing from package inventory: {path}",
            )
    return data


def target_key(result):
    return f"os/{result['Type']}" if result["Class"] == "os-pkgs" else result["Target"]


def findings(data):
    found = {}
    for result in data.get("Results", []):
        for vuln in result.get("Vulnerabilities", []):
            key = (vuln["VulnerabilityID"], vuln["PkgName"], target_key(result))
            found.setdefault(key, []).append(vuln)
    return found


def compare(old, new):
    before, after = findings(old), findings(new)
    groups = {
        "Introduced": after.keys() - before.keys(),
        "Inherited": after.keys() & before.keys(),
        "Patched": set(),
        "Removed": set(),
        "No longer detected": set(),
    }
    disappeared = before.keys() - after.keys()
    if not disappeared:
        return before, after, groups

    packages = {}
    for result in new["Results"]:
        for package in result["Packages"]:
            packages.setdefault((package["Name"], target_key(result)), set()).add(
                package_version(package)
            )
    for key in disappeared:
        versions = packages.get(key[1:])
        fixes = {
            version.strip()
            for vuln in before[key]
            for version in vuln.get("FixedVersion", "").split(",")
            if version.strip()
        }
        affected = {vuln["InstalledVersion"] for vuln in before[key]}
        # shortcut: exact fixed versions only; broader classification needs upstream range evaluation.
        if versions is None:
            groups["Removed"].add(key)
        elif versions <= fixes and not versions & affected:
            groups["Patched"].add(key)
        else:
            groups["No longer detected"].add(key)
    return before, after, groups


def severity(vulnerabilities):
    return min((vuln["Severity"] for vuln in vulnerabilities), key=SEVERITIES.index)


def fixable(vuln):
    return bool(vuln.get("FixedVersion")) and vuln["Severity"] in ("HIGH", "CRITICAL")


def fixable_count(found):
    return sum(any(fixable(vuln) for vuln in vulns) for vulns in found.values())


def apply_exception(deployment, raw):
    if not deployment["ignore"]:
        return raw, 0
    source = DIR / "json/images" / f"{digest(deployment['image'])}.json"
    output = DIR / "json/images" / f"{digest(deployment['target'])}.exceptions.json"
    trivy(
        "convert",
        "--ignorefile",
        deployment["ignore"],
        "--show-suppressed",
        "--severity",
        ",".join(SEVERITIES),
        "--format",
        "json",
        "--output",
        str(output),
        str(source),
    )
    filtered = load_report(output, deployment["image"])
    require(
        filtered["Metadata"]["ImageID"] == raw["Metadata"]["ImageID"],
        f"Exception report changed image: {deployment['target']}",
    )
    suppressed = sum(
        len(result.get("ExperimentalModifiedFindings", []))
        for result in filtered["Results"]
    )
    raw_count = sum(len(vulns) for vulns in findings(raw).values())
    filtered_count = sum(len(vulns) for vulns in findings(filtered).values())
    require(
        raw_count == filtered_count + suppressed,
        f"Exception report lost findings: {deployment['target']}",
    )
    return filtered, suppressed


def table(columns):
    lines = [
        "| Severity | " + " | ".join(columns) + " |",
        "|---|" + "---:|" * len(columns),
    ]
    for level in SEVERITIES:
        counts = [
            sum(severity(vulns) == level for vulns in values.values())
            for values in columns.values()
        ]
        lines.append(f"| {level} | " + " | ".join(map(str, counts)) + " |")
    return "\n".join(lines) + "\n\n"


def code(value):
    text = escape(" ".join(value.splitlines())).replace("|", "&#124;")
    return f"<code>{text}</code>"


def row(*cells):
    return "| " + " | ".join(map(str, cells)) + " |\n"


def report_table(headers, rows, limit=None):
    lines = [row(*headers), row(*("---" for _ in headers))]
    size = sum(len(line.encode()) for line in lines)
    for line in rows:
        size += len(line.encode())
        if limit is not None and size > limit:
            lines.append("\n_More rows in the full report._\n")
            break
        lines.append(line)
    return "".join(lines) + "\n"


def short_image(image, show_digest=False):
    reference, _, digest_ref = image.partition("@")
    tag = reference.rsplit("/", 1)[-1].partition(":")[2] or reference
    if show_digest and digest_ref:
        return f"{tag}@{digest_ref[:19]}"
    return tag


def image_update(deployment):
    old, new = deployment["base_image"], deployment["image"]
    if old is None:
        return f"Added · {code(short_image(new))}"
    if old == new:
        reason = (
            "Exceptions changed"
            if deployment["exceptions_changed"]
            else "Scan config changed"
        )
        return f"{reason} · {code(short_image(new))}"
    if old.split("@", 1)[0] == new.split("@", 1)[0]:
        return f"{code(short_image(old, True))} → {code(short_image(new, True))}"
    if old.split("@", 1)[0].rsplit(":", 1)[0] != new.split("@", 1)[0].rsplit(":", 1)[0]:
        return f"{code(old.split('@', 1)[0])} → {code(new.split('@', 1)[0])}"
    return f"{code(short_image(old))} → {code(short_image(new))}"


def report(manifest, reports):
    full = manifest["mode"] == "full"
    overview, blocker_rows, details, summary = [], [], [], []
    blocker_count = 0
    for deployment in manifest["deployments"]:
        target, image = deployment["target"], deployment["image"]
        old_image = deployment["base_image"]
        raw = reports[image]
        filtered, suppressed = apply_exception(deployment, raw)
        old = reports[old_image] if old_image else {"Results": []}
        before, after, groups = compare(old, raw)
        eligible = {
            key: [vuln for vuln in vulns if fixable(vuln)]
            for key, vulns in findings(filtered).items()
            if any(fixable(vuln) for vuln in vulns)
        }
        require(
            eligible.keys() <= after.keys(),
            f"Gate results disagree with raw scan: {target}",
        )
        blockers = eligible.keys() - before.keys() if not full else set()
        blocker_count += len(blockers)
        columns = {"Current": after}
        if not full:
            columns = {"Base": before, "Proposed": after}
            for name, keys in groups.items():
                values = after if name in ("Introduced", "Inherited") else before
                columns[name] = {key: values[key] for key in keys}
            overview.append(
                row(
                    code(target),
                    image_update(deployment),
                    len(blockers),
                    len(groups["Introduced"]),
                    len(groups["Patched"]),
                    len(groups["Removed"]),
                    len(groups["No longer detected"]),
                )
            )
        for key in sorted(
            blockers, key=lambda key: (SEVERITIES.index(severity(eligible[key])), key)
        ):
            versions = sorted(
                {
                    (vuln["InstalledVersion"], vuln["FixedVersion"])
                    for vuln in eligible[key]
                }
            )
            version_text = "<br>".join(
                f"{code(installed)} → {code(fixed)}" for installed, fixed in versions
            )
            blocker_rows.append(
                row(
                    code(target),
                    code(key[0]),
                    severity(eligible[key]),
                    code(key[1]),
                    version_text,
                )
            )

        counts = str(fixable_count(after))
        if not full:
            counts = f"{fixable_count(before)} → {counts}"
        detail = (
            table(columns)
            + f"Fixable HIGH/CRITICAL before exceptions: **{counts}**.\n\n"
            + f"Applied exceptions: **{suppressed}** suppressed findings.\n\n"
        )
        if deployment["ignore"]:
            detail += f"Exception file: {code(deployment['ignore'])}.\n\n"
        details.append(f"### {code(target)}\n\n{detail}")
        summary.append(f"## {code(target)}\n\nImage: {code(image)}\n\n")
        if old_image:
            summary.append(f"Base: {code(old_image)}\n\n")
        summary.append(detail)
        if full:
            summary.append(
                f"Unexcepted, fixable HIGH/CRITICAL: **{len(eligible)}**.\n\n"
            )
        else:
            for name, keys in groups.items():
                if keys and name != "Inherited":
                    entries = "\n".join(
                        "- " + " · ".join(map(code, key)) for key in sorted(keys)
                    )
                    summary.append(f"### {name} findings\n\n{entries}\n\n")

    for deployment in manifest["removed"]:
        target, image = deployment["target"], deployment["image"]
        overview.append(
            row(code(target), f"Removed · {code(short_image(image))}", *(["—"] * 5))
        )
        summary.append(
            f"## Removed deployment: {code(target)}\n\nImage: {code(image)}. Findings retired.\n\n"
        )

    if full:
        status = "Inventory complete"
    elif blocker_count:
        status = f"Fail — {blocker_count} new {'blocker' if blocker_count == 1 else 'blockers'}"
    elif not overview:
        status = "No image or exception changes"
    else:
        status = "Pass"

    comment = f"## Image security: {status}\n\n"
    if overview:
        comment += report_table(
            (
                "Workload",
                "Image update",
                "Blocking",
                "Introduced",
                "Patched",
                "Removed",
                "No longer detected",
            ),
            overview,
            limit=12000,
        )
    if blocker_rows:
        headers = ("Workload", "CVE", "Severity", "Package", "Installed → fixed")
        heading = "### Blocking findings\n\n"
        comment += heading + report_table(headers, blocker_rows, limit=24000)
        summary[:0] = [heading, report_table(headers, blocker_rows)]
    if details and not full:
        comment += "<details>\n<summary>Severity, inherited findings, and exceptions</summary>\n\n"
        size = 0
        for detail in details:
            size += len(detail.encode())
            if size > 12000:
                comment += "_More workload details in the full report._\n\n"
                break
            comment += detail
        comment += "</details>\n\n"

    header = f"# Image security: {status}\n\n{POLICY}\n\n"
    if not full and overview:
        header += "Patched requires an exact upstream fixed version. Removed and no longer detected are separate outcomes.\n\n"
    return status, header + "".join(summary), comment, bool(blocker_count)


def run():
    reports = DIR / "json/images"
    reports.mkdir(parents=True, exist_ok=True)
    for path in reports.glob("*.json"):
        path.unlink()
    for name in ("manifest.json", "database.json", "summary.md", "comment.md"):
        (DIR / name).unlink(missing_ok=True)

    try:
        manifest = prepare_scan()
        status, summary, comment, failed = report(manifest, scan(manifest))
    except (
        OSError,
        ValueError,
        TypeError,
        KeyError,
        AttributeError,
        IndexError,
        subprocess.CalledProcessError,
    ) as error:
        status, failed = "Scan error", True
        print(f"Image security: {error}", file=sys.stderr)
        summary = f"# Image security: {status}\n\n{code(str(error))}\n"
        comment = f"## Image security: {status}\n\n{code(str(error)[:500])}\n\n"

    (DIR / "summary.md").write_text(summary)
    pr = os.environ.get("SECURITY_MODE") == "pr"
    if pr:
        if url := os.environ.get("REPORT_URL"):
            label = (
                "Run logs"
                if status == "Scan error"
                else "Full report and scan evidence (image-security artifact)"
            )
            comment += f"[{label}]({url})\n"
        (DIR / "comment.md").write_text(comment)
    if step_summary := os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(step_summary, "a") as output:
            output.write(comment if pr else summary[:100000])
    print(f"Image security: {status}. Report: {DIR / 'summary.md'}")
    return int(failed)


def main():
    os.environ.setdefault("TRIVY_CONFIG", "security/trivy.yaml")
    DIR.mkdir(parents=True, exist_ok=True)
    with (DIR / ".lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        return run()


if __name__ == "__main__":
    sys.exit(main())
