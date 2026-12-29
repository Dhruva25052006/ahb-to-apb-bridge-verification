
# AHB-to-APB Bridge Verification Plan

## 1. Introduction

This document describes the verification strategy for the
AHB-to-APB bridge using a SystemVerilog layered testbench.

The objective is to verify functional correctness,
protocol compliance, and reliable transaction handling.

## 2. Verification Objectives

- Verify AHB-to-APB protocol conversion.
- Verify read and write transactions.
- Verify APB setup and access phases.
- Verify APB wait-state handling.
- Verify error response handling.
- Verify reset functionality.
- Check transaction correctness using a scoreboard.
- Verify protocol rules using SystemVerilog Assertions.
- Measure functional coverage.

## 3. Verification Methodology

A custom SystemVerilog layered testbench will be developed.

The testbench will contain the following components:

1. Interface
2. Transaction
3. Generator
4. Driver
5. Monitor
6. Scoreboard
7. Agent
8. Environment
9. Test
10. Assertions
11. Functional Coverage

## 4. Test Scenarios

| Test Scenario | Verification Objective |
|---|---|
| Reset | Verify reset behaviour |
| AHB Write | Verify write transaction |
| AHB Read | Verify read transaction |
| Back-to-back | Verify consecutive transactions |
| Wait State | Verify PREADY handling |
| Error Response | Verify PSLVERR handling |
| Invalid Transfer | Verify unsupported transfer handling |
| Reset During Activity | Verify reset recovery |

## 5. Scoreboard Strategy

The scoreboard will compare expected APB transactions
against observed APB transactions.

It will check:
- Address correctness
- Read/write control correctness
- Write data correctness
- Read data correctness
- Transaction completion
- Error response correctness

## 6. Assertion-Based Verification

SystemVerilog Assertions will be developed to verify:

- APB setup phase precedes access phase.
- APB control signals remain stable during wait states.
- APB transactions follow the required protocol.
- Reset behaviour is correct.
- Transactions complete according to the supported design protocol.

## 7. Functional Coverage

Functional coverage will include:

- Read and write operations
- Address regions
- Transfer types
- APB wait-state conditions
- Error responses
- Transaction combinations

Coverage points will be refined according to the
implemented bridge features.

## 8. Verification Tools

- SystemVerilog
- Vivado / XSim
- Waveform Viewer
- Formal Verification Tools (when available)

## 9. Expected Deliverables

- Verified RTL implementation
- Layered SystemVerilog testbench
- Scoreboard
- SVA properties
- Functional coverage report
- Simulation results
- Verification documentation

## 10. Verification Status

completed 

