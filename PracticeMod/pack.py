"""Package a local, version-locked change set. Audio and textures are copied from the backup."""
import json
import struct
import zlib
from build import ORIGINAL,CANDIDATE,BASE
from manage import DELTA, MANIFEST, xor_bytes, file_hash

def sections(path):
    result=[('FORM',8)]
    with path.open('rb') as f:
        if f.read(4)!=b'FORM': raise ValueError('Invalid file')
        f.seek(8)
        while header:=f.read(8):
            key,size=struct.unpack('<4sI',header)
            result.append((key.decode('ascii'),size+8))
            f.seek(size,1)
        if f.tell()!=path.stat().st_size: raise ValueError('Invalid section lengths')
    return result

def pack():
    previous = {}
    if MANIFEST.exists():
        try:
            previous = json.loads(MANIFEST.read_text(encoding='utf-8'))
        except (OSError, ValueError, TypeError):
            previous = {}
    left,right=sections(ORIGINAL),sections(CANDIDATE)
    if [k for k,_ in left]!=[k for k,_ in right]: raise ValueError('Game archive layout changed')
    mask=bytearray()
    layout=[]
    with ORIGINAL.open('rb') as a,CANDIDATE.open('rb') as b:
        for (key,x),(_,y) in zip(left,right):
            skip=0
            if key in ('TXTR','AUDO'):
                if x!=y: raise ValueError('Media section size mismatch')
                skip=x-4096
                x=y=4096
            layout.append([x,y,skip])
            mask.extend(xor_bytes(a.read(x),b.read(y)))
            while skip:
                n=min(skip,4194304)
                if a.read(n)!=b.read(n): raise ValueError('Media mismatch')
                skip-=n
    DELTA.write_bytes(zlib.compress(mask,9))
    practice_hash=file_hash(CANDIDATE)
    meta=dict(version=(BASE/'ver').read_text().strip(),original=file_hash(ORIGINAL),
              practice=practice_hash,delta=file_hash(DELTA),
              ime_guard=file_hash(DELTA.with_name("ime_guard.ps1")),sections=layout)
    # Keep the complete compatible upgrade chain. The singular field remains
    # for old installers, while newer installers can accept every prior
    # practice hash through the array.
    if previous.get('original')==meta['original'] and previous.get('version')==meta['version']:
        legacy=[]
        for key in ('practice','legacy_practice'):
            legacy_hash=previous.get(key)
            if legacy_hash and legacy_hash != practice_hash and legacy_hash not in legacy:
                legacy.append(legacy_hash)
        for legacy_hash in previous.get('legacy_practice_hashes',[]):
            if legacy_hash and legacy_hash != practice_hash and legacy_hash not in legacy:
                legacy.append(legacy_hash)
        if legacy:
            meta['legacy_practice']=legacy[0]
            meta['legacy_practice_hashes']=legacy
    MANIFEST.write_text(json.dumps(meta,indent=2)+'\n',encoding='utf-8')
    print('Patch size:',DELTA.stat().st_size)
if __name__=='__main__': pack()
