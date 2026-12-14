"""Korean TTS with the mimic3 KSS VITS model via onnxruntime; espeak-ng does the phonemes."""
import subprocess
import sys
import wave

import numpy as np
import onnxruntime as ort

model_dir, text, out = sys.argv[1], sys.argv[2], sys.argv[3]
length_scale = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
tok = {}
for line in open(f"{model_dir}/tokens.txt", encoding="utf-8"):
    parts = line.rstrip("\n").rsplit(" ", 1)
    if len(parts) == 2 and parts[0]:
        tok[parts[0]] = int(parts[1])

def phonemes(chunk):
    ipa = subprocess.run(["espeak-ng", "-v", "ko", "-q", "--ipa"], input=chunk,
                         capture_output=True, text=True, check=True).stdout
    return ipa.split()

seq = ["^"]
pieces = [p.strip() for p in text.replace("!", ".").replace("?", ".").split(",")]
for pi, piece in enumerate(p for p in pieces if p):
    sentences = [s.strip() for s in piece.split(".") if s.strip()]
    for si, sent in enumerate(sentences):
        for wi, word in enumerate(phonemes(sent)):
            if wi: seq.append("#")
            seq += [c for c in word if c in tok]
        seq.append("." if (si < len(sentences) - 1 or piece == pieces[-1]) else ",")
    if pi < len(pieces) - 1 and seq[-1] != ",":
        seq[-1] = "," if seq[-1] == "." and "." not in piece else seq[-1]
seq.append("$")
ids = [tok["_"]]
for t in seq:
    ids += [tok[t], tok["_"]]
sess = ort.InferenceSession(f"{model_dir}/ko_KO-kss_low.onnx")
names = [i.name for i in sess.get_inputs()]
feeds = {names[0]: np.array([ids], np.int64), names[1]: np.array([len(ids)], np.int64)}
if len(names) > 2:
    feeds[names[2]] = np.array([0.667, length_scale, 0.8], np.float32)
audio = sess.run(None, feeds)[0].squeeze()
audio = audio / max(1e-6, np.abs(audio).max()) * 0.9
with wave.open(out, "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(22050)
    w.writeframes((audio * 32767).astype(np.int16).tobytes())
print(" ".join(seq)); print(names, len(audio) / 22050)
