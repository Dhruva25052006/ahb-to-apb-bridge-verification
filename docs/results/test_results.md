
# AHB-to-APB Bridge Verification Results

## 1. Overview

Functional verification of the AHB-to-APB bridge was
performed using a custom SystemVerilog layered testbench
with assertion-based verification and functional coverage.

## 2. Simulation Environment

- Simulator: Cadence NC-Verilog
- Version: 15.20-s086
- Verification language: SystemVerilog
- Clock period: 10 ns
- Testbench: Layered SystemVerilog testbench with SVA

## 3. Transaction Summary

| Metric | Result |
|---|---:|
| Total generated transactions | 406 |
| Directed transactions | 106 |
| Random transactions | 300 |
| Write transactions accepted | 180 |
| Read transactions accepted | 164 |
| Ignored IDLE/BUSY transfers | 62 |
| Scoreboard checked | 344 |
| Scoreboard passed | 344 |
| Scoreboard failed | 0 |

## 4. Monitor and Assertion Results

| Verification Component | Errors |
|---|---:|
| AHB Monitor | 0 |
| APB Monitor | 0 |
| SVA Assertions | 0 |

Total APB stall cycles observed: 506.

## 5. Functional Coverage

| Coverage Group | Coverage |
|---|---:|
| Transaction Coverage | 100% |
| APB Wait Cycles × Direction | 100% |
| Idle Gap Coverage | 100% |
| FSM States and Transitions | 100% |
| Ignored IDLE/BUSY Coverage | 100% |
| Overall Functional Coverage | 100% |

Coverage represents the defined functional coverage
model in this testbench.

## 6. Verification Conclusion

The simulation completed successfully.

- All 344 accepted transactions passed scoreboard checking.
- No AHB monitor errors were reported.
- No APB monitor errors were reported.
- No SVA assertion failures were reported.
- All reported functional coverage groups reached 100%.

Final simulation status: TEST PASSED.

## 7. Tools and Reports

- Cadence NC-Verilog
- Cadence IMC Coverage
- Cadence Genus Synthesis

Additional synthesis, timing and power results are
documented separately.

## 8. Limitations

The reported results apply to the implemented testbench,
its stimulus constraints and defined coverage model.

APB slave error-response injection and exhaustive
protocol verification are not claimed by this report.
