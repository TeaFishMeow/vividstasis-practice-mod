"""Compare actual serialized resources and normalized VM instructions, after reopening both builds."""
from pathlib import Path
import subprocess, os, sys, hashlib
from build import CLI, ORIGINAL, CANDIDATE, BASE, TOOLS, HERE
os.chdir(BASE)
folder=TOOLS/'audit'
folder.mkdir(exist_ok=True)
def check_file(path,label):
    output=subprocess.run([str(CLI),'load',str(path),'-s',str(HERE/'verify.csx')],stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
    log=output.stdout.decode('utf-8','replace')
    (folder/(label+'.log')).write_text(log,encoding='utf-8')
    if output.returncode or 'VSP VERIFIED '+label not in log: raise SystemExit(log[-2200:])
    print('\n'.join(l for l in log.splitlines() if 'VSP VERIFIED ' in l),flush=True)
def code(label):
    rows=(folder/(label+'-code.txt')).read_text(encoding='utf-8-sig').splitlines()
    pairs=dict(row.split('\t') for row in rows)
    if len(rows)!=len(pairs): raise SystemExit('Duplicate entries')
    return pairs
if not (folder/'base-code.txt').exists() or '--all' in sys.argv:
    check_file(ORIGINAL,'base')
check_file(BASE/'data.win' if '--installed' in sys.argv else CANDIDATE,'candidate')
assets=(folder/'candidate-assets.txt').read_bytes()
if (folder/'base-assets.txt').read_bytes()!=assets: raise SystemExit('Resource mismatch')
before=code('base')
after=code('candidate')
changes={n for n in before if before[n]!=after.get(n)}
expected=set()
for x in (TOOLS/'practice-install.log').read_text(encoding='utf-8-sig').splitlines():
    key=x.split()[0]
    expected.add(key if key.startswith('gml_') else 'gml_'+key)
if changes!=expected: raise SystemExit('Unexpected change or missing hook: '+str(changes^expected))
new_roots={'gml_GlobalScript_vsp_practice','gml_GlobalScript_vsp_performance',
           'gml_GlobalScript_vsp_lane_keys','gml_Object_o_options2025_Draw_64'}
if set(after)-set(before)!=new_roots: raise SystemExit('Unexpected additional roots: '+str((set(after)-set(before))^new_roots))
print('Identical assets. Changed',len(changes),'original entries, all accounted for. Unchanged',len(before)-len(changes))
print(assets.decode('utf-8-sig').strip())
