"""Switch between exactly two known data files. Never opens a GameMaker save."""
from pathlib import Path
from hashlib import sha256
import json
import os
import sys
import tempfile
import zlib

HERE=Path(__file__).resolve().parent
GAME=HERE.parent
CURRENT=GAME/'data.win'
ORIGINAL=GAME/'data.win.original.bak'
MANIFEST=HERE/'version.json'
DELTA=HERE/'practice.delta'
BLOCK=4*1024*1024

def file_hash(path):
    h=sha256()
    with path.open('rb') as file:
        for block in iter(lambda:file.read(BLOCK),b''):
            h.update(block)
    return h.hexdigest()

def xor_bytes(old, delta):
    n=len(delta)
    return (int.from_bytes(old[:n],'little') ^ int.from_bytes(delta,'little')).to_bytes(n,'little')

def copy_exact(src,dst,size):
    while size>0:
        block=src.read(min(BLOCK,size))
        if not block:
            raise ValueError('Unexpected end of original file')
        dst.write(block)
        size-=len(block)

def render(src,dst,meta):
    if file_hash(DELTA)!=meta['delta']:
        raise ValueError('Patch file checksum mismatch')
    diff=zlib.decompress(DELTA.read_bytes())
    pos=0
    for old_size,new_size,same in meta['sections']:
        if not (0<=old_size<=12000000 and 0<=new_size<=12000000 and 0<=same<=3000000000):
            raise ValueError('Out-of-range section')
        old=src.read(old_size)
        mask=diff[pos:pos+new_size]
        if len(old)!=old_size or len(mask)!=new_size:
            raise ValueError('Truncated section')
        dst.write(xor_bytes(old,mask))
        pos+=new_size
        if same: copy_exact(src,dst,same)
    if src.read(1) or pos!=len(diff):
        raise ValueError('Unexpected trailing data')

def identify(meta,path):
    digest=file_hash(path)
    if digest==meta['original']: return 'original'
    if digest==meta['practice']: return 'practice'
    if digest==meta.get('legacy_practice') or digest in meta.get('legacy_practice_hashes',[]): return 'legacy_practice'
    raise ValueError('Unrecognized data.win. Possible game update or other mod. No files changed.')

def switch(mode,current=CURRENT,backup=ORIGINAL):
    meta=json.loads(MANIFEST.read_text(encoding='utf-8'))
    initial=current.stat()
    state=identify(meta,current)
    print('vivid/stasis',meta['version'],'-',state,flush=True)
    if mode=='status': return
    if file_hash(backup)!=meta['original']:
        raise ValueError('Original backup mismatch. No files changed.')
    goal='practice' if mode=='install' else 'original'
    if mode!='verify' and state==goal:
        print('Already active.')
        return
    if mode=='verify': goal='practice'
    # Only the new, fully verified file is ever moved over the active file.
    temp=None
    try:
        with tempfile.NamedTemporaryFile(prefix='vsp-',suffix='.tmp',dir=current.parent,delete=False) as dst:
            temp=Path(dst.name)
            with backup.open('rb') as src:
                if goal=='original': copy_exact(src,dst,backup.stat().st_size)
                else: render(src,dst,meta)
            dst.flush()
            os.fsync(dst.fileno())
        if file_hash(temp)!=meta[goal]:
            raise ValueError('Generated file failed verification. No files changed.')
        if mode=='verify':
            print('Patch reconstructed and verified.')
            return
        now=current.stat()
        if (initial.st_ino,initial.st_size,initial.st_mtime_ns)!=(now.st_ino,now.st_size,now.st_mtime_ns):
            raise ValueError('The game changed during preparation. Please retry.')
        os.replace(temp,current)
        temp=None
        print('Verified and activated:',goal,'- takes effect at next launch.')
    finally:
        if temp is not None and temp.exists(): temp.unlink()

if __name__=='__main__':
    if len(sys.argv)!=2 or sys.argv[1] not in ('status','verify','install','restore'):
        raise SystemExit('Usage: python PracticeMod/manage.py status|verify|install|restore')
    try:
        switch(sys.argv[1])
    except (ValueError,OSError,KeyError,zlib.error) as exc:
        raise SystemExit('Stopped. '+str(exc))
