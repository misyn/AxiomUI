# Validation and test plan

## Verified in this package

- All module sources, bundled library/demo, loader and examples parsed using texluac (Lua-compatible grammar).
- Headless contract suite: 34 assertions passed in texlua.
- The suite creates both normal and demo sessions in a synthetic Roblox API; verifies state, normalization, duplicate flags, transactional failure, key dispatch, UI handle lifecycle, profile logic, extension mounting, overlays, multiple windows, and mock Instance cleanup.

The mock serializer uses object tokens, not an actual JSON parser. Hermetic tests are not a replacement for Roblox HttpService or engine tests. Lua-compatible syntax parsing is not the official Luau typechecker/compiler.

## Live engine test matrix (not yet run)

Use Studio Play Solo, a test place, or another authorized local environment. Place AxiomUI as a ModuleScript in ReplicatedStorage. Run examples/Studio.client.luau or tests/StudioSmoke.client.luau as a LocalScript.

- Desktop: resize, drag, minimize, search, tab/page transitions, modal keyboard behavior, tooltip and notification fade.
- Phone/tablet emulator: viewport bounds, horizontal tabs, stacked columns, touch sliders, scroll, virtual keyboard, floating launcher.
- Gamepad: select GUI controls through native Roblox selection, toggle chord, rebind, adjust step values. Some games consume gamepad shortcuts; verify in context.
- Themes: all four named presets, custom Accent/OnAccent, controls after changes.
- Profiles: save/load and list/delete in a local adapter, malformed JSON, version mismatch, silent load, migration, autosave and final flush.
- Stress: create/destroy 20 sessions; 200 controls per window; scroll rapidly; check instance counts, connection counts and memory in MicroProfiler. Tables are not virtualized.
- External host variance: run only in a host you have authorization to use. Test PlayerGui access and optional filesystem APIs separately; no executor-brand guarantees.

## Known limitations

No official live Roblox/executor runtime was available at delivery. Native rendering, automatic sizing and focus behavior need visual verification. UI state is fully local. Most text uses standard Gotham fonts. Color picker is HSV/hex without alpha or an advanced color wheel. No custom font picker, full key conflict editor, advanced docking, virtualized tables, or custom controller-focus manager. The demo is a reference build, not a claim that every possible UI feature is complete.
