"""Oyundaki sözleri seslendirir (VoxCPM2, Apache-2.0; sesler tariften üretildi, gerçek bir kişiye ait değildir).
Kullanım: python seslendir.py <model klasörü> <liste.json> <örnek sesler klasörü> <ham çıktı klasörü> [adım]
liste.json: tools/ses_listesi.gd yazar. Örnek ses: <ses>.wav + <ses>.txt (içinde söylediği).
Kesilirse kaldığı yerden sürer. Ardından tools/ses_denetle.py sözleri dinleyip doğru olanları oyuna koyar."""
import json, os, sys, time
import numpy as np, torch, soundfile as sf

def main():
    model, liste, ref, out = sys.argv[1:5]
    step = int(sys.argv[5]) if len(sys.argv) > 5 else 10
    torch.set_num_threads(4)
    from voxcpm import VoxCPM
    m = VoxCPM.from_pretrained(model, load_denoiser=False, optimize=False, local_files_only=True)
    sr = m.tts_model.sample_rate
    # Kısa sözler için 8192'lik dikkat hafızası boşuna taranır (sürenin %60'ı); 640 yeter.
    for lm in (m.tts_model.base_lm, m.tts_model.residual_lm):
        k = lm.kv_cache.kv_cache
        lm.setup_cache(1, 640, k.device, k.dtype)
    cache = {}
    left = json.load(open(liste))
    t0 = time.time(); done = 0.0
    for n, q in enumerate(left):
        v, k, s = q["voice"], q["key"], q["text"]
        # .kotu: denetimin beğenmediği; her seferinde başka tohumla yeniden denenir
        f = "%s/%s_%s.wav" % (out, v, k)
        bad = f + ".kotu"
        tries = int(open(bad).read()) if os.path.exists(bad) else 0
        if os.path.exists(f):
            continue
        if v not in cache:
            cache[v] = m.tts_model.build_prompt_cache(prompt_text=open("%s/%s.txt" % (ref, v)).read().strip(), prompt_wav_path="%s/%s.wav" % (ref, v), reference_wav_path="%s/%s.wav" % (ref, v))
        torch.manual_seed(7 + tries * 31 + len(s))
        g = m.tts_model._generate_with_prompt_cache(target_text=s, prompt_cache=cache[v], min_len=2, max_len=int(24 + len(s) * 0.9), inference_timesteps=step, cfg_value=2.0, retry_badcase=False, streaming=False)
        w = next(g)[0].squeeze(0).float().cpu().numpy()
        sf.write(f + ".tmp", w, sr, format="WAV"); os.replace(f + ".tmp", f)
        done += len(w) / sr
        print("@%d/%d %s %s %.1f sn, hız %.1f" % (n + 1, len(left), v, k, len(w) / sr, (time.time() - t0) / done), flush=True)
    print("@bitti", flush=True)

main()
