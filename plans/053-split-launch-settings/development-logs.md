# Development logs: Split screen padding

## Specify
- Scope moved during the interview: a per-gesture gear button and dialog (with a full-screen switch and padding) → one *Split screen padding* row in the first group. The full-screen split was dropped after research (`research/native-split-view.md`): macOS offers no way to join two apps in one full-screen Space without simulated clicks on the tiling picker.
- prd-reviewer: R7 and Non-goals disagreed on when a new padding applies → R8 now captures the padding when the gesture fires, with a scenario for a change while an app launches.
- prd-reviewer: "leaves the field" was undefined → R4 names every commit point (Return, focus leaving, opening the menu, closing the window), with a close-without-Return scenario; R3 scenarios now press Return.
- prd-reviewer: R4 inputs under-specified → fractions round, other text and an empty field restore the previous value; scenarios for -5, 12.5 and empty.
- prd-reviewer: padding-0 scenario had no numbers, no non-zero origin case → exact frames for padding 0 and a second display at (1512, 25); coordinate convention stated.
- prd-reviewer: R5 bundled persistence and compatibility, downgrade untested → split into R5 and R6, with downgrade and round-trip scenarios.
- prd-reviewer: no rule without Accessibility → new R10.
- prd-reviewer: R8 understated overflow → R9 retitled "keeps its outer top corner", allows overlap toward the centre and bottom.
- prd-reviewer: field look and menu titles ambiguous → R2 fixes the bordered field, "pt" outside, badge 12 pt after; R3 quotes exact titles.
- prd-reviewer: menu plus field could be YAGNI → kept, recorded as the user's deliberate choice in Solution.
- prd-reviewer: added non-goal "Separate outer and inner padding"; removed the dead dialog reference and the API rationale from Non-goals.
- prd-reviewer: confirmed against code that the odd point goes left and an oversized right window anchors at the right edge today (`FrontWindowPlacer.swift` `SplitHalves`, lines 162-167), so R7 and R9 hold at padding 0.

## Plan
- Decided before review: the padding is saved under its own key beside the settings record, not inside it. 1.2.0 rewrites the whole record when it saves any setting, which would drop a field it does not know, and R6 asks that the padding still be what was saved.
- plan-reviewer: no critical finding; the arithmetic of T8 to T10 and fixtures A to E checked out.
- plan-reviewer: a menu pick was never checked end to end → by-hand step 6 picks Medium, fires the gesture and reopens the window.
- plan-reviewer: the "no focus on opening" step could not fail, since AppKit picks a first focus only at a window's first showing in a process → the step now starts a fresh process with the row already in the window, and a second step reopens after a click in the field; the shell resets the first responder after it makes the window key.
- plan-reviewer: the menu could open from a stale selection, since AppKit places a pop-up menu from the selection before it asks for the items → the button never selects an item, so the menu always opens with its first item over the button, as the plus button's does; T19 checks the selection and a typed-but-unsent 8.
- plan-reviewer: Escape may never reach the window while the field is edited → the control answers the cancel command: it ends the edit and hands the command to the window; T20(e) and by-hand step 10 cover it.
- plan-reviewer: an awaited notification sequence would answer the app's end too late → the control hears its pushes in the turn they are posted, and T20 asserts in that turn.
- plan-reviewer: S1's "same keys" criterion could not fail → dropped; T1 now checks that setting the padding leaves the record's bytes unchanged.
- plan-reviewer: T5(c) could pass on the placement made at the fire → it asserts the three placements in order.
- plan-reviewer: T17 measured the 12 pt between frames, about 2 pt more than the eye sees → both gaps are measured from the "pt" text, and T17 measures painted columns.
- plan-reviewer: the refit relied on the count of two-line rows changing at the same moments → the shell's fit record gains whether the row shows.
- plan-reviewer: the 4 pt starting gap was a vertical gap in the reference → starts from 6 pt, the icon-to-name gap of reference 1, stated as borrowed; still an open question.
- plan-reviewer: "+5" and "1e2" were the plan's rule, not R4's → the open question is now "what counts as a number" and names them with the comma.
- plan-reviewer: the frozen 1.2.0 copy could drift through shared types → it has its own copies of an assignment's and an app's saved forms.
- plan-reviewer: the defensive reading rule had no test → T21 seeds 250, −5 and a text value.
- plan-reviewer: T20(d)'s second half tested a state that cannot happen → dropped.
- plan-reviewer: "focus leaves the field" was never checked in the running window → by-hand step 8 (Tab, and another app's window); the Strategy lists what rests on by-hand checks alone.
- plan-reviewer: one existing test builds the rectangles outside a helper → the wording now says every place they are built.

## Implement
- plan review: focus reset ran before the window was key, so the field could still take focus on activation → the shell clears the first responder in `windowDidBecomeKey` after an opening from closed (by-hand steps 4 and 5 confirm it).
- plan review: T16 bypassed `Launcher`; T17 allowed 2 pt of overlap; T18 checked alpha only → T16 goes through `setSplitPadding(typed:)`, T17 asserts no overlap, T18 asserts the chevron is black.
- standards: `!` inside `#expect` and force-unwraps in the new tests → `== false` and `#require`.
- standards: string-switched `happen(_:)` with a `default: terminate()` → `SplitPaddingBench.Moment` enum, T20 parameterized over its cases.
- standards: menu choice stored as an Int tag; padding numbers typed twice in `Copy` → `representedObject` holds the choice; titles built from the choice's points.
- standards: zero padding spelled three ways; fixtures named `a`–`e`; plist encoder set up three times; 1.2.0 fixture inside `PersistenceTests`; a looping choices test → `.zero` everywhere, descriptive fixture names, `Fixtures.binaryPlist`, `Version120Settings.swift`, parameterized tests.
- Finish gate: T4 fired the 1-finger gesture with a thumbless tap, which main's c90532d no longer allows (one finger fires only under the thumb) → T4 taps with the thumb in its saved bottom-right corner; assertions unchanged.
