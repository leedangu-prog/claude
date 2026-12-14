"""Transcribe wav files with the sherpa-onnx Korean zipformer (to check TTS output)."""
import sys
import wave
import numpy as np
import sherpa_onnx

d = sys.argv[1]
rec = sherpa_onnx.OfflineRecognizer.from_transducer(
    encoder=f"{d}/encoder-epoch-99-avg-1.int8.onnx", decoder=f"{d}/decoder-epoch-99-avg-1.int8.onnx",
    joiner=f"{d}/joiner-epoch-99-avg-1.int8.onnx", tokens=f"{d}/tokens.txt", num_threads=4)
for path in sys.argv[2:]:
    with wave.open(path) as w:
        sr = w.getframerate(); x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768
        if w.getnchannels() > 1: x = x.reshape(-1, w.getnchannels()).mean(1)
    s = rec.create_stream(); s.accept_waveform(sr, x); rec.decode_stream(s)
    print(path, "->", s.result.text)
