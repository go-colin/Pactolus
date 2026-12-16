#!/usr/bin/env python3
"""Release consistency checks for the Pactolus repository.

    python3 tools/check_release.py            # checks the working tree
    python3 tools/check_release.py --tag v0.1.4   # also requires the tag to match the version
                                                  # (v0.1.4-beta1 / v0.1.4-alpha1 are accepted as pre-releases)

Exits 1 and lists every problem it finds. It checks that the version is the same everywhere, that the .toc
lists exactly the Lua files in the repository, that the icon is a valid game texture, and that only addon files
would be packaged. Needs nothing beyond Python 3.
"""
import argparse
import os
import re
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
problems = []


def fail(message):
    problems.append(message)


def read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return handle.read()


def exists(rel):
    return os.path.exists(os.path.join(ROOT, rel))


def find_toc():
    tocs = [name for name in os.listdir(ROOT) if name.endswith(".toc")]
    if len(tocs) != 1:
        sys.exit("expected exactly one .toc in the repository root, found: %s" % (tocs or "none"))
    return tocs[0]


def parse_toc(text):
    fields, files = {}, []
    for line in text.splitlines():
        line = line.strip()
        if line.startswith("##"):
            key, _, value = line[2:].partition(":")
            fields[key.strip()] = value.strip()
        elif line and not line.startswith("#"):
            files.append(line.replace("\\", "/"))
    return fields, files


def parse_pkgmeta(text):
    """The two things we need from .pkgmeta: package-as and the ignore list."""
    package_as, ignore, in_ignore = None, [], False
    for line in text.splitlines():
        if re.match(r"^package-as:", line):
            package_as = line.split(":", 1)[1].strip()
        if re.match(r"^\S", line):
            in_ignore = line.startswith("ignore:")
            continue
        if in_ignore:
            match = re.match(r"^\s+-\s+(\S+)", line)
            if match:
                ignore.append(match.group(1).rstrip("/"))
    return package_as, ignore


def check_texture(rel):
    path = os.path.join(ROOT, rel)
    with open(path, "rb") as handle:
        header = handle.read(18)
    if len(header) < 18:
        fail("%s: too short to be a TGA file" % rel)
        return
    image_type = header[2]
    width, height = struct.unpack("<HH", header[12:16])
    bits = header[16]
    if image_type == 2 and os.path.getsize(path) < 18 + header[0] + width * height * bits // 8:
        fail("%s: file is shorter than its header says (truncated?)" % rel)
    if image_type not in (2, 10):
        fail("%s: TGA type %d is not true-colour (2) or RLE true-colour (10)" % (rel, image_type))
    if bits not in (24, 32):
        fail("%s: TGA is %d-bit, the game reads 24 or 32 bit" % (rel, bits))
    for name, value in (("width", width), ("height", height)):
        if value < 1 or value & (value - 1):
            fail("%s: TGA %s %d is not a power of two" % (rel, name, value))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--tag", help="release tag (for example v0.1.4) that must match the version")
    args = parser.parse_args()

    toc_name = find_toc()
    addon = toc_name[:-4]
    fields, listed = parse_toc(read(toc_name))

    for key in ("Interface", "Title", "Version", "Author", "X-License", "IconTexture"):
        if not fields.get(key):
            fail("%s: missing ## %s" % (toc_name, key))
    interface = fields.get("Interface", "")
    if not re.fullmatch(r"16\d{3}", interface):
        fail("%s: ## Interface %r is not a WoW Forever interface (16xxx)" % (toc_name, interface))
    version = fields.get("Version", "")
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        fail("%s: ## Version %r is not major.minor.patch" % (toc_name, version))

    # the .toc lists exactly the Lua files in the repository root
    for name in listed:
        if not exists(name):
            fail("%s lists %s, which does not exist" % (toc_name, name))
    folders = sorted({name.split("/")[0] for name in listed if "/" in name})
    lua = [name for name in os.listdir(ROOT) if name.endswith(".lua")]
    for folder in folders:
        if os.path.isdir(os.path.join(ROOT, folder)):
            lua += ["%s/%s" % (folder, name) for name in os.listdir(os.path.join(ROOT, folder))]
    for name in sorted(lua):
        if name not in listed:
            fail("%s is in the addon but not listed in %s" % (name, toc_name))

    # one version, everywhere
    match = re.search(r'^ns\.version\s*=\s*"([^"]+)"', read("Core.lua"), re.M)
    if not match:
        fail("Core.lua: no ns.version line found")
    elif match.group(1) != version:
        fail("Core.lua ns.version is %s but the .toc version is %s" % (match.group(1), version))
    heading = re.search(r"^##\s+(\S+)", read("CHANGELOG.md"), re.M)
    if not heading:
        fail("CHANGELOG.md: no '## <version>' heading found")
    elif heading.group(1) != version:
        fail("CHANGELOG.md top entry is %s but the .toc version is %s" % (heading.group(1), version))
    elif len(re.findall(r"^##\s", read("CHANGELOG.md"), re.M)) > 1:
        fail("CHANGELOG.md has more than one '## ' section: it holds only the release being shipped "
             "(move older ones to docs/CHANGELOG-HISTORY.md)")
    if args.tag and not re.fullmatch(r"v%s(-(alpha|beta)\d*)?" % re.escape(version), args.tag):
        fail("tag %s does not match the .toc version (expected v%s, or v%s-beta1 / -alpha1 for a pre-release)"
             % (args.tag, version, version))

    # the icon the .toc points at must ship and be a valid texture
    icon = fields.get("IconTexture", "").replace("\\", "/")
    prefix = "Interface/AddOns/%s/" % addon
    if icon and not icon.startswith(prefix):
        fail("%s: ## IconTexture should start with Interface\\AddOns\\%s\\" % (toc_name, addon))
    elif icon:
        rel = icon[len(prefix):]
        if not os.path.splitext(rel)[1]:
            rel += ".tga"
        if not exists(rel):
            fail("%s: ## IconTexture file %s does not exist" % (toc_name, rel))
        elif rel.lower().endswith(".tga"):
            check_texture(rel)

    # packaging: package-as, license, and nothing but addon files in the zip
    if not exists(".pkgmeta"):
        fail(".pkgmeta is missing")
    else:
        package_as, ignore = parse_pkgmeta(read(".pkgmeta"))
        if package_as != addon:
            fail(".pkgmeta package-as is %r, expected %r" % (package_as, addon))
        expected = set(listed) | set(folders) | {toc_name, "LICENSE", "CHANGELOG.md", "Media", ".pkgmeta", ".git"}
        for name in sorted(os.listdir(ROOT)):
            if name not in expected and name not in ignore:
                fail("%s would be packaged but is not part of the addon; add it to .pkgmeta ignore" % name)
    if not exists("LICENSE"):
        fail("LICENSE is missing")

    if problems:
        print("Release checks FAILED:")
        for message in problems:
            print("  - " + message)
        sys.exit(1)
    print("Release checks passed: %s %s (interface %s)" % (addon, version, interface))


if __name__ == "__main__":
    main()
