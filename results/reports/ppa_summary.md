
# AHB-to-APB Bridge - Synthesis and PPA Results

## 1. Overview

This document presents the synthesis, area, timing and
power analysis of the AHB-to-APB bridge.

The design was synthesized using Cadence Genus with
the SAED 90nm technology library.

## 2. Synthesis Results

| Parameter | Result |
|---|---:|
| Synthesis Tool | Cadence Genus 21.14 |
| Technology Library | SAED 90nm |
| Operating Condition | Nominal |
| Cell Count | 113 |
| Cell Area | 3822.797 |

Note: Cell area is reported in the technology library's
area units.

## 3. Timing Analysis

Two timing reports were obtained from separate runs.

### Run 1 - October 30, 2026

| Parameter | Result |
|---|---:|
| Setup Slack | 4192 ps |
| Capture Clock Edge | 10000 ps |
| Input Delay | 5000 ps |
| Clock Uncertainty | 200 ps |
| Timing Status | MET |

### Run 2 - November 12, 2026

| Parameter | Result |
|---|---:|
| Setup Slack | 370 ps |
| Capture Clock Edge | 2100 ps |
| Input Delay | 1050 ps |
| Clock Uncertainty | 200 ps |
| Timing Status | MET |

The two timing reports use different timing conditions
and are documented separately.

## 4. Power Analysis

| Parameter | Power |
|---|---:|
| Leakage Power | 16.8186 µW |
| Internal Power | -1.39598 µW |
| Switching Power | 26.2699 µW |
| Total Power | 41.6925 µW |

Power values are based on the supplied power estimation
report and its activity data.

## 5. Tools Used

- Cadence Genus
- SAED 90nm Technology Library
- Cadence timing analysis
- Cadence power estimation

## 6. Conclusion

The synthesis report identifies 113 cells with a
reported cell area of 3822.797.

Both supplied timing reports show MET setup checks
under their respective timing conditions.

The reported total power estimate is 41.6925 µW.

These results represent the supplied synthesis and
analysis runs and should not be interpreted as
post-layout silicon measurements.
