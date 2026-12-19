"""Remove a managed Valora user installation without deleting the user's profile."""
import argparse
import os
from pathlib import Path
import shutil
import stat
import subprocess
import tempfile


def directory(variable, fallback):
    path = Path(os.environ.get(variable) or fallback)
    if not path.is_absolute() or path == Path('/') or '..' in path.parts:
        raise SystemExit(f'Unsafe {variable}')
    return path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--yes', action='store_true', help='Skip confirmation')
    parser.add_argument('--dry-run', action='store_true', help='Show changes without applying them')
    args = parser.parse_args()
    if os.geteuid() == 0:
        raise SystemExit('Run Valora as a normal user.')
    home = Path.home()
    cfg = directory('XDG_CONFIG_HOME', home / '.config')
    data = directory('XDG_DATA_HOME', home / '.local/share')
    runtime = cfg / 'quickshell/valora'
    service = cfg / 'systemd/user/valora.service'
    cli = home / '.local/bin/valora'
    hypr = cfg / 'hypr'
    files = []
    changes = {}
    for name in ("Valora-Iris", "Valora-Frost", "Valora-Ink"):
        link = home / ".icons" / name
        if link.is_symlink() and link.readlink() == runtime / "assets/cursors" / name:
            files.append(link)
    fish = cfg / 'fish/conf.d/valora-nocturne.fish'
    if fish.is_symlink() and fish.readlink() == runtime / 'scripts/valora-nocturne.fish':
        files.append(fish)

    def owned(path, marker):
        if path.is_symlink():
            raise SystemExit(f'Refusing symlink: {path}')
        if not path.exists():
            return False
        if not path.is_file() or marker not in path.read_text(errors='replace'):
            raise SystemExit(f'Unrecognized file, left unchanged: {path}')
        return True

    if runtime.is_symlink() or runtime.resolve() != cfg.resolve() / 'quickshell/valora':
        raise SystemExit(f'Refusing redirected runtime: {runtime}')
    if runtime.exists():
        if not (runtime / 'modules/valora/qmldir').is_file() or not (runtime / 'panelFamilies/ValoraFamily.qml').is_file():
            raise SystemExit(f'Not a managed Valora runtime: {runtime}')
        if any((runtime / f).exists() for f in ('.git', 'install.sh', 'install-valora.sh')):
            raise SystemExit('Refusing to delete a source checkout.')
        files.append(runtime)
    for path, marker in (
        (service, 'Description=Valora shell for Hyprland'),
        (cli, 'VALORA_QS_CONFIG'),
        (data / 'applications/valora-settings.desktop', 'Icon=valora-settings'),
        (hypr / 'valora.lua', '-- Managed by install-valora.sh'),
        (hypr / 'valora.conf', '# Managed by install-valora.sh'),
    ):
        if owned(path, marker):
            files.append(path)
    icon = data / 'icons/hicolor/scalable/apps/valora-settings.svg'
    reference = runtime / 'assets/icons/valora-settings.svg'
    if reference.is_file() and icon.is_file() and not icon.is_symlink() and icon.read_bytes() == reference.read_bytes():
        files.append(icon)

    if not files:
        print('No managed Valora installation found.')
        return
    for name, lines in (
        ('hyprland.lua', {'-- Valora shell integration (managed by install-valora.sh)', 'require("valora")'}),
        ('hyprland.conf', {'# Valora shell', 'source = ~/.config/hypr/valora.conf'}),
    ):
        path = hypr / name
        if path.is_file():
            original = path.read_bytes()
            managed = {line.encode() for line in lines}
            updated = b''.join(line for line in original.splitlines(True) if line.strip() not in managed)
            if updated != original:
                if path.is_symlink():
                    raise SystemExit(f'Remove the Valora include manually from the linked file: {path}')
                changes[path] = updated

    print('Remove:', *files, sep='\n  ')
    for path in changes:
        print('Remove Valora include:', path)
    print('Preserve settings, personal wallpapers, packages and the system-wide SDDM theme.')
    if args.dry_run:
        return
    if not args.yes and not os.isatty(0):
        raise SystemExit('A terminal is required to confirm removal. Use --dry-run or --yes.')
    if not args.yes and input('Remove Valora? [y/N] ').strip().lower() not in ('y', 'yes', 'д', 'да'):
        return
    if service in files:
        subprocess.run(['systemctl', '--user', 'disable', '--now', 'valora.service'], check=True)
    for path, content in changes.items():
        with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
            tmp.write(content)
        replacement = Path(tmp.name)
        replacement.chmod(stat.S_IMODE(path.stat().st_mode))
        replacement.replace(path)
    for path in files:
        if path == runtime:
            shutil.rmtree(path)
        else:
            path.unlink()
    if service in files:
        subprocess.run(['systemctl', '--user', 'daemon-reload'], check=True)
    print('Valora removed. Sign out and back in to refresh Hyprland.')


if __name__ == '__main__':
    main()
