# Capture — 20261210-115114

What the client printed, copied out of the debug console after `/at perf finish`. The report, the
run log and the dump line are unedited; the diagnostics block at the end is trimmed, and says what it
leaves out. The JSON record the summary was built from is beside it in [`dump.json`](dump.json).

## The report

```
11:51:14 | [Perf] capture: 2026-12-10 11:49  (AbsorbTracker, schema 2, v1.12.0)
11:51:14 | [Perf] who:       Traxex-, level 48 Hunter Hunter
11:51:14 | [Perf] where:     Desolace
11:51:14 | [Perf] group:     solo
11:51:14 | [Perf] active:       22.0s    2202 frames   100.1 fps    9.99 ms/frame
11:51:14 | [Perf] suspended:    20.3s    2414 frames   118.8 fps    8.42 ms/frame
11:51:14 | [Perf] delta:                                                   +1.58 ms/frame
11:51:14 | [Perf] 
11:51:14 | [Perf] bucket            calls   total ms       ms/s    max ms
11:51:14 | [Perf] repaintPass           7       0.64      0.029     0.112
11:51:14 | [Perf]   paintBar           12       0.25      0.011     0.035
11:51:14 | [Perf] appearance            0       0.00      0.000     0.000
11:51:14 | [Perf]   visibility         21       0.28      0.013     0.038
11:51:14 | [Perf] (buckets nest: paintBar observed inside repaintPass, visibility declares itself within appearance — not observed — do not sum)
```

## The run log

The capture's provenance (`performance-§7`): both arms combat-gated, arm B genuinely suspended, no
`/reload` between them. Kept with the client's own `HH:MM:SS | [Tag]` prefixes.

```
11:49:21 | [Perf] run started — 2026-12-10 11:49
11:49:21 | [Perf] who:       Traxex-, level 48 Hunter Hunter
11:49:21 | [Perf] where:     Desolace
11:49:21 | [Perf] group:     solo
11:49:21 | [Perf] perf run STARTED — 2026-12-10 11:49
11:50:07 | [Perf] experiment A armed (addon active) — waiting for combat
11:50:09 | [Perf] Experiment A RECORDING — combat started
11:50:31 | [Perf] Experiment A ENDED — 22.0s, 2202 frames, 100.1 fps
11:50:45 | [Perf] addon SUSPENDED — inert
11:50:45 | [Perf] experiment B armed (addon SUSPENDED) — waiting for combat
11:50:47 | [Perf] Experiment B RECORDING — combat started
11:51:08 | [Perf] Experiment B ENDED — 20.3s, 2414 frames, 118.8 fps
11:51:12 | [Perf] run finished — A 22.0s / 2202 frames, B 20.3s / 2414 frames
11:51:12 | [Perf] addon RESUMED — events and frames restored
11:51:12 | [Perf] perf run FINISHED — saved; `Report` or `Dump` in the panel to read it, `/reload` to flush it to SavedVariables
```

## The dump line

```
11:51:14 | [Perf] {"addon":"AbsorbTracker","buckets":{"appearance":{"calls":0,"maxMs":0,"totalMs":0},"paintBar":{"calls":12,"maxMs":0.0345,"observedWithin":"repaintPass","totalMs":0.2497,"within":"repaintPass"},"repaintPass":{"calls":7,"maxMs":0.1117,"totalMs":0.6378},"visibility":{"calls":21,"maxMs":0.0376,"totalMs":0.2790,"within":"appearance"}},"context":{"character":"Traxex","class":"Hunter","group":"solo","level":48,"realm":"","spec":"Hunter","subZone":"","zone":"Desolace"},"fps":{"active":{"avgFps":100.0591,"frames":2202,"msPerFrame":9.9941,"seconds":22.0070},"deltaMsPerFrame":1.5769,"suspended":{"avgFps":118.8051,"frames":2414,"msPerFrame":8.4172,"seconds":20.3190}},"interface":16001,"label":"2026-12-10 11:49","schema":2,"source":"ingame","timestamp":1796883674,"version":"1.12.0"}
```

## Diagnostics taken after the run

The player turned debug logging on two seconds after the report and ran `/at diagnostics`. These
lines describe the addon's state **after** the run, not during it; they are kept because they record
the client build, the event registrations the run had, and that the absorb reads are secret on this
client.

```
11:51:16 | [Debug] logging enabled
11:51:16 | [Init] AbsorbTracker v1.12.0, schema v11, profile 'PerfTest'
11:51:16 | [Launcher] registered
11:51:16 | [Diag] ==== Ka0s Absorb Tracker diagnostics begin ====
11:51:16 | [Diag] AbsorbTracker v1.12.0, schema v11, profile 'PerfTest'
11:51:16 | [Diag] client: version=1.60.1 build=71346 date=Dec  7 2026 interface=16001
11:51:16 | [Diag] locale: enUS
11:51:16 | [Diag] debug logging: on
11:51:16 | [Diag] combat: InCombatLockdown=false UnitAffectingCombat=false
11:51:16 | [Diag] ForeverDB: present=yes loaded=yes version=2026.12.10.160 build=2026-12-10 hash=867ea0958d9e7abc
11:51:16 | [Diag] schema: stored=11 code=11 profile stamp=3
11:51:16 | [Diag] profile: PerfTest
11:51:16 | [Diag] enabled (stored)=true stood down=false
11:51:16 | [Diag] test mode: none (the unlocked view is the preview; unlocked=false)
11:51:16 | [Life] holds: none
11:51:16 | [Life] perf: capturing=false run=false armed=false
11:51:16 | [Life] bus: live
11:51:16 | [Set] enabled = true (true)
11:51:16 | [Set] visibility = always (always)
11:51:16 | [Set] scale = 1 (1)
11:51:16 | [Set] alpha = 1 (1)
11:51:16 | [Set] locked = true (false)
11:51:16 | [Set] throttleWindow = 0.10 sec (0.10 sec)
11:51:16 | [Unit] player: enabled=true mirror=false source=player exists=true
11:51:16 | [Unit] player: should show=true reason=always last applied=true
11:51:16 | [Unit] target: enabled=true mirror=false source=target exists=true
11:51:16 | [Unit] target: should show=true reason=always last applied=true
11:51:16 | [Unit] focus: enabled=true mirror=false source=focus exists=false
11:51:16 | [Unit] focus: should show=false reason=no unit last applied=false
11:51:16 | [Frame] player: shown=true visible=true alpha=1.00 (want 1.00) scale=1.00 size=200.00x20.00
11:51:16 | [Frame] target: shown=true visible=true alpha=1.00 (want 1.00) scale=1.00 size=200.00x20.00
11:51:16 | [Frame] focus: shown=false visible=false alpha=1.00 (want 1.00) scale=1.00 size=200.00x20.00
11:51:16 | [Color] target: class=WARRIOR useClassColor bar=false bg=false border=false text=false
11:51:16 | [Absorb] player: absorb=<secret> max health=3450
11:51:16 | [Absorb] target: absorb=<secret> max health=<secret>
11:51:16 | [Absorb] focus: absorb=<secret> max health=<secret>
11:51:16 | [Events] AceEvent registered: PLAYER_ENTERING_WORLD, PLAYER_FOCUS_CHANGED, PLAYER_REGEN_DISABLED, PLAYER_REGEN_ENABLED, PLAYER_TARGET_CHANGED
11:51:16 | [Events] player frame: UNIT_ABSORB_AMOUNT_CHANGED=yes UNIT_MAXHEALTH=yes
11:51:16 | [Events] target frame: UNIT_ABSORB_AMOUNT_CHANGED=yes UNIT_MAXHEALTH=yes
11:51:16 | [Events] focus frame: UNIT_ABSORB_AMOUNT_CHANGED=yes UNIT_MAXHEALTH=yes
11:51:16 | [Events] rejected events: -
11:51:16 | [Repaint] pending=false throttle window=0.10
11:51:16 | [Repaint] hold remaining=none
11:51:16 | [Counters] since last combat start (debug on only): absorb events=0 repaints=0 last absorb=nil
11:51:16 | [Sim] session=idle panel shown=no library=yes
11:51:16 | [UI] libraries missing: -
11:51:16 | [Diag] ==== Ka0s Absorb Tracker diagnostics end: 90 line(s) ====
```

The full diagnostics dump ran to 90 lines. The library-minor census, the per-unit position, media
and color lines, and the launcher/picker lines are omitted above as unrelated to the capture; they
were in the paste and are not perf evidence.
