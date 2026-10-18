# Pisces

A modular hardware synthesizer built on **CSound** and **.NET**, running on a Raspberry Pi 4.
You play it from a physical panel of rotary encoders, buttons and displays, and from a Blazor
web interface. New modules (VCOs, VCFs, effects) can be added without changing core code.

```
VCO → VCF → VCA → FX → OUT
       ↑      ↑
   filter    amp
    ADSR     ADSR      (+ pitch / filter LFOs)
```

## Hardware

| Part | Purpose |
|---|---|
| Raspberry Pi 4 (64-bit Pi OS) | Runs the CSound engine and the .NET app |
| HiFiBerry DAC+ Light | I2S audio out (`hw:sndrpihifiberry,0`) |
| ST7789 / ILI9341 TFT (320×240, SPI) | Module selector: every role, the selected one highlighted |
| 4 × SSD1306 OLED (128×64, I2C via TCA9548A) | One beside each parameter encoder, showing its name, value and a bar |
| 5 × rotary encoders with push | 1 selector + 4 parameter encoders |
| 2 × momentary buttons | **Save** current patch / **Load** a published patch |
| USB MIDI keyboard | Notes go straight to CSound (`-Ma`). No .NET in the audio path |

Pin numbers are set in `appsettings.json` only. GPIO 18–21 (I2S), 8–11 (SPI) and 2/3 (I2C)
are reserved.

## How it works

- **CSound runs on its own** as `pisces-csound.service`, with one master orchestra
  ([csound/pisces.csd](csound/pisces.csd)) that is always loaded. The .NET app never starts it
  or reloads it.
- **The .NET app talks to it over OSC** (UDP loopback, ports 7770/7771). It sets parameters
  with `/pisces/param`, picks modules with `/pisces/module`, and checks the engine is alive
  with `/pisces/ping` → `/pisces/pong`.
- **Each module has a role** (`vco`, `vco_lfo`, `vcf`, `vcf_lfo`, `flt_env`, `amp_env`, `fx`).
  One module is active per role. The selector encoder steps through the roles, and the four
  parameter encoders then edit that module's `param1`–`param4`.
- **Controls map in three layers:** physical encoder → abstract slot (`param1`…) → CSound
  channel (set per module in `data/module_map.json`), with min/max/log scaling to real units.
- **Services talk only through an in-process event bus.** Controls, displays, the CSound
  client and the web UI never call each other directly.

## Solution layout

| Project | Contents |
|---|---|
| `Pisces.Core` | Domain models, interfaces and events. No dependencies |
| `Pisces.Infrastructure` | Event bus, synth state, JSON repositories, background services |
| `Pisces.CSound` | `CsoundOscClient` (OSC) and `SimulatedCsoundEngine` |
| `Pisces.Hardware` | GPIO encoders/buttons, OLED and TFT drivers (Pi only) |
| `Pisces.Simulator` | Virtual control panel for development without hardware |
| `Pisces.Web` | Blazor Server app on port 5000, and the composition root |
| `csound/` | Master orchestra, systemd unit, engine notes ([csound/README.md](csound/README.md)) |
| `deploy/` | `pisces-web.service` systemd unit |

## Web interface

| Page | Purpose |
|---|---|
| Home | Live monitor: engine status, CSound log, current state |
| Modules | Edit the module map: roles, parameter slots, channels, ranges |
| Patches | Patch workbench: save, rename, and set each patch's Draft/Published status |
| Simulator | On-screen panel that mirrors the physical one |

## Patches

The panel's **Save** button stores the current sound as a new **Draft** patch, named with a
timestamp. On the web Patches page you can rename it and promote it to **Published**.
**Load** opens browse mode: the TFT lists the published patches, you turn the selector to
choose one and press it to load. Press Load again to cancel.

## Running

**Windows development** (a local csound, or simulated audio):

```bash
dotnet run --project Pisces.Web
```

```bash
dotnet run --project Pisces.Web -- --Pisces:UseSimulatedCsound=true
```

Three independent flags in the `Pisces` config section choose where input and audio come from:
`UseSimulator` (web virtual panel), `UseHardwareControls` (real GPIO) and `UseSimulatedCsound`
(log channel writes instead of producing sound). The simulator and hardware can both be on at
once, and they mirror each other.

**Deploy to the Pi:**

```bash
dotnet publish Pisces.Web -r linux-arm64 -c Release --self-contained
```

Copy the publish output to `~/pisces/app/` on the Pi. Install `csound/pisces-csound.service`
and `deploy/pisces-web.service` as system units. Then run
`sudo systemctl restart pisces-web`.

## Adding a module

1. Write a UDO for the new module in the master orchestra. Follow the channel naming
   convention, e.g. `vco_{variant}_{param}` or `vcf_{param}`.
2. Add an entry to `data/module_map.json` with its `Role` and up to four parameter slots
   (channel, min, max, logarithmic).
3. It appears on the selector straight away. No C# changes are needed.

See [CLAUDE.md](CLAUDE.md) for the full architecture notes, the OSC message tables and the
coding rules.
