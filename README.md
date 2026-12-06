<div align="center">

# 🚁 ESP32 Drone Controller — the PCB *is* the airframe

**A 2-layer KiCad board that is both the flight controller and the frame of a micro-drone: ESP32, four motor drivers, IMU, barometer, USB-C and LiPo charging on one 103 × 104 mm PCB.**

![KiCad](https://img.shields.io/badge/KiCad-10-314CB0?logo=kicad&logoColor=white)
![MCU](https://img.shields.io/badge/MCU-ESP32--WROOM--32E-E7352C?logo=espressif&logoColor=white)
![Layers](https://img.shields.io/badge/PCB-2--layer%20%7C%201.6mm-2E7D32)
![Revision](https://img.shields.io/badge/Revision-2-1565C0)
![Status](https://img.shields.io/badge/Status-hardware%20built%20·%20firmware%20in%20progress-F57C00)

<img src="images/3D_Hero.png" width="560" alt="3D render of the drone board">

</div>

---

## 📸 Photos

| In the 3D-printed case with prop guards | Rev 1, assembled and powered |
|:---:|:---:|
| <img src="images/photos/drone_case_prop_guards_top.jpg" width="400" alt="Drone in its printed case with propeller guards"> | <img src="images/photos/board_powered_in_hand.jpg" width="400" alt="Assembled Rev 1 board powered from a LiPo, LEDs on"> |

| Hand-assembled board with motors (43 g on the scale) | In the case, without guards |
|:---:|:---:|
| <img src="images/photos/board_assembled_on_scale_43g.jpg" width="300" alt="Assembled board with motors and propellers on a kitchen scale"> | <img src="images/photos/drone_case_top.jpg" width="400" alt="Drone in its printed case, top view"> |

### 🔥 Assembly: stencil, paste, reflow

I assembled the board myself: solder paste through a stencil, parts placed by hand, then reflow on a hot plate.

| 1. Solder-paste stencil | 2. Paste printed on the board |
|:---:|:---:|
| <img src="images/photos/assembly_stencil.jpg" width="400" alt="Solder-paste stencil for the drone PCB"> | <img src="images/photos/assembly_paste_printed.jpg" width="400" alt="Solder paste printed on the PCB pads"> |

| 3. Reflow on a hot plate | 4. Reflowed, hand-assembled board |
|:---:|:---:|
| <img src="images/photos/assembly_reflow_hot_plate.jpg" width="400" alt="Board reflowing on a hot plate"> | <img src="images/photos/assembly_reflowed_closeup.jpg" width="400" alt="Close-up of the reflowed components"> |

## 🌍 Project Background

I wanted to see how much of a drone can be done by the PCB alone. There is no separate frame. The board's four arms carry the motors, the landing legs slot into the arms, and everything the drone needs is on the same board: the ESP32 radio and brain, motor drivers, flight sensors, USB programming and battery charging.

I designed it in KiCad, had Rev 1 fabricated at JLCPCB and **assembled and hand-soldered it myself**. Bring-up and a full design review found real bugs (listed below), and Rev 2 fixes all of them.

## 🧩 How It Works

```mermaid
flowchart LR
    USB[USB-C] --> UART[CH340K<br/>USB-UART]
    USB --> CHG[TP4056<br/>LiPo charger]
    CHG --> BAT[(1S LiPo)]
    BAT --> PP[AO3401A + SS34<br/>power path]
    USB --> PP
    PP --> LDO[AP2112K<br/>3.3 V LDO]
    LDO --> MCU[ESP32-WROOM-32E]
    UART -- auto-reset --> MCU
    MCU -- SPI --> IMU[LSM6DS3<br/>6-axis IMU]
    MCU -- I2C --> BARO[LPS22HB<br/>barometer]
    MCU -- PWM x4 --> DRV[4x SI2302<br/>low-side drivers]
    BAT --> DRV
    DRV --> M[4x brushed<br/>coreless motors]
```

**Power.** USB-C (5.1 kΩ CC pull-downs) feeds the TP4056 charger, programmed for ~540 mA (R_PROG 2.2 kΩ). A P-MOSFET + Schottky power path lets the board run from USB or the battery without back-feeding either. An AP2112K LDO makes 3.3 V for the logic. A 100k/100k divider with a 100 nF filter lets the ESP32 read the battery voltage.

**Motors.** Each motor has a logic-level SI2302 low-side switch with a gate resistor, a 10 kΩ gate pull-down (motor stays off while the ESP32 boots) and a 1N4148W flyback diode. Rev 2 widened the motor drain traces to 0.8 mm.

**Sensors.** LSM6DS3 IMU on SPI for attitude, LPS22HB barometer on I²C for altitude hold.

**Programming.** CH340K USB-UART with the classic two-transistor auto-reset circuit, so the board flashes from the Arduino IDE / ESP-IDF with no buttons.

**Radio.** ESP32-WROOM-32E with its PCB antenna overhanging a copper-free keep-out on both layers.

### Motor PWM pin map (for firmware)

| Motor | Position | GPIO (Rev 2) | GPIO (Rev 1) |
|---|---|---|---|
| M1 | Front right | IO13 | IO13 |
| M2 | Front left | **IO12** | IO14 |
| M3 | Rear left | IO26 | IO26 |
| M4 | Rear right | IO27 | IO27 |

## 🔧 Hardware

| Function | Part | Notes |
|---|---|---|
| MCU + radio | **ESP32-WROOM-32E** | Wi-Fi + BLE, dual core |
| USB-UART | **CH340K** | BC817 ×2 auto-reset / boot |
| Charger | **TP4056** | 1S LiPo, ~540 mA, CHG / STDBY LEDs |
| Power path | **AO3401A** + SS34 | USB / battery switching |
| 3.3 V | **AP2112K-3.3** | 600 mA LDO |
| Motor drivers | **SI2302** ×4 + 1N4148W ×4 | Low-side, flyback-protected |
| IMU | **LSM6DS3** | 6-axis, SPI |
| Barometer | **LPS22HB** | I²C |
| Connectors | USB-C 16P · JST-PH 2P (battery) · 4× JST-GH 2P (motors) | |
| Switch | Nidec CAS-120A | SPDT slide |
| Battery | 1S LiPo | JST-PH connector |
| Motors | 4× brushed coreless | JST-GH connectors |

Full list: [`BOM.csv`](BOM.csv) (JLCPCB format, LCSC part numbers) · placement: [`CPL.csv`](CPL.csv).

## 🧠 Notable Engineering Problems

These came out of assembling Rev 1 and a line-by-line design review against the datasheets ([`docs/Rev2_Design_Review.md`](docs/Rev2_Design_Review.md)).

**USB worked in neither cable orientation.** On a USB-C receptacle each data line appears twice (A6/B6 for D+, A7/B7 for D−). Rev 1 connected only A6 and B7, so one pin of each pair was missing whichever way the cable went in. Rev 2 ties both pairs.

**The CH340K's D+ and D− were swapped, and the DRC hid it.** The library symbol labelled pin 1 as UD−, but the datasheet says pin 1 is UD+. The error carried into the PCB. A "library mismatch" warning had been excluded as intentional, which is exactly what hid it. Lesson: I re-enabled the excluded checks and now document every exclusion.

**TX was wired to TX.** The ESP32's TXD0 went to the CH340's TXD and RX to RX, and the net names were swapped too, so it looked right on the schematic. Rev 2 crosses them.

**A motor would twitch at power-up.** Motor 2 was on IO14, which outputs a PWM signal while the ESP32 boots. It moved to IO12. IO12 is also a strapping pin: it must be low at boot on the WROOM-32E or the flash voltage is set wrong. The motor gate's 10 kΩ pull-down holds it low, so the move fixes the twitch and respects the strap.

**Motor traces were too thin for coreless motors.** Some drain traces were 0.25 mm, for motors that draw 1–2 A and more at start-up. Rev 2 uses 0.8 mm.

**The landing legs didn't fit.** The arm slots were 1.33 mm wide for a 1.6 mm board. Rev 2 widens all slots and notches to 1.8 mm. A small detail that only shows up when you hold the real board.

**Smaller fixes:** CH340K V3 tied to VCC (required at 3.3 V), a 10 µF input capacitor right at the LDO, a 100 nF filter on the battery-sense ADC, and a footprint for an optional 100 µF bulk capacitor to stop brown-outs when the motors spin up.

All top-side footprints are unchanged from Rev 1, so the original solder-paste stencil still fits Rev 2.

## 📈 Motor-Driver Simulation

To check the Rev 2 motor driver, I simulated all four channels in ngspice (KiCad's built-in SPICE) with the board's real values: 47 Ω gate resistor, 10 kΩ pull-down, SI2302, 1N4148W flyback diode, 100 nF across the motor, 15 kHz PWM at 60 % duty. Motor and battery parameters are estimates, not measurements.

What the simulation showed:

- **The flyback diode is undersized.** When the MOSFET turns off, about 1.6 A peak flows through the 1N4148W, well above its ~0.3 A repetitive rating, and it drops about 1.7 V, so the drain reaches about 5.9 V. A Schottky diode lowers the peak to about 4.4 V and removes the ringing after turn-off.
- **The bulk capacitor matters.** With all four motors switching together, the +BATT rail has about 590 mV of ripple. Fitting the optional 100 µF capacitor (C17, not populated on Rev 2) cuts it to about 320 mV and removes the spikes.

Both are planned for the next revision: a Schottky flyback diode and C17 populated.

- [`Simulation/Motor_Driver_KiCad/`](Simulation/Motor_Driver_KiCad/): KiCad project that runs in the built-in simulator (Inspect → Simulator), with notes on each part of the circuit.
- [`Simulation/Motor_Driver/`](Simulation/Motor_Driver/): the same circuit as a plain netlist with a Python script that produces the plots below.

<img src="Simulation/Motor_Driver/motor_driver_sim.png" width="600" alt="ngspice simulation of the motor driver channel">

<img src="Simulation/Motor_Driver/flyback_diode_compare.png" width="600" alt="1N4148W vs Schottky flyback diode comparison">

## 🛡️ Design-for-Safety Choices

- Every motor gate has a pull-down, so motors stay off while the MCU resets or boots.
- Every motor has a flyback diode against the coil's voltage spike.
- The power path keeps USB and battery from back-feeding each other.
- The battery voltage is measured on an ADC, so firmware can cut the motors before the LiPo is over-discharged.

## 📦 3D-Printed Case

A two-part printed body (OpenSCAD source in [`Mechanical/Cover/`](Mechanical/Cover/)): a top shell with integrated propeller guard rings and a belly with a tunnel for the battery. Board outline and STEP are exported from KiCad in [`Mechanical/`](Mechanical/).

| Assembly | Exploded |
|:---:|:---:|
| <img src="Mechanical/Cover/assembly_iso.png" width="340"> | <img src="Mechanical/Cover/case_exploded.png" width="340"> |

## 📊 Board Stats

| Layers | Size | Thickness | Parts | Pads | Vias | Unrouted | DRC |
|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| 2 | 102.9 × 103.7 mm | 1.6 mm | 76 | 299 | 90 | **0** ✅ | **0 errors** ✅ |

<details>
<summary><b>📐 Schematics and layout (click to expand)</b></summary>

| Sheet | Preview |
|---|---|
| Top level | <img src="images/Top_Level_Schematic.png" width="600"> |
| 01 – ESP32 core & USB | <img src="images/01_Schematic_ESP32_Core.png" width="600"> |
| 02 – Power & LiPo | <img src="images/02_Schematic_Power.png" width="600"> |
| 03 – Motor drivers | <img src="images/03_Schematic_Motors.png" width="600"> |
| 04 – Flight sensors | <img src="images/04_Schematic_Sensors.png" width="600"> |
| PCB layout | <img src="images/PCB_Layout.png" width="600"> |
| 3D, bottom | <img src="images/3D_Viewer_BACK.png" width="600"> |

</details>

## 📌 Project Status

- ✅ Rev 1 designed, fabricated at JLCPCB and hand-assembled
- ✅ Rev 1 bring-up + full design review: 15 findings, all resolved or deliberately accepted
- ✅ Rev 2 designed: DRC clean, Gerbers ready to order
- ✅ 3D-printed case with prop guards designed
- 🔧 Flight firmware (motor mixing, attitude control, Wi-Fi/BLE control): in progress
- 🔧 First hover: not yet

## 🏭 Manufacturing

1. Upload `Gerbers/Drone_ESP32_JLCPCB.zip` to JLCPCB: 2 layers, FR-4, 1.6 mm, HASL.
2. For assembly, upload `BOM.csv` and `CPL.csv` and check rotations in the preview.
3. C18 and C19 sit on the bottom side and are hand-soldered. C17 is not fitted.

## 📁 Repository Structure

```
Drone_ESP32/
├── Drone_ESP32.kicad_pro / .kicad_sch / .kicad_pcb   # KiCad project
├── ESP32_Core / Power_Management / Motor_Drivers / Sensors_Suite .kicad_sch
├── Drone_ESP32.kicad_dru      # custom DRC rules (documented exemptions only)
├── Gerbers/                   # Gerbers, drill files, JLCPCB zip
├── BOM.csv · CPL.csv          # JLCPCB assembly files
├── Mechanical/                # STEP, outline DXF, 3D-printed case (OpenSCAD + STL)
├── Simulation/                # motor-driver simulation (KiCad project + ngspice script)
├── docs/                      # Rev 2 design review, 1:1 print
├── DATA SHEET/                # component datasheets
└── images/                    # renders, schematic exports, photos
```

---

<div align="center">

Designed and hand-assembled by **Asaf Aharon**, electrical engineer (B.Sc.) · [GitHub](https://github.com/Asaf66) · [LinkedIn](https://linkedin.com/in/asaf-aharon-015595231)

</div>
