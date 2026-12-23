"""Runs a command in a console window of its own, because hlds.exe stops without one. Usage: seconds, log file, command."""
import subprocess
import sys

seconds, log, *command = sys.argv[1:]
hidden = subprocess.STARTUPINFO(dwFlags=subprocess.STARTF_USESHOWWINDOW, wShowWindow=subprocess.SW_HIDE)
line = f'cmd /c "{subprocess.list2cmdline(command)} > "{log}" 2>&1"'
process = subprocess.Popen(line, startupinfo=hidden, creationflags=subprocess.CREATE_NEW_CONSOLE)
try:
    process.wait(int(seconds))
except subprocess.TimeoutExpired:
    subprocess.run(["taskkill", "/PID", str(process.pid), "/T", "/F"], capture_output=True)
