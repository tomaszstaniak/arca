#!/usr/bin/env python3
"""New package revision: icons, documentation and metadata; programs stay as they are."""
import argparse
import json
import subprocess
import sys
import tempfile
import tomllib
import zipfile
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('archive', type=Path)
parser.add_argument('output', type=Path)
parser.add_argument('abi', choices=['v1', 'abiv11', 'raspi'])
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
if args.output.exists():
    parser.error('output exists; published files must not be replaced')
run = lambda *command: subprocess.check_output(command, text=True)
if run('git', '-C', str(root), 'status', '--porcelain', '--untracked-files=no'):
    parser.error('uncommitted changes; the package names the commit it comes from')
own = {'Arca-LICENSE.txt', 'THIRD_PARTY_NOTICES', 'Revision',
       'LHa-for-UNIX-terms.txt', 'LHa-for-UNIX-lha.man'}
with zipfile.ZipFile(args.archive) as old:
    previous = tomllib.loads(old.read('.arospkg/manifest.toml').decode())
    manifest = (root / 'packaging' / ('arca.' + args.abi + '.toml')).read_text()
    manifest = manifest.replace('@VERSION@', previous['version'])
    current = tomllib.loads(manifest)
    assert current['revision'] > previous['revision']
    assert (current['arch'], current['abi']) == (previous['arch'], previous['abi'])
    readme = (root / 'packaging' / 'ReadMe').read_text().replace(
        '@TARGET@\n', run('bash', str(root / 'packaging' / 'target-description.sh'), args.abi))
    assert '@TARGET@' not in readme
    application = json.loads(old.read('Arca/application.json'))
    application['revision'] = current['revision']
    revision = old.read('Arca/Licences/Revision').decode().rstrip('\n')
    revision += (f"\npackage revision {current['revision']}: programs unchanged; icons and texts of "
                 f"arca {run('git', '-C', str(root), 'rev-parse', 'HEAD')}")
    changes = {'Arca/ReadMe': readme.encode(), '.arospkg/manifest.toml': manifest.encode(),
               'Arca/application.json': (json.dumps(application, indent=2) + '\n').encode(),
               'Arca/Licences/Revision': revision.encode(),
               'Arca/Licences/THIRD_PARTY_NOTICES': (root / 'THIRD_PARTY_NOTICES').read_bytes()}
    with tempfile.TemporaryDirectory() as icons:
        run(sys.executable, str(root / 'packaging' / 'make-icons.py'), icons)
        for name, icon in (('Arca.info', 'drawer'), ('Arca/Arca.info', 'Arca'), ('Arca/ReadMe.info', 'ReadMe')):
            changes[name] = (Path(icons) / (icon + '.info')).read_bytes()
    licences = {'Arca/Licences/' + p.name: p.read_bytes() for p in sorted((root / 'licenses').iterdir())}
    names = set(old.namelist())
    removed = {n for n in names if n.startswith('Arca/Licences/') and not n.endswith('/')
               and n not in licences and n.rsplit('/', 1)[1] not in own}
    added = {n: data for n, data in licences.items() if n not in names}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(args.output, 'x') as new:
        for entry in old.infolist():
            if entry.filename in removed:
                continue
            if entry.filename == 'Arca/ReadMe':
                for name, data in added.items():
                    info = zipfile.ZipInfo(name, entry.date_time)
                    info.create_system, info.external_attr = entry.create_system, entry.external_attr
                    info.compress_type = zipfile.ZIP_DEFLATED
                    new.writestr(info, data)
            new.writestr(entry, changes.get(entry.filename, old.read(entry)))
with zipfile.ZipFile(args.archive) as old, zipfile.ZipFile(args.output) as new:
    before, after = set(old.namelist()), set(new.namelist())
    assert after == (before - removed) | set(added)
    changed = {n for n in before & after if old.read(n) != new.read(n)}
    assert changed <= set(changes), changed
print(args.output)
print('changed', *sorted(changed), '\nadded', *added, '\nremoved', *removed)
