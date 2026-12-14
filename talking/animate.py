"""Make the drawn character 'talk': mouth follows the speech volume, eyes blink, body sways.

Usage: python3 animate.py drawing.jpg speech.wav frames_dir
Writes 1080x1920 PNG frames at 30 fps and prints the frame count.
"""
import math
import sys
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FPS = 30
W, H = 1080, 1920
LEAD_IN, TAIL = 1.0, 2.0                 # seconds of idle before / after speech
TEXT = "영주야, 안녕!\n난 니가 그린 캐릭터야"
FONT = "/usr/share/fonts/truetype/nanum/NanumSquareRoundB.ttf"

# Feature positions in the 1500x2000 source drawing
MOUTH_X0, MOUTH_X1, MOUTH_Y = 640, 845, 1259     # lip seam
LOWER_LIP_H = 60
EYES = [(600, 905, 78, 42), (950, 915, 80, 42)]  # cx, cy, rx, ry
SKIN_SAMPLE = [(600, 1000), (950, 1010)]


def speech_envelope(path, total_frames, lead_frames):
    with wave.open(path) as w:
        sr = w.getframerate()
        data = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float)
    hop = sr // FPS
    rms = np.array([np.sqrt(np.mean(data[i:i + hop] ** 2)) for i in range(0, len(data) - hop, hop)])
    rms = rms / (np.percentile(rms, 95) + 1e-9)
    rms = np.clip((rms - 0.12) / 0.88, 0, 1)
    smooth = np.convolve(rms, [0.25, 0.5, 0.25], mode="same")
    env = np.zeros(total_frames)
    env[lead_frames:lead_frames + len(smooth)] = smooth[: total_frames - lead_frames]
    return env, len(smooth)


def feather_mask(size, box, blur):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).ellipse(box, fill=255)
    return m.filter(ImageFilter.GaussianBlur(blur))


def open_mouth(img, amount):
    if amount < 0.03:
        return img
    out = img.copy()
    drop = int(6 + 26 * amount)
    lower = img.crop((MOUTH_X0 - 10, MOUTH_Y, MOUTH_X1 + 10, MOUTH_Y + LOWER_LIP_H))
    out.paste(lower, (MOUTH_X0 - 10, MOUTH_Y + drop))
    cx = (MOUTH_X0 + MOUTH_X1) // 2
    half_w = int((MOUTH_X1 - MOUTH_X0) / 2 * (0.6 + 0.22 * amount))
    box = (cx - half_w, MOUTH_Y - 4, cx + half_w, MOUTH_Y + drop + 10)
    cavity = Image.new("RGB", img.size, (70, 18, 28))
    ImageDraw.Draw(cavity).ellipse((cx - half_w // 2, MOUTH_Y + drop - 6, cx + half_w // 2, MOUTH_Y + drop + 12), fill=(130, 45, 55))  # tongue
    out.paste(cavity, (0, 0), feather_mask(img.size, box, 3))
    return out


def blink(img, closed):
    if closed <= 0:
        return img
    out = img.copy()
    d = ImageDraw.Draw(out)
    for (cx, cy, rx, ry), (sx, sy) in zip(EYES, SKIN_SAMPLE):
        skin = img.getpixel((sx, sy))
        lid = Image.new("RGB", img.size, skin)
        bottom = cy - ry + int(2 * ry * closed)
        m = Image.new("L", img.size, 0)
        ImageDraw.Draw(m).ellipse((cx - rx, cy - ry - 8, cx + rx, cy + ry + 4), fill=255)
        ImageDraw.Draw(m).rectangle((0, bottom, img.size[0], img.size[1]), fill=0)
        out.paste(lid, (0, 0), m.filter(ImageFilter.GaussianBlur(2)))
        if closed > 0.6:  # closed-eye lash line with a few lashes
            d.arc((cx - rx, bottom - 2 * ry, cx + rx, bottom), 15, 165, fill=(25, 15, 15), width=7)
            for k in range(-3, 4):
                x = cx + k * rx // 4
                d.line((x, bottom - 4, x + k * 3, bottom + 14), fill=(25, 15, 15), width=3)
    return out


def blink_amount(t):
    phase = (t + 0.3) % 2.8
    return max(0.0, 1 - abs(phase - 0.1) / 0.1) if phase < 0.2 else 0.0


def background():
    bg = Image.new("RGB", (W, H), (255, 220, 233))
    d = ImageDraw.Draw(bg)
    rng = np.random.default_rng(5)
    for _ in range(60):
        x, y, r = rng.integers(0, W), rng.integers(0, H), int(rng.integers(4, 12))
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255))
    return bg.filter(ImageFilter.GaussianBlur(1.5))


def bubble(progress):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if progress <= 0:
        return layer
    d = ImageDraw.Draw(layer)
    box = (60, 1560, W - 60, 1860)
    d.rounded_rectangle(box, radius=60, fill=(255, 255, 255, 240), outline=(255, 79, 139, 255), width=8)
    d.polygon([(W // 2 - 40, 1564), (W // 2 + 40, 1564), (W // 2, 1500)], fill=(255, 79, 139, 255))
    d.polygon([(W // 2 - 26, 1572), (W // 2 + 26, 1572), (W // 2, 1522)], fill=(255, 255, 255, 240))
    shown = TEXT[: max(1, int(len(TEXT) * min(1.0, progress)))]
    font = ImageFont.truetype(FONT, 76)
    d.multiline_text((W // 2, (box[1] + box[3]) // 2), shown, font=font, fill=(90, 50, 200),
                     anchor="mm", align="center", spacing=18)
    return layer


def main():
    drawing_path, speech_path, out_dir = sys.argv[1:4]
    out = Path(out_dir)
    out.mkdir(exist_ok=True)
    base = Image.open(drawing_path).convert("RGB")
    lead = int(LEAD_IN * FPS)
    with wave.open(speech_path) as w:
        speech_frames = int(w.getnframes() / w.getframerate() * FPS)
    total = lead + speech_frames + int(TAIL * FPS)
    env, _ = speech_envelope(speech_path, total, lead)
    bg = background()
    scale = 1080 / base.width * 0.98
    for i in range(total):
        t = i / FPS
        frame = blink(open_mouth(base, float(env[i])), blink_amount(t))
        sway = 0.8 * math.sin(2 * math.pi * t / 2.4)
        breathe = 1 + 0.008 * math.sin(2 * math.pi * t / 1.6) + 0.02 * float(env[i])
        s = scale * breathe
        fw, fh = int(base.width * s), int(base.height * s)
        char = frame.resize((fw, fh), Image.LANCZOS).rotate(sway, resample=Image.BICUBIC, expand=False, fillcolor=(255, 220, 233))
        canvas = bg.copy()
        canvas.paste(char, ((W - fw) // 2, 70 + (1440 - fh) // 2))
        progress = (i - lead) / max(1, speech_frames * 0.8)
        canvas = Image.alpha_composite(canvas.convert("RGBA"), bubble(progress)).convert("RGB")
        canvas.save(out / f"f{i:04d}.png")
    print(total)


if __name__ == "__main__":
    main()
