<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/banner-dark.svg">
  <img src="assets/banner-light.svg" alt="Vitaldeck, a task manager for Windows with devices, drivers and temperatures" width="100%">
</picture>

Vitaldeck puts Task Manager and Device Manager in one window, with temperatures beside them. It is a native
app written in [Blood](https://github.com/anomalyco/blood), in warm light and dark themes, tested on Windows 11.

[Build it](#build) · [What it does](#what-it-does) · [Administrator rights](#administrator-rights) · [Limits](#limits)

![The Performance page: CPU graph, caches and 224 logical processors](assets/screens/performance.jpg)

| Processes | Devices |
|---|---|
| ![The process list, filtered to background processes](assets/screens/processes.jpg) | ![The Devices page, with problem devices listed first](assets/screens/devices.jpg) |

## What it does

| Page | You can |
|---|---|
| **Processes** | Search, sort and filter. See CPU, memory, disk, GPU and a CPU trend for each. Switch between list, grouped and tree. End, suspend, set priority or affinity, or write a dump file. Find who is using a file. |
| **Performance** | Watch every logical processor, memory, each disk, network adapter and graphics card, and temperatures. |
| **Devices** | Browse by class with problem devices first. Disable, enable, uninstall, roll back, install from an `.inf`, and get driver updates from Windows Update. |
| **Startup apps** | Turn startup entries on and off. |
| **Services** | Start, stop and restart. |
| **App history** and **Users** | See totals for each program and each account. |

Also: a command palette, run a new task, CSV export, always on top, and remembered priorities.

Critical Windows processes cannot be ended from Vitaldeck.

## Download

Get `Vitaldeck-0.3.0-windows-x64.zip` from the [latest release](https://github.com/amit33748/vitaldeck/releases/latest),
unzip it and open `Vitaldeck.exe`. Keep the `fonts` folder beside it. It needs the
[Microsoft Visual C++ Redistributable](https://aka.ms/vs/17/release/vc_redist.x64.exe).
The program is not code-signed, so Windows SmartScreen may warn you.

## Build

To build it from source you need
[Blood](https://github.com/anomalyco/blood), LLVM, and the MSVC Build Tools with a Windows SDK.

```powershell
git clone https://github.com/amit33748/vitaldeck.git
cd vitaldeck
powershell -ExecutionPolicy RemoteSigned -File build.ps1
.\Vitaldeck.exe
```

Keep the `fonts` folder beside `Vitaldeck.exe`.

## Keys

| Key | Does |
|---|---|
| <kbd>Ctrl</kbd> + <kbd>K</kbd> | Open the commands |
| <kbd>↑</kbd> <kbd>↓</kbd> | Move the selection |
| <kbd>Delete</kbd> | End the selected task (asks first) |
| <kbd>Esc</kbd> | Cancel |

The process list scrolls with the mouse wheel and has no scrollbar.

## Administrator rights

Vitaldeck runs as a standard user. Administrator rights are needed to start and stop services, change
startup entries for all users, change devices and drivers, read CPU temperatures, and count network use
per process.

Before running it as administrator, put it where ordinary programs cannot write, such as a folder under
Program Files.

> [!WARNING]
> This is an early project. The administrator features, including installing, disabling and uninstalling
> drivers, have not been tested. Make a restore point before using them.

## Limits

- CPU temperatures come from the board controller (IPMI), which many home PCs do not have.
- Network use per process counts IPv4 TCP only.
- Affinity covers one processor group, up to 64 processors.
- App history totals the programs running now, not Windows' long-term history.
- Driver updates come only from Windows Update. A vendor's site may have a newer one.
- Device Manager's resources, events, power and port settings tabs are not here.
- Icons, window titles, temperatures and the service and device lists are read on the window's thread.
- You cannot sign users out.

## For contributors

```powershell
blood check
blood test
```

The tests read the real machine, and one starts a `ping.exe` to act on. Close Vitaldeck before rebuilding.

`drivers.ps1` and `sensors.ps1` are built into the program, so no script file is read when it runs. After
changing one, run `build.ps1` to regenerate `scripts.blood`. Design notes are in [DESIGN.md](DESIGN.md).

| Files | Hold |
|---|---|
| `main.blood` | Window, fonts, timers |
| `model.blood`, `collector.blood` | State and logic, the reading thread |
| `view*.blood` | Drawing |
| `win.blood`, `sys.blood` | Native memory, processes |
| `perf.blood`, `hardware.blood`, `sensors.blood` | Counters, hardware facts, temperatures |
| `services.blood`, `startup.blood`, `shell.blood` | Services, startup entries, shell actions |
| `devices.blood`, `pnp.blood`, `drivers.blood` | Disk and network details, devices, driver updates |
| `table.blood`, `prefs.blood`, `watch.blood` | Columns, saved settings, file users and traffic |
| `icons.blood`, `nav_icons.blood`, `dump.blood` | Icons, dump files |
| `powershell.blood`, `scripts.blood` | The built-in scripts (`scripts.blood` is generated) |

Settings are kept in `%LOCALAPPDATA%\taskman-settings.txt`.

## License

[MIT](LICENSE). The bundled Cal Sans Text UI font is not covered by it: it is used under the
[SIL Open Font License](fonts/OFL.txt).
