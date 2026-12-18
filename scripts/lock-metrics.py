"""Small aggregate samples for the lock dashboard. No process or user data."""
import json
import shutil
import time
from pathlib import Path


def cpu():
    values = list(map(int, Path('/proc/stat').read_text().splitlines()[0].split()[1:9]))
    return sum(values), sum(values[3:5])


def temperature():
    for zone in Path('/sys/class/thermal').glob('thermal_zone*'):
        try:
            if zone.joinpath('type').read_text().strip() in ('x86_pkg_temp', 'cpu-thermal', 'cpu_thermal'):
                return round(int(zone.joinpath('temp').read_text()) / 1000)
        except (OSError, ValueError):
            continue
    for hw in Path('/sys/class/hwmon').glob('hwmon*'):
        try:
            if hw.joinpath('name').read_text().strip() in ('k10temp', 'coretemp', 'zenpower'):
                return round(int(hw.joinpath('temp1_input').read_text()) / 1000)
        except (OSError, ValueError):
            continue
    return None


def sample(previous):
    total, idle = cpu()
    busy = 1 - (idle - previous[1]) / max(1, total - previous[0])
    mem = {p[0]: int(p[1]) for line in Path('/proc/meminfo').read_text().splitlines()
           if (p := line.split())[0] in ('MemTotal:', 'MemAvailable:')}
    used = mem['MemTotal:'] - mem['MemAvailable:']
    disk = shutil.disk_usage('/')
    return (total, idle), dict(cpu=round(100 * min(1, max(0, busy))),
                               memory=round(used / 1048576, 1),
                               ram=round(100 * used / mem['MemTotal:']),
                               disk=round(100 * disk.used / disk.total), temp=temperature())


if __name__ == '__main__':
    last = cpu()
    time.sleep(.25)
    while True:
        last, data = sample(last)
        print(json.dumps(data), flush=True)
        time.sleep(5)
