#!/usr/bin/env python3
"""Build Nightfall's seamless CC0 ambience loops from downloaded source WAVs.

Sources are BigSoundBank CC0 recordings. Download the ``bwf-en`` WAV for each
asset ID into ``~/.cache/nightfall-audio/sources/<id>.wav`` before running this
script; the exact page URLs and license evidence are recorded in
``docs/audio-provenance.json``.

Each output is a mono, 44.1 kHz, 16-bit PCM WAV. A span is cut from the source,
the last few seconds are equal-power crossfaded with the audio immediately
before the span, and the result is normalized to a consistent loudness. The
crossfade makes the end of the loop flow into its beginning with no click.
"""

from __future__ import annotations

import array
import hashlib
import json
import math
import struct
import wave
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE_DIR = Path.home() / ".cache" / "nightfall-audio" / "sources"
OUTPUT_DIR = ROOT / "Nightfall" / "Resources" / "Sounds"
MANIFEST_PATH = ROOT / "docs" / "audio-provenance.json"

SAMPLE_RATE = 44_100
TARGET_RMS = 0.10  # About -20 dBFS, leaving headroom for three-sound mixes.
PEAK_LIMIT = 0.89
LIMITER_RELEASE = 0.999  # Per-sample envelope decay; about 22 ms at 44.1 kHz.
SLEW_LIMIT = 0.15  # Maximum amplitude change per sample, to soften sharp crackles.


@dataclass(frozen=True)
class Source:
    """One production loop and the recording it was cut from."""

    output_name: str
    asset_id: str
    page_slug: str
    title: str
    creator: str
    start: float
    length: float
    crossfade: float
    blend_with: str | None = None
    blend_weight: float = 0.0


SOURCES = (
    Source(
        "Rain",
        "1290",
        "rain-on-puddle-s1290",
        "Rain on Puddle",
        "Joseph Sardin",
        start=8.0,
        length=45.0,
        crossfade=2.0,
    ),
    Source(
        "Ocean",
        "0698",
        "sea-waves-s0698",
        "Sea Waves",
        "Joseph Sardin",
        start=20.0,
        length=50.0,
        crossfade=3.0,
    ),
    Source(
        "Fan",
        "0078",
        "electric-fan-1-s0078",
        "Electric fan #1",
        "Joseph Sardin",
        start=1.0,
        length=8.0,
        crossfade=0.8,
    ),
    Source(
        "Fireplace",
        "2855",
        "fireplace-3-s2855",
        "Fireplace #3",
        "Joseph Sardin",
        start=20.0,
        length=50.0,
        crossfade=2.5,
    ),
    Source(
        "Train",
        "2727",
        "train-car-s2727",
        "Train car",
        "Joseph Sardin",
        start=200.0,
        length=45.0,
        crossfade=3.0,
    ),
    Source(
        "SteamTrain",
        "3018",
        "steam-locomotive-2-s3018",
        "Steam Locomotive #2",
        "Joseph Sardin",
        start=20.0,
        length=45.0,
        crossfade=5.0,
        blend_with="Train",
        blend_weight=0.45,
    ),
    Source(
        "Wind",
        "0904",
        "wind-in-the-trees-s0904",
        "Wind in the Trees",
        "Joseph Sardin",
        start=10.0,
        length=50.0,
        crossfade=3.0,
    ),
    Source(
        "Forest",
        "0100",
        "forest-s0100",
        "Forest",
        "Joseph Sardin",
        start=3.0,
        length=48.0,
        crossfade=2.0,
    ),
    Source(
        "Birdsong",
        "1906",
        "birds-waking-4-s1906",
        "Birds Waking #4",
        "Joseph Sardin",
        start=40.0,
        length=35.0,
        crossfade=3.0,
    ),
    Source(
        "ForestStream",
        "2713",
        "forest-and-stream-1-s2713",
        "Forest and Stream #1",
        "Pierre Sibanarco",
        start=25.0,
        length=35.0,
        crossfade=3.0,
    ),
    Source(
        "Crickets",
        "1880",
        "campaign-at-night-4-s1880",
        "Campaign at Night #4",
        "Joseph Sardin",
        start=30.0,
        length=35.0,
        crossfade=3.0,
    ),
    Source(
        "NightForest",
        "0555",
        "forest-at-night-after-rain-s0555",
        "Forest at Night After Rain",
        "Joseph Sardin",
        start=3.0,
        length=20.0,
        crossfade=2.0,
    ),
    Source(
        "RoofRain",
        "1293",
        "rain-on-car-roof-s1293",
        "Rain on car roof",
        "Joseph Sardin",
        start=12.0,
        length=35.0,
        crossfade=2.5,
    ),
    Source(
        "Brook",
        "0864",
        "brooklet-s0864",
        "Brooklet",
        "Joseph Sardin",
        start=8.0,
        length=35.0,
        crossfade=2.5,
    ),
    Source(
        "Shore",
        "1447",
        "small-waves-froth-and-beach-s1447",
        "Small Waves, Froth and Beach",
        "Joseph Sardin",
        start=10.0,
        length=35.0,
        crossfade=3.0,
    ),
    Source(
        "GrassWind",
        "0908",
        "wind-in-tall-grass-s0908",
        "Wind in Tall Grass",
        "Joseph Sardin",
        start=8.0,
        length=35.0,
        crossfade=3.0,
    ),
    Source(
        "Hearth",
        "2857",
        "fireplace-5-s2857",
        "Fireplace #5",
        "Joseph Sardin",
        start=3.0,
        length=28.0,
        crossfade=2.5,
    ),
    Source(
        "Watermill",
        "2768",
        "mill-wheel-bladed-s2768",
        "Watermill",
        "Pierre Sibanarco",
        start=25.0,
        length=35.0,
        crossfade=3.0,
    ),
    Source(
        "Owls",
        "0429",
        "owls-s0429",
        "Tawny Owls",
        "Joseph Sardin",
        start=2.0,
        length=20.0,
        crossfade=2.0,
    ),
    Source(
        "DistantStorm",
        "0740",
        "rain-and-storm-2-s0740",
        "Rain and Thunder #2",
        "Joseph Sardin",
        start=60.0,
        length=90.0,
        crossfade=5.0,
    ),
)


def decode_span(path: Path, start: float, end: float) -> tuple[array.array, int]:
    """Read a source time span as mono floats at the source sample rate."""
    with wave.open(str(path), "rb") as source:
        rate = source.getframerate()
        channels = source.getnchannels()
        width = source.getsampwidth()
        first_frame = max(0, int(start * rate))
        wanted = int((end - start) * rate)
        source.setpos(first_frame)
        raw = source.readframes(wanted)

    if width not in (2, 3):
        raise ValueError(f"Unsupported sample width in {path.name}: {width}")
    frame_bytes = channels * width
    divisor = 32768.0 if width == 2 else 8388608.0
    mono = array.array("f")

    for frame in range(len(raw) // frame_bytes):
        base = frame * frame_bytes
        total = 0.0
        for channel in range(channels):
            offset = base + channel * width
            if width == 2:
                value = struct.unpack_from("<h", raw, offset)[0]
            else:
                value = int.from_bytes(raw[offset : offset + 3], "little", signed=True)
            total += value / divisor
        mono.append(total / channels)
    return mono, rate


def resample(samples: array.array, source_rate: int) -> array.array:
    """Linearly resample mono floats to the shared output rate."""
    if source_rate == SAMPLE_RATE:
        return samples
    ratio = source_rate / SAMPLE_RATE
    count = round(len(samples) * SAMPLE_RATE / source_rate)
    result = array.array("f", [0.0]) * count
    for index in range(count):
        position = index * ratio
        left = int(position)
        right = min(left + 1, len(samples) - 1)
        fraction = position - left
        result[index] = samples[left] * (1 - fraction) + samples[right] * fraction
    return result


def crossfade_loop(samples: array.array, span: Source) -> array.array:
    """Blend the tail with the audio immediately preceding the loop start."""
    fade_frames = int(span.crossfade * SAMPLE_RATE)
    loop_frames = int(span.length * SAMPLE_RATE)
    if len(samples) < fade_frames + loop_frames:
        raise ValueError(
            f"{span.output_name}: requested span exceeds the downloaded source"
        )

    loop = array.array("f", samples[fade_frames : fade_frames + loop_frames])
    for index in range(fade_frames):
        position = index / max(1, fade_frames - 1)
        outgoing = math.cos(position * math.pi / 2)
        incoming = math.sin(position * math.pi / 2)
        tail_index = loop_frames - fade_frames + index
        loop[tail_index] = loop[tail_index] * outgoing + samples[index] * incoming
    return loop


def normalize(samples: array.array) -> float:
    """Match a shared RMS target, then limit isolated transients.

    A plain peak-normalize leaves impulsive sources (rain drops, fire crackles)
    far too quiet because one loud sample caps the gain. RMS normalization with
    a slow-release envelope limiter keeps the bed at a consistent level without
    turning a single crackle into a hard +/- full-scale click.
    """
    mean = sum(samples) / len(samples)
    for index in range(len(samples)):
        samples[index] -= mean
    rms = math.sqrt(sum(value * value for value in samples) / len(samples))
    if rms == 0:
        raise ValueError("Decoded audio is silent")
    gain = TARGET_RMS / rms
    envelope = 0.0
    for index, value in enumerate(samples):
        amplified = value * gain
        envelope = max(abs(amplified), envelope * LIMITER_RELEASE)
        if envelope > PEAK_LIMIT:
            amplified *= PEAK_LIMIT / envelope
        samples[index] = amplified
    return gain


def smooth_transients(samples: array.array) -> None:
    """Slew-limit sample jumps so isolated crackles do not become clicks."""
    previous = 0.0
    for index, value in enumerate(samples):
        if value - previous > SLEW_LIMIT:
            value = previous + SLEW_LIMIT
        elif previous - value > SLEW_LIMIT:
            value = previous - SLEW_LIMIT
        samples[index] = value
        previous = value


def write_wav(path: Path, samples: array.array) -> None:
    pcm = array.array("h")
    for value in samples:
        clipped = max(-1.0, min(1.0, value))
        pcm.append(int(clipped * 32767))
    with wave.open(str(path), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(SAMPLE_RATE)
        output.writeframes(pcm.tobytes())


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    entries = []
    rendered: dict[str, array.array] = {}

    for span in SOURCES:
        source_path = SOURCE_DIR / f"{span.asset_id}.wav"
        if not source_path.exists():
            raise SystemExit(f"Missing source WAV: {source_path}")

        decoded, source_rate = decode_span(
            source_path,
            span.start - span.crossfade,
            span.start + span.length + 0.25,
        )
        loop = crossfade_loop(resample(decoded, source_rate), span)
        gain = normalize(loop)
        smooth_transients(loop)

        blend_note = None
        if span.blend_with is not None:
            if span.blend_with not in rendered:
                raise SystemExit(
                    f"{span.output_name}: blend target {span.blend_with} must be generated first"
                )
            if not 0.0 < span.blend_weight < 1.0:
                raise SystemExit(f"{span.output_name}: blend weight must be between 0 and 1")
            target = rendered[span.blend_with]
            if len(target) != len(loop):
                raise SystemExit(
                    f"{span.output_name}: blend target {span.blend_with} length mismatch"
                )
            weight = span.blend_weight
            loop = array.array(
                "f",
                (
                    (1.0 - weight) * value + weight * other
                    for value, other in zip(loop, target)
                ),
            )
            gain = normalize(loop)
            smooth_transients(loop)
            blend_note = (
                f"{weight:.0%} {span.blend_with} mixed under the {span.title} loop"
            )

        rendered[span.output_name] = loop
        output_path = OUTPUT_DIR / f"{span.output_name}.wav"
        write_wav(output_path, loop)
        entry = {
            "name": span.output_name,
            "source_title": span.title,
            "creator": span.creator,
            "source_page": f"https://bigsoundbank.com/{span.page_slug}.html",
            "source_wav": f"https://bigsoundbank.com/UPLOAD/bwf-en/{span.asset_id}.wav",
            "license": "CC0 1.0 (public domain), stated on the individual source page",
            "source_sha256": sha256(source_path),
            "source_start_seconds": span.start,
            "loop_length_seconds": span.length,
            "crossfade_seconds": span.crossfade,
            "output_gain": round(gain, 4),
            "output_file": f"Nightfall/Resources/Sounds/{span.output_name}.wav",
            "output_sha256": sha256(output_path),
            "output_bytes": output_path.stat().st_size,
        }
        if span.blend_with is not None:
            entry["blend_with"] = span.blend_with
            entry["blend_weight"] = span.blend_weight
            entry["blend_note"] = blend_note
        entries.append(entry)
        print(
            f"{span.output_name}: {span.length:.0f}s loop, "
            f"{output_path.stat().st_size / 1_048_576:.1f} MiB, gain {gain:.2f}x"
            + (f", {blend_note}" if blend_note else "")
        )

    manifest = {
        "generated_at": datetime.now(timezone.utc).replace(microsecond=0).isoformat(),
        "license_reference": "https://bigsoundbank.com/licenses.html",
        "format": f"mono, {SAMPLE_RATE} Hz, 16-bit PCM WAV",
        "normalization": {
            "target_rms": TARGET_RMS,
            "peak_limit": PEAK_LIMIT,
            "limiter_release": LIMITER_RELEASE,
            "slew_limit": SLEW_LIMIT,
        },
        "processing": "Scripts/prepare_production_audio.py",
        "human_listening_check": "pending",
        "sources": entries,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {MANIFEST_PATH.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
