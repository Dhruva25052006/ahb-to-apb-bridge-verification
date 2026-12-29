
# AHB-to-APB Bridge Test Scenarios

## 1. Introduction

This document describes the planned test scenarios for
functional verification of the AHB-to-APB bridge.

The scenarios cover normal transactions, protocol
behaviour, wait states, error handling and reset conditions.

## 2. Basic Functional Tests

| Test ID | Test Name | Description | Expected Result |
|---|---|---|---|
| TC01 | Reset Test | Apply reset to bridge | Bridge enters idle state |
| TC02 | AHB Write | Perform an AHB write | Correct APB write |
| TC03 | AHB Read | Perform an AHB read | Correct read data returned |
| TC04 | Multiple Writes | Perform multiple write transactions | All writes handled correctly |
| TC05 | Multiple Reads | Perform multiple read transactions | All reads handled correctly |
| TC06 | Back-to-Back | Send consecutive AHB transfers | No transaction loss |

## 3. Protocol Tests

| Test ID | Test Name | Description | Expected Result |
|---|---|---|---|
| TC07 | APB Setup Phase | Check PSEL and PENABLE | Correct setup phase |
| TC08 | APB Access Phase | Check APB access | Correct access phase |
| TC09 | APB Wait State | Keep PREADY low | Bridge waits correctly |
| TC10 | APB Completion | Assert PREADY | Transaction completes |
| TC11 | Control Stability | Introduce wait states | APB control remains stable |

## 4. Error Handling Tests

| Test ID | Test Name | Description | Expected Result |
|---|---|---|---|
| TC12 | APB Error | Assert PSLVERR | Correct AHB error response |
| TC13 | Error During Read | Generate read error | Error propagated correctly |
| TC14 | Error During Write | Generate write error | Error propagated correctly |

## 5. Reset and Corner Case Tests

| Test ID | Test Name | Description | Expected Result |
|---|---|---|---|
| TC15 | Reset During Idle | Apply reset while idle | Correct reset state |
| TC16 | Reset During Transfer | Apply reset during activity | Correct reset recovery |
| TC17 | Zero Wait State | Complete without waiting | Correct transaction completion |
| TC18 | Extended Wait State | Introduce multiple wait cycles | No premature completion |

## 6. Assertion-Based Verification

The following protocol properties are planned:

- APB setup must precede access.
- APB signals must remain stable during wait states.
- PENABLE must be deasserted during setup.
- APB transfer must complete according to PREADY.
- Reset must place the bridge into its defined reset state.

## 7. Functional Coverage Goals

Coverage will be collected for:

- Read and write transactions.
- AHB transfer types.
- Address regions.
- Wait-state counts.
- APB error and successful responses.
- Transaction combinations.

## 8. Test Execution Status

All test all executed 


## 9. Notes
Test scenarios will be refined according to the
implemented RTL and supported protocol features.
