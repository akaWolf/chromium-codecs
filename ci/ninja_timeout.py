"""Запускает ninja и по таймауту останавливает его через Ctrl+Break.

Ninja на прерывание удаляет выходы незавершённых команд, поэтому out/
остаётся согласованным и сборку можно продолжить на следующем этапе.
Приём тот же, что в ungoogled-chromium-windows (build.py, BSD-3-Clause).

Код выхода: 0 — сборка завершена, 124 — таймаут, иначе — ошибка сборки.
"""
import ctypes
import subprocess
import sys
import time

CTRL_BREAK_EVENT = 1
TIMEOUT_EXIT = 124


def main():
    timeout_min = float(sys.argv[1])
    cmd = sys.argv[2:]
    print(f'ninja_timeout: {timeout_min} min: {" ".join(cmd)}', flush=True)
    with subprocess.Popen(['cmd.exe', '/c'] + cmd,
                          creationflags=subprocess.CREATE_NEW_PROCESS_GROUP) as proc:
        try:
            proc.wait(timeout_min * 60)
            return proc.returncode
        except subprocess.TimeoutExpired:
            print('ninja_timeout: time is up, sending Ctrl+Break', flush=True)
            for _ in range(3):
                ctypes.windll.kernel32.GenerateConsoleCtrlEvent(CTRL_BREAK_EVENT, proc.pid)
                time.sleep(1)
            try:
                proc.wait(120)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()
            return TIMEOUT_EXIT


if __name__ == '__main__':
    sys.exit(main())
