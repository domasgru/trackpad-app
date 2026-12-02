# Native full-screen Split View from a third-party app

**Question.** Can a non-sandboxed, Developer ID-signed app with Accessibility permission (SIP on, no Dock injection) put app A on the left and app B on the right of one native full-screen Split View Space, without simulating mouse clicks on the tiling picker? The target is macOS 26/27, ideally macOS 15+.

**Machine used.** macOS 27.2.1 (26B131), Apple Silicon (`sw_vers`). All local inspection was read-only:

- `dyld_info -exports`, `-section __TEXT __cstring` and `-disassemble` on shared-cache images.
- `strings`, `codesign -d --entitlements -` and `plutil -p` on on-disk binaries and plists.
- ObjC runtime class/method listing (`objc_copyClassNamesForImage`, `class_copyMethodList`) in a throwaway process.
- AX attribute and action *names* only, from Finder.
- `SLSSymbolicHotKeyName`, `SLSGetSymbolicHotKeyValue` and `SLSIsSymbolicHotKeyEnabled`, which are getters.

Scratch outputs and the helper scripts are in `/tmp/nsv-research/` (`out/`, `scripts/`). Downloaded third-party sources are in `/tmp/nsv-research/dl-*`.

Legend: **verified** means seen directly in a primary source or a command output. **inferred** means a reasoned conclusion that has not been tested end to end.

---

## Avenue 1: SkyLight tile / space functions from a non-Dock connection

### 1.1 What exists on macOS 27.2.1

- **verified**: SkyLight exports these tile functions:
  - `SLSSpaceCreateTile`, `SLSSpaceCanCreateTile` and `SLSSpaceCopyTileSpaces`.
  - `SLSSpaceTileMoveToSpaceAtIndex` and `SLSTransactionSpaceTileMoveToSpaceAtIndex`.
  - `SLSTileSpaceMoveSpacersForSize[Fenced]`, `SLSTileSpaceTakeOwnership`, `SLSTileSpaceSetDividerWindow` and `SLSTileSpaceReplaceWithSnapshotWindow`.
  - `SLSSpaceGet/SetInterTileSpacing`, `SLSSpaceGetSizeForProposedTile`, `SLSWindowGetTileRect` and `SLSGetTileSpaceDividerDirections`.
  - The record getters `SLSTileOwnerChangeRecord*` and `SLSTileEvictionRecord*`.
  - The class `SLSWindowManagerFullscreenTileSpace`.
  - The general space mutators `SLSSpaceCreate/Destroy/SetType/SetOwners/AddOwner`, `SLSMoveWindowsToManagedSpace`, `SLSManagedDisplaySetCurrentSpace`, `SLSSetUniversalOwner` and `SLSSetOtherUniversalConnection`.
  - Source: `dyld_info -exports /System/Library/PrivateFrameworks/SkyLight.framework/Versions/A/SkyLight`, saved to `/tmp/nsv-research/out/skylight-exports.txt`.
- **verified**: Every one of these functions has a matching `SLSBridged…Operation` class, for example `SLSBridgedSpaceCreateTileOperation` and `SLSBridgedTileSpaceTakeOwnershipOperation`. There is also `SLSWindowManagementBridgeSetDelegate` (same command).
- **verified**: The client-side path of `SLSSpaceCreateTile(x0,x1,x2)` (three register arguments) works like this:
  1. It first calls `SLSWindowManagementClientOperationsEnabled`, which checks a process-local bridge delegate (`SLSWMBridgeDelegate`) and a once-token.
  2. If that check passes, it builds an `SLSBridgedSpaceCreateTileOperation` and runs `_SLSPerformSynchronousBridgedWindowManagementOperation`.
  3. Otherwise it tail-calls `SLSWindowServerClientSpaceCreateTile`, a MIG message to WindowServer.
  - Source: `dyld_info -disassemble …/SkyLight` (saved to `/tmp/nsv-research/out/skylight-disasm.txt`), the `_SLSSpaceCreateTile:` block (line ~765922) and `_SLSWindowManagementClientOperationsEnabled:` (line ~472056).
- **inferred**: On macOS 27, space and tile management is partly hosted by an in-process window-management "bridge" in the process that owns window management (Dock and/or WindowManager), and other processes go to WindowServer over MIG. A third-party process has no bridge delegate, so its calls go through the MIG path, where WindowServer applies its own caller checks.

### 1.2 Who may mutate spaces

- **verified**: SkyLight contains the entitlement strings `com.apple.private.skylight.universal-owner` and `com.apple.private.skylight.windowmanager`, plus the string `message_trace_universal_owner_check_in` (`/tmp/nsv-research/out/skylight-cstrings.txt`).
- **verified**: Dock is entitled with `com.apple.private.skylight.universal-owner`, `com.apple.private.windowmanager` and `com.apple.private.dock.spaces` (`codesign -d --entitlements - /System/Library/CoreServices/Dock.app`).
- **verified**: WindowManager.app is entitled with `com.apple.private.skylight.windowmanager` and `com.apple.private.dock.spaces`, but *not* `universal-owner` (`codesign -d --entitlements - /System/Library/CoreServices/WindowManager.app`).
- **verified**: CGSInternal documents `CGSSetUniversalOwner` as "Currently, that owner is Dock.app … If you can beat the dock, you have total control" (https://github.com/NUIKit/CGSInternal/blob/master/CGSConnection.h).
  - **inferred**: Today this is gated by the private entitlement above, which a Developer ID app cannot obtain, so the "beat the Dock" trick is closed.
- **verified**: yabai's scripting addition does not call SLS space mutators from its own connection. It injects into Dock and calls Dock's internal `addSpace`/`removeSpace`/`moveSpace` functions and the `dock.spaces` object, so that Dock's model and WindowServer stay in sync (https://github.com/koekeishiya/yabai/blob/master/src/osax/payload.m, `do_space_create`, lines ~542–557; local copy at `/tmp/nsv-research/dl-yabai/payload.m`).
- **verified**: yabai lists "move/swap/create/destroy space" as needing the SIP-disabled scripting addition (https://github.com/koekeishiya/yabai/wiki/Disabling-System-Integrity-Protection).
- **verified**: yabai's changelog says: "Moving windows to other spaces requires SIP to be disabled on macOS Sequoia [#2324]". Before that, 14.5 had already broken the plain `SLSMoveWindowsToManagedSpace`, and the "compat ID" workaround was used instead (CHANGELOG lines 144 and 151, https://github.com/koekeishiya/yabai/blob/master/CHANGELOG.md).
  - Hammerspoon carries the same 14.5 workaround (`SLSSpaceSetCompatID` + `SLSSetWindowListWorkspace`) in `extensions/spaces/libspaces.m` (https://github.com/Hammerspoon/hammerspoon/blob/master/extensions/spaces/libspaces.m).
  - **Conclusion**: WindowServer has been *tightening* checks on space mutations from non-Dock connections.
- **verified**: yabai's changelog mentions macOS 27 "Golden Gate" compatibility work, still only through the scripting addition (same CHANGELOG, line 14).
- **verified**: AeroSpace avoids native Spaces altogether: "Apple doesn't provide public API to communicate with Spaces … AeroSpace reimplements Spaces" (https://nikitabobko.github.io/AeroSpace/guide, section 4).
- **verified**: A web search for `SLSSpaceCreateTile` / `CGSSpaceCreateTile` returns no public usage or signature. I found no tool that calls these functions.

### 1.3 Even a tile Space would not be enough

- **verified**: Entering a full-screen tile is an *app-side* AppKit transition. `NSWindow` has these private methods:
  - `-_enterFullScreenModeOnTileSpaceWithName:takeOwnership:`
  - `-_joinTiledFullScreenSpace:usingPosition:`
  - `-_shouldJoinTileSpaceOnOrderIn:`, `-_preferredPositionForTileJoin` and `-_removeTileFromFullScreen:`
  - `-_tileLeft:` and `-_tileRight:`
  - `NSWindowActivationRequestOptions -tileSpaceToJoin` and `_NSFullScreenSpace +fullScreenSpaceWithTileID:createIfNeeded:`
  - Source: `/tmp/nsv-research/out/objcdump /System/Library/Frameworks/AppKit.framework/Versions/C/AppKit "<regex>"`.
- **verified**: The macOS 27 window-management stack also sends tile requests *to* apps:
  - WindowManagement.framework defines `_WMClientFullscreenTileRequest -initWithRequestID:windowID:tileSpaceID:parentSpaceID:duration:activeOverride:` and `WMClientWindowManager -performFullscreenTileRequest:reply:`.
  - AppKit implements `NSWMWindowCoordinator -clientWindowManager:performFullscreenTileRequest:completion:`.
  - WindowManager.framework's `AdminXPCConnection` has `xpcTileWindow:completion:`, `xpcCreateManagedSpaceWithDisplayUUID:completion:` and `xpcAssignWindows:toSpaces:removingFrom:fence:completion:`.
  - Sources: the same objcdump on `WindowManagement.framework` and `WindowManager.framework`, and `strings` on `/System/Library/CoreServices/WindowManager.app/Contents/MacOS/WindowManager`.
- **verified**: The Mach services are gated:
  - Dock's `com.apple.dock.spaces` rejects callers without `com.apple.private.dock.spaces` (the Dock string "Connection denied. Expected com.apple.private.dock.spaces (pid %d)").
  - WindowManager logs "client pid %d missing entitlement" (`strings` on both binaries).
- **inferred**: A full split requires the window manager (Dock/WindowManager) to create the tile Space *and* tell each app's AppKit to move its window into it. Both legs are behind private entitlements or in-process calls. A third-party connection calling `SLSSpaceCreateTile` would at best create an orphan Space that Dock doesn't know about and the apps don't join. At worst the call is rejected or desyncs Mission Control.
- **Not tested**: Calling these functions is outside the safety rules because they mutate state.

**Verdict for avenue 1.** Not viable with SIP on and without Dock injection (macOS 14.5 → 27). Failure modes are rejection, an orphan or invisible Space, or Dock/WindowServer desync.

---

## Avenue 2: Dock's picker and AX

- **verified**: The picker's "thumbnails" are the *real windows*, transformed by WindowServer. They are not Dock AX elements.
  - The SplitView Spoon finds the candidate by probing points with `ax.systemElementAtPosition` until the hit-tested `AXWindow` equals the target window. It then posts `hs.eventtap.leftClick`.
  - Source: https://github.com/jdtsmith/splitview, `init.lua`: `windowAtPosition`, `findMiniSplitViewWindow` and `findSafeDither` (lines ~239–440). Local copy at `/tmp/nsv-research/dl-splitview/init.lua`. Supported on macOS 14.1+.
- **verified**: The Spoon presses the first half via AX. It walks the green-button hover menu (`clickzoomSequoia`), then `doAXPress()` on "Left/Right of Screen" (`init.lua` lines ~247–270).
- **verified**: `AXRaise` on the second window while the picker is up "doesn't work". Clicking Mission Control `button`s under Dock's `group "Mission Control"` raised a window but did not create a split. The only working automations post a mouse click (cliclick or `CGPostMouseEvent`) at the computed other-half point (https://www.macscripter.net/t/automating-split-view-on-mac/74222, Ventura-era posts from 2023–2024).
- **verified**: backnotprop/rig does the same thing. It presses the menu, then `clickSplitCandidate` posts `CGEvent` mouse down/up, with the comment "There is no public API to pick the second window … the picker click and later teardown … are still flaky" (https://github.com/backnotprop/rig/blob/main/Rig/Controllers/WindowArranger.swift, lines ~166–185 and ~589–622).
- **No report found** in either direction on pressing app B's own "Full Screen Tile > Right of Screen" (AX menu press) while A's picker is waiting. **inferred** outcomes, in order of likelihood:
  - (a) Dock cancels A's pending tile and starts a new picker for B.
  - (b) B joins A's tile Space on the right, which is the desired result.
  - (c) Ignored.
  - AppKit has the in-process pieces for (b): `_joinTiledFullScreenSpace:usingPosition:` and `_preferredPositionForTileJoin`. Whether Dock routes an incoming tile request into the pending Space is unknown. **This is the cheapest untested lead (see the experiment below).**

---

## Avenue 3: Dock services, defaults, AppleScript, Mission Control AX

- **verified**: Dock's Mach services are `com.apple.dock.fullscreen`, `.spaces`, `.server`, `.launchpad` and others (`plutil -p /System/Library/LaunchAgents/com.apple.Dock.plist`).
  - AppKit references `com.apple.dock.fullscreen` (AppKit cstrings).
  - **inferred**: This is the per-app channel AppKit uses for its *own* windows. Its protocol is private, and Dock attributes requests to the calling app, so a third party can't speak it for another app's window.
- **verified**: Dock ships no scripting dictionary (no `.sdef` in `Dock.app/Contents/Resources`). System Events exposes Mission Control only as UI elements.
- **verified**: The Mission Control Spaces-bar AX elements (`mc.spaces`, `mc.spaces.list`, `mc.spaces.add`) support `AXPress` (switch to or add a space) and `AXRemoveDesktop`. They exist only while Mission Control is fully shown (Hammerspoon `extensions/spaces/spaces.lua`, lines ~650–880, docs for `gotoSpace`, `addSpaceToScreen` and `removeSpace`; SplitView Spoon `removeCurrentFullScreenDesktop`).
  - No drag/drop action is documented or used.
  - Dock's only drag-related AX strings are `AXDraggingDestination*` *notifications* for Dock items (`strings` on the Dock binary).
  - **inferred**: Apple's "drag a window onto a full-screen thumbnail" and "drag one thumbnail onto another" (https://support.apple.com/guide/mac-help/use-apps-in-split-view-mchl4fbe2921/mac, the macOS 27 page) cannot be expressed as an AX action.
- **verified**: The defaults are `com.apple.WindowManager` keys `GloballyEnabled`, `EnableTiledWindowMargins`, `AppWindowGroupingBehavior`, and so on, plus `com.apple.dock` keys such as `mru-spaces` (`defaults read`). There is no split-view or tile-creation key, and no distributed notification for it was found in the Dock or WindowManager strings. Only the analytics names `com.apple.ec.WindowManager.tilingRequest` and `untilingRequest` appear.

---

## Avenue 4: AppKit private API, AX attributes and actions, keyboard

- **verified**: The AX names on a standard window (Finder, macOS 27.2.1, `/tmp/nsv-research/out/axnames com.apple.finder`):
  - Window attributes: `AXFullScreen`, `AXFullScreenButton`, `AXMinimized`, `AXMain`, `AXFocused`, `AXPosition`, `AXSize`, `AXFrame`, `AXSections`, `AXIdentifier`, … Window action: only `AXRaise`.
  - Full-screen button actions: `AXPress`, `AXZoomWindow` and `AXShowMenu`.
  - **There is no tile-related AX attribute or action.**
- **verified**: The Window menu (via AX, `/tmp/nsv-research/out/axmenu com.apple.finder Window`) has:
  - "Move & Resize" with ids `_zoomLeft:`, `_zoomLeftAndRight:`, …
  - "Full Screen Tile" with "Left of Screen" (`_tileLeft:`) and "Right of Screen" (`_tileRight:`), all with `AXPress`.
  - The `_zoomLeftAndRight:` family ("Arrange Left & Right") tiles the two front windows *on the desktop*, not in a full-screen Space.
- **verified**: The macOS 27 symbolic-hotkey table contains the entries below (`/tmp/nsv-research/out/hotkeys`, via `SLSSymbolicHotKeyName`).

  | Index | Name | Default binding |
  |---|---|---|
  | 197 | `SplitViewFullscreen` | fn‑F |
  | 198 | `SplitViewWindowPicker` | fn‑⌃‑↓ |
  | 199 | `SplitViewMakeLeft` | fn‑⌃‑← |
  | 200 | `SplitViewMakeRight` | fn‑⌃‑→ |
  | 201 | `SplitViewNextWindow` | fn‑\` |
  | 202 | `SplitViewPreviousWindow` | fn‑⇧‑\` |
  | 203–208 | `SlideOver*` | — |
  | 257 | `WindowFullscreenTileLeftHalf` | unbound |
  | 258 | `WindowFullscreenTileRightHalf` | unbound |

  - Keyboard Settings exposes only "Full Screen Tile Left/Right" (unbound) and none of the `SplitView*` or `SlideOver*` names (`DefaultShortcutsTable.loctable` in `KeyboardSettings.appex`).
  - **inferred**: `SplitView*` and `SlideOver*` are latent, shared or iPad-style hotkeys that aren't wired to a user feature in Settings. Even if they work, triggering them means posting synthetic *keyboard* events and acts on the frontmost window, so they don't remove the "pick the partner" step.
- **inferred**: Every AppKit tile-join entry point is in-process. Nothing is reachable from another process via AX or Apple events except the `_tileLeft:` / `_tileRight:` menu actions.

---

## Avenue 5: Public API and Shortcuts (macOS 15–27)

- **verified**: No public NSWindow, Shortcuts or AppleScript API creates a two-app full-screen split. Apple's macOS 27 help documents only the green-button menu with "click the second app", Mission Control drags, and thumbnail drags (support page above). No WWDC26 Split View API was found (web search; macOS 27 coverage lists none).
- **verified**: The Shortcuts "Split Screen Apps" action is `WFSplitScreenAppAction`, with `splitScreenWindowsWithRatio:completionHandler:` and `beginMonitoringForWindowResizingWithLeftWindows:rightWindows:` (`dyld_info -section __TEXT __cstring …/ActionKit.framework/…/ActionKit`).
  - **inferred** from the method names, plus **verified** user report (https://developer.apple.com/forums/thread/720176): it resizes windows side by side and does *not* enter full-screen tiled mode.
- **verified**: macOS 15+ desktop tiling ("Arrange Left & Right", fn‑⌃‑⇧‑←/→) is public, keyboard and menu reachable, and AX-pressable. It is not a full-screen Space.

## Avenue 6: Tools that claim it

- **verified** (sources above):
  - SplitView Spoon and rig use an AX menu press plus a synthetic click.
  - The MacScripter solutions use cliclick or a `CGPostMouseEvent` click.
  - yabai has no split-view support and needs the scripting addition (SA) for spaces.
  - AeroSpace emulates workspaces.
  - Hammerspoon `hs.spaces` uses Mission Control AX for space operations and cannot move full-screen or tiled windows ("you cannot move the window of a full screen (or tiled) application to another space", `libspaces.m` docs).
- **inferred** (search: Keyboard Maestro forum, AppleInsider, TidBITS): Rectangle, Loop, Magnet, Moom, BTT, Raycast and Swish tile by resizing windows. None was found doing native two-app split without a click.
- **Gap**: No open-source or commercial tool was found that achieves it click-free.

---

## Verdict

**No known supported or private-but-permitted way exists** for a SIP-on, non-injecting, Developer ID app to create a native two-app full-screen Split View without a pointer click on the picker. The pieces that would do it are all out of reach:

- SkyLight tile and space mutation is gated by Dock-only entitlements or an in-process bridge, and has been tightened in macOS 14.5 and 15.
- Window-manager XPC requires private entitlements.
- Joining a tile Space is an in-process AppKit transition.
- The picker's candidates are real windows hit-tested by WindowServer, with no AX action.

The one untested gap is whether an AX press of app B's own "Full Screen Tile > Right of Screen", while A's picker is pending, joins A's Space.

## Approaches ranked by reliability

1. **AX menu press for A plus a synthetic click on B's picker thumbnail.** This is the known-working baseline (SplitView Spoon, rig, MacScripter). It is flaky because of timing and occlusion, and needs Accessibility; posting events needs Accessibility/PostEvent. macOS 14.1–27.
2. **AX press "Left of Screen" on A, then AX press "Right of Screen" on B while the picker is open.** No synthetic input at all. Unverified; probability unknown, plausibly low to medium. *Top click-free candidate.*
3. **AX press on A, then synthetic keyboard in the picker** (arrows/Return, or the latent `SplitView*` hotkeys). Avoids mouse clicks but is still synthetic input and unverified.
4. **Alternative UX that avoids native Split View**: "Arrange Left & Right" via AX menu (`_zoomLeftAndRight:`) or AX frame setting. Fully reliable and public, but not a full-screen Space.
5. **Private SLS tile and space calls from our connection.** Expected to be rejected or to desync. Unsafe and not recommended.
6. **Dock injection (yabai-style).** Excluded: requires SIP partly off.

## Next experiment: test candidate #2 (no synthetic input)

**Goal.** Find out whether AX-pressing B's "Full Screen Tile > Right of Screen" while A's tile picker is pending puts B into A's tile Space.

**Touches.** Two throwaway windows only: a new untitled TextEdit document (A) and a new untitled Script Editor document (B). The experiment creates one temporary full-screen Space, which goes away when both windows exit full screen. It changes no settings or defaults and uses no SLS mutators.

**Steps.** Run this with the user's consent, at a quiet moment, on one display.

1. Open one untitled TextEdit window and one untitled Script Editor window on the current desktop. Leave both unsaved and empty.
2. Record the baseline with a read-only call: `SLSCopyManagedDisplaySpaces(SLSMainConnectionID())`, written to `/tmp/nsv-research/out/spaces-before.plist`.
3. AX: activate TextEdit (`AXFrontmost`=true on the app element), then press `Window > Full Screen Tile > Left of Screen` (identifier `_tileLeft:`).
4. Wait until TextEdit's window reports `AXFullScreen == true` (poll every 100 ms for up to 3 s). The picker is now showing on the right.
5. AX, with no activation and no clicks: press Script Editor's `Window > Full Screen Tile > Right of Screen` (`_tileRight:`) through its menu-bar AX tree.
6. After 2 s, read `SLSCopyManagedDisplaySpaces` again into `spaces-after.plist`, and read both windows' `AXFullScreen`, `AXPosition` and `AXSize`.

**Success criterion.** Exactly one new non-user Space whose window list contains both window IDs, with TextEdit at x≈0 and Script Editor at x≈screenWidth/2, both `AXFullScreen=true`.

**Other outcomes to record.**
- The picker is still showing.
- B got its own full-screen Space.
- A dropped back to the desktop.

**Undo.**
- Press `Window > Exit Full Screen` via AX on each window, or set `AXFullScreen=false`.
- If the picker is still showing, the user presses Esc (or clicks the empty half) to cancel it. The tile Space is destroyed automatically when its windows leave.
- Close both untitled documents without saving.
- If anything is left over, remove the stray Space with Mission Control's close button. `spaces-before.plist` shows the expected end state.
