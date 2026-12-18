"""Check the channel whitelist, presentation isolation and paired preferences."""
import json
from pathlib import Path
import subprocess
import sys

repo = Path(__file__).resolve().parents[1]
qml = repo / 'modules/valora'
cfg = (qml / 'config/ValoraConfig.qml').read_text()
registry = (qml / 'ValoraSettingsPageRegistry.qml').read_text()
wall = json.loads((repo / 'defaults/native.json').read_text())['wallpaper']
for key, default in [('lockStyle', 'dashboard'), ('lockPrivate', False)]:
    assert wall[key] == default and f'key: "{key}"' in registry
    assert f'{key}: root.{key}' in cfg and f'assignIfPresent(wallpaper, "{key}"' in cfg
    assert f'on{key[0].upper() + key[1:]}Changed: scheduleSave()' in cfg
for preset in ['silk', 'ether', 'nova', 'minimal']:
    assert f'id: "{preset}"' in (qml / 'ValoraBarAppearanceSettings.qml').read_text()
    assert f'"{preset}"' in cfg
lock = (qml / 'ValoraLockSurface.qml').read_text()
assert 'compact: privateMode || cinema' in lock and lock.count('active: !root.compact') == 2
assert 'visible: !root.privateMode' in lock and 'source: root.privateMode ? ""' in lock
assert 'popup: !root.popupInhibited' in (qml / 'services/ValoraNotifications.qml').read_text()
assert 'root.silent || root.focusActive' in (qml / 'services/ValoraNotifications.qml').read_text()
assert 'ClipboardPrivacy.safePreview(line)' in (qml / 'services/ValoraSearch.qml').read_text()
for channel in ['main', 'experimental', 'other']:
    proc = subprocess.run([sys.executable, repo / 'scripts/update-valora.py', '--channel', channel,
                           'check', '--help'], capture_output=True)
    assert proc.returncode == (2 if channel == 'other' else 0)
print('Éther preferences, privacy and update channels passed')
