# Architecture

Axiom separates runtime dependencies from UI logic and uses a deterministic build. It is designed for scripts that need expressive local interfaces, with the same core API in ModuleScript and optional executor hosts.

```text
Main / Session
├── Runtime       normal client services + optional filesystem capability
├── Scope         ownership tree, reverse cleanup
├── Signal        isolated event callbacks
├── Store         normalized flags, snapshot, batch updates
├── Theme         color tokens, scoped bindings
├── Input         shared pointer state, keyboard dispatch, capture and chord
├── Config        JSON schema and adapter-backed persistence
├── UI            Roblox Instance factory / primitives / tween ownership
├── Window        window → tab → page → section
│   └── Controls  native control objects + validated state handles
├── Overlays      modal / search / toast / tooltip / watermark
└── Settings      self-hosted UI built entirely from public components
```

## Design principles

1. Runtime adapters, not lists of executor brand names. The UI mounts under PlayerGui and uses ordinary Roblox services. Optional read/write functions are feature-detected.
2. A state change is normalized before it is committed. Batch changes are staged and validated before notification.
3. A UI component owns its Instances, connections, and cleanup functions. Destroying a scope cascades in reverse order; dynamically rebuilt rows use child scopes.
4. Global pointer movement and key events route through the session Input object. Widget-local event handlers attach only to their relevant Instances.
5. Theme token changes traverse registered scoped bindings. No network image or font dependencies are needed.
6. Charts reuse bounded bar pools; toasts cap active items; search limits results. No always-on per-control RenderStepped loops. The optional watermark uses one RenderStepped sampler.
7. The build exposes one library value, and source dependencies resolve through private factories.

## Reference review and originality

| Reference | What was examined | Axiom design decision |
|---|---|---|
| [VapeV4ForRoblox](https://github.com/CreatedHeroISMyFavoriteHero/VapeV4ForRoblox) | Repository layout: separate GUI/main scripts, profile and asset directories; new/old GUI variants | Separate source modules and stable public build; no imported gameplay code |
| [Neverlose.lua](https://github.com/B4rlas/Neverlose/blob/main/NeverLose.lua) | Source excerpts covering tab/subtab/group hierarchy, flags, dropdowns, sliders, textbox, color picker and keybind | Nested API and comparable generic control categories, with original visual treatment and central routing |
| [x2Swiftz/UI-Library](https://github.com/x2Swiftz/UI-Library) | Repository index and available Flux, Pepsi, ReGUI and other examples; ReGUI excerpts including themes, inputs, window options, tables | Consistent option tables, owned custom component extension, public example package |

The collection's direct Libraries directory page was not retrievable during review, so indexed examples were used instead. This was a targeted review, not an exhaustive audit of all files or third-party licensing. Axiom contains original implementation and does not reproduce the reference branding, layouts, assets, or code.

## Future release candidates

A native layout docking/snap system, full gamepad navigation graph and focus restoration, virtualization for thousands of data rows, theme typography/density editor, animation timeline, accessibility review, color alpha channel, icon catalogue, localization, and live multi-device regression suite are extensions rather than claims about this build.
