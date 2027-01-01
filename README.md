# Task Manager

A Windows task manager written in [Blood](https://github.com/anomalyco/blood), with light and dark themes.

## Run

Double-click `TaskManager.exe`. Keep the `fonts` folder beside it. Before running it as administrator,
put it where ordinary programs cannot write, such as a folder under Program Files.

## Build

Needs Blood, LLVM and the MSVC Build Tools with a Windows SDK.

```powershell
blood check
blood test
powershell -ExecutionPolicy RemoteSigned -File build.ps1
```

`build.ps1` compiles and then stores `assets\app.ico` in the program file. `assets\make_icon.py` draws the icon.

`drivers.ps1` and `sensors.ps1` are built into the program, so no script file is read when it runs. After
changing one, run `build.ps1` (or `make_scripts.ps1`) to regenerate `scripts.blood`.

Close a running `TaskManager.exe` before rebuilding. The tests read the real machine, and one of them
starts a `ping.exe` to act on.

## Pages

- **Processes**: icons, search, sort, filter (all, apps, background), CPU, memory, disk and GPU per process.
  List, grouped or tree view, columns you can show, move and resize, several at once, CPU trend per row,
  a "Leak?" hint, and "Who uses a file?". The side panel ends a process or its tree, suspends it, sets
  priority (and remembers it), efficiency mode and processor affinity, opens its file or properties, and
  writes a dump file. Critical Windows processes are refused. Also: run a new task, export to CSV.
- **Devices**: every device by class with problems first, driver details, disable, enable, uninstall, roll
  back, install from an `.inf`, and driver updates from Windows Update with progress.
- **Performance**: CPU (with every logical processor), memory, each disk, each network adapter, each
  graphics card, and temperatures.
- **App history**, **Startup apps**, **Users**, **Services**.
- **Settings**: theme (Windows setting, light or dark), always on top, update speed.

Performance charts show the last 60, 600 or 3600 samples, labelled with the time that covers at the
current speed. Settings, view, columns and
remembered priorities are kept in `%LOCALAPPDATA%\taskman-settings.txt`.

Keys: Up / Down to select, Delete to end a task, Esc to cancel, Ctrl+K for commands.

## Limits

- Starting and stopping services, and changing startup entries for all users, need administrator rights.
- App history totals the programs running now. Windows' long-term history is not read.
- CPU temperatures come from the board controller (IPMI) and need the app to run as administrator.
  A built-in PowerShell script reads them.
- Affinity covers one processor group (up to 64 processors).
- Network use per process counts IPv4 TCP only (no UDP) and needs administrator rights.
- Processes, performance counters and drive sizes are read on a second thread. Icons, window titles,
  temperatures and the lists of services and devices are still read on the window's thread.
- Driver updates come only from Windows Update; a vendor's site may have a newer one.
- Device Manager's resources, events, power and port settings tabs are not here.
- No signing users out.

## Files

| File | Holds |
|------|-------|
| `win.blood` | Native memory and wide-string helpers |
| `sys.blood` | Processes and actions on them |
| `perf.blood`, `hardware.blood` | Performance counters, hardware facts, GPU temperature |
| `services.blood`, `startup.blood`, `shell.blood` | Services, startup entries and registry, shell actions |
| `icons.blood`, `dump.blood` | Program icons, dump files |
| `devices.blood`, `pnp.blood`, `drivers.blood` | Disk and network details, devices, driver updates |
| `table.blood`, `prefs.blood`, `watch.blood` | Views and columns, saved settings, file users, leak hints, traffic |
| `model.blood`, `collector.blood` | State and logic, the reading thread |
| `powershell.blood`, `scripts.blood` | Running the built-in scripts (`scripts.blood` is generated) |
| `view*.blood` | Drawing |
| `main.blood` | Window, fonts, timers |

Cal Sans Text UI is used under the SIL Open Font License (`fonts/OFL.txt`). Design notes are in `DESIGN.md`.
