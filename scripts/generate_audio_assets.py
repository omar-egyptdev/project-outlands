#!/usr/bin/env python3
"""Generate original layered, lightweight PCM sound assets for Project Outlands.

Uses only Python's standard library. Run from any directory with:
    python3 scripts/generate_audio_assets.py
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
OUTPUT.mkdir(parents=True, exist_ok=True)


def lowpass(values, cutoff):
    coefficient = 1.0 - math.exp(-2.0 * math.pi * cutoff / RATE)
    result = []
    state = 0.0
    for value in values:
        state += (value - state) * coefficient
        result.append(state)
    return result


def highpass(values, cutoff):
    coefficient = math.exp(-2.0 * math.pi * cutoff / RATE)
    result = []
    previous_input = 0.0
    previous_output = 0.0
    for value in values:
        output = coefficient * (previous_output + value - previous_input)
        result.append(output)
        previous_input = value
        previous_output = output
    return result


def noise_track(count, seed, filter_mode="raw", cutoff=3000):
    rng = random.Random(seed)
    raw = [rng.uniform(-1.0, 1.0) for _ in range(count)]
    if filter_mode == "low":
        return lowpass(raw, cutoff)
    if filter_mode == "high":
        return highpass(raw, cutoff)
    return raw


def write_wav(name, samples, peak=0.88):
    maximum = max((abs(value) for value in samples), default=1.0)
    gain = peak / maximum if maximum > 1.0e-9 else 1.0
    output = bytearray()
    for value in samples:
        sample = int(max(-1.0, min(1.0, value * gain)) * 32767.0)
        output.extend(struct.pack("<h", sample))
    path = OUTPUT / name
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(output)
    print("Generated %s (%d bytes)" % (path.name, path.stat().st_size))


def make_wood_hit():
    duration = 0.34
    count = int(duration * RATE)
    grit = noise_track(count, 1201, "high", 900)
    samples = []
    for index in range(count):
        t = index / RATE
        body = math.sin(2.0 * math.pi * (104.0 * t + 0.9 * math.sin(2.0 * math.pi * 7.0 * t))) * math.exp(-t * 15.0)
        knock = math.sin(2.0 * math.pi * 238.0 * t) * math.exp(-t * 25.0)
        resonance = math.sin(2.0 * math.pi * 382.0 * t) * math.exp(-t * 31.0)
        attack = grit[index] * math.exp(-t * 65.0)
        samples.append(body * 0.52 + knock * 0.23 + resonance * 0.10 + attack * 0.17)
    write_wav("wood_hit.wav", samples)


def make_stone_hit():
    duration = 0.31
    count = int(duration * RATE)
    grit = noise_track(count, 1202, "high", 1700)
    ring = noise_track(count, 1203, "low", 5200)
    samples = []
    for index in range(count):
        t = index / RATE
        crack = grit[index] * math.exp(-t * 42.0) * 0.52
        body = math.sin(2.0 * math.pi * 690.0 * t) * math.exp(-t * 18.0) * 0.24
        ping = math.sin(2.0 * math.pi * 1180.0 * t) * math.exp(-t * 23.0) * 0.15
        tail = ring[index] * math.exp(-t * 8.0) * 0.10
        samples.append(crack + body + ping + tail)
    write_wav("stone_hit.wav", samples)


def make_footstep():
    duration = 0.24
    count = int(duration * RATE)
    low = lowpass(noise_track(count, 1204), 180)
    grit = highpass(noise_track(count, 1205), 1250)
    samples = []
    for index in range(count):
        t = index / RATE
        thud_env = math.exp(-t * 24.0)
        crunch_env = math.exp(-t * 12.0)
        thud = low[index] * thud_env * 0.48
        crunch = grit[index] * crunch_env * 0.31
        low_pulse = math.sin(2.0 * math.pi * (78.0 - 24.0 * t) * t) * thud_env * 0.20
        samples.append(thud + crunch + low_pulse)
    write_wav("footstep.wav", samples)


def make_pickup():
    duration = 0.58
    count = int(duration * RATE)
    samples = []
    notes = [(660.0, 0.00, 0.26), (880.0, 0.095, 0.34), (1320.0, 0.19, 0.23)]
    for index in range(count):
        t = index / RATE
        value = 0.0
        for frequency, start, decay in notes:
            local = max(0.0, t - start)
            envelope = math.exp(-local * (7.0 / decay)) if t >= start else 0.0
            value += math.sin(2.0 * math.pi * frequency * local) * envelope * 0.22
            value += math.sin(2.0 * math.pi * frequency * 2.01 * local) * envelope * 0.035
        samples.append(value)
    write_wav("pickup.wav", samples, 0.72)


def make_build_place():
    duration = 0.48
    count = int(duration * RATE)
    low = lowpass(noise_track(count, 1206), 240)
    scrape = highpass(noise_track(count, 1207), 650)
    samples = []
    for index in range(count):
        t = index / RATE
        impact = low[index] * math.exp(-t * 14.0) * 0.56
        wood = math.sin(2.0 * math.pi * 92.0 * t) * math.exp(-t * 19.0) * 0.28
        drag = scrape[index] * math.exp(-max(0.0, t - 0.07) * 10.0) * (0.12 if t > 0.07 else 0.0)
        samples.append(impact + wood + drag)
    write_wav("build_place.wav", samples)


def make_fire_add():
    duration = 0.92
    count = int(duration * RATE)
    crackle = highpass(noise_track(count, 1208), 1800)
    low = lowpass(noise_track(count, 1209), 520)
    rng = random.Random(1210)
    pops = []
    for _ in range(13):
        pops.append((rng.uniform(0.03, duration - 0.04), rng.uniform(0.10, 0.34), rng.uniform(1200.0, 3900.0)))
    samples = []
    for index in range(count):
        t = index / RATE
        value = crackle[index] * 0.17 + low[index] * 0.07
        for start, amplitude, frequency in pops:
            local = t - start
            if 0.0 <= local < 0.018:
                value += amplitude * math.sin(2.0 * math.pi * frequency * local) * math.exp(-local * 230.0)
        samples.append(value)
    write_wav("fire_add.wav", samples, 0.76)


def make_enemy_hit():
    duration = 0.36
    count = int(duration * RATE)
    thump = lowpass(noise_track(count, 1211), 210)
    rasp = highpass(noise_track(count, 1212), 430)
    samples = []
    for index in range(count):
        t = index / RATE
        envelope = math.exp(-t * 15.0)
        bass = math.sin(2.0 * math.pi * (82.0 - 28.0 * t) * t) * envelope * 0.45
        body = thump[index] * envelope * 0.34
        texture = rasp[index] * math.exp(-t * 28.0) * 0.12
        samples.append(bass + body + texture)
    write_wav("enemy_hit.wav", samples)


def make_enemy_growl():
    duration = 1.12
    count = int(duration * RATE)
    breath = lowpass(noise_track(count, 1213), 1250)
    rasp = highpass(noise_track(count, 1214), 680)
    samples = []
    for index in range(count):
        t = index / RATE
        attack = min(1.0, t / 0.12)
        release = min(1.0, max(0.0, (duration - t) / 0.24))
        envelope = attack * release
        pitch = 76.0 + 15.0 * math.sin(2.0 * math.pi * 2.3 * t) + 6.0 * math.sin(2.0 * math.pi * 5.1 * t)
        phase = 2.0 * math.pi * (pitch * t + 0.9 * math.sin(2.0 * math.pi * 2.3 * t))
        growl = math.sin(phase) * 0.42 + math.sin(phase * 2.03) * 0.16
        growl += breath[index] * 0.24 + rasp[index] * 0.12
        samples.append(growl * envelope)
    write_wav("enemy_growl.wav", samples, 0.80)


def make_shore_ambience():
    duration = 12.0
    count = int(duration * RATE)
    surf = lowpass(noise_track(count, 1215), 620)
    breeze = lowpass(noise_track(count, 1216), 1700)
    birds = [2.0, 5.4, 8.6, 10.1]
    samples = []
    for index in range(count):
        t = index / RATE
        swell = 0.34 + 0.18 * math.sin(2.0 * math.pi * t / 7.2) + 0.08 * math.sin(2.0 * math.pi * t / 3.7)
        value = surf[index] * swell * 0.24 + breeze[index] * 0.065
        for bird_index, start in enumerate(birds):
            local = t - start
            if 0.0 <= local < 0.24:
                phase_time = local / 0.24
                frequency_start = 1450.0 + bird_index * 85.0
                frequency_end = 2250.0 + bird_index * 70.0
                phase = 2.0 * math.pi * (frequency_start * local + (frequency_end - frequency_start) * local * local / 0.48)
                envelope = math.sin(math.pi * phase_time) ** 2
                value += math.sin(phase) * envelope * 0.045
                value += math.sin(phase * 1.51) * envelope * 0.012
        samples.append(value)

    # Crossfade both ends so the ambient bed loops without a hard waveform seam.
    fade = int(0.30 * RATE)
    for index in range(fade):
        blend = index / float(fade - 1)
        mixed = samples[-fade + index] * (1.0 - blend) + samples[index] * blend
        samples[index] = mixed
        samples[-fade + index] = mixed
    write_wav("shore_ambience.wav", samples, 0.46)


def main():
    make_wood_hit()
    make_stone_hit()
    make_footstep()
    make_pickup()
    make_build_place()
    make_fire_add()
    make_enemy_hit()
    make_enemy_growl()
    make_shore_ambience()


if __name__ == "__main__":
    main()
