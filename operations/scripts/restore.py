#!/usr/bin/env python3
import argparse
import json
import os
import re
import shlex
import subprocess
import sys
import uuid
from contextlib import contextmanager
from dataclasses import dataclass
from urllib.parse import quote, urlencode, urlsplit

POOL = "data"
BACKUP = "borgmatic"
POSTGRES = "postgres"
DB_HOST = "postgres.homelab.internal"
DB_DUMPS = f"borgmatic/postgresql_databases/{DB_HOST}"
DATABASES = {
    "authentik": ("authentik", "authentik-worker"),
    "grafana": ("grafana",),
    "immich": ("immich",),
    "mail_archiver": ("mail-archiver",),
    "miniflux": ("miniflux",),
    "ntfy": ("ntfy",),
    "paperless": ("paperless",),
    "vaultwarden": ("vaultwarden",),
}


class RestoreError(Exception):
    pass


@dataclass(frozen=True)
class Volume:
    name: str
    users: frozenset[str]
    archive_path: str | None

    @property
    def key(self):
        return f"{POOL}/{self.name}"

    @property
    def target(self):
        return self.key


@dataclass(frozen=True)
class Plan:
    point: str
    source: str
    volumes: tuple[Volume, ...]
    database: str | None
    instances: frozenset[str]


def command(*args, capture=False, **kwargs):
    return subprocess.run(
        args,
        check=True,
        text=True,
        stdout=subprocess.PIPE if capture else None,
        **kwargs,
    ).stdout


def incus(*args, **kwargs):
    return command("incus", *args, **kwargs)


def remote(instance, *args, **kwargs):
    return incus("exec", "-T", instance, "--", *args, **kwargs)


def query(path, **params):
    url = (
        f"/1.0/{path}?{urlencode(dict(project=os.environ['INCUS_PROJECT'], **params))}"
    )
    return json.loads(command("incus", "query", url, capture=True))


def borgmatic(*args, **kwargs):
    return remote(BACKUP, "borgmatic", *args, **kwargs)


def postgres(script, *args, **kwargs):
    return remote(POSTGRES, "sh", "-eu", "-c", script, "sh", *args, **kwargs)


def discover_targets():
    instances = {item["name"]: item for item in query("instances", recursion=1)}
    backup_paths = {}
    for disk in instances[BACKUP]["expanded_devices"].values():
        path = disk.get("path", "")
        if (
            disk["type"] == "disk"
            and disk.get("pool") == POOL
            and path.startswith("/mnt/applications/")
        ):
            backup_paths[disk["source"]] = path.lstrip("/")
    volumes = {}
    for item in query(f"storage-pools/{POOL}/volumes/custom", recursion=1):
        if item["content_type"] != "filesystem":
            continue
        name = item["name"]
        users = frozenset(
            urlsplit(url).path.split("/")[-1]
            for url in item.get("used_by") or []
            if urlsplit(url).path.startswith("/1.0/instances/")
        )
        # The backup reader stays running; shared PostgreSQL is restored logically.
        if users != {BACKUP} and POSTGRES not in users:
            volume = Volume(name, users - {BACKUP}, backup_paths.get(name))
            volumes[volume.key] = volume
    return instances, volumes


def list_recovery_points(source, volumes):
    if source == "snapshot":
        (volume,) = volumes
        items = query(
            f"storage-pools/{POOL}/volumes/custom/"
            f"{quote(volume.name, safe='')}/snapshots",
            recursion=1,
        )
        return [
            (item["name"].rsplit("/", 1)[-1], item["created_at"])
            for item in sorted(items, key=lambda item: item["created_at"], reverse=True)
        ]
    repos = json.loads(borgmatic("repo-list", "--json", capture=True))
    return sorted(
        [(item["name"], item["start"]) for repo in repos for item in repo["archives"]],
        key=lambda item: item[1],
        reverse=True,
    )


def archive_entries(point, paths):
    pattern = "re:^(?:" + "|".join(map(re.escape, paths)) + ")$"
    return set(
        borgmatic(
            "list",
            "--archive",
            point,
            "--format",
            "{path}{NL}",
            "--path",
            pattern,
            capture=True,
        ).splitlines()
    )


def validate_selection(source, point, volumes, database):
    if not volumes and not database:
        raise RestoreError("Select at least one volume or database.")
    if source == "snapshot" and (len(volumes) != 1 or database):
        raise RestoreError("A local snapshot restores one volume and no database.")
    points = list_recovery_points(source, volumes)
    if point not in dict(points):
        raise RestoreError(f"Recovery point not found: {point}")
    if source == "borg":
        if any(not volume.archive_path for volume in volumes):
            raise RestoreError("Borg restores require volumes mounted for backup.")
        expected = [volume.archive_path for volume in volumes]
        paths = expected + ([f"{DB_DUMPS}/{database}"] if database else [])
        entries = archive_entries(point, paths)
        missing = set(expected) - entries
        if missing:
            raise RestoreError(f"Archive is missing: {', '.join(sorted(missing))}")
        if database and f"{DB_DUMPS}/{database}" not in entries:
            raise RestoreError(
                f"Archive has no individual PostgreSQL dump for {database}."
            )


def confirm_plan(plan, confirmed, app):
    targets = [volume.key for volume in plan.volumes]
    if plan.database:
        targets.append(f"PostgreSQL: {plan.database}")
    print("\nRestore summary")
    if app:
        print(f"  App        {app.title()}")
    label = "Archive" if plan.source == "borg" else "Snapshot"
    print(f"  {label:<10} {plan.point}")
    print("  Replace    " + "\n             ".join(targets))
    names = ", ".join(name.title() for name in sorted(plan.instances))
    print(f"  Downtime   {names or 'None'}")
    rollback = (
        "volumes and database"
        if plan.volumes and plan.database
        else ("database" if plan.database else "volumes")
    )
    print(f"  Rollback   Save current {rollback}")
    return confirmed or input("\nProceed? [y/N]: ").strip().lower() in {"y", "yes"}


@contextmanager
def progress(message):
    print(f"{message}... ", end="", flush=True)
    try:
        yield
    except BaseException:
        print("failed", flush=True)
        raise
    else:
        print("done", flush=True)


@contextmanager
def backup_lock():
    # Keep the existing backup flock held for the lifetime of the restore.
    # Closing stdin releases it, including when the client exits unexpectedly.
    args = (
        "incus",
        "exec",
        "-T",
        BACKUP,
        "--",
        "flock",
        "-n",
        "/run/borgmatic.lock",
        "sh",
        "-eu",
        "-c",
        """
        printf 'locked\\n'
        cat >/dev/null
    """,
    )
    with subprocess.Popen(
        args, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True
    ) as process:
        try:
            with progress("Acquiring backup lock"):
                if (
                    process.stdout.readline() != "locked\n"
                    or process.poll() is not None
                ):
                    raise RestoreError(
                        "Could not acquire the Borgmatic lock. Check for an active backup or restore."
                    )
            yield
        finally:
            with progress("Releasing backup lock"):
                process.stdin.close()
                process.wait()


def save_rollback(plan, run, pg_dir):
    for volume in plan.volumes:
        incus(
            "storage",
            "volume",
            "snapshot",
            "create",
            POOL,
            volume.name,
            run,
            "--no-expiry",
        )
    if plan.database:
        postgres(
            """
            umask 077
            mkdir -p -- "$1"
            export PGPASSWORD=$POSTGRES_PASSWORD
            pg_dump -U postgres -Fc -d "$2" -f "$1/rollback.tmp"
            mv -- "$1/rollback.tmp" "$1/rollback.dump"
        """,
            pg_dir,
            plan.database,
        )


@contextmanager
def mount_volume(volume, name, readonly=False):
    path = f"/mnt/{name}"
    incus(
        "config",
        "device",
        "add",
        BACKUP,
        name,
        "disk",
        f"pool={POOL}",
        f"source={volume.name}",
        f"path={path}",
        f"readonly={'true' if readonly else 'false'}",
        capture=True,
    )
    try:
        remote(BACKUP, "mountpoint", "-q", path)
        yield path
    finally:
        incus("config", "device", "remove", BACKUP, name, capture=True)


def clear_volume(path):
    remote(
        BACKUP,
        "sh",
        "-eu",
        "-c",
        """
        mountpoint -q "$1"
        rm -rf -- "$1"/* "$1"/.[!.]* "$1"/..?*
    """,
        "sh",
        path,
    )


def restore_snapshot(volume, point, run):
    copy = Volume(f"{run}-source", frozenset(), None)
    incus(
        "storage",
        "volume",
        "copy",
        f"{volume.target}/{point}",
        copy.target,
        "--quiet",
        capture=True,
    )
    try:
        with (
            mount_volume(copy, copy.name, readonly=True) as source,
            mount_volume(volume, run) as destination,
        ):
            clear_volume(destination)
            remote(BACKUP, "cp", "-a", f"{source}/.", f"{destination}/")
    finally:
        incus(
            "storage",
            "volume",
            "delete",
            POOL,
            copy.name,
            capture=True,
        )


def restore_files(volume, point, run):
    with mount_volume(volume, run) as destination:
        clear_volume(destination)
        borgmatic(
            "extract",
            "--archive",
            point,
            "--path",
            volume.archive_path,
            "--strip-components",
            str(len(volume.archive_path.split("/"))),
            "--destination",
            destination,
        )
        if volume.name == "omniroute":
            database = f"{destination}/storage.sqlite"
            borgmatic(
                "restore",
                "--archive",
                point,
                "--data-source",
                "omniroute",
                "--restore-path",
                database,
            )
            remote(BACKUP, "chmod", "0600", database)
            remote(BACKUP, "chown", "1000:1000", database)


def restore_database(plan):
    postgres(
        """
        export PGPASSWORD=$POSTGRES_PASSWORD
        owner=$(psql -XAt -U postgres -d postgres -v ON_ERROR_STOP=1 \
            -c "SELECT pg_get_userbyid(datdba) FROM pg_database WHERE datname='$1'")
        test -n "$owner"
        dropdb -U postgres -- "$1"
        createdb -U postgres -O "$owner" -T template0 -- "$1"
    """,
        plan.database,
    )
    borgmatic(
        "restore",
        "--archive",
        plan.point,
        "--database",
        plan.database,
        "--hook",
        "postgresql",
        "--original-hostname",
        DB_HOST,
    )


def execute_plan(plan):
    run = f"restore-{uuid.uuid4()}"
    pg_dir = f"/var/lib/postgresql/data/{run}"
    try:
        run_restore(plan, run, pg_dir)
    except (Exception, KeyboardInterrupt):
        print(f"  Rollback   {run} (check which copies were saved)", file=sys.stderr)
        raise
    print(f"\nRestore completed successfully!\nRollback archive: {run}")


def run_restore(plan, run, pg_dir):
    with backup_lock():
        instances = {
            item["name"]: item["status"] for item in query("instances", recursion=1)
        }
        running = [
            name for name in sorted(plan.instances) if instances.get(name) == "Running"
        ]
        unexpected = [
            name
            for name in plan.instances
            if instances.get(name) not in {"Running", "Stopped", None}
        ]
        if unexpected:
            raise RestoreError(
                f"Unexpected instance state: {', '.join(sorted(unexpected))}"
            )
        for name in running:
            with progress(f"Stopping {name.title()}"):
                incus("stop", name, "--timeout", "120")
        with progress("Saving rollback copies"):
            save_rollback(plan, run, pg_dir)
        if plan.source == "snapshot":
            volume = plan.volumes[0]
            with progress(f"Restoring {volume.key}"):
                restore_snapshot(volume, plan.point, run)
        else:
            for volume in plan.volumes:
                with progress(f"Restoring {volume.key}"):
                    restore_files(volume, plan.point, run)
            if plan.database:
                with progress(f"Restoring PostgreSQL: {plan.database}"):
                    restore_database(plan)
        for name in running:
            with progress(f"Starting {name.title()}"):
                incus("start", name)


def choose(header, values, *, multiple=False, labels=None):
    if not values:
        raise RestoreError(f"No choices available: {header}")
    print(f"\n{header}")
    for index, label in enumerate(labels or values, 1):
        print(f"  {index}) {label}")
    options = "all, comma-separated numbers" if multiple else f"1–{len(values)}"
    while True:
        answer = input(f"Select [{options}, q to quit]: ").strip().lower()
        if answer == "q":
            raise EOFError
        if multiple and answer == "all":
            return values
        parts = answer.split(",") if multiple else [answer]
        try:
            numbers = list(dict.fromkeys(int(part) for part in parts))
        except ValueError:
            numbers = []
        if numbers and all(1 <= number <= len(values) for number in numbers):
            selection = [values[number - 1] for number in numbers]
            return selection if multiple else selection[0]
        print("Invalid selection. Try again.")


def select_plan():
    parser = argparse.ArgumentParser(description="Restore HX Lab data")
    parser.add_argument("--source", choices=("snapshot", "borg"))
    parser.add_argument("--point", help="Exact archive or snapshot name")
    parser.add_argument("--volume", action="append", default=[], metavar="POOL/NAME")
    parser.add_argument("--database", choices=sorted(DATABASES))
    parser.add_argument(
        "--yes", action="store_true", help="Skip confirmation in explicit mode"
    )
    args = parser.parse_args()
    if not args.source and (args.point or args.volume or args.database or args.yes):
        parser.error("Explicit arguments require --source.")
    if args.source and not args.point:
        parser.error("--source requires --point.")
    instances, volumes = discover_targets()
    app = None
    if args.source:
        unknown = set(args.volume) - volumes.keys()
        if unknown:
            raise RestoreError(
                f"Unknown or unsupported volume: {', '.join(sorted(unknown))}"
            )
        targets = [volumes[key] for key in dict.fromkeys(args.volume)]
        source, point, database = args.source, args.point, args.database
        validate_selection(source, point, targets, database)
    else:
        apps = {name for volume in volumes.values() for name in volume.users}
        apps.update(
            name for users in DATABASES.values() for name in users if name in instances
        )
        unattached = {
            key: volume for key, volume in volumes.items() if not volume.users
        }
        apps = sorted(apps) + (["Unattached volumes"] if unattached else [])
        app = choose("Application", apps, labels=[name.title() for name in apps])
        attached = {
            key: volume for key, volume in volumes.items() if app in volume.users
        }
        if app == "Unattached volumes":
            attached = unattached
        databases = {
            f"PostgreSQL: {name}": name
            for name, users in DATABASES.items()
            if app in users
        }
        covered = {
            key: volume for key, volume in attached.items() if volume.archive_path
        }
        choices = ["Local Incus snapshot"] if attached else []
        if covered or databases:
            choices.append("Offsite Borg archive")
        source = "snapshot" if choose("Source", choices).startswith("Local") else "borg"
        database = None
        targets = []
        if source == "snapshot":
            targets = [attached[choose("Volume", sorted(attached))]]
        points = list_recovery_points(source, targets)
        point = choose(
            "Snapshot (UTC)" if source == "snapshot" else "Archive (UTC)",
            [name for name, _ in points],
            labels=[f"{date[:16].replace('T', ' ')}  {name}" for name, date in points],
        )
        if source == "borg":
            entries = archive_entries(
                point,
                [v.archive_path for v in covered.values()]
                + [f"{DB_DUMPS}/{db}" for db in databases.values()],
            )
            covered = {
                key: v for key, v in covered.items() if v.archive_path in entries
            }
            databases = {
                key: db
                for key, db in databases.items()
                if f"{DB_DUMPS}/{db}" in entries
            }
            keys = sorted(covered)
            selected = choose(
                "Targets",
                keys + list(databases),
                multiple=True,
                labels=[f"Volume:   {key}" for key in keys]
                + [f"Database: {db}" for db in databases.values()],
            )
            targets = [covered[key] for key in selected if key in covered]
            database = next(
                (databases[key] for key in selected if key in databases), None
            )
    affected = frozenset().union(
        *(volume.users for volume in targets), DATABASES.get(database, ())
    )
    plan = Plan(point, source, tuple(targets), database, affected)
    if confirm_plan(plan, args.yes, app):
        return plan


def main():
    if not os.environ.get("INCUS_REMOTE") or not os.environ.get("INCUS_PROJECT"):
        raise RestoreError("INCUS_REMOTE and INCUS_PROJECT are required.")
    try:
        plan = select_plan()
    except (EOFError, KeyboardInterrupt):
        print("\nRestore cancelled.")
        return
    if plan is None:
        print("Restore cancelled.")
        return
    print()
    execute_plan(plan)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
    except subprocess.CalledProcessError as error:
        print(
            f"Command failed: {shlex.join(error.cmd[:4])} (exit {error.returncode})",
            file=sys.stderr,
        )
        sys.exit(1)
    except (RestoreError, FileNotFoundError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
