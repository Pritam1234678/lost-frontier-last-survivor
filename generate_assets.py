import math
import os
import random
import struct
import wave
from PIL import Image, ImageDraw, ImageFilter

BASE = "/home/antigravity/lost_frontier/assets"
TEX_DIR = os.path.join(BASE, "textures")
AUD_DIR = os.path.join(BASE, "audio")
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(AUD_DIR, exist_ok=True)

random.seed(42)


def clamp(v, lo=0, hi=255):
    return max(lo, min(hi, int(v)))


def periodic_noise(size, freq, seed=0):
    rng = random.Random(seed)
    grid = [[rng.random() for _ in range(freq)] for _ in range(freq)]
    out = [[0.0] * size for _ in range(size)]
    for y in range(size):
        fy = (y / size) * freq
        y0 = int(fy) % freq
        y1 = (y0 + 1) % freq
        ty = fy - int(fy)
        ty = ty * ty * (3 - 2 * ty)
        for x in range(size):
            fx = (x / size) * freq
            x0 = int(fx) % freq
            x1 = (x0 + 1) % freq
            tx = fx - int(fx)
            tx = tx * tx * (3 - 2 * tx)
            a = grid[y0][x0] * (1 - tx) + grid[y0][x1] * tx
            b = grid[y1][x0] * (1 - tx) + grid[y1][x1] * tx
            out[y][x] = a * (1 - ty) + b * ty
    return out


def fbm(size, freqs, seed=0):
    total = [[0.0] * size for _ in range(size)]
    amp = 1.0
    amp_sum = 0.0
    for i, f in enumerate(freqs):
        n = periodic_noise(size, f, seed + i * 97)
        for y in range(size):
            for x in range(size):
                total[y][x] += n[y][x] * amp
        amp_sum += amp
        amp *= 0.5
    for y in range(size):
        for x in range(size):
            total[y][x] /= amp_sum
    return total


def save_tex(name, size, fn):
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            r, g, b = fn(x, y)
            px[x, y] = (clamp(r), clamp(g), clamp(b))
    img.save(os.path.join(TEX_DIR, name), optimize=True)


def generate_textures():
    s = 256
    # Grass
    n1 = fbm(s, [6, 12, 24, 48], seed=1)
    n2 = fbm(s, [16, 32], seed=2)
    save_tex("grass.png", s, lambda x, y: (
        46 + n1[y][x] * 38 + n2[y][x] * 14,
        82 + n1[y][x] * 56 + n2[y][x] * 18,
        34 + n1[y][x] * 24
    ))

    # Dirt / path
    n1 = fbm(s, [5, 10, 20, 40], seed=11)
    save_tex("dirt.png", s, lambda x, y: (
        92 + n1[y][x] * 48,
        68 + n1[y][x] * 36,
        44 + n1[y][x] * 24
    ))

    # Rock / stone
    n1 = fbm(s, [4, 8, 16, 32], seed=21)
    save_tex("rock.png", s, lambda x, y: (
        78 + n1[y][x] * 62,
        80 + n1[y][x] * 60,
        84 + n1[y][x] * 58
    ))

    # Bark / wood
    n1 = fbm(s, [4, 8, 16], seed=31)
    save_tex("bark.png", s, lambda x, y: (
        62 + n1[y][x] * 36 + math.sin(x * 0.45 + n1[y][x] * 6.0) * 14,
        42 + n1[y][x] * 24 + math.sin(x * 0.45 + n1[y][x] * 6.0) * 9,
        28 + n1[y][x] * 16 + math.sin(x * 0.45 + n1[y][x] * 6.0) * 6
    ))

    # Rusty military metal
    n1 = fbm(s, [6, 14, 28], seed=41)
    def metal_fn(x, y):
        seam = -16 if (x % 64 < 2 or y % 64 < 2) else 0
        rust = max(0.0, n1[y][x] - 0.62) * 2.5
        base_r = 78 + n1[y][x] * 34 + seam + rust * 55
        base_g = 86 + n1[y][x] * 34 + seam + rust * 12
        base_b = 76 + n1[y][x] * 30 + seam - rust * 20
        return (base_r, base_g, base_b)
    save_tex("metal.png", s, metal_fn)

    # Concrete / bunker
    n1 = fbm(s, [5, 11, 22, 44], seed=51)
    def conc_fn(x, y):
        line = -12 if (y % 64 < 2 or x % 128 < 2) else 0
        return (
            122 + n1[y][x] * 34 + line,
            124 + n1[y][x] * 32 + line,
            120 + n1[y][x] * 32 + line
        )
    save_tex("concrete.png", s, conc_fn)

    # Lab tile
    n1 = fbm(s, [8, 16, 32], seed=61)
    def lab_fn(x, y):
        grout = (x % 32 < 2 or y % 32 < 2)
        if grout:
            return (36, 48, 56)
        return (
            165 + n1[y][x] * 24,
            182 + n1[y][x] * 24,
            190 + n1[y][x] * 22
        )
    save_tex("lab_tile.png", s, lab_fn)

    # Plaster (village houses)
    n1 = fbm(s, [6, 12, 24], seed=71)
    save_tex("plaster.png", s, lambda x, y: (
        162 + n1[y][x] * 36,
        146 + n1[y][x] * 32,
        122 + n1[y][x] * 28
    ))


def generate_icon():
    size = 512
    img = Image.new("RGBA", (size, size), (14, 24, 30, 255))
    draw = ImageDraw.Draw(img)

    # Dramatic sunset-to-teal sky gradient
    for y in range(size):
        t = y / size
        if t < 0.55:
            k = t / 0.55
            r = int(18 + k * 215)
            g = int(32 + k * 90)
            b = int(52 + k * 15)
        else:
            k = (t - 0.55) / 0.45
            r = int(233 - k * 210)
            g = int(122 - k * 98)
            b = int(67 - k * 42)
        draw.line([(0, y), (size, y)], fill=(r, g, b, 255))

    # Glowing sun disc
    draw.ellipse([176, 118, 336, 278], fill=(255, 224, 150, 245))
    draw.ellipse([196, 138, 316, 258], fill=(255, 244, 200, 255))

    # Distant mountain silhouette
    mtn1 = [(0, 310), (75, 235), (150, 270), (245, 205), (340, 265), (425, 220), (512, 290), (512, 512), (0, 512)]
    draw.polygon(mtn1, fill=(28, 42, 46, 255))

    # Foreground pine forest ridge
    ridge = [(0, 355), (90, 332), (200, 345), (310, 326), (430, 342), (512, 335), (512, 512), (0, 512)]
    draw.polygon(ridge, fill=(11, 20, 22, 255))
    for tx in range(18, 510, 34):
        th = random.Random(tx).randint(36, 74)
        base_y = 352
        draw.polygon([(tx, base_y - th), (tx - 16, base_y), (tx + 16, base_y)], fill=(10, 18, 20, 255))
        draw.polygon([(tx, base_y - th - 14), (tx - 11, base_y - th // 2), (tx + 11, base_y - th // 2)], fill=(10, 18, 20, 255))

    # Border ring & subtle compass ticks
    draw.rounded_rectangle([14, 14, size - 14, size - 14], radius=76, outline=(245, 194, 108, 210), width=8)

    # Stylized crashing helicopter silhouette
    draw.polygon([(260, 185), (332, 175), (355, 192), (342, 208), (275, 205)], fill=(16, 22, 26, 255))
    draw.line([(260, 192), (208, 170)], fill=(16, 22, 26, 255), width=7)
    draw.line([(206, 160), (212, 182)], fill=(16, 22, 26, 255), width=4)
    draw.line([(272, 178), (376, 162)], fill=(16, 22, 26, 255), width=5)

    # Title banner on bottom
    draw.rectangle([0, 392, size, 472], fill=(8, 14, 18, 210))
    draw.line([(48, 392), (size - 48, 392)], fill=(235, 168, 72, 255), width=3)
    draw.text((256, 422), "LOST FRONTIER", fill=(255, 232, 185, 255), anchor="mm", font_size=46)
    draw.text((256, 456), "THE LAST SURVIVOR", fill=(215, 168, 92, 240), anchor="mm", font_size=18)

    img.save(os.path.join(BASE, "icon.png"), optimize=True)


def write_wav(name, samples, sr=16000):
    path = os.path.join(AUD_DIR, name)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(v * 32767)))
        wf.writeframes(bytes(frames))


def generate_audio():
    sr = 16000
    rng = random.Random(101)

    # UI click
    n = int(sr * 0.06)
    write_wav("ui_click.wav", [
        math.sin(2 * math.pi * (880 - 400 * i / n) * i / sr) * math.exp(-i / (sr * 0.015)) * 0.35
        for i in range(n)
    ], sr)

    # Footstep
    n = int(sr * 0.14)
    write_wav("footstep.wav", [
        (rng.uniform(-1, 1) * 0.55 + math.sin(2 * math.pi * 110 * i / sr) * 0.35) * math.exp(-i / (sr * 0.032)) * 0.55
        for i in range(n)
    ], sr)

    # Melee swing/slash
    n = int(sr * 0.22)
    write_wav("melee_swing.wav", [
        (rng.uniform(-1, 1) * 0.7 * math.sin(math.pi * i / n) +
         math.sin(2 * math.pi * (240 - 150 * i / n) * i / sr) * 0.3) * 0.55
        for i in range(n)
    ], sr)

    # Melee hit
    n = int(sr * 0.18)
    write_wav("hit.wav", [
        (math.sin(2 * math.pi * (170 - 110 * i / n) * i / sr) * 0.7 + rng.uniform(-1, 1) * 0.45)
        * math.exp(-i / (sr * 0.04)) * 0.7
        for i in range(n)
    ], sr)

    # Bow shoot
    n = int(sr * 0.26)
    write_wav("bow_shoot.wav", [
        (math.sin(2 * math.pi * (320 + 90 * math.exp(-i / (sr * 0.04))) * i / sr) * 0.45 +
         rng.uniform(-1, 1) * 0.35 * math.exp(-i / (sr * 0.03))) * math.exp(-i / (sr * 0.08)) * 0.7
        for i in range(n)
    ], sr)

    # Pistol gunshot
    n = int(sr * 0.24)
    write_wav("pistol_shot.wav", [
        (rng.uniform(-1, 1) * 0.9 * math.exp(-i / (sr * 0.038)) +
         math.sin(2 * math.pi * (190 - 130 * i / n) * i / sr) * 0.55 * math.exp(-i / (sr * 0.05))) * 0.75
        for i in range(n)
    ], sr)

    # Rifle gunshot
    n = int(sr * 0.28)
    write_wav("rifle_shot.wav", [
        (rng.uniform(-1, 1) * 1.0 * math.exp(-i / (sr * 0.048)) +
         math.sin(2 * math.pi * (140 - 95 * i / n) * i / sr) * 0.7 * math.exp(-i / (sr * 0.06))) * 0.85
        for i in range(n)
    ], sr)

    # Reload click-clack
    n = int(sr * 0.32)
    def reload_s(i):
        t = i / sr
        p1 = math.exp(-((t - 0.04) ** 2) / 0.0002) * math.sin(2 * math.pi * 620 * t)
        p2 = math.exp(-((t - 0.20) ** 2) / 0.00025) * math.sin(2 * math.pi * 480 * t)
        return (p1 + p2) * 0.55
    write_wav("reload.wav", [reload_s(i) for i in range(n)], sr)

    # Pickup chime
    n = int(sr * 0.26)
    def pickup_s(i):
        t = i / sr
        f = 587.3 if t < 0.09 else 880.0
        return math.sin(2 * math.pi * f * t) * math.exp(-((t % 0.09) if t < 0.09 else (t - 0.09)) / 0.08) * 0.45
    write_wav("pickup.wav", [pickup_s(i) for i in range(n)], sr)

    # Craft chime
    n = int(sr * 0.42)
    def craft_s(i):
        t = i / sr
        f = 440.0 if t < 0.12 else (554.37 if t < 0.24 else 659.25)
        return (math.sin(2 * math.pi * f * t) * 0.6 + math.sin(4 * math.pi * f * t) * 0.2) * math.exp(-(t - 0.12 if t >= 0.12 else 0) / 0.25) * 0.42
    write_wav("craft.wav", [craft_s(i) for i in range(n)], sr)

    # Quest complete fanfare
    n = int(sr * 0.9)
    notes = [(0.0, 392.0), (0.16, 493.88), (0.32, 587.33), (0.50, 783.99)]
    out = [0.0] * n
    for start, freq in notes:
        s0 = int(start * sr)
        for i in range(s0, n):
            dt = (i - s0) / sr
            out[i] += (math.sin(2 * math.pi * freq * dt) * 0.6 + math.sin(2 * math.pi * freq * 1.5 * dt) * 0.15) * math.exp(-dt / 0.26) * 0.35
    write_wav("quest_complete.wav", out, sr)

    # Enemy growl
    n = int(sr * 0.55)
    write_wav("enemy_growl.wav", [
        (math.sin(2 * math.pi * (92 + 22 * math.sin(2 * math.pi * 11 * i / sr)) * i / sr) * 0.55 +
         rng.uniform(-1, 1) * 0.32) * math.sin(math.pi * i / n) * 0.6
        for i in range(n)
    ], sr)

    # Boss roar
    n = int(sr * 1.1)
    write_wav("boss_roar.wav", [
        (math.sin(2 * math.pi * (68 + 18 * math.sin(2 * math.pi * 7 * i / sr)) * i / sr) * 0.65 +
         math.sin(2 * math.pi * 136 * i / sr) * 0.25 +
         rng.uniform(-1, 1) * 0.4) * math.sin(math.pi * i / n) * 0.75
        for i in range(n)
    ], sr)

    # Player hurt
    n = int(sr * 0.25)
    write_wav("player_hurt.wav", [
        (math.sin(2 * math.pi * (160 - 80 * i / n) * i / sr) * 0.6 + rng.uniform(-1, 1) * 0.35)
        * math.exp(-i / (sr * 0.06)) * 0.65
        for i in range(n)
    ], sr)

    # Ambient forest wind loop (4 seconds seamless)
    n = int(sr * 4.0)
    lp = 0.0
    wind = []
    for i in range(n):
        t = i / sr
        raw = rng.uniform(-1, 1)
        lp = lp * 0.965 + raw * 0.035
        swell = 0.6 + 0.4 * math.sin(2 * math.pi * t / 4.0)
        # Subtle distant bird chirp
        chirp = 0.0
        if 1.1 < t < 1.28:
            ct = t - 1.1
            chirp = math.sin(2 * math.pi * (2400 + 800 * math.sin(ct * 45)) * ct) * math.sin(math.pi * ct / 0.18) * 0.08
        wind.append(lp * swell * 1.9 + chirp)
    write_wav("ambient_forest.wav", wind, sr)

    # Atmospheric survival music loop (8 seconds seamless, dark ambient minor chords)
    n = int(sr * 8.0)
    chords = [
        (110.0, 130.81, 164.81),   # Am
        (87.31, 130.81, 174.61),   # F
        (98.0, 123.47, 146.83),    # G
        (82.41, 123.47, 164.81),   # Em
    ]
    music = []
    for i in range(n):
        t = i / sr
        ci = int(t // 2.0) % 4
        lt = t % 2.0
        env = math.sin(math.pi * lt / 2.0) ** 0.5
        c = chords[ci]
        v = (math.sin(2 * math.pi * c[0] * t) * 0.28 +
             math.sin(2 * math.pi * c[1] * t) * 0.18 +
             math.sin(2 * math.pi * c[2] * t) * 0.16 +
             math.sin(2 * math.pi * (c[0] * 0.5) * t) * 0.22) * env * 0.45
        # Soft pulse
        v += math.sin(2 * math.pi * c[2] * 2.0 * t) * math.exp(-((t % 1.0) / 0.22)) * 0.06
        music.append(v)
    write_wav("music_survival.wav", music, sr)


if __name__ == "__main__":
    generate_textures()
    generate_icon()
    generate_audio()
    print("Generated all textures, icon, and audio successfully.")
