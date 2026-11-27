"""Bake-off: python bench.py <model> [<model> ...]   (models must already be pulled in Ollama)"""
import pathlib
import sys
import time

from corrector import correct

sys.stdout.reconfigure(encoding="utf-8")  # model output may contain curly quotes

cases = []
for line in pathlib.Path(__file__).with_name("cases.txt").read_text(encoding="utf-8").splitlines():
    if line.strip() and not line.startswith("#"):
        src, _, want = line.partition(" => ")
        cases.append((src, want or src))

for model in sys.argv[1:]:
    try:
        correct("grammar", "warm up the model", model)  # load time must not count as latency
    except Exception as e:
        print(f"\n=== {model}: FAILED to run ({e})")
        continue
    ok, times, misses = 0, [], []
    for src, want in cases:
        t = time.time()
        try:
            got = correct("grammar", src, model)
        except Exception as e:
            got = f"ERROR {e}"
        times.append(time.time() - t)
        if got.replace("’", "'") == want:  # curly vs straight apostrophe is not an error
            ok += 1
        else:
            misses.append((src, want, got))
    print(f"\n=== {model}: {ok}/{len(cases)} exact, avg {sum(times) / len(times):.1f}s, max {max(times):.1f}s")
    for src, want, got in misses:
        print(f"  in  : {src}\n  want: {want}\n  got : {got}")
