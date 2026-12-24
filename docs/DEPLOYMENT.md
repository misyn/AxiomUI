# Deployment

## Files

- dist/AxiomUI.luau: generated single-file library; evaluates to Axiom.
- dist/AxiomUI-Demo.luau: generated showcase; execute as a client script, no loader required.
- loaders/Loader.luau: opt-in source/local/URL loader.
- examples/Studio.client.luau: legitimate Studio ModuleScript example.
- examples/Showcase.lua: showcase builder used to generate demo.
- src/: editable modular implementation.
- tools/build.py: offline bundler.
- tests/: headless mock contracts, plus a live Studio smoke test.
- SHA256SUMS: hashes for standalone scripts and loader.

## Local client

Axiom is not an executor. It runs as a Roblox client UI under an environment where the user already has authorization to execute Luau. It doesn't call hookmetamethod, getrawmetatable, protect_gui, gethui, injection APIs, remote events, or anti-cheat bypasses. Where available, it accepts optional executor filesystem functions and loadstring for local distribution. A standard ModuleScript also works without these functions.

Place built files in the authorized local workspace used by your runtime. For a local loader:

```lua
local loadAxiom = loadstring(readfile("Loader.luau"))()
local Axiom = loadAxiom({Path="AxiomUI.luau",Version="1.0.0"})
```

The source can also be supplied programmatically:
```lua
local Axiom = loadAxiom({Source=trustedSource, Version="1.0.0"})
```

## Publish your own project

Create a repository you control. Commit src, dist, docs, examples, tools, loaders, tests and README. Use a specific release tag or immutable commit for distribution. No repo existed or was changed as part of this package.

```lua
local Axiom = loadAxiom({
  URL = "https://YOUR-OWN-TRUSTED-HOST/immutable-release/AxiomUI.luau",
  TrustRemote = true,
  Version = "1.0.0",
  -- Optional Verify = function(source) return yourVerifiedIntegrityCheck(source) end,
})
```

The URL is a placeholder, not a live endpoint. TrustRemote is an explicit opt-in, not a sandbox. Source execution has the same access as your client host. Version verification occurs after execution; use Verify to validate before compiling, or compare the release hash independently and load from disk.

No telemetry, auto-update, credentials, websocket, remote logging, or external script loading occurs in the library. The loader calls only the selected source reader or explicit HTTPS fetcher.

## Reload behavior

Keep the session object and call ui:Destroy() before recreating it. The demo does not use an executor-global singleton, so separate executions create separate sessions. Use distinct namespaces for unrelated apps. Explicitly tear down a session before executing its demo a second time.

## Input behavior

- Right Alt: focused window toggle.
- Slash: search focused visible window (unless a textbox is focused).
- Mobile: automatic floating A button, touch drag and controls.
- Gamepad: LB+RB toggles when input is not game-processed; native selectable buttons; slider step controls show on gamepad input. Set the Roblox selected object if needed.
- No game input, camera or movement is globally suppressed.
