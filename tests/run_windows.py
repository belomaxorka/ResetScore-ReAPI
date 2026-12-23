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
    # A server that hangs often shows a window with an error that nobody can see here
    windows = subprocess.run(["tasklist", "/v", "/fo", "list", "/fi", "imagename eq hlds.exe"], capture_output=True, text=True, errors="replace")
    print("The server did not stop in time.", windows.stdout)
    subprocess.run(["taskkill", "/PID", str(process.pid), "/T", "/F"], capture_output=True)
