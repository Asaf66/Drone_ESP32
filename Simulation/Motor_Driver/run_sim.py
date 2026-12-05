"""Run motor_driver.cir in KiCad's ngspice (shared DLL) and plot the results."""
import ctypes, os, sys, numpy as np
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

KICAD_BIN = r"C:\Program Files\KiCad\10.0\bin"
HERE = os.path.dirname(os.path.abspath(__file__))
os.add_dll_directory(KICAD_BIN)
ng = ctypes.CDLL(os.path.join(KICAD_BIN, "ngspice.dll"))

PRINT = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_void_p)
STAT = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_void_p)
EXIT = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_int, ctypes.c_bool, ctypes.c_bool, ctypes.c_int, ctypes.c_void_p)
log = []
@PRINT
def _p(s, i, u): log.append(s.decode(errors="ignore")); return 0
@STAT
def _s(s, i, u): return 0
@EXIT
def _e(a, b, c, i, u): return 0
ng.ngSpice_Init(_p, _s, _e, None, None, None, None)

def run(params, out):
    lines = open(os.path.join(HERE, "motor_driver.cir")).read().splitlines()
    lines = [l for l in lines if l.strip().lower() != ".end"]
    params = dict(params)
    diode = params.pop("diode", None)
    if diode:
        lines = [l.replace("D1N4148W", diode) if l.startswith("D2 ") else l for l in lines]
    for k, v in params.items():
        lines.append(f".param {k}={v}")
    lines += [".tran 20n 1.2m 0.9m", ".end"]
    arr = (ctypes.c_char_p * (len(lines) + 1))(*[l.encode() for l in lines], None)
    ng.ngSpice_Circ(arr)
    ng.ngSpice_Command(b"run")
    os.chdir(HERE)
    f = out  # relative: ngspice splits paths that contain spaces
    ng.ngSpice_Command(("wrdata " + f + " v(pwm) v(x1.gate) v(x1.drain) v(batt) "
                        "i(v.x1.vemf) v(x1.dk) i(vbat)").encode())
    ng.ngSpice_Command(b"remcirc")
    if not os.path.exists(f):
        print("\n".join(log[-25:])); sys.exit(1)
    d = np.loadtxt(f)
    t = d[:, 0]
    cols = d[:, 1::2]
    if os.environ.get("SIMDBG"):
        print("shape", d.shape, "max per col", np.round(d.max(axis=0), 4), "min", np.round(d.min(axis=0), 4))
    return dict(t=t, pwm=cols[:, 0], gate=cols[:, 1], drain=cols[:, 2], batt=cols[:, 3],
                imot=cols[:, 4], idio=(cols[:, 5] - cols[:, 3]) / 1e-3, ibat=-cols[:, 6])

base = run({"cbulk": "1p"}, "sim_c8_only")
bulk = run({"cbulk": "100u"}, "sim_with_c17")
bulk_batt = np.interp(base["t"], bulk["t"], bulk["batt"])
schot = run({"cbulk": "1p", "diode": "DSCHOTTKY"}, "sim_schottky")

def stats(r, name):
    m = r["t"] >= r["t"][0]
    print(f"--- {name}")
    print(f"motor current avg {r['imot'].mean():.3f} A, pk {r['imot'].max():.3f} A, min {r['imot'].min():.3f} A")
    print(f"flyback diode avg {r['idio'].mean():.3f} A, pk {r['idio'].max():.3f} A")
    print(f"drain V max {r['drain'].max():.2f} V, min {r['drain'].min():.3f} V")
    print(f"+BATT ripple {1000*(r['batt'].max()-r['batt'].min()):.0f} mV p-p (min {r['batt'].min():.3f} V)")
    print(f"battery current avg {r['ibat'].mean():.2f} A, pk {r['ibat'].max():.2f} A")
stats(base, "C8 10u only (as built)")
stats(bulk, "with C17 100u fitted")
stats(schot, "Schottky flyback instead of 1N4148W")
for f in ("sim_c8_only", "sim_with_c17", "sim_schottky"):
    os.remove(f)

# ---- figure 1: one channel, as built
plt.rcParams.update({"font.size": 10, "axes.grid": True, "grid.alpha": 0.3})
t0 = base["t"][0]
us = (base["t"] - t0) * 1e6
win = us <= 4 * 66.67
fig, ax = plt.subplots(4, 1, figsize=(10, 9), sharex=True)
ax[0].plot(us[win], base["pwm"][win], color="#888", lw=1, label="ESP32 GPIO (PWM)")
ax[0].plot(us[win], base["gate"][win], color="#1f77b4", lw=1.5, label="MOSFET gate")
ax[0].set_ylabel("V"); ax[0].legend(loc="upper right"); ax[0].set_title("PWM 15 kHz, 60% duty")
ax[1].plot(us[win], base["drain"][win], color="#d62728", lw=1.2)
ax[1].set_ylabel("V"); ax[1].set_title("MOSFET drain (motor −) – clamped by flyback diode")
ax[2].plot(us[win], base["imot"][win], color="#2ca02c", lw=1.5, label="motor current")
ax[2].plot(us[win], base["idio"][win], color="#ff7f0e", lw=1.2, label="flyback diode current")
ax[2].set_ylabel("A"); ax[2].legend(loc="upper right"); ax[2].set_title("Motor and diode current")
ax[3].plot(us[win], base["batt"][win], color="#9467bd", lw=1.2, label="C8 10 µF only (as built)")
ax[3].plot(us[win], bulk_batt[win], color="#17becf", lw=1.2, label="+ C17 100 µF fitted")
ax[3].set_ylabel("V"); ax[3].legend(loc="lower right"); ax[3].set_title("+BATT rail, 4 motors switching together")
ax[3].set_xlabel("time (µs)")
fig.suptitle("Drone_ESP32 Rev2 – motor driver simulation (ngspice / KiCad)", fontsize=13, weight="bold")
fig.tight_layout()
fig.savefig(os.path.join(HERE, "motor_driver_sim.png"), dpi=160)

# ---- figure 2: flyback diode comparison
fig2, bx = plt.subplots(2, 1, figsize=(10, 6), sharex=True)
sd = np.interp(base["t"], schot["t"], schot["drain"]); si = np.interp(base["t"], schot["t"], schot["idio"])
bx[0].plot(us[win], base["drain"][win], color="#d62728", lw=1.3, label=f"1N4148W (as built) – peak {base['drain'].max():.1f} V")
bx[0].plot(us[win], sd[win], color="#2ca02c", lw=1.3, label=f"Schottky – peak {schot['drain'].max():.1f} V")
bx[0].set_ylabel("V"); bx[0].set_title("MOSFET drain voltage at turn-off"); bx[0].legend(loc="upper right")
bx[1].plot(us[win], base["idio"][win], color="#d62728", lw=1.3, label=f"1N4148W – peak {base['idio'].max():.2f} A")
bx[1].plot(us[win], si[win], color="#2ca02c", lw=1.3, label=f"Schottky – peak {schot['idio'].max():.2f} A")
bx[1].axhline(0.3, color="#555", ls="--", lw=1); bx[1].text(2, 0.34, "1N4148W repetitive peak rating (IFRM) ≈ 0.3 A", fontsize=9, color="#555")
bx[1].set_ylabel("A"); bx[1].set_title("Flyback diode current"); bx[1].legend(loc="upper right")
bx[1].set_xlabel("time (µs)")
fig2.suptitle("Flyback diode choice – 1N4148W vs Schottky (one motor channel)", fontsize=13, weight="bold")
fig2.tight_layout()
fig2.savefig(os.path.join(HERE, "flyback_diode_compare.png"), dpi=160)
print("saved")
