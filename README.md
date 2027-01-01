# UniFi Ultimate

<p align="center"><img src="images/playful_all_screens_animated.svg" alt="UniFi Ultimate, Playful theme, all screens" width="100%"></p>

## Preview

| Professional | Extra |
|---|---|
| <img src="images/professional_all_screens_animated.svg" alt="Professional theme, all screens" width="100%"> | <img src="images/extra_all_screens_animated.svg" alt="Extra theme, all screens" width="100%"> |

| Live traffic gauges | Traffic history | Topology |
|---|---|---|
| <img src="images/live_gauge_professional_8x.svg" alt="Live download and upload gauges" width="100%"> | <img src="images/history_chart_professional_8x.svg" alt="Traffic history chart" width="100%"> | <img src="images/topology_dots_demo_8x.svg" alt="Topology with one dot per client" width="100%"> |

Previews use demo data.


An animated 64x32 dashboard for a UniFi console.

## Setup

1. Create a Network API key on your UniFi console under Settings > Control Plane > Integrations.
2. Enter the console hostname and API key. The display must be able to resolve the hostname and trust its HTTPS certificate.

## Themes

- **Professional** (default): teal download and soft violet upload, plain labels and subtle transitions.
- **Playful**: brighter colors, friendly labels and light sparkles.
- **Extra**: vivid colors, sassy labels and more animated effects.

## Screens

Each screen has its own toggle.

- Clients, top clients, WAN status, network devices, 24-hour traffic and pending updates.
- **Live traffic gauges**: twin download and upload dials with numeric Mbps readouts. Over 15 seconds, the dials animate smoothly between recent readings. The display receives new readings only when the app refreshes, so in-between values are interpolated rather than additional measurements. Both dials share the same scale.
- **Traffic history (last hour)**: download and upload as two lines on a shared axis, using peak rates when available, with a light grid, scale, and peak marker.
- **Speed test replay**: a stylized 15-second replay of the router's latest speed test. Only the final results are real; the movement between zero and those results is simulated.
- **Weakest Wi-Fi clients**: the three wireless clients with the lowest Wi-Fi satisfaction scores.
- **Network topology**: the internet connection, gateway, switches and access points, with client counts and one dot per connected client under its device. Wired clients use a distinct color; Wi-Fi clients are green, yellow or red according to their connection quality, or gray when quality data is unavailable. Clients with no known parent appear under Other. Very large clusters combine clients into fewer dots while keeping the actual count, and larger networks rotate through multiple pages.
- **Camera**: an optional pixelated UniFi Protect image. With **Camera events** set to Auto, entering a camera enables this screen and shows that camera's latest detection. Set the option to On to include events from all cameras when no camera is specified, or Off to show only a live snapshot. Recognized people are shown by the name stored in Protect. Event history uses an undocumented Protect endpoint and may not be accessible with a Network API key; the screen then falls back to the live snapshot.

## Rotation

**Maximum rotation length** defaults to 60 seconds. If the enabled screens take longer, they are divided into groups, and each refresh shows the next group. Live traffic gauges and speed test replays always last about 15 seconds. You can disable individual screens, change the screen duration with **Cycle speed**, or choose Unlimited to show every enabled screen on every refresh.

The app uses the official Network integration API and optional additional console APIs. Disabling **Classic API extras** prevents requests to those Network APIs and disables some extra screens. Screens with unavailable data fall back to simpler data or are skipped.
