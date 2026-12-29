#!/usr/bin/env python3
"""Generates every sound effect of the game from sine waves and filtered noise.

    python3 tools/generate_sounds.py            write all files to assets/sounds/
    python3 tools/generate_sounds.py coin heal  write only these sounds
    python3 tools/generate_sounds.py --measure  only print a table of the files

Needs Python 3.9+ and numpy. The result is the same on every run. All sounds get
the same loudness here; how loud each one is in the game is set in data/sounds/.
"""

import sys
import wave
from pathlib import Path

import numpy as np

RATE = 22050
FOLDER = Path(__file__).resolve().parent.parent / "assets" / "sounds"
LOUDNESS = -20.0  # LUFS of the loudest 100 ms.
PEAK = -3.0  # dBFS that no sample may exceed.

SOUNDS = {}
rng = np.random.default_rng(0)


def sound(variants=1):
    """Registers a function as a sound. It is called with the variant number."""

    def register(function):
        for number in range(variants):
            suffix = f"_{number + 1}" if variants > 1 else ""
            SOUNDS[function.__name__ + suffix] = (function, number)
        return function

    return register


# --- Building blocks ---------------------------------------------------------


def time(length):
    return np.arange(int(length * RATE)) / RATE


def note(midi):
    """Frequency of a note. 60 is middle C."""
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def glide(start, end, length, curve=1.0):
    """A frequency that moves from start to end."""
    return start * (end / start) ** (np.linspace(0.0, 1.0, int(length * RATE)) ** curve)


def tone(frequency, length, harmonics=(1.0,)):
    """A sine, or a sum of harmonics. The frequency may change over time."""
    phase = 2.0 * np.pi * np.cumsum(np.broadcast_to(frequency, int(length * RATE))) / RATE
    return sum(gain * np.sin(phase * (i + 1)) for i, gain in enumerate(harmonics))


def noise(length, low, high):
    """Noise between two frequencies, with soft edges."""
    count = int(length * RATE)
    spectrum = np.fft.rfft(rng.standard_normal(count))
    frequencies = np.maximum(np.fft.rfftfreq(count, 1.0 / RATE), 1.0)
    spectrum *= 1.0 / np.sqrt((1.0 + (low / frequencies) ** 6) * (1.0 + (frequencies / high) ** 6))
    result = np.fft.irfft(spectrum, count)
    return result / np.std(result) * 0.3


def swept_noise(length, start, end, width=0.8):
    """Noise whose pitch moves from start to end. A larger width sounds airier."""
    centers = np.geomspace(min(start, end), max(start, end), 12)
    if start > end:
        centers = centers[::-1]
    position = np.linspace(0.0, len(centers) - 1.0, int(length * RATE))
    result = np.zeros(int(length * RATE))
    for i, center in enumerate(centers):
        weight = np.maximum(1.0 - np.abs(position - i), 0.0)
        result += noise(length, center / (1.0 + width), center * (1.0 + width)) * np.sqrt(weight)
    return result


def fade(signal, attack, decay):
    """Rises over the attack time, then dies away. Decay is the time to -60 dB."""
    t = np.arange(len(signal)) / RATE
    rise = np.sin(np.clip(t / attack, 0.0, 1.0) * np.pi / 2.0) ** 2
    return signal * rise * 10.0 ** (-3.0 * np.maximum(t - attack, 0.0) / decay)


def swell(signal, peak=0.5):
    """Rises and falls smoothly. Peak is the loudest point as a share of the length."""
    x = np.linspace(0.0, 1.0, len(signal))
    x = np.where(x < peak, x / peak * 0.5, 0.5 + (x - peak) / (1.0 - peak) * 0.5)
    return signal * np.sin(x * np.pi) ** 2


def bell(midi, length, brightness=1.0):
    """A soft chime. The upper partials fade first."""
    result = np.zeros(int(length * RATE))
    for ratio, gain, duration in ((1.0, 1.0, 1.0), (2.0, 0.35, 0.6), (3.01, 0.16, 0.35), (4.2, 0.07, 0.2)):
        frequency = note(midi) * ratio
        if frequency < 9000.0:
            level = gain if ratio == 1.0 else gain * brightness
            result += fade(tone(frequency, length), 0.004, length * duration) * level
    return result


def thump(start, end, length):
    """A round hit that drops in pitch."""
    return fade(tone(glide(start, end, length, 0.4), length), 0.003, length)


def mix(*parts):
    """Adds signals. Each part is a signal, or a tuple of start time and signal."""
    parts = [part if isinstance(part, tuple) else (0.0, part) for part in parts]
    result = np.zeros(max(int(start * RATE) + len(signal) for start, signal in parts))
    for start, signal in parts:
        first = int(start * RATE)
        result[first : first + len(signal)] += signal
    return result


def room(signal, length=0.35, amount=0.25):
    """A short, dark echo that softens the sound."""
    count = int(length * RATE)
    tail = fade(noise(length, 200.0, 3500.0), 0.01, length)
    size = len(signal) + count
    wet = np.fft.irfft(np.fft.rfft(signal, size) * np.fft.rfft(tail, size), size)
    dry = np.concatenate([signal, np.zeros(count)])
    return dry + wet / max(np.max(np.abs(wet)), 1e-9) * np.max(np.abs(signal)) * amount


# --- Cards -------------------------------------------------------------------


@sound()
def card_draw():
    return mix(fade(swept_noise(0.09, 1800.0, 4200.0), 0.012, 0.09),
               (0.055, fade(noise(0.05, 900.0, 3000.0), 0.002, 0.05) * 0.8))


@sound()
def card_cast():
    return room(mix(swell(swept_noise(0.3, 500.0, 1800.0), 0.35),
                    (0.06, bell(76, 0.4) * 0.6)))


@sound()
def fire_bolt():
    puff = mix(fade(swept_noise(0.2, 1500.0, 350.0), 0.012, 0.2), thump(210.0, 90.0, 0.16) * 0.6)
    return mix(puff, (0.14, puff * 0.9), (0.28, puff * 0.8))


@sound()
def phoenix():
    fire = swell(swept_noise(0.9, 250.0, 1500.0), 0.45)
    rise = [(0.1 + i * 0.09, bell(n, 0.8) * 0.3) for i, n in enumerate((62, 66, 69, 74, 78))]
    return room(mix(fire, swell(tone(glide(110.0, 220.0, 0.9), 0.9, (1.0, 0.4, 0.2)), 0.4) * 0.35, *rise))


@sound()
def meteor():
    fall = swell(tone(glide(620.0, 150.0, 0.6), 0.6, (1.0, 0.25)), 0.7) * 0.3
    rumble = fade(noise(0.8, 50.0, 320.0), 0.02, 0.8)
    return mix(fall, swell(swept_noise(0.6, 1800.0, 400.0), 0.8) * 0.7,
               (0.5, thump(130.0, 45.0, 0.5) * 1.2), (0.5, rumble))


@sound()
def solar_beam():
    length = 1.2
    shimmer = 1.0 + 0.25 * np.sin(2.0 * np.pi * 9.0 * time(length))
    chord = sum(tone(note(n) * f, length, (1.0, 0.5, 0.25, 0.1)) for n in (57, 64, 69) for f in (0.997, 1.003))
    return room(mix(swell(chord * shimmer, 0.3) * 0.25, swell(swept_noise(0.7, 600.0, 3500.0), 0.5) * 0.45))


@sound()
def blades():
    parts = []
    for i in range(4):
        swish = swell(swept_noise(0.13, 1600.0, 4200.0, 0.5), 0.4)
        ring = fade(tone(2350.0 + 190.0 * i, 0.22) + 0.6 * tone(3480.0 + 240.0 * i, 0.22), 0.006, 0.2)
        parts.append((i * 0.045, mix(swish * (1.0 - 0.12 * i), ring * 0.12)))
    return mix(*parts)


@sound()
def axe():
    parts = []
    for i in range(4):
        whirl = swell(swept_noise(0.17, 380.0, 1000.0, 0.6), 0.55)
        parts.append((i * 0.12, whirl * (1.0 - 0.2 * i)))
    return mix(*parts, thump(180.0, 110.0, 0.12) * 0.4)


@sound()
def frost():
    ice = [(i * 0.035, bell(n, 0.5, 1.4) * 0.35) for i, n in enumerate((91, 86, 93, 88, 84))]
    return room(mix(swell(swept_noise(0.45, 3800.0, 1400.0), 0.2) * 0.7, *ice), 0.4)


@sound()
def stasis():
    length = 0.9
    slowing = np.cumsum(np.linspace(16.0, 2.0, int(length * RATE))) / RATE
    pulse = 0.6 + 0.4 * np.cos(2.0 * np.pi * slowing)
    glass = tone(glide(1050.0, 520.0, length, 0.7), length, (1.0, 0.2)) + 0.6 * tone(glide(1570.0, 780.0, length, 0.7), length)
    return room(mix(fade(glass * pulse, 0.03, 1.2) * 0.4, swell(swept_noise(0.6, 3000.0, 700.0), 0.2) * 0.35), 0.5, 0.35)


@sound()
def lightning():
    crackle = noise(0.4, 900.0, 5500.0)
    steps = np.repeat(rng.random(80) ** 2.5, int(0.005 * RATE) + 1)[: len(crackle)]
    steps = np.convolve(steps, np.ones(40) / 40.0, "same")
    return room(mix(fade(crackle * steps, 0.003, 0.45) * 1.6,
                    fade(tone(glide(900.0, 160.0, 0.25, 0.5), 0.25, (1.0, 0.5, 0.3)), 0.003, 0.2) * 0.4), 0.3)


@sound()
def trap():
    parts = []
    for i in range(3):
        click = fade(noise(0.04, 1200.0, 3600.0), 0.002, 0.035)
        parts.append((i * 0.075, mix(click * 0.7, thump(420.0 - i * 45.0, 260.0, 0.09) * 0.7)))
    return room(mix(*parts), 0.15, 0.15)


@sound()
def poison():
    parts = [swell(noise(0.7, 250.0, 1100.0), 0.3) * 0.5]
    for i in range(7):
        start = 170.0 + 260.0 * rng.random()
        bubble = fade(tone(glide(start, start * 1.9, 0.09), 0.09), 0.012, 0.11)
        parts.append((0.03 + i * 0.075, bubble * (0.5 + 0.2 * rng.random())))
    return room(mix(*parts), 0.25)


@sound()
def gravity():
    length = 0.9
    wobble = 1.0 + 0.04 * np.sin(2.0 * np.pi * np.cumsum(np.linspace(4.0, 13.0, int(length * RATE))) / RATE)
    pull = tone(glide(210.0, 70.0, length) * wobble, length, (1.0, 0.45, 0.2))
    return room(mix(swell(pull, 0.45) * 0.8, swell(swept_noise(length, 1400.0, 250.0), 0.5) * 0.5))


@sound()
def wolves():
    length = 0.75
    bend = 1.0 + 0.32 * np.sin(np.linspace(0.0, 1.0, int(length * RATE)) ** 0.7 * np.pi)
    vibrato = 1.0 + 0.008 * np.sin(2.0 * np.pi * 5.5 * time(length))
    howl = tone(330.0 * bend * vibrato, length, (1.0, 0.3, 0.12))
    other = tone(247.0 * bend * vibrato, length, (1.0, 0.25, 0.08))
    return room(mix(swell(howl, 0.4) * 0.6, (0.14, swell(other, 0.4) * 0.45),
                    swell(noise(length, 600.0, 1800.0), 0.4) * 0.12), 0.5, 0.4)


@sound()
def war_cry():
    horn = (1.0, 0.7, 0.45, 0.28, 0.15, 0.08)
    first = swell(tone(note(50), 0.24, horn), 0.35)
    second = fade(tone(note(57), 0.55, horn) + 0.7 * tone(note(50), 0.55, horn), 0.04, 0.8)
    return room(mix(first * 0.7, (0.18, second * 0.6), (0.18, thump(110.0, 55.0, 0.3) * 0.9)), 0.4)


@sound()
def dash():
    return mix(swell(swept_noise(0.32, 600.0, 3200.0), 0.3),
               fade(tone(glide(320.0, 900.0, 0.2), 0.2), 0.03, 0.22) * 0.25)


@sound()
def shield():
    stone = mix(thump(170.0, 85.0, 0.25), fade(noise(0.12, 300.0, 1500.0), 0.003, 0.1) * 0.5)
    return room(mix(stone, (0.05, bell(62, 0.7) * 0.4), (0.05, bell(69, 0.7) * 0.3)))


@sound()
def heal():
    notes = [(i * 0.075, bell(n, 0.7, 0.6) * 0.5) for i, n in enumerate((72, 76, 79, 84))]
    return room(mix(*notes, swell(noise(0.6, 1800.0, 5000.0), 0.4) * 0.06), 0.4)


@sound()
def blood_pact():
    beat = mix(thump(95.0, 48.0, 0.22), (0.17, thump(80.0, 42.0, 0.26) * 0.8))
    drone = tone(note(45), 1.0, (1.0, 0.6, 0.35, 0.2)) + 0.7 * tone(note(48), 1.0, (1.0, 0.5, 0.25))
    return room(mix(beat * 1.2, swell(drone, 0.35) * 0.5))


@sound()
def echo():
    parts = []
    for i in range(4):
        chime = mix(bell(74, 0.45), (0.05, bell(81, 0.45) * 0.8))
        parts.append((i * 0.17, chime * 0.5**i))
    return room(mix(*parts), 0.4)


@sound()
def boulder():
    # The boulder falls for 0.7 seconds before it lands.
    grit = noise(0.7, 90.0, 700.0)
    rolling = 0.65 + 0.35 * np.sin(2.0 * np.pi * 11.0 * time(0.7)) ** 2
    return room(mix(swell(grit * rolling, 0.65) * 0.7, (0.7, thump(105.0, 36.0, 0.6) * 1.6),
                    (0.7, fade(noise(0.5, 60.0, 900.0), 0.004, 0.45))), 0.4)


@sound()
def inner_sight():
    breath = swell(swept_noise(0.5, 700.0, 2400.0, 0.5), 0.6) * 0.35
    third_eye = [(0.12 + i * 0.1, bell(n, 0.8, 0.5) * 0.45) for i, n in enumerate((69, 76, 83))]
    return room(mix(breath, *third_eye), 0.5, 0.4)


@sound()
def healthy_sacrifice():
    cut = fade(swept_noise(0.12, 3200.0, 900.0), 0.006, 0.12) * 0.6
    beat = thump(100.0, 48.0, 0.25)
    rush = [(0.24 + i * 0.05, bell(n, 0.4) * 0.3) for i, n in enumerate((69, 72, 76, 81))]
    return room(mix(cut, (0.05, beat), (0.2, beat * 0.7), *rush))


@sound()
def flamethrower():
    roar = swell(swept_noise(0.85, 280.0, 1600.0), 0.35) * 0.85
    crackle = noise(0.85, 900.0, 4200.0)
    steps = np.repeat(rng.random(70) ** 2.2, int(0.012 * RATE) + 1)
    if len(steps) < len(crackle):
        steps = np.pad(steps, (0, len(crackle) - len(steps)))
    steps = np.convolve(steps[: len(crackle)], np.ones(30) / 30.0, "same")
    hiss = fade(crackle * steps, 0.02, 0.7) * 0.55
    return room(mix(roar, hiss, thump(160.0, 70.0, 0.18) * 0.45), 0.25, 0.2)


@sound()
def thornmail():
    plates = mix(thump(210.0, 120.0, 0.16), fade(noise(0.1, 800.0, 2800.0), 0.003, 0.1) * 0.45)
    spikes = [(0.04 + i * 0.05, fade(tone(glide(980.0 + i * 80.0, 420.0, 0.08), 0.08), 0.004, 0.08) * 0.35)
              for i in range(4)]
    return room(mix(plates, *spikes), 0.2, 0.18)


@sound()
def ricochet_lance():
    parts = []
    for i in range(4):
        ping = mix(fade(swept_noise(0.09, 1800.0, 4200.0, 0.45), 0.004, 0.09),
                   fade(tone(1480.0 + 160.0 * i, 0.16) + 0.5 * tone(2220.0 + 180.0 * i, 0.16), 0.004, 0.14) * 0.35)
        parts.append((i * 0.09, ping * (1.0 - 0.15 * i)))
    return room(mix(*parts, thump(240.0, 140.0, 0.1) * 0.4), 0.25, 0.2)


@sound()
def sentry():
    plant = mix(thump(150.0, 70.0, 0.2), fade(noise(0.08, 400.0, 1800.0), 0.003, 0.08) * 0.4)
    shots = [(0.16 + i * 0.12, mix(thump(380.0, 180.0, 0.08) * 0.7,
                                   fade(noise(0.05, 1400.0, 3800.0), 0.002, 0.05) * 0.45))
             for i in range(3)]
    return room(mix(plant, *shots, (0.08, bell(67, 0.45) * 0.25)), 0.25, 0.18)


# --- Fighting ----------------------------------------------------------------


@sound(3)
def enemy_hit(variant):
    pitch = (260.0, 230.0, 295.0)[variant]
    return mix(thump(pitch, pitch * 0.55, 0.07),
               fade(noise(0.045, 500.0, 2000.0), 0.002, 0.045) * 0.6)


@sound(3)
def enemy_death(variant):
    pitch = (620.0, 540.0, 700.0)[variant]
    pop = fade(tone(glide(pitch, pitch * 0.3, 0.16, 0.7), 0.16, (1.0, 0.2)), 0.004, 0.17)
    return mix(pop, fade(swept_noise(0.16, 1500.0, 450.0), 0.005, 0.15) * 0.6)


@sound()
def boss_arrival():
    brass = (1.0, 0.75, 0.5, 0.3, 0.18, 0.1)
    low = tone(note(38), 1.4, brass) + tone(note(38) * 1.006, 1.4, brass) + 0.6 * tone(note(44), 1.4, brass) + 0.9 * tone(note(50), 1.4, brass)
    drum = mix(thump(90.0, 38.0, 0.5), fade(noise(0.3, 60.0, 400.0), 0.004, 0.25) * 0.5)
    return room(mix(swell(low, 0.35) * 0.4, drum * 1.3, (0.35, drum), (0.7, drum * 1.3)), 0.6, 0.35)


@sound()
def boss_death():
    fall = tone(glide(220.0, 55.0, 1.0, 0.8), 1.0, (1.0, 0.6, 0.35, 0.2))
    return room(mix(fade(fall, 0.02, 1.1) * 0.6, fade(noise(0.8, 60.0, 700.0), 0.01, 0.8),
                    (0.35, bell(69, 0.8) * 0.35), (0.45, bell(74, 0.9) * 0.35)), 0.5)


@sound()
def player_hurt():
    return mix(thump(190.0, 80.0, 0.2) * 1.2, fade(noise(0.1, 350.0, 1600.0), 0.003, 0.09) * 0.6,
               fade(tone(glide(420.0, 250.0, 0.18), 0.18, (1.0, 0.3)), 0.008, 0.2) * 0.4)


@sound()
def player_death():
    notes = [(i * 0.17, fade(tone(note(n), 0.6, (1.0, 0.4, 0.15)), 0.015, 0.7) * 0.5)
             for i, n in enumerate((69, 65, 62, 57))]
    return room(mix(thump(120.0, 40.0, 0.6), *notes), 0.6, 0.35)


@sound()
def shield_hit():
    return room(mix(thump(300.0, 190.0, 0.12) * 0.7, bell(74, 0.3) * 0.4, bell(81, 0.25) * 0.2), 0.2)


@sound()
def revive():
    rise = [(i * 0.08, bell(n, 1.0) * 0.4) for i, n in enumerate((62, 66, 69, 74, 78, 81))]
    return room(mix(swell(swept_noise(0.7, 300.0, 2600.0), 0.55) * 0.7, *rise), 0.6)


# --- Pickups and progress ----------------------------------------------------


@sound(2)
def coin(variant):
    base = (88, 90)[variant]
    return mix(bell(base, 0.16, 0.7) * 0.7, (0.045, bell(base + 5, 0.24, 0.7)))


@sound(2)
def gem_pickup(variant):
    base = (79, 81)[variant]
    return mix(fade(tone(glide(note(base), note(base + 7), 0.13), 0.13, (1.0, 0.15)), 0.01, 0.16),
               (0.05, bell(base + 12, 0.16, 0.4) * 0.3))


@sound()
def level_up():
    notes = [(i * 0.09, bell(n, 0.9) * 0.5) for i, n in enumerate((67, 71, 74, 79))]
    chord = [(0.4, bell(n, 1.2) * 0.35) for n in (71, 74, 83)]
    return room(mix(*notes, *chord), 0.5, 0.3)


@sound()
def upgrade_choose():
    return room(mix(thump(230.0, 150.0, 0.1) * 0.6, (0.02, bell(74, 0.5) * 0.5), (0.1, bell(81, 0.7) * 0.6)), 0.35)


# --- Menus -------------------------------------------------------------------


@sound()
def pause():
    return mix(thump(480.0, 330.0, 0.06) * 0.8, (0.07, thump(330.0, 230.0, 0.08)))


@sound()
def ui_click():
    return mix(thump(620.0, 430.0, 0.05), fade(noise(0.02, 1200.0, 3000.0), 0.002, 0.02) * 0.25)


@sound()
def pack_buy():
    return mix(*[(i * 0.06, bell(n, 0.22, 0.7) * 0.6) for i, n in enumerate((86, 91, 88, 93))])


@sound()
def pack_open():
    rip = noise(0.28, 900.0, 4000.0) * (0.55 + 0.45 * np.sign(np.sin(2.0 * np.pi * 55.0 * time(0.28))))
    return mix(swell(rip, 0.6) * 0.8, (0.22, thump(240.0, 110.0, 0.15) * 0.8),
               (0.22, fade(swept_noise(0.25, 900.0, 3000.0), 0.02, 0.25) * 0.6))


def reveal(notes, spacing, length, shine):
    """The flick of a card turning over, then a chord. Rarer cards get more of it."""
    flick = fade(swept_noise(0.09, 1500.0, 3600.0), 0.012, 0.09) * 0.5
    chord = [(0.12 + i * spacing, bell(n, length) * 0.45) for i, n in enumerate(notes)]
    sparkle = swell(noise(length, 3000.0, 6500.0), 0.3) * shine
    return room(mix(flick, *chord, (0.12, sparkle)), 0.2 + shine * 3.0)


@sound()
def reveal_common():
    return reveal((72,), 0.0, 0.25, 0.0)


@sound()
def reveal_rare():
    return reveal((72, 79), 0.07, 0.5, 0.02)


@sound()
def reveal_super_rare():
    return reveal((72, 76, 79, 84), 0.07, 0.8, 0.05)


@sound()
def reveal_mythic():
    fanfare = reveal((67, 72, 76, 79, 84, 88, 91), 0.075, 1.2, 0.08)
    return mix(fanfare, (0.1, thump(130.0, 65.0, 0.5) * 0.7),
               (0.55, sum(bell(n, 1.3) for n in (72, 79, 88)) * 0.25))


@sound()
def results():
    notes = [(i * 0.16, bell(n, 0.9, 0.7) * 0.5) for i, n in enumerate((64, 69, 72))]
    return room(mix(*notes, (0.32, bell(57, 1.1, 0.7) * 0.4)), 0.5, 0.3)


@sound()
def results_record():
    notes = [(t, bell(n, 0.8) * 0.5) for t, n in ((0.0, 67), (0.12, 72), (0.24, 76), (0.36, 79))]
    chord = [(0.56, bell(n, 1.3) * 0.35) for n in (72, 76, 79, 84)]
    return room(mix(*notes, *chord), 0.5, 0.3)


# --- Output ------------------------------------------------------------------


def loudest(signal, rate):
    """Loudness of the loudest 100 ms, weighted like LUFS (ITU-R BS.1770)."""
    size = len(signal) + rate // 5
    z = np.exp(-2j * np.pi * np.fft.rfftfreq(size, 1.0 / rate) / 48000.0)
    shelf = (1.53512486 - 2.69169619 * z + 1.19839281 * z**2) / (1.0 - 1.69065929 * z + 0.73248077 * z**2)
    low_cut = (1.0 - 2.0 * z + z**2) / (1.0 - 1.99004745 * z + 0.99007225 * z**2)
    weighted = np.fft.irfft(np.fft.rfft(signal, size) * shelf * low_cut, size)
    window = rate // 10
    power = np.convolve(weighted**2, np.ones(window) / window)
    return -0.691 + 10.0 * np.log10(max(np.max(power), 1e-12))


def finish(signal):
    """Trims the silent end, removes clicks at both ends, and sets the loudness."""
    signal = signal - np.mean(signal)
    loud = np.nonzero(np.abs(signal) > np.max(np.abs(signal)) * 0.004)[0]
    signal = signal[loud[0] : loud[-1] + 1]
    start, end = int(0.002 * RATE), int(0.02 * RATE)
    signal[:start] *= np.linspace(0.0, 1.0, start)
    signal[-end:] *= np.linspace(1.0, 0.0, end)
    signal = signal * 10.0 ** ((LOUDNESS - loudest(signal, RATE)) / 20.0)
    return signal * min(1.0, 10.0 ** (PEAK / 20.0) / np.max(np.abs(signal)))


def write(name):
    global rng
    # A seed per sound, so that changing one does not change the others.
    rng = np.random.default_rng(list(name.encode()))
    function, variant = SOUNDS[name]
    signal = finish(function(variant) if function.__code__.co_argcount else function())
    with wave.open(str(FOLDER / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(np.round(signal * 32767.0).astype("<i2").tobytes())


def measure(path):
    with wave.open(str(path), "rb") as file:
        rate = file.getframerate()
        signal = np.frombuffer(file.readframes(file.getnframes()), "<i2") / 32768.0
    level = np.abs(signal)
    peak = np.max(level)
    print(f"{path.stem:20} {len(signal) / rate:6.2f} {path.stat().st_size / 1024:6.0f} "
          f"{20.0 * np.log10(peak):6.1f} {loudest(signal, rate):7.1f} "
          f"{np.argmax(level > peak * 0.1) / rate * 1000.0:6.0f} {np.sum(level >= 0.999):8}")


def main():
    names = [name for name in sys.argv[1:] if name != "--measure"]
    unknown = [name for name in names if name not in SOUNDS]
    if unknown:
        sys.exit(f"Unknown sound: {', '.join(unknown)}")
    if "--measure" not in sys.argv:
        FOLDER.mkdir(parents=True, exist_ok=True)
        for name in names or SOUNDS:
            write(name)
    print(f"{'sound':20} {'sec':>6} {'KB':>6} {'peak':>6} {'LUFS':>7} {'lag ms':>6} {'clipped':>8}")
    for path in sorted(FOLDER.glob("*.wav")):
        if not names or path.stem in names:
            measure(path)


if __name__ == "__main__":
    main()
