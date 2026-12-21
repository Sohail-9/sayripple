# Hey Manta acoustic filter

The optional filter runs after local speech segmentation and before Apple's offline phrase check. It applies to isolated wake-to-Live phrases and benchmark trials. One-shot commands still use Apple directly. The toggle starts off each launch. Changing it clears the trial counts.

The Swift extractor takes 20 time slices over active speech and computes 14 log spectral bands per slice. A fully connected network with 24 tanh units and a sigmoid output uses 6,769 float32 parameters and accepts scores at or above 0.5. The score is uncalibrated. A second exact phrase check remains mandatory for Live.

## Local measurements

- The training set used six macOS voices, three rates and 14 phrases, with speed, echo and noise augmentation. 1,940 usable examples reached training. Tessa and Rishi were held out entirely.
- Swift replay through segmentation and the neural filter detected 9 of 12 synthetic targets and accepted 0 of 72 other clips. Median inference took 0.094 ms and p95 took 0.128 ms across 84 clips. This excludes Apple recognition. The small synthetic test cannot estimate false wakes per hour or human recall.
- Two 24-second trials on the default 48 kHz USB mic each delivered 600 frames. The first produced no speech segments. In the second, five default-output playbacks (three targets and two near matches) produced only two candidate segments and zero detections. The segments could include background sounds. No verified human samples were available. Acoustic pickup remains unresolved.
- Three paced Tessa replays measured 556, 333 and 339 ms from the last sample above amplitude 250 to the first local speech synthesis buffer for a fixed greeting. This includes segmentation, neural classification and local synthesis. It excludes Apple recognition, physical speaker delay, model reasoning, screen processing and networking. No cloud conversation was run.

## Reproduce on Apple silicon

Run from the repository root with Swift, Python 3 and NumPy installed. The corpus uses the macOS voices listed in corpus.py. Check availability with `say -v '?'`. Rendering and replay use local files in build. The optional training step rewrites the embedded weights.

```bash
mkdir -p build/modules
python3 scripts/wake/corpus.py
swiftc -O -module-cache-path build/modules app/Sources/SayRippleCore/MantaFeatures.swift scripts/wake/features.swift -o build/features
# Optional retraining
VECLIB_MAXIMUM_THREADS=1 python3 scripts/wake/train.py
swiftc -O -module-cache-path build/modules app/Sources/SayRippleCore/Manta*.swift scripts/wake/replay.swift -o build/manta-replay
build/manta-replay
build/manta-replay --paced
bash scripts/wake/build.sh
build/manta-mic
```

Grant microphone access if prompted and rerun the mic command. During its 24 seconds, speak three isolated targets and two near matches separated by pauses. The probe samples channel one, resamples by nearest sample and reports levels, segment scores and local synthesis timings. It saves no audio. For labeled trials including Apple verification use Settings → Voice → Local wake benchmark.
<!-- SPDX-License-Identifier: MIT -->
