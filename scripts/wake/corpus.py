# SPDX-License-Identifier: MIT
"""Render a local synthetic fixture set with macOS say."""
from pathlib import Path
import subprocess

root = Path("build/manta")
root.mkdir(parents=True, exist_ok=True)
for voice in "Samantha Daniel Aman Karen Moira Fred Tessa Rishi".split():
    for rate in (140, 175, 205):
        for phrase in ("Hey Manta", "Hey, Manta", "Hey Amanda", "Hey Santa", "Hi Manta",
                       "Manta", "Hey Manta open calculator", "hey man", "Hey Martha",
                       "scroll down", "Hey Siri", "play music", "hey", "good morning"):
            path = root / f"{voice}-{rate}-{phrase}.wav"
            if not path.exists():
                subprocess.run(["say", "-v", voice, "-r", str(rate), "-o", str(path),
                                "--data-format=LEI16@24000", phrase], check=True)
