# Motor Driver – KiCad Simulation

A KiCad 10 project that simulates the four motor-driver channels of the Drone_ESP32 Rev 2 board in KiCad's built-in simulator (ngspice). The parts and values match the `Motor_Drivers` sheet. Only the motor connectors J4–J7 are replaced by a motor model.

| Part | Value | Role |
|---|---|---|
| RG4 | 25 Ω | model of the ESP32 GPIO output resistance |
| R21 | 47 Ω | gate resistor (limits pin current, slows the edge) |
| R17 | 10 kΩ | gate pull-down (motor stays off while the ESP32 boots) |
| Q4 | SI2302 | low-side N-MOSFET |
| D2 | 1N4148W | flyback diode, cathode to +BATT |
| C10 | 100 nF | across the motor, for brush noise |
| RMJ4 / LMJ4 / VMJ4 | 1.2 Ω / 30 µH / 1.1 V | motor model: winding resistance, inductance, back-EMF (estimates) |
| VBAT1, RBAT1, LBAT1 | 3.9 V, 50 mΩ, 60 nH | 1S LiPo with internal resistance and wiring |
| C8 / C17 | 10 µF / 100 µF | +BATT bulk capacitors (C17 is not populated on Rev 2) |
| VPWM1 | 0 → 3.3 V, 15 kHz, 60 % | ESP32 LEDC PWM |

SPICE models are in [`models.lib`](models.lib). The SI2302 and diode models are approximations, and the motor and battery values are estimates, not measurements.

**To run:** open `Motor_Driver_Sim.kicad_pro`, then the schematic, then Inspect → Simulator → Run. The `.tran 20n 1.2m 0.9m` command is on the sheet, so it plots 0.9–1.2 ms, after the motor current has settled.

> **Note:** if the run stops with *"Timestep too small"*, open the analysis settings and turn off *Save all currents* and *Save all power dissipations*.

## My measurements

I ran each test in the KiCad simulator and measured with the plot cursors. I changed one thing at a time.

### 1. Gate and drain

![Gate and drain](measurements/01_gate_and_drain.png)

- **Gate high (3.3 V):** Q4 is on. The drain is pulled to about 0 V and current builds up in the motor winding.
- **Gate goes low:** Q4 turns off. The winding keeps its current flowing, so the drain rises until D2 conducts the current back to +BATT.
- **After the current runs out:** D2 turns off. The motor inductance and C10 ring, and the drain settles near 3.9 − 1.1 = 2.8 V (battery minus back-EMF) until the next pulse.

### 2. Drain peak with the 1N4148W

![Drain peak 6.07 V](measurements/02_drain_peak_1N4148W.png)

The drain peaks at **6.07 V**, well above the 3.9 V battery.

### 3. Voltage across the flyback diode

![Drain minus +BATT](measurements/03_diode_drop_1N4148W.png)

I put Cursor 1 on V(DRAIN_J4) and Cursor 2 on V(+BATT), at the same moment:
5.90 V − 4.17 V = **1.73 V across D2.**

A silicon diode normally drops about 0.7 V. Here about 1.6 A peak flows through a small-signal diode rated for about 0.3 A repetitive peak, so its internal resistance adds about 1 V. **The 1N4148W is undersized for this job.**

### 4. Schottky instead of 1N4148W

![Schottky](measurements/04_diode_drop_schottky.png)

I changed D2's `Sim.Name` to `DSCHOTTKY`. First I predicted that the peak would go down because a Schottky has a lower forward drop.

- The drain peak drops to **about 4.4 V** (from 5.9 V), and the diode drop is only a few hundred mV.
- The deep ringing dip after turn-off is gone. The smaller diode drop lets the winding current decay more slowly, so it keeps flowing until the next pulse.

### 5. +BATT ripple, without and with C17

| Without C17 (as built) | With C17 100 µF |
|---|---|
| ![Without C17](measurements/05_batt_ripple_without_C17.png) | ![With C17](measurements/06_batt_ripple_with_C17.png) |
| **593 mV** p-p, with sharp spikes | **318 mV** p-p, spikes gone |

All four motors switch at the same time, so the battery sees large current steps. With only C8 (10 µF), the rail rings and spikes when the MOSFETs turn off. C17 absorbs the fast part, which halves the ripple. What remains is the slow droop from the battery's internal resistance while the motors draw current.

**Measurement lesson:** after changing the circuit, I had to move the cursors to the new maximum and minimum. With the old cursor positions, the first reading (77 mV) was wrong.

## Conclusions for the next revision

1. **Replace the 1N4148W flyback diodes (D2–D5) with Schottky diodes** rated for at least 1 A.
2. **Populate C17 (100 µF)** on +BATT.
