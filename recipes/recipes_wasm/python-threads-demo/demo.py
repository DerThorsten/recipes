# Python threads with numpy and regex (both are side modules, loaded with dlopen).
import concurrent.futures
import threading
import time

N_THREADS = 4

# --- 1. extension modules imported before any thread exists ------------------
import numpy as np

print("numpy", np.__version__)

# --- 2. extension module imported for the first time inside a thread ---------
box = {}


def import_regex():
    import regex

    box["words"] = regex.findall(r"\p{Lu}\w+", "Hello wörld Äpfel und Birnen")


t = threading.Thread(target=import_regex)
t.start()
t.join()
assert box["words"] == ["Hello", "Äpfel", "Birnen"], box
import regex

print("regex", regex.__version__, "(first imported in a thread)")

# --- 3. extension modules imported while another thread runs numpy code ------
stop = threading.Event()
spins = [0]


def spin():
    a = np.arange(100_000, dtype=np.float64)
    while not stop.is_set():
        np.sqrt(a).sum()
        spins[0] += 1


t = threading.Thread(target=spin)
t.start()
import numpy.fft
import numpy.random

assert abs(numpy.fft.fft(np.ones(8))[0] - 8) < 1e-12
stop.set()
t.join()
print(f"imported numpy.fft / numpy.random while a thread ran numpy code ({spins[0]} iterations)")


# --- 4. the same work sequentially and in threads ----------------------------
def compare(name, work, args, repeat=3):
    with concurrent.futures.ThreadPoolExecutor(N_THREADS) as ex:
        # warm up before timing anything: starts the threads, and the browser
        # has compiled the hot code by then (otherwise whatever runs second wins)
        expected = list(ex.map(work, args))
        t_seq = t_par = float("inf")
        for _ in range(repeat):  # best of `repeat`, alternating
            t0 = time.perf_counter()
            got_seq = [work(arg) for arg in args]
            t_seq = min(t_seq, time.perf_counter() - t0)
            t0 = time.perf_counter()
            got_par = list(ex.map(work, args))
            t_par = min(t_par, time.perf_counter() - t0)
            assert got_seq == expected and got_par == expected, name
    print(f"{name}: sequential {t_seq:.2f}s, {N_THREADS} threads {t_par:.2f}s, speed-up {t_seq / t_par:.2f}x")


def numpy_work(seed):
    a = np.random.default_rng(seed).random(1_000_000)
    a.sort()
    return float(np.sqrt(a).sum())


compare("numpy (random, sort, sqrt, sum)", numpy_work, list(range(8)))

# a lock protected counter, so that the threads really interleave
counter = 0
lock = threading.Lock()


def count():
    global counter
    for _ in range(50_000):
        with lock:
            counter += 1


threads = [threading.Thread(target=count) for _ in range(N_THREADS)]
for t in threads:
    t.start()
for t in threads:
    t.join()
assert counter == N_THREADS * 50_000, counter
print("python threads demo: ok")
