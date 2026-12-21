@echo off
rem SPDX-License-Identifier: MIT
rem Start the bundled SayRipple brain on ws://127.0.0.1:8765 (loopback only).
rem Then, in another terminal: sayripple-windows --text "..." [--private APP]
rem -I: isolated, so user site-packages, PYTHONPATH and PYTHONUSERBASE cannot load code into the brain.
"%~dp0brain\python\python.exe" -I -B -m sayripple.cli serve %*
