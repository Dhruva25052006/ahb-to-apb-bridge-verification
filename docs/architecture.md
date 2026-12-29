
# AHB-to-APB Bridge Architecture

## 1. Introduction

This document describes the architecture of the AHB-to-APB
bridge and its functional verification environment.

## 2. Project Scope

The project aims to implement an AHB-to-APB bridge and
verify its functionality using a SystemVerilog layered
testbench.

## 3. Design Architecture

The bridge connects an AHB-based system to APB peripherals.

### AHB Interface
- HADDR
- HTRANS
- HWRITE
- HWDATA
- HRDATA
- HREADY
- HREADYOUT
- HRESP

### APB Interface
- PADDR
- PSEL
- PENABLE
- PWRITE
- PWDATA
- PRDATA
- PREADY
- PSLVERR

## 4. Bridge Operation

The bridge handles:
- AHB address and control capture
- APB setup phase
- APB access phase
- APB wait states
- Read and write operations
- Error response handling

## 5. Verification Architecture

The planned layered testbench consists of:

- Interface
- Transaction
- Generator
- Driver
- Monitor
- Scoreboard
- Agent
- Environment
- Test
- Assertions
- Functional Coverage

## 6. Verification Status
completed

