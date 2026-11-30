#!/usr/bin/env python3
"""Offline, deterministic checks for Nightfall ambience loops.

No AI model, network access, or third-party package is used. The script reads
the bundled WAVs and reports measurable loop risks: seam clicks, level/timbre
steps at the wrap point, transient density (the "applause" quality in rain),
and high-frequency energy. It can also score alternative cuts from the original
source when deciding how to re-cut one sound.

Usage:
    python3 Scripts/analyze_loop_seams.py
    python3 Scripts/analyze_loop_seams.py --scan DistantStorm \
        --starts 5 20 40 --lengths 60 90 --fades 3 5 8
"""

from __future__ import annotations

import argparse
import array
import json
import math
import wave
from pathlib import Path

from prepare_production_audio import (
    OUTPUT_DIR,
    MANIFEST_PATH,
    SOURCE_DIR,
    SOURCES,
    SAMPLE_RATE,
    crossfade_loop,
    decode_span,
    normalize,
    resample,
    smooth_transients,
)

EPS = 1e-9
TRANSIENT_BLOCK = 882  # 20 ms at 44.1 kHz
TRANSIENT_SPACING = 441  # Do not count twice inside 10 ms.
TRANSIENT_ABS = int(0.06 * 32768)
TRANSIENT_RATIO = 4.5


def read_wav(path: Path) -> tuple[array.array, int]:
    """Read a 16-bit WAV as normalized mono floats (kept as ints for speed)."""
    with wave.open(str(path), "rb") as handle:
        rate = handle.getframerate()
        channels = handle.getnchannels()
        width = handle.getsampwidth()
        if width != 2:
            raise ValueError(f"{path.name}: expected 16-bit PCM, got {width} bytes")
        raw = handle.readframes(handle.getnframes())

    pcm = array.array("h")
    pcm.frombytes(raw)
    if channels == 1:
        return pcm, rate

    mono = array.array("h", [0]) * (len(pcm) // channels)
    for frame in range(len(mono)):
        total = 0
        for channel in range(channels):
            total += pcm[frame * channels + channel]
        mono[frame] = total // channels
    return mono, rate


def segment_rms(samples: array.array, start: int, end: int) -> float:
    total = 0.0
    for index in range(start, end):
        value = samples[index]
        total += value * value
    return math.sqrt(total / max(1, end - start))


def diff_rms(samples: array.array, start: int = 0, end: int | None = None) -> float:
    if end is None:
        end = len(samples)
    total = 0.0
    previous = samples[start]
    for index in range(start + 1, end):
        current = samples[index]
        delta = current - previous
        total += delta * delta
        previous = current
    return math.sqrt(total / max(1, end - start - 1))


def hf_proxy(samples: array.array, start: int, end: int) -> float:
    """1.0 is roughly white noise; lower values are darker/low-frequency."""
    rms = segment_rms(samples, start, end)
    if rms < EPS:
        return 0.0
    return diff_rms(samples, start, end) / (math.sqrt(2.0) * rms)


def transient_rate_per_minute(samples: array.array, rate: int) -> float:
    """Count isolated peaks that stand out from their local 20 ms RMS."""
    block_rms = []
    for start in range(0, len(samples), TRANSIENT_BLOCK):
        block_rms.append(segment_rms(samples, start, min(len(samples), start + TRANSIENT_BLOCK)))

    count = 0
    last = -TRANSIENT_SPACING
    for index, value in enumerate(samples):
        magnitude = abs(value)
        if magnitude < TRANSIENT_ABS:
            continue
        local = block_rms[index // TRANSIENT_BLOCK]
        if local > TRANSIENT_ABS and magnitude > TRANSIENT_RATIO * local:
            if index - last >= TRANSIENT_SPACING:
                count += 1
                last = index
    minutes = len(samples) / rate / 60.0
    return count / max(minutes, EPS)


def to_pcm16(samples: array.array) -> array.array:
    """Convert the generator's float samples to the same scale as bundled WAVs."""
    pcm = array.array("h")
    for value in samples:
        clipped = max(-1.0, min(1.0, value))
        pcm.append(int(clipped * 32767))
    return pcm


def analyze(samples: array.array, rate: int, crossfade_seconds: float) -> dict[str, float]:
    peak = max(abs(value) for value in samples)
    full_rms = segment_rms(samples, 0, len(samples))
    window = min(int(rate * 0.10), len(samples) // 4)
    if window < 2:
        raise ValueError("Audio is too short to analyze")

    head_rms = segment_rms(samples, 0, window)
    tail_rms = segment_rms(samples, len(samples) - window, len(samples))
    edge_delta = abs(samples[0] - samples[-1])
    typical_delta = diff_rms(samples)
    head_hf = hf_proxy(samples, 0, window)
    tail_hf = hf_proxy(samples, len(samples) - window, len(samples))
    fade_frames = int(crossfade_seconds * rate)
    fade_frames = min(fade_frames, len(samples) // 2)

    return {
        "seconds": len(samples) / rate,
        "rms": full_rms / 32768.0,
        "peak": peak / 32768.0,
        "crest": peak / max(full_rms, EPS),
        "transients_per_minute": transient_rate_per_minute(samples, rate),
        "hf_proxy": hf_proxy(samples, 0, len(samples)),
        "edge_delta_z": edge_delta / max(typical_delta, EPS),
        "seam_level_db": 20.0 * math.log10((tail_rms + EPS) / (head_rms + EPS)),
        "seam_hf_step": abs(head_hf - tail_hf),
        "crossfade_seconds": fade_frames / rate,
    }


def flags(metrics: dict[str, float]) -> list[str]:
    result = []
    if metrics["edge_delta_z"] > 6.0:
        result.append("click-risk")
    if abs(metrics["seam_level_db"]) > 3.0:
        result.append("level-step")
    if metrics["seam_hf_step"] > 0.35:
        result.append("timbre-step")
    if metrics["transients_per_minute"] > 140:
        result.append("patter/applause risk")
    if metrics["hf_proxy"] > 1.05:
        result.append("very bright/hissy")
    if metrics["seconds"] < 30:
        result.append("short loop")
    if not result:
        result.append("no automatic red flag")
    return result


def format_row(name: str, metrics: dict[str, float]) -> str:
    return (
        f"{name:<14} {metrics['seconds']:>5.1f}s "
        f"transients={metrics['transients_per_minute']:>6.1f}/min "
        f"hf={metrics['hf_proxy']:>4.2f} crest={metrics['crest']:>4.1f} "
        f"edge_z={metrics['edge_delta_z']:>5.2f} "
        f"level={metrics['seam_level_db']:>+5.1f}dB "
        f"hf_step={metrics['seam_hf_step']:>4.2f} "
        f"[{', '.join(flags(metrics))}]"
    )


def scan_candidates(
    name: str,
    starts: list[float],
    lengths: list[float],
    fades: list[float],
    as_json: bool = False,
) -> None:
    source = next((item for item in SOURCES if item.output_name == name), None)
    if source is None:
        raise SystemExit(f"Unknown sound: {name}")
    source_path = SOURCE_DIR / f"{source.asset_id}.wav"
    if not source_path.exists():
        raise SystemExit(f"Missing source WAV: {source_path}")

    with wave.open(str(source_path), "rb") as handle:
        source_seconds = handle.getnframes() / handle.getframerate()
    if not as_json:
        print(f"Scanning {name} from {source_path.name} ({source_seconds:.1f}s available)\n")

    rows = []
    for start in starts:
        for length in lengths:
            for fade in fades:
                if start + length + 0.25 > source_seconds:
                    continue
                spec = source.__class__(
                    source.output_name,
                    source.asset_id,
                    source.page_slug,
                    source.title,
                    source.creator,
                    start=start,
                    length=length,
                    crossfade=fade,
                )
                try:
                    decoded, rate = decode_span(source_path, start - fade, start + length + 0.25)
                    loop = crossfade_loop(resample(decoded, rate), spec)
                    normalize(loop)
                    smooth_transients(loop)
                    metrics = analyze(to_pcm16(loop), SAMPLE_RATE, fade)
                except ValueError as error:
                    if not as_json:
                        print(f"skip start={start:g} length={length:g} fade={fade:g}: {error}")
                    continue

                # Lower is better. Only deterministic measurements are used;
                # a local model or human can apply subjective preferences after.
                risk = (
                    0.35 * min(1.0, metrics["edge_delta_z"] / 6.0)
                    + 0.25 * min(1.0, abs(metrics["seam_level_db"]) / 6.0)
                    + 0.20 * min(1.0, metrics["seam_hf_step"] / 0.35)
                    + 0.15 * min(1.0, metrics["transients_per_minute"] / 180.0)
                    + 0.05 * min(1.0, metrics["hf_proxy"] / 1.2)
                )
                rows.append((risk, start, length, fade, metrics))

    sorted_rows = sorted(rows, key=lambda row: row[0])
    if as_json:
        print(
            json.dumps(
                [
                    {
                        "name": name,
                        "source": source_path.name,
                        "start": start,
                        "length": length,
                        "fade": fade,
                        "risk": round(risk, 4),
                        "flags": flags(metrics),
                        **{key: round(value, 4) for key, value in metrics.items()},
                    }
                    for risk, start, length, fade, metrics in sorted_rows
                ],
                indent=2,
            )
        )
        return

    for risk, start, length, fade, metrics in sorted_rows:
        print(f"risk={risk:.3f} start={start:g} length={length:g} fade={fade:g}")
        print(f"  {format_row(name, metrics)}")
        print(f"  flags: {', '.join(flags(metrics))}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--scan", metavar="NAME", help="scan alternative cuts for one bundled sound")
    parser.add_argument("--starts", nargs="+", type=float, default=[], help="source start times in seconds")
    parser.add_argument("--lengths", nargs="+", type=float, default=[], help="loop lengths in seconds")
    parser.add_argument("--fades", nargs="+", type=float, default=[], help="crossfade lengths in seconds")
    parser.add_argument("--json", action="store_true", help="emit machine-readable output for a local model")
    args = parser.parse_args()

    if args.scan:
        if not args.starts or not args.lengths or not args.fades:
            raise SystemExit("--scan requires --starts, --lengths, and --fades")
        scan_candidates(args.scan, args.starts, args.lengths, args.fades, args.json)
        return

    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    crossfades = {
        entry["name"]: entry["crossfade_seconds"]
        for entry in manifest["sources"]
    }
    reports = []
    for path in sorted(OUTPUT_DIR.glob("*.wav")):
        samples, rate = read_wav(path)
        metrics = analyze(samples, rate, crossfades.get(path.stem, 3.0))
        reports.append(
            {
                "name": path.stem,
                "flags": flags(metrics),
                **{key: round(value, 4) for key, value in metrics.items()},
            }
        )

    if args.json:
        print(json.dumps(reports, indent=2))
        return

    print("Bundled loop checks (offline DSP only)\n")
    for report in reports:
        print(format_row(report["name"], report))


if __name__ == "__main__":
    main()
