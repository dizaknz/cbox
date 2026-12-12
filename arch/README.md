# Architectural Components

This directory contains various architectural patterns and system components implemented in modern C and C++. These projects serve as reference implementations for core system designs.

## Core Architectures

### [Allocation & Free State Machine](alloc-free/)
A robust implementation of a state machine designed to manage allocation and deallocation logic.
- **Key Concepts**: Finite State Machines (FSM), Resource Tracking, Error Handling.
- **Dependencies**: Catch2 (Unit Testing), spdlog (Logging).

### [Over-The-Air (OTA) Update System](ota/)
An architecture for handling remote firmware updates, typical in embedded systems.
- **Key Components**:
    - `memory_pool.hpp`: Custom memory management for deterministic allocations.
    - `ota_handler.hpp`: Logic for processing update packets.
    - `ota_port.hpp`: Hardware abstraction layer for portability.
- **Design Patterns**: Portability Layer, Memory Pooling, Command Processing.

### [Reflection & Serialization](refl/)
Utilities for exploring and serializing data structures.
- **Key Components**:
    - `to_json.cpp`: Example of mapping internal types to JSON formats.
- **Design Patterns**: Reflection, Data Mapping.

## Utilities
- **Echo Server** (`echo-serv/`): Simple network communication example.
- **Character Reading** (`read_char/`): Low-level I/O utilities in C and C++.
