# Quartet Archive

Quartet Archive is a synchronous digital acquisition and archival core for two fluorescence instruments. Each instrument records two four-detector planes and can close its observation windows independently. A live monitor and an archive each receive the same ordered four-plane records. Each receiver can pause or restart its current record without waiting for the other receiver.

Duplex Replay acquired two planes under one shared window boundary. Quartet Archive instantiates two of those recorders and solves a new ownership problem. A join can get ahead on either input, but it must keep the faster recorder's frame available for replay until the receiver accepts the slower recorder's matching trailer. The receiver gets one 192-bit stripe per word and can recover its 128 scientific data bits from any four of six surviving 32-bit shards.

| | Duplex Replay | Quartet Archive |
| --- | ---: | ---: |
| Detector planes / detectors | 2 / 8 | 4 / 16 |
| Independently paced instrument inputs | 1 | 2 |
| Directed coincidence bins | 256 | 512 |
| Synchronous state bits | 30,123 | 60,522 |
| Reader interface | 64-bit words | 192-bit stripes with two erasure parities |

See the [final pin and cycle specification](docs/specification.md) and [implementation plan and prior-art review](docs/plan.md). The complete [top-level RTL](rtl/quartet_archive.v) instantiates the pinned recorders, two joins, two encoders and one repair port.

## Verified behavior

| Requirement | Machine-checked result |
| --- | --- |
| Binary RTL semantics, Q1–Q5 | For every initial register encoding and every finite input history, every output and every next register bit agrees with the reference. The translator re-extracts both inherited layers from the same elaborated hierarchy. [Full RTL refinement](Quartet/Refinement.lean) |
| Acquisition, Q1 | All 512 active histogram bins agree with the accepted top-level detector history. Between resets, the two projections of each subscriber's completion journal, followed by still-pending frames, equal the two independent sealed frame sequences in order. [Sample history](Quartet/ScienceSamples.lean) · [Frame order](Quartet/Science.lean) |
| Skew and ownership, Q2–Q3 | Every offered pair contains the two front-frame words at the same public position. A receiver's trailer transfer is necessary and sufficient for both underlying recorders to retire that receiver's front frame. [Reachable-state alignment](Quartet/Alignment.lean) |
| Replay and progress, Q3 | When both fronts are resident, 132 receiver-ready edges after retry suffice to accept all 130 original stripes. The opposite receiver can stall or retry, the capture ports can continue to operate and arbitrarily many stalled edges may intervene. [Service bound](Quartet/Service.lean) · [Physical pin theorem](Quartet/Verification.lean) |
| Archive and repair, Q4 | For all original 128-bit payloads, any erased values in up to two named shards are tolerated. All six mask bits participate. Unsupported masks produce zero data and clear the validity bit. The transmitter-to-repair theorem identifies the repaired value with the two original recorder words. [Algebra and reconstruction](Quartet/CodecRecovery.lean) · [Physical pin theorem](Quartet/Verification.lean) |

The 132-edge bound starts once both packets exist. Window alignment is by ordinal since the common reset. Experiments that require physical-time alignment must supply corresponding window cuts.

## RTL iteration

The first join used cascaded data multiplexers. The second factors a shared hold enable out of the two 64-bit register paths. Both versions satisfy the same gate and latch refinement theorems. The pinned generic Yosys mapping gives these measurements for **one join's 128 payload-register inputs**.

| Measurement | Original | Final |
| --- | ---: | ---: |
| Gates in the union of the payload-input cones | 402 | 278 |
| Longest path from a payload data input | 3 | 2 |
| Longest path including control inputs | 8 | 8 |

These are technology-independent logic counts and depths. Timing closure, power, physical detector behavior and silicon testing require separate implementation work. The formal model uses binary synchronous logic and assumes the Verilog front end and the checked-subset Yosys-to-Lean translator implement their documented semantics.

## Reproduce

Use Git, Python 3.10 or newer, Elan, and Icarus Verilog with `iverilog` and `vvp` on the path. The Lean toolchain and bit-vector proof dependency are pinned. From a clean checkout on Linux:

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python tools/verify.py --mutation
.venv/bin/python tools/join_cost.py
.venv/bin/python tools/cosim.py
```

The verification command synthesizes the RTL, compares all three extracted layers with their checked-in Lean definitions, builds the proofs, audits their axioms, and injects independent RTL faults into isolated copies. The simulation uses an independent Python science and packet model and a finite-field matrix solver. Its directed and seeded traces cover both arrival orders, header/body/trailer retries, stalled trailers, concurrent replay, reset with a partial pair and all 64 erasure masks. The testbench compares all 517 public output bits every checked cycle. [CI workflow](.github/workflows/verify.yml)
