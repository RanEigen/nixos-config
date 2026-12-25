#!/usr/bin/env python3
"""Exercise the generated terminal shell with a real PTY and project-first PATH."""
import errno
import json
import os
from pathlib import Path
import pty
import select
import signal
import sys
import tempfile
import time

settings = json.loads(Path(sys.argv[1]).read_text())
shell = settings["terminal"]["shell"]["with_arguments"]
assert shell["args"] == ["--interactive"], "Do not replace project PATH with a login shell"
with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    config = root / "config/fish"
    config.mkdir(parents=True)
    (config / "config.fish").write_text(
        'set -g fish_greeting ""\nstarship init fish | source\n'
    )
    project_bin = root / "project-bin"
    project_bin.mkdir()
    tool = project_bin / "zed-acceptance-tool"
    tool.write_text(f"#!{sys.argv[2]}\nprintf 'PROJECT_ENV_PRESERVED\\n'\n")
    tool.chmod(0o755)
    pid, master = pty.fork()
    if pid == 0:
        env = dict(os.environ)
        env.update(
            HOME=str(root), XDG_CONFIG_HOME=str(root / "config"),
            TERM="xterm-256color", TERM_PROGRAM="zed", STARSHIP_SHELL="bash",
            PATH=str(project_bin) + os.pathsep + env["PATH"],
        )
        os.execve(shell["program"], [shell["program"], *shell["args"]], env)
    os.write(master, b"zed-acceptance-tool\nexit\n")
    output = bytearray()
    deadline = time.monotonic() + 20
    normal_exit = False
    try:
        while time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], max(0, deadline - time.monotonic()))
            if not ready:
                raise TimeoutError("Terminal shell did not finish")
            try:
                chunk = os.read(master, 65536)
            except OSError as error:
                if error.errno == errno.EIO:
                    normal_exit = True
                    break
                raise
            if not chunk:
                normal_exit = True
                break
            output.extend(chunk)
    finally:
        os.close(master)
        if not normal_exit:
            os.kill(pid, signal.SIGTERM)
        _, status = os.waitpid(pid, 0)
    assert os.waitstatus_to_exitcode(status) == 0, output.decode(errors="replace")
    assert b"PROJECT_ENV_PRESERVED" in output, output.decode(errors="replace")
    assert b"\\[" not in output and b"\\]" not in output, "Literal Bash prompt escapes"
print("Configured Fish renders Starship and preserves project-first PATH")
