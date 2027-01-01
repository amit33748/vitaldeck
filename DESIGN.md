# Task Manager design

**Scene:** someone whose PC feels slow opens this to find the culprit in a few seconds.
**Register:** product tool. Dense, quiet, keyboard friendly.

## Approach
Native Blood app (`ui` package, Direct3D 12) calling Win32 directly. The alternative,
a web UI over a Blood server, was rejected by the project owner.

## Color
Warm graphite in dark, warm paper in light. Color means a device, load or danger.

| Token | Dark | Light | Use |
|---|---|---|---|
| bg | `#171513` | `#faf8f5` | window |
| rail | `#1f1c19` | `#f0ece6` | navigation, headers, graph frames |
| line | `#35312b` | `#d3ccc1` | borders, grid |
| text | `#f1ece4` | `#1f1b16` | primary |
| muted | `#a89f91` | `#60584d` | labels |
| cpu | `#f0a63a` | `#8f5400` | CPU, and the chosen control |
| mem | `#53c2b0` | `#0b6e62` | memory |
| disk | `#9ccc65` | `#3f6b14` | disk |
| net | `#d98bc0` | `#93357a` | network |
| gpu | `#7fa7e8` | `#2c57a8` | graphics |
| danger | `#e5534b` | `#b3261e` | ending a process, temperature |

## Type
Cal Sans Text UI (400, 600, 700) from `fonts/`. Table figures use the tabular mono face so columns do not jitter.

## Layout
Left rail: pages, with live CPU and memory sparklines.
Performance: a device list with a sparkline each (one per disk, adapter and graphics card), and the chosen
device beside it: name and headline value, framed graph, live figures, fixed facts.

## Motion
Only meter values spring. Data rows never animate: they change every second.

## Safety
End task always asks inline, names the process and PID, and checks the creation time
so a reused PID is never ended by mistake.

## References
- 21st.dev: [System Monitor](https://21st.dev/@isaiahbjork/components/system-monitor) (value with sparkline per device),
  [Metric Trend Chart](https://21st.dev/@wrapcoders/components/metric-switcher-trend-chart-demo) (area chart under a value).
  Structure only; no code reused.
- [21ar/open-ui](https://github.com/21ar/open-ui) (MIT): interaction gallery, used as a motion reference.
