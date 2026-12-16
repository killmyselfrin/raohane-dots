"""Interactive Valora installation plan. Only install.sh changes the system."""
import curses
import getpass
import locale
import os
from pathlib import Path
import platform
import sys
import subprocess
import shutil

ROOT = Path(__file__).resolve().parents[1]
CONFIG = Path(os.environ.get('XDG_CONFIG_HOME') or Path.home() / '.config')
OLD = CONFIG / 'quickshell/valora/VERSION'
RU = (locale.getlocale()[0] or '').startswith('ru')
WINGS = [
    '  ⢀⣀             ⣀⡀  ',
    ' ⢰⣿⣿⣷⣄       ⣠⣾⣿⣿⡆ ',
    ' ⠘⣿⣿⣿⣿⣷⡀   ⢀⣾⣿⣿⣿⣿⠃ ',
    '  ⠈⠻⢿⣿⣿⣷⡀ ⢀⣾⣿⣿⡿⠟⠁  ',
    '    ⣠⣾⣿⡿⢿⡿⢿⣿⣷⣄    ',
    '   ⢸⣿⡿⠋  ⠁  ⠙⢿⣿⡇   ',
    '    ⠉         ⠉    ',
]


def tr(en, ru):
    return ru if RU else en


def menu(win, login, start, packages, missing):
    try:
        curses.curs_set(0)
    except curses.error:
        pass
    colors = [curses.A_BOLD] * 5
    if curses.has_colors() and not os.getenv('NO_COLOR'):
        curses.use_default_colors()
        for i, ink in enumerate([6, 4, 5, 2, 1]):
            curses.init_pair(i + 1, ink, -1)
            colors[i] = curses.color_pair(i + 1) | curses.A_BOLD
    version = (ROOT / 'VERSION').read_text().strip()
    previous = OLD.read_text().strip() if OLD.is_file() else ''
    if (ROOT / '.git').exists() and shutil.which('git'):
        revision = subprocess.run(['git', '-C', ROOT, 'rev-parse', '--short', 'HEAD'],
                                  capture_output=True, text=True)
        if revision.returncode == 0:
            version += '  ·  ' + revision.stdout.strip()
    action = tr('Install', 'Установить')
    if previous:
        action = tr('Reinstall', 'Переустановить') if version.split()[0] == previous else tr('Update', 'Обновить')
    distro = platform.freedesktop_os_release().get('PRETTY_NAME', 'Linux')
    focus, offset, details = 3, 0, False
    while True:
        win.erase()
        height, width = win.getmaxyx()
        w = min(90, width - 4)
        x, y = (width - w) // 2, max(0, (height - 20) // 2)

        def put(row, col, text, style=0):
            if 0 <= y + row < height and col < w:
                safe = ''.join(c if c.isprintable() else ' ' for c in text)
                win.addnstr(y + row, x + col, safe, w - col, style)

        if height < 19 or width < 60:
            put(0, 0, tr('Resize to 60 × 19 or press Q', 'Расширьте окно до 60 × 19 или нажмите Q'))
        elif details:
            put(0, 0, tr('Packages    ↑ ↓   Esc', 'Пакеты    ↑ ↓   Esc'), colors[0])
            for i, package in enumerate(packages[offset:offset+15]):
                absent = package in missing
                put(i + 2, 2, ('+  ' if absent else '✓  ') + package, colors[2 if absent else 3])
        else:
            for i, wing in enumerate(WINGS):
                put(i, 0, wing, colors[min(2, i // 3)])
            for i, letter in enumerate('V A L O R A'):
                put(1, 24 + i * 2, letter, colors[i // 4])
            put(3, 24, tr('Desktop shell for Hyprland', 'Оболочка для Hyprland'))
            put(5, 24, (previous + '  →  ' if previous else '') + version, colors[0])
            put(7, 0, f'{getpass.getuser()}  ·  {distro}  ·  {platform.machine()}', curses.A_DIM)
            put(8, 0, '─' * w, colors[1])
            rows = [
                (tr('Packages', 'Пакеты'), f'{len(packages) - len(missing)}/{len(packages)}  ›'),
                (tr('SDDM login theme', 'Тема входа SDDM'), login),
                (tr('Start after install', 'Запустить после установки'), start),
            ]
            for i, (name, value) in enumerate(rows):
                state = value if i == 0 else (tr('● On', '● Вкл') if value else tr('○ Off', '○ Выкл'))
                put(10 + i, 1, f'{name:<33}{state}', curses.A_REVERSE if focus == i else colors[0])
            put(14, 0, '─' * w, colors[1])
            for i, option in enumerate([action, tr('Uninstall', 'Удалить'), tr('Exit', 'Выход')]):
                put(15, i * (w // 3), ' ' + option + ' ', colors[[3, 4, 0][i]] | (curses.A_REVERSE if focus == i + 3 else 0))
            put(17, 0, tr('↑ ↓ Move   ← → Change   Enter Select   Q Exit', '↑ ↓ Выбор   ← → Сменить   Enter Принять   Q Выход'), curses.A_DIM)
        key = win.getch()
        if key in (ord('q'), ord('Q'), 27) and not details:
            return 'exit'
        if height < 19 or width < 60:
            continue
        if details:
            if key in (27, 10, 13, ord('q')):
                details = False
            elif key in (curses.KEY_UP, curses.KEY_DOWN):
                offset = max(0, min(len(packages)-15, offset + (1 if key == curses.KEY_DOWN else -1)))
        elif key in (curses.KEY_UP, curses.KEY_DOWN, 9):
            focus = (focus + (-1 if key == curses.KEY_UP else 1)) % 6
        elif key in (curses.KEY_LEFT, curses.KEY_RIGHT) and focus >= 3:
            focus = 3 + (focus - 3 + (1 if key == curses.KEY_RIGHT else -1)) % 3
        elif key in (10, 13, 32, curses.KEY_ENTER, curses.KEY_LEFT, curses.KEY_RIGHT):
            if focus == 0:
                details = True
            elif focus == 1:
                login = not login
            elif focus == 2:
                start = not start
            elif focus == 3:
                return f'install {int(login)} {int(start)}'
            else:
                return 'remove' if focus == 4 else 'exit'


if __name__ == '__main__':
    args = sys.argv[1:]
    split = args.index('--')
    try:
        decision = curses.wrapper(menu, args[0] == '1', args[1] == '1', args[2:split], set(args[split+1:]))
    except KeyboardInterrupt:
        decision = 'exit'
    os.write(3, decision.encode())
