#!/usr/bin/env python3
"""Build both browser packages from one shared implementation."""
from pathlib import Path
import shutil
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parent.parent
for browser in ('Chrome', 'Firefox'):
    destination = root / 'build' / 'extensions' / browser.lower()
    if destination.exists():
        shutil.rmtree(destination)
    shutil.copytree(root / 'Browser' / 'Shared', destination)
    shutil.copyfile(root / 'Browser' / browser / 'manifest.json', destination / 'manifest.json')
    shutil.copyfile(root / 'Brand' / 'icon.png', destination / 'icon.png')
    with ZipFile(root / 'build' / f'tact-{browser.lower()}.zip', 'w', ZIP_DEFLATED) as archive:
        for path in sorted(destination.iterdir()):
            archive.write(path, path.name)
print('Built Chrome and Firefox companions in build/extensions/')
