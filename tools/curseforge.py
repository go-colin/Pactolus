#!/usr/bin/env python3
"""CurseForge helpers that read CURSEFORGE_PROJECTID and CURSEFORGE_TOKEN from a git-ignored env file.

    python3 tools/curseforge.py sync [--env-file .env.prod] [--repo go-colin/Pactolus] [--environment prod]
        Copies CURSEFORGE_TOKEN into the GitHub environment's secrets and CURSEFORGE_PROJECTID into its variables
        with the GitHub CLI (`gh`, signed in with rights on the repository). The Release workflow's CurseForge job
        reads them from there (environment `prod`). You can also add both by hand under the same names.

    python3 tools/curseforge.py package [--env-file .env.prod]
        Asks CurseForge to package the repository's new tags now (the same request the workflow sends).

The token is a secret. It is read from the file, handed to `gh` on stdin or sent to CurseForge, and never printed,
logged, put on a command line or written anywhere. Output is limited to names and HTTP status codes.
"""
import argparse
import os
import subprocess
import sys
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAMES = ("CURSEFORGE_PROJECTID", "CURSEFORGE_TOKEN")
DEFAULT_REPO = "go-colin/Pactolus"
DEFAULT_ENVIRONMENT = "prod"


def load(env_file):
    """KEY=VALUE lines only (no shell evaluation); optional quotes and `export` are accepted."""
    path = env_file if os.path.isabs(env_file) else os.path.join(ROOT, env_file)
    if not os.path.isfile(path):
        sys.exit("%s not found" % env_file)
    values = {}
    with open(path, encoding="utf-8-sig") as handle:
        for line in handle:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, _, value = line.partition("=")
            key = key.strip()
            if key.startswith("export "):
                key = key[7:].strip()
            value = value.strip()
            if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
                value = value[1:-1]
            values[key] = value
    missing = [name for name in NAMES if not values.get(name)]
    if missing:
        sys.exit("%s has no value for: %s" % (env_file, ", ".join(missing)))
    return values


def sync(args):
    values = load(args.env_file)
    # the token is a secret, the project ID a plain variable; each value goes to gh on stdin: not on a command line
    # and not in the output
    for kind, name in (("secret", "CURSEFORGE_TOKEN"), ("variable", "CURSEFORGE_PROJECTID")):
        result = subprocess.run(["gh", kind, "set", name, "--env", args.environment, "--repo", args.repo],
                                input=values[name], text=True, capture_output=True)
        if result.returncode != 0:
            sys.exit("gh could not set %s %s on %s/%s (is gh installed and signed in, and does the environment exist?): %s"
                     % (kind, name, args.repo, args.environment, result.stderr.strip().replace(values[name], "***")))
        print("set %s %s on %s, environment %s" % (kind, name, args.repo, args.environment))


def package(args):
    values = load(args.env_file)
    url = "https://www.curseforge.com/api/projects/%s/package?token=%s" % (values["CURSEFORGE_PROJECTID"],
                                                                            values["CURSEFORGE_TOKEN"])
    request = urllib.request.Request(url, data=b"", method="POST")
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            print("CurseForge answered HTTP %d" % response.status)
    except urllib.error.HTTPError as error:  # its text names the status only, never the URL
        sys.exit("CurseForge answered HTTP %d" % error.code)
    except urllib.error.URLError as error:
        sys.exit("could not reach CurseForge: %s" % error.reason)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    for name, fn in (("sync", sync), ("package", package)):
        p = sub.add_parser(name)
        p.add_argument("--env-file", default=".env.prod")
        if name == "sync":
            p.add_argument("--repo", default=DEFAULT_REPO)
            p.add_argument("--environment", default=DEFAULT_ENVIRONMENT)
        p.set_defaults(fn=fn)
    args = parser.parse_args()
    args.fn(args)


if __name__ == "__main__":
    main()
