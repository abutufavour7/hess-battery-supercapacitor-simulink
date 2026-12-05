# Battery-Only vs Hybrid Battery–Supercapacitor Energy Storage (Simulink)

Power-balance models in MATLAB/Simulink that compare a **battery-only** storage system with a **hybrid energy storage system (HESS)** (battery + supercapacitor) under the same varying 2-hour load. The comparison focuses on battery stress: **peak current, C-rate and RMS current (heating)**.

## Idea

A battery has high energy density but wears faster under high, fast-changing currents. A supercapacitor has low energy density but handles fast power swings well. In the HESS, the **battery supplies the slow part of the load** and the **supercapacitor supplies the fast part**, so the battery sees a smoother, lower-peak current.

## Repository contents

| File | Purpose |
|---|---|
| `battery_only.slx` | Battery-only model |
| `hess_model.slx` | Hybrid (battery + supercapacitor) model |
| `loadProfile.m` | Function that generates the load power (W) at time t |
| `hess_setup.m` | Builds the load events, sizes the supercapacitor, saves `hess_params.mat` |
| `hess_params.mat` | Saved parameters used by both models |
| `wearStats.m` | Prints peak current, C-rate , RMS current and Ah throughput |

## Common settings

- Solver: fixed-step, discrete (no continuous states)
- Step size: 1 s; stop time: 7200 s (2 hours)
- Battery: 200 V nominal, 40 Ah (8 kWh), initial SoC 80%
- Converter efficiency: 0.95 (a single lumped value)

## Load profile (`loadProfile.m`)

A synthetic household-style load, scaled so the peak is **6 kW**. It combines:

- a slow drift around 1.5 kW,
- a fridge-like on/off cycle,
- a periodic heater (about 1.5 kW, 5 minutes in every 25),
- 25 random appliance events (5–180 s long, 0.8–3 kW), and
- 12 short spikes (4–6 s, 2–3 kW).

Both models use exactly the same load. The mean load is about 1.8 kW.

## Model 1: Battery-only (`battery_only.slx`)

**Signal flow:** Load Profile → Eff_V → battery current → SoC_gain → SoC_integrator → Battery_SoC

| Block | Type / value | What it represents |
|---|---|---|
| **Load Profile** | Subsystem: Digital Clock + MATLAB Function (`loadProfile`) | The electrical demand. Outputs `Pload` in watts every second |
| **Pload** | Scope | Displays the load power |
| **Eff_V** | Gain, 1/190 | Battery power converter: divides by 0.95 (efficiency) and 200 V (battery voltage) to give battery current in amps |
| **Battery_current** | Scope | Displays the battery current |
| **Ibat_bat** | To Workspace (Timeseries) | Logs the battery current for `wearStats` |
| **SoC_gain** | Gain, −1/144000 | Converts amps into the fraction of capacity used per second (40 Ah = 144,000 A·s). The minus sign makes SoC fall on discharge |
| **SoC_integrator** | Discrete-Time Integrator (Forward Euler, initial value 0.8, sample time 1) | Battery state of charge: accumulates the SoC change over time, starting at 80% |
| **Battery_SoC** | Scope | Displays the state of charge |

The battery alone supplies every load change, so it sees all the load peaks.

## Model 2: Hybrid energy storage (`hess_model.slx`)

**Signal flow:** Load Profile → HESS block → (`Pbat` → Eff_V → battery current → SoC) and (`Psc`, `Esc` → supercapacitor scopes)

| Block | Type / value | What it represents |
|---|---|---|
| **Load Profile**, **Pload** | as above | Identical load |
| **HESS block** | MATLAB Function `hess` | The **power management strategy**. A first-order low-pass filter (time constant `tau` = 60 s) splits the load: the slow component goes to the battery (`Pbat`) and the rest goes to the supercapacitor (`Psc`; positive = discharging, negative = recharging). Limits `Emin`/`Emax` keep the supercapacitor's energy in its usable range, and whatever it cannot supply or absorb goes back to the battery. Also outputs the stored energy `Esc` (J) |
| **Eff_V** | Gain, 1/190 | Converts battery power `Pbat` to battery current, as in the battery-only model |
| **Ibat_hess** | To Workspace (Timeseries) | Logs the battery current |
| **Battery current** | Scope | Displays the battery current |
| **SoC_gain**, **SoC_integrator**, **Battery_SoC** | as above | Battery state of charge |
| **Supercapacitor Power** | Scope | Displays `Psc`: positive when it covers a spike, negative when it recharges |
| **J_to_Wh** | Gain, 1/3600 | Converts the stored energy from joules to watt-hours |
| **Supercapacitor Energy** | Scope | Displays the supercapacitor's energy in Wh |

### Supercapacitor sizing (`hess_setup.m`)

1. Filter the load with the same time constant (`tau` = 60 s). The difference between the load and the filtered load is the supercapacitor's duty.
2. Integrate it to get the energy swing: about **66 Wh**.
3. Add 20% margin and allow for only 75% usable energy (voltage between Vmax and Vmax/2): `Emax` ≈ **106 Wh**.
4. `Emin` = 25% of `Emax`; the run starts at 90% of `Emax`.
5. At 100 V this corresponds to about **76 F**: `C = 2·Emax / V²`.

## How to run

1. Run `hess_setup.m` once. It creates `hess_params.mat`.
2. Make sure each model loads the file on start-up (Model Settings → Callbacks → InitFcn: `load('hess_params.mat')`).
3. Run `battery_only.slx` and `hess_model.slx`.
4. In MATLAB:

```matlab
wearStats(Ibat_bat,  'Battery-only')
wearStats(Ibat_hess, 'HESS')
```

If the logged variables are not in the workspace, they are inside `out` (use `out.Ibat_bat`).

## Results (same 2-hour load)

| Metric | Battery-only | HESS | Change |
|---|---|---|---|
| Peak battery current | 31.6 A (0.79 C) | 25.8 A (0.64 C) | −18.4% |
| RMS battery current | 10.8 A | 10.3 A | −4.6% |
| Ah per 2 hours | 18.9 | 19.0 | +0.5% |

**Interpretation.** The HESS lowers the battery's peak current and C-rate by about 18%. Resistive heating scales with current squared, so the lower RMS current implies roughly 9% less battery heat. Energy throughput (Ah, cycles) is essentially unchanged: the supercapacitor shifts energy in time but the battery still supplies the same total energy.
## Assumptions and limitations

- Power-balance model: the DC bus voltage is assumed ideal, and converter switching dynamics are not modelled.
- Battery voltage is fixed at 200 V, with no open-circuit voltage curve and no internal resistance.
- Converter efficiency is a constant 0.95.
- The supercapacitor is an ideal energy store (no ESR or self-discharge).
- No battery ageing model: wear is judged by current-based metrics.
- The load is synthetic and not measured data.

## Author

Abutu Favour

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.

Running the models requires MATLAB and Simulink, which are licensed separately by MathWorks.
