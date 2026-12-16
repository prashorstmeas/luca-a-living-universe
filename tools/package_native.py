"""Package already-exported native binaries with launchers, notices, and docs."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import hashlib
import json

root=Path(__file__).resolve().parent.parent
version=json.loads((root/'package.json').read_text())['version']
for platform,label in [('windows','Windows'),('linux','Linux')]:
    folder=root/'releases/native'/f'{platform}-{version}'
    archive=root/'releases'/f'LUCA-{label}-{version}.zip'
    import shutil
    shutil.copyfile(root/'native/THIRD_PARTY_NOTICES.txt',folder/'THIRD_PARTY_NOTICES.txt')
    if platform=='windows':
        (folder/'Play LUCA.cmd').write_text('@echo off\nstart "LUCA: A Living Universe" "%~dp0LUCA.exe" --rendering-method forward_plus\n')
        (folder/'Compatibility Mode.cmd').write_text('@echo off\nstart "LUCA: Compatibility" "%~dp0LUCA.exe" --rendering-method gl_compatibility\n')
        (folder/'Benchmark.cmd').write_text('@echo off\n"%~dp0LUCA.console.exe" -- --benchmark\npause\n')
        (folder/'Profile Session.cmd').write_text('@echo off\n"%~dp0LUCA.console.exe" -- --profile-session\npause\n')
        (folder/'README.txt').write_text('LUCA: A Living Universe - Native Windows v'+version+'\n\nExtract this ZIP to a local Windows folder, then run LUCA.exe or Play LUCA.cmd.\nCompatibility Mode.cmd uses OpenGL. No browser, server, editor or Node.js is required.\nA short loading screen prepares the six 3D scales. Existing classic/living saves remain compatible.\nProfile Session.cmd runs an isolated 120-second workload without replacing progress.\nIts report is saved in the user-data folder (Settings > Open save folder).\nSee RELEASE_NOTES.md and PERFORMANCE_0.4.1.md for measured results and limitations.\n')
    else:
        (folder/'README.txt').write_text('LUCA: A Living Universe - Native Linux\n\nExtract, then run: chmod +x LUCA.x86_64 && ./LUCA.x86_64\nCompatibility mode: ./LUCA.x86_64 --rendering-method gl_compatibility\nNo browser or server is required. See RELEASE_NOTES.md for controls, saves and validation.\n')
    files=[p for p in folder.iterdir() if p.is_file() and p.suffix!='.log']
    with ZipFile(archive,'w',ZIP_DEFLATED) as z:
        for p in files:
            z.write(p,f'LUCA-{label}/'+p.name)
        z.write(root/'docs/NATIVE_RELEASE.md',f'LUCA-{label}/RELEASE_NOTES.md')
        for name in ['PERFORMANCE_0.4.1.md','NATIVE_RELEASE_0.4.0.md']:
            z.write(root/'docs'/name,f'LUCA-{label}/'+name)
        for name in ['baseline-0.4.0-local.json','final-0.4.1-local.json']:
            z.write(root/'docs/performance'/name,f'LUCA-{label}/performance/'+name)
    with ZipFile(archive) as z:
        assert z.testzip() is None
    digest=hashlib.sha256(archive.read_bytes()).hexdigest()
    archive.with_suffix('.zip.sha256').write_text(digest+'  '+archive.name+'\n')
    print(f'{archive} ({archive.stat().st_size:,} bytes)')
