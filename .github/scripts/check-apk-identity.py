#!/usr/bin/env python3
"""artemis-lts: check an APK's identity from its compiled manifest (DECISIONS 4, 9).

Usage: check-apk-identity.py --aapt2 PATH --package PKG --label LABEL
                             [--version-code N] [--version-name S] APK...

For each APK, with `aapt2 dump badging` and `aapt2 dump xmltree`:
  - the package name, every application label (default and per-locale), and optionally versionCode/versionName
    must be the expected values;
  - every content provider authority must contain the package name as a dot-separated component, and every
    <permission> the APK declares must be prefixed with it, so nothing collides with an installed Artemis
    (INSTALL_FAILED_CONFLICTING_PROVIDER, INSTALL_FAILED_DUPLICATE_PERMISSION);
  - no attribute value may name Artemis's application IDs (com.limelight.noir without .lts, com.limelight.noirdebug).
Prints what it found and exits 1 on any mismatch.
"""
import argparse
import re
import subprocess
import sys

ATTR_RE = re.compile(r'^A: (?:http://schemas\.android\.com/apk/res/android:)?([\w:]+)(?:\(0x[0-9a-f]+\))?="(.*)" \(Raw')
ARTEMIS_ID_RE = re.compile(r'com\.limelight\.noir(?!\.lts)|com\.limelight\.noirdebug')


def run(aapt2, *args):
    return subprocess.run([aapt2, *args], check=True, capture_output=True, text=True).stdout


def parse_xmltree(text):
    """Yield (element, attribute, value) for string attributes, tracking nesting by indentation."""
    stack = []  # (indent, element name)
    for line in text.splitlines():
        stripped = line.lstrip(' ')
        indent = len(line) - len(stripped)
        while stack and stack[-1][0] >= indent:
            stack.pop()
        if stripped.startswith('E: '):
            stack.append((indent, stripped[3:].split(' ')[0]))
        elif stripped.startswith('A: ') and stack:
            m = ATTR_RE.match(stripped)
            if m:
                yield stack[-1][1], m.group(1), m.group(2)


def owned(authority, pkg):
    return authority == pkg or authority.startswith(pkg + '.') or authority.endswith('.' + pkg)


def check(apk, args):
    errors = []
    badging = run(args.aapt2, 'dump', 'badging', apk)
    m = re.search(r"^package: name='([^']*)' versionCode='([^']*)' versionName='([^']*)'", badging, re.M)
    if not m:
        return [f'{apk}: no package line in badging']
    pkg, code, name = m.groups()
    labels = re.findall(r"^(application-label(?:-[\w-]+)?):'(.*)'$", badging, re.M)
    print(f'{apk}\n  package={pkg} versionCode={code} versionName={name}')
    print(f'  labels: {len(labels)} ({", ".join(sorted({v for _, v in labels}))})')
    if pkg != args.package:
        errors.append(f'package {pkg!r} != {args.package!r}')
    if args.version_code is not None and code != args.version_code:
        errors.append(f'versionCode {code!r} != {args.version_code!r}')
    if args.version_name is not None and name != args.version_name:
        errors.append(f'versionName {name!r} != {args.version_name!r}')
    if not labels:
        errors.append('no application-label')
    for key, value in labels:
        if value != args.label:
            errors.append(f'{key} {value!r} != {args.label!r}')

    tree = run(args.aapt2, 'dump', 'xmltree', '--file', 'AndroidManifest.xml', apk)
    for element, attr, value in parse_xmltree(tree):
        if element == 'provider' and attr == 'authorities':
            for authority in value.split(';'):
                ok = owned(authority, pkg)
                print(f'  provider authority: {authority} [{"ok" if ok else "NOT OURS"}]')
                if not ok:
                    errors.append(f'provider authority {authority!r} does not contain {pkg!r}')
        elif element == 'permission' and attr == 'name':
            ok = value.startswith(pkg + '.')
            print(f'  declared permission: {value} [{"ok" if ok else "NOT OURS"}]')
            if not ok:
                errors.append(f'declared permission {value!r} is not prefixed with {pkg!r}')
        elif element == 'uses-permission' and attr == 'name':
            print(f'  uses-permission: {value}')
        if ARTEMIS_ID_RE.search(value):
            errors.append(f'<{element} {attr}={value!r}> names an Artemis application ID')
    return [f'{apk}: {e}' for e in errors]


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--aapt2', required=True)
    p.add_argument('--package', required=True)
    p.add_argument('--label', required=True)
    p.add_argument('--version-code')
    p.add_argument('--version-name')
    p.add_argument('apks', nargs='+')
    args = p.parse_args()
    errors = []
    for apk in args.apks:
        errors += check(apk, args)
    for e in errors:
        print(f'ERROR: {e}', file=sys.stderr)
    if errors:
        sys.exit(1)
    print(f'identity check passed for {len(args.apks)} APK(s)')


if __name__ == '__main__':
    main()
