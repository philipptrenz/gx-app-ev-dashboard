#!/usr/bin/env python3
"""Compile using upstream GUI-v2 and Qt, then assemble and verify the GX app ZIP."""
import argparse
import base64
import hashlib
import io
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def package(manifest, compiled, destination):
    """GX app-specific archive glue; uses Python standard-library ZIP and SHA-256."""
    manifest_bytes = manifest.read_bytes()
    m = json.loads(manifest_bytes)
    d = json.loads(compiled.read_bytes())
    appid, name = m['AppId'], d['name']
    require(m['Components'] == {'Gui': [name]} and name.startswith(appid + '.'),
            'Compiled GUI plugin must match gx-app.json')
    require(d['version'] == m['Version'], 'Plugin and manifest versions differ')
    require(base64.b64decode(d['resource'], validate=True).startswith(b'qres'), 'Invalid Qt resource archive')
    require(d['requiredGuiPluginsVersion'], 'Missing required GUI plugin API version')
    inner = io.BytesIO()
    member = 'gui-v2/' + name + '.json'
    with ZipFile(inner, 'w', compression=ZIP_DEFLATED) as z:
        z.writestr(member, compiled.read_bytes())
    payload = inner.getvalue()
    payload_name = appid + '.zip'
    checksums = f'{sha(manifest_bytes)}  gx-app.json\n{sha(payload)}  {payload_name}\n'
    with ZipFile(destination, 'w', compression=ZIP_DEFLATED) as z:
        z.writestr('gx-app.json', manifest_bytes)
        z.writestr(payload_name, payload)
        z.writestr('SHA256SUMS', checksums)
    with ZipFile(destination) as z:
        require(z.testzip() is None, 'Outer CRC failed')
        require(set(z.namelist()) == {'gx-app.json', payload_name, 'SHA256SUMS'}, 'Unexpected files')
        for line in z.read('SHA256SUMS').decode().splitlines():
            h, n = line.split('  ', 1)
            require(sha(z.read(n)) == h, f'Checksum failed: {n}')
        with ZipFile(io.BytesIO(z.read(payload_name))) as pz:
            require(pz.testzip() is None and pz.namelist() == [member], 'Invalid payload ZIP')
            require(pz.read(member) == compiled.read_bytes(), 'Plugin bytes changed')
    print(f'Package structure, CRC and SHA-256 verified: {destination}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--compiler', type=Path,
                        default=ROOT / 'ext/gui-v2/tools/gui-v2-plugin-compiler.py',
                        help='Official compiler path (default: ext/gui-v2/tools/...)')
    args = parser.parse_args()
    compiler = args.compiler.resolve()
    if not compiler.is_file() or not (compiler.parent / 'guiplugins-api.json').is_file():
        parser.error('Run git submodule update --init or supply --compiler.')
    for tool in ('rcc', 'lupdate', 'lrelease'):
        if shutil.which(tool) is None:
            parser.error(f'Qt 6 tool {tool} not found on PATH.')
        subprocess.run([tool, '--version' if tool == 'rcc' else '-version'], check=True)
    manifest = ROOT / 'gx-app.json'
    m = json.loads(manifest.read_text(encoding='utf-8'))
    plugin = m['Components']['Gui'][0]
    dist = ROOT / 'dist'
    dist.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='ev-dashboard-') as tmp:
        work = Path(tmp) / 'plugin'
        shutil.copytree(ROOT / 'plugin', work)
        subprocess.run([sys.executable, str(compiler), '--options', 'options.json',
                        '--version', m['Version']], cwd=work, check=True)
        compiled = work / (plugin + '.json')
        output = dist / (m['AppId'] + '.gx-app')
        # Do not publish a partially written or unverified package.
        scratch_output = work / output.name
        package(manifest, compiled, scratch_output)
        shutil.copy2(scratch_output, output)
    print('Installable app:', output)


if __name__ == '__main__':
    main()
