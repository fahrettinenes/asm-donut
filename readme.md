# Spinning ASCII Donut in x86 Assembly

A classic spinning 3D donut rendered entirely in the terminal, written in **pure x86 (32-bit) assembly** using **NASM syntax** for **native Windows** - no C runtime, no standard library, just direct Win32 API calls.

```
                          $@@@@@@@@@@@@@@@@@@@@@@@@@@@$
                      $$$@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@$$$
                   ##$$$$$$$$$$$$$$@@@@@@@@@@@$$$$$$$$$$$$$$##
                  **#######$$$$$#################$$$$########**
                  !!******###*******#########*******####*****!!
                  ==!!!!!!*****************************!!!!!!==
                  ;;=======!!!!!!!!!!!!!!!!!!!!!!!!!!!=======;;
                  ~~::;;;;;;;;;;=================;;;;;;;;;;;:~~
                   .,--~:::::::::::::::::::::::::::::::::~---.
                       ..,,,----~~~~~~~~~~~~~~~~~-----,,..
                                     ......
```

Inspired by [Andy Sloane's classic donut.c](https://www.a1k0n.net/2011/07/20/donut-math.html).

## Specs

| | |
|---|---|
| Language | x86 assembly (NASM syntax) |
| Architecture | IA-32 (32-bit x86) |
| FPU | Uses x87 FPU (`fsin`, `fcos`, `fsincos`, ...) for all trigonometry |
| Platform | Windows (PE32) |
| API | Win32 — `kernel32.dll` only |
| Dependencies | None. No CRT, no `msvcrt`, no `libc` |
| Binary size | ~8 KB |

## Build

You need:
- [NASM](https://www.nasm.us/) — to assemble `.asm` → `.obj`
- A linker — choose one:
  - [GoLink](https://www.godevtool.com/) (free, ~50 KB, no install)
  - MSVC `link.exe` (comes with Visual Studio)

### With GoLink (recommended, no install)

```cmd
nasm -f win32 donut.asm -o donut.obj
golink /entry _start /console donut.obj kernel32.dll
```

### With MSVC linker

```cmd
nasm -f win32 donut.asm -o donut.obj
link /subsystem:console /entry:_start donut.obj kernel32.lib
```

## Run

```cmd
donut.exe
```

Press `Ctrl+C` to stop.

> Requires a terminal with ANSI escape code support. Windows 10 (build 1511+) and Windows 11 enable this by default in `cmd.exe` and Windows Terminal.

## How it works

Each frame:

1. **Clear** the screen buffer and z-buffer
2. **Loop** through two angles `θ` and `φ` that parametrize the torus surface
3. For each `(θ, φ)`, compute the 3D point on the torus
4. **Rotate** the point by two evolving angles `A` and `B` (around X and Z axes)
5. **Project** the 3D point to 2D screen coordinates with perspective division
6. **Lighting**: dot product of surface normal with light vector → brightness
7. **Z-buffer check**: only draw if this point is closer than what's already there
8. Pick a character from `".,-~:;=!*#$@"` based on brightness
9. **Print** the buffer using `\x1b[H` to reset cursor (flicker-free)
10. `Sleep(50)` and increment `A` and `B`

All trig is done on the x87 FPU with `fsincos` — no software math library.

## Why?

For fun. And to feel how much math the CPU does on its own.

## License

MIT. Do whatever you want with it.