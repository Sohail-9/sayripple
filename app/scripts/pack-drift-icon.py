# SPDX-License-Identifier: MIT
from pathlib import Path
from struct import pack
def chunk(tag, data):
    return tag.encode() + pack('>I',len(data)+8) + data
def icon(tag,n,scale):
    suffix = '@2x' if scale else ''
    return chunk(tag,Path(f'build/Drift.iconset/icon_{n}x{n}{suffix}.png').read_bytes())
parts = [icon(tag,n,scale) for scale,tags in enumerate([['icp4','icp5','ic07','ic08','ic09'],['ic11','ic12','ic13','ic14','ic10']]) for tag,n in zip(tags,[16,32,128,256,512])]
Path('app/Resources/AppIcon.icns').write_bytes(chunk('icns',b''.join(parts)))
