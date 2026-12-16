"""Exercise safe removal with an isolated home and no real services."""
import os
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp)
    env = dict(HOME=tmp, PATH=tmp + ':' + os.environ['PATH'])
    cfg = home / '.config'
    runtime = cfg / 'quickshell/valora'
    profile = cfg / 'valora/native.json'
    profile.parent.mkdir(parents=True)
    profile.write_text('{}')
    hypr = cfg / 'hypr'
    hypr.mkdir()
    for name in ['modules/valora/qmldir', 'panelFamilies/ValoraFamily.qml']:
        file = runtime / name
        file.parent.mkdir(parents=True, exist_ok=True)
        file.touch()
    service = cfg / 'systemd/user/valora.service'
    service.parent.mkdir(parents=True)
    service.write_text('Description=Valora shell for Hyprland\n')
    log = home / 'calls'
    ctl = home / 'systemctl'
    ctl.write_text('#!/bin/sh\necho "$@" >> "$HOME/calls"\n')
    ctl.chmod(0o755)
    for ext, line in [('conf', 'source = ~/.config/hypr/valora.conf'), ('lua', 'require("valora")')]:
        (hypr / ('hyprland.' + ext)).write_text('keep\n' + line + '\n')
    remove = ['bash', root / 'install.sh', '--deinstall']
    subprocess.run(remove + ['--dry-run'], check=True, env=env)
    assert subprocess.run(remove, stdin=subprocess.DEVNULL, env=env).returncode != 0
    assert not log.exists() and service.exists() and runtime.exists()
    link = hypr / 'valora.conf'
    link.symlink_to(profile)
    assert subprocess.run(remove + ['--yes'], env=env).returncode != 0
    assert not log.exists() and profile.read_text() == '{}'
    link.unlink()
    link.write_text('# Managed by install-valora.sh\n')
    subprocess.run(remove + ['--yes'], check=True, env=env)
    assert not runtime.exists() and not link.exists() and not service.exists()
    assert profile.read_text() == '{}'
    assert all((hypr / ('hyprland.' + ext)).read_text() == 'keep\n' for ext in ('conf', 'lua'))
    subprocess.run(remove + ['--yes'], check=True, env=env)
    assert log.read_text().splitlines() == ['--user disable --now valora.service', '--user daemon-reload']
print('Valora uninstall checks passed')
