"""Local build for the specific installed Windows VM build. Run in the game folder."""
from pathlib import Path
import sys, subprocess, shutil, hashlib, os, time

HERE = Path(__file__).resolve().parent
BASE = HERE.parent
TOOLS = BASE / ".tools"
QA = TOOLS / "qa"
CLI = TOOLS / "umt-cli" / "UndertaleModCli.exe"
ORIGINAL = BASE / "data.win.original.bak"
CANDIDATE = TOOLS / "practice-v2.win"
os.chdir(BASE)

def make_qa_folder():
    QA.mkdir(exist_ok=True)
    for source in ["VIVIDSTASIS.exe", "ver", "song_information.bin", "loadingtips.txt", "options.ini",
                   "artists.vsd", "node.vsd", "menuports.vsd", "rhythm_onrelease.dat","update_340_gts.dat"]:
        dest = QA / ("VSPTrainingQA.exe" if source.endswith(".exe") else source)
        if not dest.is_file():
            shutil.copy2(BASE / source, dest)
    for source in BASE.glob('*.dll'):
        if not (QA/source.name).exists():
            shutil.copy2(source, QA/source.name)
    if not (QA/"Charts").exists():
        shutil.copytree(BASE/"Charts", QA/"Charts")

def compile_data(src, dst, scripts, label):
    start = time.monotonic()
    print("Compiling", label, flush=True)
    code = '\n'.join((HERE/script).read_text(encoding='utf-8') for script in scripts)
    script_path = TOOLS / (label+'.csx')
    script_path.write_text(code,encoding="utf-8")
    log = TOOLS / (label+'.log')
    with log.open('wb') as f:
        r = subprocess.run([str(CLI),'load',str(src),'-s',str(script_path),'-o',str(dst),'-f'],stdout=f,stderr=subprocess.STDOUT)
    output = log.read_text(encoding='utf-8',errors='replace')
    if r.returncode != 0 or 'VSP BUILD OK' not in output or not dst.exists() or dst.stat().st_size < 2700000000:
        print(output[-4000:])
        raise SystemExit("Failed: "+label)
    print('\n'.join(line for line in output.splitlines() if line.startswith('VSP ')))
    print(f'{label} {dst.stat().st_size} bytes in {time.monotonic()-start:.1f}s',flush=True)

if __name__=='__main__':
    mode = sys.argv[1] if len(sys.argv)>1 else 'both'
    if mode not in ('release','qa','both','qa-raw'):
        raise SystemExit('usage: python PracticeMod/build.py [release|qa|both|qa-raw]')
    if ORIGINAL.stat().st_size!=2764969219:
        raise SystemExit("Unexpected original size. This patch is version-specific.")
    if mode in ('release','both'):
        compile_data(ORIGINAL,CANDIDATE,['hooks.csx','install.csx'],'build_release')
    if mode in ('qa','both','qa-raw'):
        make_qa_folder()
        (QA/'raw-input.flag').write_text('raw' if mode=='qa-raw' else 'simulated')
        compile_data(CANDIDATE if CANDIDATE.exists() else BASE/'data.win',QA/'data.win',['hooks.csx','test/test.csx'],'build_qa')
