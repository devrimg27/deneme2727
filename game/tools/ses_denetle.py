"""Üretilen kayıtları dinler: Whisper'ın duyduğu yazıyla söz karşılaştırılır, uyanlar kırpılıp ses düzeyi eşitlenerek oyuna konur.
Uymayan silinir ve .kotu sayacı artar; seslendir.py yeniden çalışınca başka tohumla dener.
Kullanım: python ses_denetle.py <whisper klasörü> <liste.json> <ham klasör> <audio/ses klasörü>"""
import json, os, re, subprocess, sys, difflib
import numpy as np, soundfile as sf
from faster_whisper import WhisperModel

W, LISTE, RAW, OUT = sys.argv[1:5]
RATE = 24000

def norm(s):
    s = s.replace("İ", "i").replace("I", "ı").lower()
    s = s.replace("â", "a").replace("î", "i").replace("û", "u")
    return re.sub(r"[^a-zçğıöşü]", "", s)

def load(f):
    x, sr = sf.read(f, dtype="float32")
    return x if x.ndim == 1 else x.mean(1), sr

def trim(x, sr):
    k = int(sr * 0.01)
    e = np.sqrt(np.convolve(x * x, np.ones(k) / k, "same"))
    on = np.where(e > max(0.004, e.max() * 0.03))[0]
    if len(on) == 0:
        return x[:0]
    a, b = max(0, on[0] - int(.04 * sr)), min(len(x), on[-1] + int(.12 * sr))
    x = x[a:b].copy()
    f = int(.015 * sr); g = int(.05 * sr)
    x[:f] *= np.linspace(0, 1, f); x[-g:] *= np.linspace(1, 0, g)
    return x

def save(x, sr, f):
    os.makedirs(os.path.dirname(f), exist_ok=True)
    act = np.abs(x) > 0.01
    x = x * (0.11 / max(1e-4, np.sqrt((x[act] ** 2).mean())))
    x = np.tanh(x * 0.9) / 0.9 if np.abs(x).max() > 0.95 else x
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(sr), "-i", "-", "-ar", str(RATE), "-c:a", "libvorbis", "-q:a", "2", f], input=np.clip(x, -.98, .98).astype(np.float32).tobytes(), check=True)

def main():
    m = WhisperModel(W, device="cpu", compute_type="int8", cpu_threads=4)
    todo = []
    for q in json.load(open(LISTE)):
        f = "%s/%s_%s.wav" % (RAW, q["voice"], q["key"]); o = "%s/%s/%s.ogg" % (OUT, q["voice"], q["key"])
        if os.path.exists(f) and not os.path.exists(o):
            todo.append((q, f, o))
    good = bad = 0
    for q, f, o in todo:
        x, sr = load(f)
        x = trim(x, sr)
        n = norm(q["text"])
        secs = len(x) / sr
        sim = 0.0; heard = ""
        if 0.25 < secs < 1.2 + len(n) * 0.16: # fazla uzunsa takılmış demektir
            y = np.interp(np.arange(0, len(x), sr / 16000.0), np.arange(len(x)), x).astype(np.float32)
            y = np.concatenate([np.zeros(4000, np.float32), y, np.zeros(8000, np.float32)])
            seg, _ = m.transcribe(y, language="tr", beam_size=2, condition_on_previous_text=False, without_timestamps=True, temperature=0.0)
            heard = " ".join(s.text for s in seg)
            sim = difflib.SequenceMatcher(None, n, norm(heard), autojunk=False).ratio()
        p = f + ".kotu"
        tries = int(open(p).read()) if os.path.exists(p) else 0
        if sim >= (0.84 if len(n) > 14 else 0.74):
            save(x, sr, o); good += 1
        else:
            bad += 1
            open(p, "w").write(str(tries + 1)); os.remove(f)
            print("- %s %.2f %.1fsn | %s | %s" % (q["voice"], sim, secs, q["text"], heard.strip()), flush=True)
    print("@iyi %d kötü %d" % (good, bad), flush=True)

if __name__ == "__main__":
    main()
