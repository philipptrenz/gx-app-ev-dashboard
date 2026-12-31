# EV Dashboard for Victron GX

A general-purpose, read-only electric vehicle page for Victron GX devices running Venus OS GUI v2. It displays the EV data already available on the GX via the VRM vehicle integration or Node-RED.

![EV Dashboard on a GX device](docs/screenshot.png)

## Features

- Battery state of charge, range, charge target, AC power, estimated charging time, odometer and battery capacity.
- Discovers EVs at runtime and displays alphabetically sorted tabs when more than one is present.
- Responsive portrait and landscape layouts, with conditional charging metrics and data freshness.
- Model-specific AI-generated Kia EV3 illustration; other vehicles display their model name. All supported EV services can use the dashboard, regardless of make.
- No hardcoded VIN, instance, VRM installation ID, credentials, network requests or stored telemetry.

## Get the app

Download `EVDashboard.gx-app` from the latest [GitHub release](../../releases/latest), upload it through the GX app manager and enable it. The EVs page appears after Overview.

Development builds: every push to `main` triggers **Build GX app** in GitHub Actions. Open the successful workflow run under **Actions**, download the `EVDashboard-<commit>` artifact and extract GitHub's artifact ZIP to get `EVDashboard.gx-app`. Manual builds can also be started using **Run workflow**.

The repository targets the GX Apps preview starting with Venus OS `3.90-beta21`; check compatibility with your firmware. The public app name is EV Dashboard, with ID `EVDashboard`. It is a new identity compared with the earlier EV3GX prototype: disable/uninstall the old app before enabling this one to avoid duplicate pages.

## Build locally

Requirements: Python 3, Git, and the matching Qt 6 tools `rcc`, `lupdate`, `lrelease` on PATH. On Ubuntu 24.04:

```sh
sudo apt-get update
sudo apt-get install qt6-base-dev-tools qt6-l10n-tools
export PATH="/usr/lib/qt6/bin:/usr/lib/qt6/libexec:$PATH"
```

Initialize the GUI-v2 submodule at the revision pinned by this repository:

```sh
git submodule update --init
python3 build.py
```

The output is `dist/EVDashboard.gx-app`. The default compiler is the official one at `ext/gui-v2/tools/gui-v2-plugin-compiler.py`. To use another compatible local source tree, run `python3 build.py --compiler /path/to/gui-v2/tools/gui-v2-plugin-compiler.py`.

The GUI-v2 submodule contains the compiler; Qt and its tools are not vendored. CI initializes the submodule during checkout. `dist/` is excluded from Git. The only build logic here is the orchestration and GX app-specific ZIP layout/checksum verification using Python's standard library. The custom RCC fallback from the prototype has been removed. The submodule is pinned to the revision used to build the previous working prototype; update it deliberately when targeting a newer firmware.

## Release versions

Update `Version` in `gx-app.json` when publishing a new version. The build forwards that version to the GUI plugin compiler. Keep `AppId` and plugin name stable from this release onward for upgrade compatibility.

To publish a release, commit the version bump and push a matching tag:

```sh
git tag v0.1.0
git push origin v0.1.0
```

CI builds the app, fails if the tag doesn't match `v` + `Version` from `gx-app.json`, and creates a GitHub Release with generated notes and `EVDashboard.gx-app` attached. Pushes to `main` only produce CI artifacts.

## Data mapping

| Reading | Service path | Units |
|---|---|---|
| SoC | `/Soc` | % |
| Range | `/RangeToGo` | km |
| Target | `/TargetSoc` | % |
| Capacity | `/BatteryCapacity` | kWh |
| AC power | `/Ac/Power` | W |
| Charge state | `/ChargingState` | enum (3 = charging) |
| Odometer | `/Odometer` | km |
| At site | `/AtSite` | 0/1 |
| Service availability | `/Connected` | 0/1 |
| Last vehicle contact | `/LastUpdated/EvContact` | Unix seconds |
| Brand/model | `/Brand`, `/Model` | text |

Service UIDs are discovered through `PluginDeviceModel`. Data older than 60 minutes or an offline service is treated as stale. `/Connected` indicates service availability, not whether the charge cable is connected.

Remaining time is an estimate based on remaining battery energy, instantaneous AC power, and assumed 90% efficiency. It requires valid recent data and active charging. It is not a manufacturer-reported ETA.

## References

- [Official GUI plugin guide](https://github.com/victronenergy/gui-v2/blob/main/.github/gui-plugins.md)
- [GX app challenge / preview](https://community.victronenergy.com/t/join-the-christmas-creativity-challenge-gx-apps/66620)
- [Victron input node reference](https://github.com/victronenergy/node-red-contrib-victron/wiki/Input-nodes)

Independent project, not affiliated with Victron Energy or any vehicle manufacturer.
