"""Client for the headless Path of Building engine (mcp/lua/bridge.lua).

Shared by the MCP server (mcp/server.py) and the upgrade advisor web API (webui/api).
Standard library only.

Environment (defaults match the Docker images):
  POB_SRC_DIR  PoB `src` directory   (default: /app/src)
  POB_BRIDGE   path to bridge.lua    (default: /app/mcp/lua/bridge.lua)
  POB_LUAJIT   LuaJIT executable     (default: luajit)
"""
from __future__ import annotations

import json
import os
import subprocess
import sys
import threading
from typing import IO, Any

PREFIX = "@@POB@@"


class BridgeError(RuntimeError):
    """The engine rejected a command or stopped unexpectedly."""


class Bridge:
    """Owns one long-lived LuaJIT process with PoB loaded.

    Commands are serialised with a lock: one process runs one calculation at a time.
    The process is started lazily and restarted if it exits.
    """

    def __init__(self, src_dir: str | None = None, bridge_path: str | None = None,
                 luajit: str | None = None, stderr: IO[str] | int | None = None) -> None:
        self.src_dir = src_dir or os.environ.get("POB_SRC_DIR", "/app/src")
        self.bridge_path = bridge_path or os.environ.get("POB_BRIDGE", "/app/mcp/lua/bridge.lua")
        self.luajit = luajit or os.environ.get("POB_LUAJIT", "luajit")
        self.stderr = sys.stderr if stderr is None else stderr
        self.proc: subprocess.Popen[str] | None = None
        self.lock = threading.Lock()
        self.next_id = 1

    def _start(self) -> None:
        self.proc = subprocess.Popen(
            [self.luajit, self.bridge_path], cwd=self.src_dir, text=True, encoding="utf-8",
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=self.stderr, bufsize=1,
        )
        self._read()  # wait for the ready message

    def _read(self) -> dict[str, Any]:
        assert self.proc and self.proc.stdout
        while True:
            line = self.proc.stdout.readline()
            if not line:
                raise BridgeError("PoB engine exited unexpectedly (see stderr)")
            if line.startswith(PREFIX):
                return json.loads(line[len(PREFIX):])

    def call(self, cmd: str, **args: Any) -> Any:
        """Run one bridge command and return its result. Raises BridgeError on failure."""
        with self.lock:
            if self.proc is None or self.proc.poll() is not None:
                self._start()
            assert self.proc and self.proc.stdin
            req_id = self.next_id
            self.next_id += 1
            args = {k: v for k, v in args.items() if v is not None}
            self.proc.stdin.write(json.dumps({"id": req_id, "cmd": cmd, "args": args}) + "\n")
            self.proc.stdin.flush()
            resp = self._read()
        if not resp.get("ok"):
            raise BridgeError(resp.get("error", "unknown error"))
        return resp.get("result")

    def close(self) -> None:
        """Stop the engine process if it is running."""
        with self.lock:
            if self.proc and self.proc.poll() is None:
                self.proc.terminate()
                try:
                    self.proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    self.proc.kill()
            self.proc = None
