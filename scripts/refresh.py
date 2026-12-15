"""Resolve upstream inputs without executing the proposed sources."""
import json
from pathlib import Path
import re
import subprocess


def run(*args):
    return subprocess.check_output(args, text=True).strip()


def api(path):
    return json.loads(run("gh", "api", "repos/" + path))


def resolve(repo, ref, old):
    new = api(f"{repo}/commits/{ref}")["sha"]
    if new != old:
        if api(f"{repo}/compare/{old}...{new}")["status"] != "ahead":
            raise ValueError(f"{repo} has diverged, review manually")
        print(f"https://github.com/{repo}/compare/{old}...{new}")
    return new


lock = Path("sources.lock.json")
data = json.loads(lock.read_text())
tag = api("bropines/rdpanel/releases/latest")["tag_name"]
if not re.fullmatch(r"v\d+\.\d+\.\d+", tag):
    raise ValueError("Unexpected upstream version")
data["version"] = tag[1:]
data["panel"] = resolve("bropines/rdpanel", tag, data["panel"])
data["server"] = resolve("bropines/rustdesk-server", "rdpanel", data["server"])
data["official"] = resolve("rustdesk/rustdesk-server", "master", data["official"])
common = api("bropines/rustdesk-server/contents/libs/hbb_common?ref=" + data["server"])
data["common"] = common["sha"]
for name, version in dict(alpine="3.24", golang="1.27-alpine", node="22-alpine", postgres="16-alpine").items():
    meta = run("docker", "buildx", "imagetools", "inspect", f"{name}:{version}",
               "--format", "{{json .Manifest}}")
    digest = json.loads(meta)["digest"]
    if not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
        raise ValueError(name)
    data[name] = digest
lock.write_text(json.dumps(data, indent=2) + "\n")
