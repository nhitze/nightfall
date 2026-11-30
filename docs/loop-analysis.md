# Offline loop analysis

`Scripts/analyze_loop_seams.py` checks the bundled loops with deterministic DSP only. It uses the Python standard library, makes no network calls, and does not use an AI model. A local model such as Ollama can read the report and rank options, but it should not be asked to calculate the loop math itself.

## What the script measures

For each WAV it reports:

- `seconds`: loop length. Shorter loops make repetitions more obvious.
- `rms` / `peak` / `crest`: loudness and how impulsive the material is.
- `transients_per_minute`: isolated peaks that stand out from their local 20 ms RMS. Very high values describe pattering, crackling, or applause-like textures.
- `hf_proxy`: first-difference energy divided by RMS. Around `1.0` is noise-like/bright; lower values are darker.
- `edge_delta_z`: the jump from the last sample to the first, measured against typical adjacent-sample movement. High values mean a click risk at the wrap point.
- `seam_level_db`: RMS difference between the last and first 100 ms. Large values mean an audible level step.
- `seam_hf_step`: brightness difference between the last and first 100 ms. Large values mean the loop wraps with a timbre change.

Automatic flags are conservative: `click-risk`, `level-step`, `timbre-step`, `patter/applause risk`, `very bright/hissy`, and `short loop`.

## How to check all sounds

```bash
python3 Scripts/analyze_loop_seams.py
python3 Scripts/analyze_loop_seams.py --json
```

The text form is for humans; `--json` is for a local model. To test alternative cuts of one sound from its original CC0 source:

```bash
python3 Scripts/analyze_loop_seams.py --scan DistantStorm \
  --starts 5 30 60 90 120 --lengths 60 90 --fades 3 5 8 --json
```

The scan rebuilds each candidate with the same offline pipeline as `prepare_production_audio.py`, then scores it using only the measurements above. Lower risk is better.

## Findings on 29 November 2026

The whole catalog has no automatic seam-click or timbre-step problems. The current crossfade math is sound. The real problems are source character and loop length:

| Sound | Length | Transients/min | Finding |
| --- | ---: | ---: | --- |
| DistantStorm | 40 s | 2175 | Strong applause/patter character. Extending the same source does not fix it. |
| Rain | 45 s | 1427 | Naturally pattering; may be acceptable as rain but is not a smooth bed. |
| Hearth | 28 s | 191 | Crackles are expected, but the loop is short. |
| NightForest | 20 s | 180 | Short and slightly busy. |
| Fan | 8 s | 0 | Stable but very short; repetition is expected. |
| Owls | 20 s | 0 | Event-based; short loop makes calls repeat obviously. |

Everything else had no automatic red flag.

### DistantStorm

The bundled loop comes from `rain-and-storm-in-a-tent-s0820`. Its rain-on-tent texture is the applause-like sound. Scanning longer 60–90 s cuts from the same recording kept roughly 2200–2300 transients/minute, so extending it only makes the repetition less frequent; it does not change the character.

A CC0 replacement candidate was checked from `rain-and-storm-2-s0740` (Rain and Thunder #2, 2:38, Joseph SARDIN):

| Cut | Transients/min | HF proxy | Seam level | Verdict |
| --- | ---: | ---: | ---: | --- |
| start 60 s, length 90 s, fade 5 s | 41 | 0.20 | -1.3 dB | Best measured candidate |
| start 10 s, length 90 s, fade 5 s | 41 | 0.18 | +2.9 dB | Smooth but has a level step |
| start 10 s, length 60 s, fade 5 s | 14 | 0.14 | +3.0 dB | Smoothest, but short and level-stepped |

**Applied 30 November 2026:** DistantStorm was replaced with the 0740 cut at 60–150 s, 90 s loop, 5 s crossfade. The regenerated loop measures 40.7 transients/min, HF 0.20, seam level -1.3 dB, no automatic red flags. Human listening approval is still required before marking the provenance check complete.

## What a local model should do

Do **not** ask the model to invent loop points or judge WAV bytes directly. Give it the `--json` report plus the source constraints:

- available source duration
- candidate start, length, and crossfade
- measured risk, transient rate, seam metrics, and flags
- product constraint: sleep playback, up to three sounds mixed, no obvious pulse every loop

Ask it to:

1. Reject any candidate with seam flags.
2. Prefer longer loops when the source permits.
3. Reject high-transient candidates for bed sounds unless crackle/patter is intended.
4. Explain the tradeoff between smooth texture and realistic rain detail.
5. Return one recommended cut and one fallback.

The model's output is a decision, not proof. Final approval still requires human listening on real devices, and the provenance manifest should only be marked approved after that.
