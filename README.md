# I²C Register Controller

[Interactive demo](https://thinh-2149.github.io/i2c-register-controller/) · [Verification runs](../../actions)

The controller supports one 7-bit target, one-byte register writes, and one-byte reads using a repeated START. The output signals request open-drain pulls. The controller releases SDA for target ACK and read data. Clock stretching and multi-controller arbitration are outside the educational model. The design uses synchronous active-high reset on the rising clock edge.

## Block diagram

```mermaid
flowchart LR
  A["Register command"]
  B["Bus sequencer"]
  C["Open-drain SDA and SCL"]
  D["Read data and status"]
  A --> B --> C --> D
```

## Signal interface

| Signal | Direction | Behavior |
| --- | --- | --- |
| start, read_mode | Input | Begin a write or read |
| target_address, register_address, write_byte | Input | Address and payload |
| sda_in | Input | Sampled bus data |
| scl_low, sda_low | Output | Open-drain pull requests |
| read_byte, busy, done, nack | Output | Read data and transaction status |

## Verification

Register write, repeated-START read ending with controller NACK, and target address NACK.

The live demo uses an interactive browser model. Its recorded testbench sample table uses the Icarus Verilog VCD. GitHub Actions retains the full VCD, sample JSON, and Yosys synthesis log.

## Reproduce locally

With Icarus Verilog, Yosys and Node.js installed, run the following from this directory.

```sh
iverilog -g2012 -s test -o simulation rtl.sv test.sv
vvp simulation
yosys -p 'read_verilog -sv rtl.sv; synth -top circuit; check -assert; stat'
node build.cjs
```

Open `dist/index.html` to see the demo with recorded RTL samples. The checked-in `index.html` also opens offline.
