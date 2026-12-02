# Plan: Split screen padding

## Problem statement

A split gesture places its two apps' windows edge to edge. They fill the area between the menu bar and the Dock, and meet in the middle with no gap. The user cannot leave space around them. Windows that touch the screen edges and each other look cramped, and the user has no way to see the desktop around them.

## Solution

The settings window's first group gets a *Split screen padding* row, right after the five gesture rows. It shows only while at least one gesture holds two apps. The row holds a number, in points, and a menu of four quick choices: *None* (0), *Small* (8), *Medium* (16) and *Large* (24). The user can also type any whole number from 0 to 100. The menu and the field are both deliberate, as the user asked: the menu gives the common values in one click, and the field takes any value.

Every split gesture uses the padding. It leaves that many points free between the windows and each edge of the usable area, and between the two windows. The default is 0, which keeps today's placement.

## Requirements

### R1. The padding row shows only while a split gesture exists
The settings window MUST show the *Split screen padding* row in its first group, right after the gesture rows, while at least one gesture holds a second app. While no gesture holds a second app, the row MUST NOT show.

#### Scenario: Adding the first second app
- **GIVEN** no gesture holds a second app, and the settings window is open
- **WHEN** the user adds Safari as the 1-finger gesture's second app
- **THEN** the *Split screen padding* row appears right after the gesture rows, before *Animate app launch*

#### Scenario: Removing the last second app
- **GIVEN** only the 1-finger gesture holds a second app
- **WHEN** the user removes it with the minus button
- **THEN** the *Split screen padding* row disappears

#### Scenario: Two split gestures, one removed
- **GIVEN** the 1-finger and 3-finger gestures each hold a second app
- **WHEN** the user removes the 1-finger gesture's second app
- **THEN** the row still shows

### R2. The row shows the padding in points
The row MUST show the label "Split screen padding" on the left. On the right it MUST show the current padding as a whole number in an editable text field. The field MUST always show its border, MUST be about 44 pt wide, and MUST right-align the number. "pt" MUST follow the field as plain text, outside it. A menu button with the 20 pt chevron badge the other pickers use MUST follow, 12 pt after "pt".

#### Scenario: Default value
- **GIVEN** a user who has never set the padding
- **WHEN** the row shows
- **THEN** the field reads 0, followed by "pt"

### R3. The menu offers four quick choices
The menu button MUST open a menu with four items, titled exactly "None", "Small (8 pt)", "Medium (16 pt)" and "Large (24 pt)". They stand for 0, 8, 16 and 24 pt. Picking one MUST set the padding to its value and show that value in the field. The menu MUST tick the choice whose value equals the current padding, and tick none when no choice matches.

#### Scenario: Picking Medium
- **GIVEN** the padding is 0
- **WHEN** the user picks "Medium (16 pt)"
- **THEN** the field reads 16 and the padding is 16 pt

#### Scenario: A typed value matching a choice
- **GIVEN** the user typed 8 in the field and pressed Return
- **WHEN** the user opens the menu
- **THEN** "Small (8 pt)" is ticked

#### Scenario: A typed value matching no choice
- **GIVEN** the user typed 12 in the field and pressed Return
- **WHEN** the user opens the menu
- **THEN** no choice is ticked

### R4. The field takes any whole number from 0 to 100
The user MUST be able to type a number in the field. Typed text MUST take effect when the user presses Return, when focus leaves the field, when the user opens the menu, and when the settings window closes. A number with a fraction MUST round to the nearest whole number: 12.5 becomes 13. A number above 100 MUST become 100, and a number below 0 MUST become 0. Anything else that is not a number, such as "abc" or "16 pt", or an empty field, MUST restore the previous padding.

#### Scenario: Typing a custom value
- **GIVEN** the padding is 0
- **WHEN** the user types 12 and presses Return
- **THEN** the padding is 12 pt

#### Scenario: Above the limit
- **GIVEN** the padding is 16
- **WHEN** the user types 250 and presses Return
- **THEN** the field reads 100 and the padding is 100 pt

#### Scenario: Below zero
- **GIVEN** the padding is 16
- **WHEN** the user types -5 and presses Return
- **THEN** the field reads 0 and the padding is 0 pt

#### Scenario: A fraction
- **GIVEN** the padding is 0
- **WHEN** the user types 12.5 and presses Return
- **THEN** the field reads 13 and the padding is 13 pt

#### Scenario: Not a number
- **GIVEN** the padding is 16
- **WHEN** the user types "abc" and leaves the field
- **THEN** the field reads 16 and the padding stays 16 pt

#### Scenario: An empty field
- **GIVEN** the padding is 16
- **WHEN** the user clears the field and presses Return
- **THEN** the field reads 16 and the padding stays 16 pt

#### Scenario: Closing the window without Return
- **GIVEN** the padding is 0
- **WHEN** the user types 24, closes the settings window without pressing Return, and fires a split gesture
- **THEN** the gesture uses 24 pt

### R5. The padding is kept
The padding MUST be saved at once when it changes, and MUST survive quitting and reopening the app and a restart. It MUST be kept while the row is hidden: removing the last split gesture and later adding one shows the same value again.

#### Scenario: Relaunch
- **GIVEN** the user set the padding to 16
- **WHEN** the app quits and opens again
- **THEN** the row reads 16 and split gestures use 16 pt

#### Scenario: Hidden and shown again
- **GIVEN** the padding is 16 and only the 1-finger gesture holds a second app
- **WHEN** the user removes that second app, then adds a second app to the 2-finger gesture
- **THEN** the row shows again and reads 16

### R6. Settings work across versions
This version MUST open settings saved by version 1.2.0 with the padding at 0 and every earlier setting kept. Version 1.2.0 MUST open settings saved by this version with every gesture and switch as saved. When this version opens those settings again, the padding MUST still be what was saved.

#### Scenario: Settings from the released version
- **GIVEN** settings saved by version 1.2.0
- **WHEN** this version opens them
- **THEN** every earlier setting is kept and the padding is 0

#### Scenario: Settings opened by the released version
- **GIVEN** this version saved settings with the padding at 16
- **WHEN** version 1.2.0 opens them
- **THEN** every gesture and switch is as saved

#### Scenario: Going back to 1.2.0 and forward again
- **GIVEN** this version saved settings with the padding at 16
- **WHEN** the user opens version 1.2.0, quits it, and opens this version again
- **THEN** the row reads 16 and split gestures use 16 pt

### R7. A split gesture leaves the padding around and between its windows
With the Accessibility permission, a split gesture MUST place both windows inside the usable area of the display under the pointer, shrunk by the padding on every side. The two windows MUST be the padding apart. Both windows MUST have the same height: the usable height minus twice the padding. The remaining width, the usable width minus three times the padding, MUST be split between the two windows. Coordinates in this plan are in points, with the origin at the top-left and y growing downward.

The left window takes the extra point when the remaining width is odd. This rule is today's behaviour and does not change. With padding 0, placement is today's placement and does not change.

#### Scenario: Padding 16 on a display with the Dock at the bottom
- **GIVEN** the padding is 16, and the usable area of the display under the pointer is 1512 × 900 pt at (0, 37)
- **WHEN** the split gesture holding Notes and Safari fires
- **THEN** Notes's window is 732 × 868 pt at (16, 53)
- **AND** Safari's window is 732 × 868 pt at (764, 53)

#### Scenario: Odd remaining width
- **GIVEN** the padding is 8, and the usable width is 1511 pt
- **WHEN** the split gesture fires
- **THEN** the left window is 744 pt wide and the right window 743 pt, 8 pt apart

#### Scenario: Padding 0
- **GIVEN** the padding is 0, and the usable area of the display under the pointer is 1512 × 900 pt at (0, 37)
- **WHEN** the split gesture holding Notes and Safari fires
- **THEN** Notes's window is 756 × 900 pt at (0, 37)
- **AND** Safari's window is 756 × 900 pt at (756, 37)

#### Scenario: A second display
- **GIVEN** the padding is 16, and the pointer is on a second display whose usable area is 1920 × 1055 pt at (1512, 25)
- **WHEN** the split gesture holding Notes and Safari fires
- **THEN** Notes's window is 936 × 1023 pt at (1528, 41)
- **AND** Safari's window is 936 × 1023 pt at (2480, 41)

### R8. Every placement uses the padding in force when the gesture fired
Every window a split gesture places, at once or later, MUST use the padding in force when the gesture fired. Any window a split gesture places later MUST go in its padded half for that padding. A change of padding MUST NOT move windows already on screen; it takes effect at the next fire.

#### Scenario: A launching app
- **GIVEN** the padding is 16, and Safari is not running
- **WHEN** the split gesture holding Notes and Safari fires and Safari's first window shows
- **THEN** Safari's window is placed in the right half with 16 pt around it

#### Scenario: Changing the padding while an app launches
- **GIVEN** the padding is 16, and Safari is not running
- **WHEN** the split gesture holding Notes and Safari fires, and the user sets the padding to 24 while Safari launches
- **THEN** Safari's window is placed in the right half with 16 pt around it

#### Scenario: Changing the padding while windows are placed
- **GIVEN** a split gesture placed Notes and Safari with padding 0
- **WHEN** the user sets the padding to 24
- **THEN** neither window moves until the next split gesture fires

### R9. A window that cannot fit keeps its outer top corner
When a window cannot take its padded half's size, it MUST take the closest size it allows, as today. Its top outer corner MUST sit at the padded half's top outer corner: the top-left corner for the left window, the top-right corner for the right window. It MAY extend past its half toward the centre and the bottom, over the gap and the other window.

#### Scenario: A minimum width wider than the padded half
- **GIVEN** the padding is 24, and Safari's window cannot be narrower than 800 pt while its padded half is 700 pt wide
- **WHEN** the split gesture fires
- **THEN** Safari's window is 800 pt wide and its right edge is 24 pt from the usable area's right edge
- **AND** its top edge is 24 pt below the usable area's top

### R10. Without the Accessibility permission, no window moves
Without the Accessibility permission, the settings window MUST still show the *Split screen padding* row while a split gesture exists. A split gesture MUST bring both apps to the front and MUST NOT move any window, as today.

#### Scenario: No Accessibility permission
- **GIVEN** the app lacks the Accessibility permission, the padding is 16, and the 1-finger gesture holds Notes and Safari
- **WHEN** the user opens the settings window, then fires the gesture
- **THEN** the *Split screen padding* row shows and reads 16
- **AND** Notes and Safari come to the front, and neither window moves

## Non-goals

- **Full-screen split.** Putting both apps into one full-screen Space is left out.
- **Padding per gesture.** One padding applies to every split gesture, as the user chose.
- **Separate outer and inner padding.** One value sets both.
- **Re-placing windows when the padding changes.** The new value applies at the next fire.
- **Padding for one-app gestures.** A one-app gesture moves no window today, and still moves none.
- **Following macOS's own tiling margins setting.** The padding is the app's own setting.
- **Padding above 100 pt or in fractions of a point.**

## Design references

The user asked for a single row in the first group, not a separate group. These references still give its look.

1. **The chevron badge** (Figma node `2241:3727`, `https://www.figma.com/design/EB5ptBWZnAot7J3vx3cYLw/Trackpad-App?node-id=2241-3727`). Files: `.temp/figma/2241-3727.png`, `.temp/figma/2241-3727.txt`, `.temp/figma/gearshape.circle.fill.svg`, `.temp/figma/minus.circle.fill.svg`. The badge is 20 × 20 pt, fully round, filled `rgba(0,0,0,0.08)`. Its SF Symbol `chevron.up.chevron.down` is SF Pro Bold 10 pt, `rgba(0,0,0,0.85)`.
2. **Form group rows** (Figma node `2263:5200`, `https://www.figma.com/design/EB5ptBWZnAot7J3vx3cYLw/Trackpad-App?node-id=2263-5200`). Files: `.temp/figma/2263-5200.png`, `.temp/figma/2263-5200.txt`. The *Split screen padding* row follows its one-line rows, such as *Hide background apps*:
   - Row minimum height 42 pt, padding 16 pt top and bottom.
   - The label is SF Pro Medium 13 pt on a 16 pt line, `rgba(0,0,0,0.85)`, on the left.
   - The right side holds a value text, SF Pro Medium 13 pt, right-aligned, then 12 pt to a 20 pt chevron badge as above, as in *Top left* and its badge.
   - The group has a fill of `rgba(0,0,0,0.03)`, 14 pt horizontal padding and a 12 pt corner radius.

## Implementation Decisions

The padding is one value. The user sets it in the settings window, the model captures it when a split gesture fires, and the window placer turns it into rectangles. Nothing else changes: the placing sequence, the launch watch, the focus rule and the settings record stay as they are.

### The padding as a value (R3, R4, R7)

- A new value type in `LauncherCore`, `SplitPadding`: a whole number of points from 0 to 100, by construction. It is built from any integer by clamping, so no padding outside the range exists anywhere, the port and the saved value included. Its default is 0.
- **The typed-text rule** is its failable initializer from text, a pure function:
  - A number is: optional spaces around it, an optional minus sign, digits, and optionally a full stop followed by digits. Nothing else is a number: no exponent, no plus sign, no unit, no comma, no empty text.
  - A number rounds to the nearest whole number, a half away from zero, and is then clamped to 0–100. It is clamped before it becomes an integer, so a number of any length gives 100 and never a crash.
  - Text that is not a number gives no padding.
- **The four choices** are a small enumeration beside it: none 0, small 8, medium 16, large 24. A padding answers which choice equals it, or none.
- `Copy` gains the row's title "Split screen padding", the unit "pt" and the four menu titles, exactly as R3 writes them.

### The model (R1, R3, R4, R5, R8, R10)

`Launcher` gains one observed value, one derived flag and two intents.

- `splitPadding`: the padding in force. It is read from the store when the model is built.
- `showsSplitPadding`: true while any gesture's assignment holds a second app, a missing one included. It depends on nothing else: not on the Accessibility permission, and not on the padding.
- `setSplitPadding(_:)`, the menu's intent. An equal padding does nothing. Otherwise the model takes it and saves it at once.
- `setSplitPadding(typed:)`, the field's intent. It applies the typed-text rule. A number goes through the first intent. Anything else changes nothing and saves nothing. It answers the padding now in force, which is what the field then shows.
- Neither intent places a window, calls a port or touches the pending placements. So a change never moves a window on screen.
- **A fire captures the padding.** When a split gesture fires with a display to place on, the model stores the padding in force beside the display, in its record of that gesture's pending placements. Every half that record hands out carries that padding: the two placed at once, a launching app's first window, and a followed app's window. A later change of the setting does not reach the record. The next fire makes a new one.

### Across the port (R7, R8, R10)

- `ScreenHalf` gains the padding: "the left half of that display's usable area, with this padding". `placeFrontWindow(of:in:)` keeps its shape.
- `ScreenHalf`'s initializer has no default padding, so every call site names one and none can forget it.
- Without the Accessibility permission the model reads no display and makes no record of pending placements, as today. So no half exists and nothing is placed.

### The placer's rectangles (R7, R9)

- `SplitHalves` takes the padding. The usable area is trimmed inward to whole points, as today. Then, with padding p, usable width W and usable height H:
  - both rectangles start p below the usable area's top and are H − 2p tall;
  - the left one starts p from the usable area's left edge and is ⌈(W − 3p) / 2⌉ wide;
  - the right one starts p after the left one's right edge and takes the rest of W − 3p, so it ends p before the usable area's right edge.
  - With p = 0 these are today's rectangles.
- The placing sequence does not change. It already puts a window at its rectangle's origin, and moves a right window whose width differs so that its right edge meets the rectangle's. With padded rectangles that is R9: the top outer corner of the padded half.
- The placer remembers the frame its last placing left, per process and per half, so that an oversize window still there is left alone. The half it compares now includes the padding. So a frame remembered under one padding is never trusted under another, and the first fire after a change places every window again.
- **The focus side does not change.** The side the pointer is over is still decided by the middle of the unpadded usable area. That line lies inside the gap between the padded halves for every padding.
- The rule needs a usable area at least 3p + 2 pt wide and 2p + 1 pt tall, which is 302 × 201 pt at the largest padding. No display macOS drives is that small, so no guard is added.

### Saving (R5, R6)

- The padding is saved under a key of its own, `splitScreenPadding`, as an integer, beside the settings record: one synchronous write, on a change only. It is not a field of the record.
- Why beside the record: version 1.2.0 rewrites the whole record, from the fields it knows, whenever it saves any setting. A padding inside the record would be dropped by that save, and R6 asks that the padding still be what was saved. A key 1.2.0 does not know is never rewritten by it. The External trackpad corner and the Automatic updates switch are saved this way for the same reason.
- The settings record does not change at all, so 1.2.0 reads this version's record as its own.
- Reading: no key is 0; an integer is clamped to 0–100; any other value is 0. The key neither ends nor fakes a first run.

### The row (R1, R2)

- A new row in the first group, after the five gesture rows and before *Animate app launch*, present only while `showsSplitPadding` is true.
- It is a one-line row built as the gesture rows are: the title at the leading edge, a flexible gap, the padding control at the trailing edge, 48 pt tall. That height is reference 2's 16 pt above and below a 16 pt line. The field is taller than a text line, so it is centred and reaches into that padding, as the pickers' badges do.
- The title is the form's own text, as every other row's title is. That is how the window already draws reference 2's row labels.
- The control's badge ends at the row's trailing edge, 14 pt from the group's side. That is where reference 2 puts it, and where the plus button and the switches end.
- The shell's record of what decides the window's height gains whether the row shows. So the window refits when the row appears and when it disappears, by its own rule and not through the count of two-line gesture rows, which only happens to change at the same moments.

### The padding control (R2, R3, R4)

One AppKit view, bridged into the form as the second app picker is, laid out by its own frames. It is given the padding to show and two closures: one takes the field's text and answers the padding in force, the other takes a picked choice.

- **Layout**, left to right: the field, 44 pt wide; the unit "pt"; 12 pt; the menu button, 20 × 20 pt. The parts are centred on one line. The gap between the field and "pt" is one named constant; its value is an open question (see Further Notes).
- Both gaps are measured from the "pt" text itself, as the design measures them. A label's frame keeps a small inset around its text, so the layout takes that inset off each gap, as the app picker's layout does with its button's insets.
- **The field** is the system's bordered text field at its regular size, so its border always shows. The form's borderless field style is not used. It is editable, right-aligned, and shows the padding as plain digits.
- **Text style.** The number and "pt" use reference 2's value text style: the system font at 13 pt, medium, in the label colour. The label colour is the reference's 85% black in the light appearance the window is pinned to. "pt" is a plain label outside the field.
- **The menu button** is the plus button's control with another picture: a borderless system pop-up button that draws one 20 pt image, with no bezel and no arrow. First the plus button's class is made to take its picture and its label, with no change in behaviour. Then both buttons use it.
- **The badge** is drawn from reference 1: a 20 pt circle in the badge fill, with `chevron.up.chevron.down` at 10 pt bold, centred, in the label colour. The fill is the system colour the plus and minus buttons already use, which is the reference's 8% black in the light appearance.
- **The menu** is filled as it is about to open: the four choices in order, with the one equal to the padding ticked, or none. The button never selects an item, so the menu always opens with its first item over the button, as the plus button's menu does. AppKit places a pop-up menu from the button's selection before it asks for the items. A selection that followed the padding would be stale whenever opening the menu is what sends typed text.
- **A pick** sends the choice and shows its number in the field at once.
- **Typed text has one way in: the field's edit ending.** AppKit ends the edit on Return and when focus moves to another control. The control ends it itself on three pushes: its menu is about to open, its window stops being the key window, and the app is about to end.
  - A window that closes, minimises or hides stops being key, and so does one the user leaves for another app. These are R4's "the settings window closes" and "focus leaves the field".
  - *Quit Trackpad App* ends the app with the window open. That is the third push.
  - The control hears each push in the turn it is posted: a delegate call for the menu, plain observers for the other two. An awaited sequence of notifications would answer the app's end after the process is gone.
- **Escape in the field still closes the window.** While the field is edited, its editor gets Escape before the window does. So the control, as the field's delegate, answers the cancel command itself: it ends the edit and hands the command on to the window. It reads a command, not a key event.
- When an edit ends with text that differs from the number shown, the control sends the text and shows the answer in the field: the new number, the clamped number, or the old number for text that is not one. With nothing typed it sends nothing.
- **A render never wipes typed text.** The form re-renders for unrelated reasons, such as a finished app scan. A render writes the field only when its padding differs from the one the control last showed.
- The field and the menu button both carry the row's title as their accessibility label.
- The control handles no key event. It reads the field's text when an edit ends. The source scan's keyboard tokens stay banned, and no architecture decision changes.

### Opening the window leaves the field alone

When a window first becomes key, AppKit gives the keyboard focus to the first view that takes it. The field is the settings window's only such view. So on each opening from closed, once it has made the window key, the shell makes the window itself the first responder. The window then opens with no control focused, as it does today, and digits typed after opening change nothing until the user clicks the field.

### Docs

`docs/domain-model.md` gains *Split screen padding* and updates *Split to front*, *Settings window* and *Launch animation setting*. `docs/architecture.md` does not change.

## Testing Decisions

### Strategy

Three seams, all of kinds the repository already has. Each is the highest one that can see its behaviour.

- **`World`** (`LauncherKit/Tests/LauncherCoreTests/World.swift`): the real `Launcher` and the real settings store on a throwaway suite, over the in-memory adapters.
  - It observes whether the row shows, the padding in force, the saved key as a new process would read it, and the half each `placeFrontWindow` call got: side, display and padding.
  - It misses the rectangles and everything AppKit.
  - The new tests resemble `SplitPlacingTests.swift`, `SplitLateWindowTests.swift`, `SplitAssignmentTests.swift` and `HoldThumbSettingTests.swift` in `LauncherKit/Tests/LauncherCoreTests/`, and `MixedTrackpadsTests.swift` there for a key beside the record.
  - R6 needs "version 1.2.0". A frozen copy of 1.2.0's settings joins the frozen copies in `PersistenceTests.swift`. It is written from commit `50fb879` (Version 1.2.0) and never regenerated. It has its own copies of an assignment's and an app's saved forms and shares no type with the live settings, so a later change to them cannot change it. A helper beside `World.previousVersionSaves` runs it over the suite: it reads the `settings` key, changes a field, and writes back that key alone.
- **The placer** (`FrontWindowPlacer` over `ScriptedPlacing`, `LauncherKit/Tests/LauncherPlatformTests/`): the placer is asked to place an app in a half, on screens the test gives it.
  - It observes the frame each window ends at. That is the whole adapter path: screens, rectangles, the placing sequence, the remembered frame.
  - It misses the real Accessibility API and the real screens.
  - The new tests resemble the suite `FrontWindowPlacerInstanceTests` in `FrontWindowPlacerTests.swift`.
- **The padding control on a bench** (`LauncherKit/Tests/LauncherUITests/`): the control built and rendered the way SwiftUI does it, inside a borderless window that is never ordered in.
  - It observes the parts' frames, the field, the menu as it opens, what the control sends at each moment typed text must take effect, and what the field then shows. The bench's text closure answers through the real typed-text rule.
  - It misses the SwiftUI row around the control, real key presses and menu tracking, and AppKit's own pushes, such as a closing window ceasing to be key.
  - The new tests resemble `SecondAppPickerTests.swift` with `SecondPickerBench.swift`, and `GearBench.swift` for the window and for posting the notification the view listens to.

Nothing new is faked. The boundaries are the ones the in-memory adapters and `ScriptedPlacing` already stand in for: macOS's apps, displays and Accessibility calls.

**One proof per requirement.** R1 to R4 each join a rule a test can prove with something only the running window shows. Their test scenarios are the proof of record. The by-hand checks in S2's acceptance criteria are not a second proof. Plan 051 handled its pictures the same way. What rests on the by-hand checks alone:

- R1: that the row sits after the gesture rows and before *Animate app launch*, and that the form shows and hides it with the model's flag.
- R2: that the title is on the left and the control on the right, and that the field's border shows inside the real form.
- R3: that a pick in the real menu reaches the model.
- R4: that AppKit sends each moment for real: Return, Tab, the menu opening, the window closing, the app ending and Escape.

**Existing tests.** Every place where the split and placer suites build a `ScreenHalf` or a `SplitHalves` now names padding 0. Their expected values do not change. That is R7's "with padding 0, placement does not change", seen from the existing suite.

### Test scenarios

"The split world" is a `World` with Mail, Notes and Safari installed, Mail in front, Notes and Safari on the 1-finger gesture, started, the pointer on display 1 and the Accessibility permission granted, unless a row says otherwise. A half is written (side, display, padding). Fixtures A to E, the screens of T8 to T10, are under Further Notes.

| ID | Requirements | Seam | Given / When / Then | Source of truth for the expected value |
|----|--------------|------|---------------------|----------------------------------------|
| T1 | R5 | World | Given the split world with Notes and Safari running. When `setSplitPadding` is given 16. Then at once a fresh read of the suite holds the integer 16 under `splitScreenPadding`, and the bytes of the `settings` record are what they were before. When the process relaunches, starts, and the 1-finger gesture fires. Then `splitPadding` is 16, Notes is placed in (left, display 1, 16) and Safari in (right, display 1, 16). | R5 "Relaunch". The record's bytes: the padding is saved beside the record, which R6's round trip rests on |
| T2 | R6 | World | Given a suite that holds only a settings record encoded from the frozen copy of 1.2.0's settings: Notes and Safari on the 1-finger gesture, Mail on the 2-finger gesture, thumb corner *Bottom right*, and every switch flipped from its default. No `splitScreenPadding` key. When this version starts over it. Then every row, the corner and every switch read as the record says, and `splitPadding` is 0. | R6 "Settings from the released version" |
| T3 | R6 | World | Given this version with the same gestures, corner and switches set through the model's intents, and the padding set to 16. When the frozen copy of 1.2.0's settings decodes the saved record. Then it decodes, and every gesture's first and second app, the corner and every switch equal what was set. | R6 "Settings opened by the released version" |
| T4 | R6 | World | Given T3's world. When 1.2.0 saves a setting: its frozen copy reads the record, turns one switch back, and writes the `settings` key alone. Then this version relaunches, starts, and the 1-finger gesture fires. Then `splitPadding` is 16, both placements carry padding 16, that switch reads as 1.2.0 left it, and every other setting is as T3 set it. | R6 "Going back to 1.2.0 and forward again", in its harder form: 1.2.0 writes nothing when only opened and quit, so a save is the case that could drop the padding |
| T5 | R8 | World | (a) Given the split world with Notes running, Safari not, and padding 16. When the gesture fires, Safari finishes launching and its first window shows. Then Notes was placed in (left, display 1, 16) at the fire, and Safari is placed in (right, display 1, 16) when the window shows. (b) The same, with `setSplitPadding` given 24 between the fire and the window. Then Safari is still placed in (right, display 1, 16). (c) Given both apps running and padding 16. When the gesture fires, `setSplitPadding` is given 24, and a window of Safari then shows. Then the placements, in order, are exactly three: Notes in (left, display 1, 16), Safari in (right, display 1, 16), and Safari again in (right, display 1, 16). | R8 "A launching app" and "Changing the padding while an app launches"; R8's rule for any window placed later |
| T6 | R8 | World | Given the split world with both apps running and padding 0. When the gesture fires. Then its two placements carry padding 0. When `setSplitPadding` is given 24. Then no further placement and no further bring to front is recorded. When the gesture fires again. Then its two placements carry padding 24. | R8 "Changing the padding while windows are placed" |
| T7 | R10 | World | Given the split world without the Accessibility permission, padding 16, Notes running and Safari not. When the gesture fires, and then Safari's first window shows. Then one split bring to front holds Notes and Safari, no window placement is recorded at either moment, and the pointer's display is never read. | R10 "No Accessibility permission" |
| T8 | R7 | Placer | Given the case's screens, and Notes and Safari each with one resizable window somewhere else on screen. When Notes is placed in the left half and Safari in the right half of the case's display, with the case's padding. Then the windows' frames are: (a) fixture A, padding 16: Notes 732 × 868 at (16, 53), Safari 732 × 868 at (764, 53). (b) fixture A, padding 0: Notes 756 × 900 at (0, 37), Safari 756 × 900 at (756, 37). (c) fixture B, the second display, padding 16: Notes 936 × 1023 at (1528, 41), Safari 936 × 1023 at (2480, 41). (d) fixture C, padding 8: Notes 744 × 933 at (8, 41), Safari 743 × 933 at (760, 41), so the two are 8 pt apart. | R7's four scenarios. (d)'s y and height: R7's rule on fixture C, 33 + 8 and 949 − 16 |
| T9 | R9 | Placer | Given fixture D and padding 24, so each padded half is 700 pt wide. (a) Safari's window cannot be narrower than 800 pt. When it is placed in the right half. Then its frame is 800 × 901 at (648, 57): its right edge, 1448, is 24 pt from the usable area's right edge, 1472, and its top is 24 pt below the usable area's top, 33. (b) Notes's window cannot be narrower than 800 pt. When it is placed in the left half. Then its frame is 800 × 901 at (24, 57). | R9 "A minimum width wider than the padded half"; R9's rule for the left window |
| T10 | R8, R9 | Placer | Given fixture E, Notes with a resizable window and Safari with a window that cannot be narrower than 900 pt. When each is placed in its half with padding 0, and then again with padding 16, nothing moved in between. Then after the first round Notes is 756 × 949 at (0, 33) and Safari 900 × 949 at (612, 33). After the second, Notes is 732 × 917 at (16, 49) and Safari 900 × 917 at (596, 49): its right edge, 1496, is 16 pt from 1512. | R8 "it takes effect at the next fire"; R7's and R9's rules worked on fixture E |
| T11 | R1, R2 | World | Given a started world with Notes on the 1-finger gesture, Mail on the 3-finger gesture and no second app. Then `showsSplitPadding` is false. When Safari becomes the 1-finger gesture's second app. Then it is true, and `splitPadding` is 0. When that second app is removed. Then false. When both gestures hold a second app and the 1-finger gesture's is removed. Then still true. | R1's three scenarios; R2 "Default value" |
| T12 | R5 | World | Given padding 16 and only the 1-finger gesture holding a second app. When that second app is removed. Then `showsSplitPadding` is false, `splitPadding` is 16 and the suite still holds 16. When the 2-finger gesture gets a first and a second app. Then `showsSplitPadding` is true and `splitPadding` is 16. | R5 "Hidden and shown again" |
| T13 | R10 | World | Given the split world without the Accessibility permission, with padding 16, opened by hand. Then `showsSplitPadding` is true and `splitPadding` is 16. | R10 "No Accessibility permission" |
| T14 | R4 | World | One case per row of (padding before, typed text, padding after). When `setSplitPadding(typed:)` is given the text. Then its answer, `splitPadding` and the suite's saved value all equal the padding after. (a) (0, "12", 12); (16, "250", 100); (16, "-5", 0); (0, "12.5", 13); (16, "abc", 16); (16, "16 pt", 16); (16, "", 16). (b) (16, " 12 ", 12); (16, "1e2", 16); (16, "+5", 16); (16, "12,5", 16); (0, "100.5", 100); (16, "0.4", 0); (0, thirty nines, 100). | (a) R4's seven scenarios. (b) R4's rounding and limit rules for "100.5", "0.4" and the thirty nines; the plan's definition of a number for " 12 ", "1e2", "+5" and "12,5", which is an open question under Further Notes |
| T15 | R4 | World | Given the split world with both apps running and padding 0. When `setSplitPadding(typed:)` is given "24", and then the gesture fires. Then both placements carry padding 24. | R4 "Closing the window without Return": what the gesture uses once the text is in |
| T16 | R3 | World | For each choice. When `setSplitPadding` is given the choice's padding. Then `splitPadding` is 0 for none, 8 for small, 16 for medium, 24 for large, and the choice it answers is that one. When "12" is typed. Then it answers no choice. When "8" is typed. Then small. And `Copy`'s four menu titles are "None", "Small (8 pt)", "Medium (16 pt)" and "Large (24 pt)". | R3's rule and its three scenarios |
| T17 | R2 | Control bench | Given the control rendered with padding 0 and laid out at its own size. Then: the field reads "0", is editable, has its bezel on, is 44 pt wide and is right-aligned. A separate label reads "pt"; it is not editable, has no bezel, and starts after the field's trailing edge. The menu button is 20 × 20 pt, and its trailing edge is the control's. In the control drawn at 2 pixels per point, the badge's first painted column is 12 pt after the last painted column of "pt", within 1 pt. `Copy`'s row title is "Split screen padding". | R2; design references 1 and 2 for 20 × 20 pt and 12 pt |
| T18 | R2 | Control bench | Given the menu button drawn alone in the light appearance at 2 pixels per point. Then: it is painted 1 pt in from the midpoint of each edge and clear in each corner; 3 pt in from the left edge's midpoint the colour is black at 8%, within 2; the darkest pixel in the middle 8 × 12 pt is black at 85%, within 6. | Design reference 1: 20 × 20 pt, fully round, fill `rgba(0,0,0,0.08)`, chevrons `rgba(0,0,0,0.85)` |
| T19 | R3 | Control bench | (a) Given padding 0. When the menu is about to open. Then it holds four items titled "None", "Small (8 pt)", "Medium (16 pt)" and "Large (24 pt)" in that order, "None" alone is ticked, and the button is a pop-up, not a pull-down. (b) When "Medium (16 pt)" is picked. Then the pick closure receives padding 16 once and the field reads "16". (c) Given the user typed 8 and pressed Return. When the menu is about to open. Then "Small (8 pt)" alone is ticked. (d) Given the user typed 12 and pressed Return. Then no item is ticked. (e) Given the user typed 8 and pressed nothing. When the menu is about to open. Then "Small (8 pt)" alone is ticked. In (a), (c), (d) and (e) the button's selected item is the first. | R3's rule, "Picking Medium", "A typed value matching a choice" and "A typed value matching no choice"; (e) R4: opening the menu is one of its moments |
| T20 | R4 | Control bench | Given the control showing padding 16 in the bench's window. (a) For each of five moments: Return in the field; focus moving off the field; the menu about to open; the window ceasing to be key; the app about to end. Given the field holds typed "24" not yet sent. When the moment comes. Then, in the same turn, the text closure has received "24" exactly once and the field reads "24". (b) Typed "250" then Return: the field reads "100". "abc" then focus leaving: "16". An empty field then Return: "16". "12.5" then Return: "13". "-5" then Return: "0". (c) With nothing typed, each of the five moments sends nothing. (d) Given typed "2" not yet sent. When the control is rendered again with padding 16. Then the field still holds "2" and nothing is sent. (e) Given typed "24" not yet sent. When the field's editor is given the cancel command, as Escape gives it. Then the text closure receives "24" once, and the bench's window receives the cancel command once. | R4's list of moments, with "the settings window closes" read as under Implementation Decisions; R4's scenarios for what the field reads; (d) R4: typed text lasts until one of its moments; (e) the domain model's settings window, which Escape closes, and R4's "when the settings window closes" |
| T21 | R4, R7 | World | One case per saved value. Given a suite seeded with a settings record and that value under `splitScreenPadding`. When this version starts over it. Then `splitPadding` is: 100 for the integer 250; 0 for the integer −5; 0 for the text "16". | R4's limits, 0 to 100, which R7's rectangles rely on for every padding in force; the plan's reading rule for a value that is not an integer |

### Verified without a test

None. Every requirement has a test scenario.

## Further Notes

**Open questions for the user.** Each has a reading the plan follows until answered.

- **The gap between the field and "pt".** The design has no field, so the references and their raw context files give no value. The plan keeps it in one named constant and starts from 6 pt. That value is borrowed, not specified: it is the gap reference 1 puts between the two parts of one value, an app's icon and its name. The user gives the value.
- **The field's size and border.** The references give no field either. The plan uses the system's regular bordered text field unchanged, 44 pt wide as R2 says.
- **Escape while typing.** Escape closes the settings window today. The plan keeps that true inside the field: Escape closes the window, and by R4 the typed text takes effect. The other reading is that Escape first drops the typed text and a second Escape closes the window.
- **Quit Trackpad App and logout while typing.** The plan counts the app ending as the window closing, so the typed text takes effect. The other reading drops it.
- **What counts as a number.** R4 gives "12", "-5" and "12.5" as numbers, and "abc", "16 pt" and an empty field as not. The plan's rule also refuses "12,5", "+5" and "1e2", which restore the previous padding, and it accepts spaces around a number. The comma matters most: a Mac whose region uses a decimal comma types one from the number pad.
- **The weight of the number and "pt".** Reference 2 gives the value text as SF Pro Medium 13 pt, and the plan uses that. The app pickers' names are drawn by the system's pop-up button. If the two look different in the running window, S2 reports it and does not tune by eye.

**By-hand checks for S1**, on a Debug build. They show what the placer tests miss: the real Accessibility calls on real screens.

1. Give the 1-finger gesture Notes and Safari. Quit the app. Run `defaults write com.domasgru.TrackpadLauncherApp.debug splitScreenPadding -int 16`, then `make run`.
2. Fire the gesture. Expected: 16 pt of desktop shows on every side of the two windows and between them, measured in a capture of the screen. The windows are equally tall.
3. Quit the app. Run `defaults delete com.domasgru.TrackpadLauncherApp.debug splitScreenPadding`, then `make run`, and fire the gesture. Expected: the windows fill the usable area and meet in the middle, as on a build of `main`.

**By-hand checks for S2**, on a Debug build opened with `make run`.

1. With no second app on any gesture. Expected: no *Split screen padding* row. Add Safari as the 1-finger gesture's second app. Expected: the row appears between the 5-finger row and *Animate app launch*, and the window grows to fit it with no empty band and nothing cut off. Remove the second app. Expected: the row goes and the window shrinks.
2. With the row showing, capture the window on a Retina display: ⇧⌘4, Space, then ⌥-click the window. Expected, within half a point: the row is 48 pt tall; the title starts 14 pt from the group's side; the field is 44 pt wide with its border showing and the number at its right; "pt" follows the field; the badge is 20 pt across and ends 14 pt from the group's side. The badge starts 12 pt after the "pt" text ends, within 1 pt.
3. In the same capture, lay the badge beside an app picker's badge from a row above. Expected: the same size, fill and chevrons. Compare "pt" with an app picker's name. Expected: the same size and weight; if not, report it.
4. With a split gesture saved, click *Quit Trackpad App*, then run `make run`, so the window is shown for the first time in its process with the row in it. Expected: no focus ring on the field. Type a digit. Expected: nothing changes. Press Escape. Expected: the window closes.
5. Open the app, click the field, close the window and open the app again. Expected: no focus ring on the field.
6. Click the badge. Expected: the menu opens with its first item over the button and the four choices in it, the one equal to the padding ticked. Pick "Medium (16 pt)". Expected: the field reads 16. Fire the split gesture. Expected: 16 pt around and between the windows. Open the window and click the badge. Expected: "Medium (16 pt)" is ticked.
7. Type 12 in the field and, without Return, click the badge. Expected: the field reads 12 and no choice is ticked.
8. Type "abc" in the field and press Tab. Expected: the field reads the number it read before. Type "abc" again and click another app's window. Expected: the same.
9. Type 24 in the field and, without Return, close the window with its close button. Fire the split gesture. Expected: 24 pt around and between the windows. Open the window. Expected: the field reads 24.
10. Type 8 in the field and, without Return, press Escape. Expected: the window closes. Open it. Expected: the field reads 8.
11. Type 12 in the field and, without Return, click *Quit Trackpad App*. Open the app again. Expected: the field reads 12.

**Fixtures A to E.** Screens are given as the placer reads them: the primary display's frame, and a display's visible frame in AppKit's coordinates, where the origin is the primary display's bottom-left corner and y grows upward. "Usable area" is the same rectangle in the plan's coordinates.

- **A, Dock at the bottom.** Primary display 1512 × 982 at (0, 0). Its visible frame is 1512 × 900 at (0, 45): a 37 pt menu bar above and a 45 pt Dock below. Usable area: 1512 × 900 at (0, 37).
- **B, a second display.** Primary as in A. The second display's visible frame is 1920 × 1055 at (1512, −98). Its top is 982 − (−98 + 1055) = 25 pt below the primary display's top. Usable area: 1920 × 1055 at (1512, 25).
- **C, an odd width.** Primary display 1511 × 982 at (0, 0). Visible frame 1511 × 949 at (0, 0). Usable area: 1511 × 949 at (0, 33). With padding 8 the remaining width is 1511 − 24 = 1487: 744 and 743.
- **D, a narrow display.** Primary display 1472 × 982 at (0, 0). Visible frame 1472 × 949 at (0, 0). Usable area: 1472 × 949 at (0, 33). With padding 24 each padded half is (1472 − 72) / 2 = 700 pt wide and 949 − 48 = 901 pt tall; the left starts at (24, 57) and the right at (748, 57).
- **E, the suite's own screens.** Primary display 1512 × 982 at (0, 0). Display 1's visible frame is 1512 × 949 at (0, 0). Usable area: 1512 × 949 at (0, 33). With padding 16 each padded half is (1512 − 48) / 2 = 732 pt wide and 949 − 32 = 917 pt tall, starting at (16, 49) and (764, 49); the right one ends at 1496.

## Slices

Two slices. The second needs the model's value and intents from the first, and the two together read more code than one fresh context holds: the model, the store, the placer and their suites, then the settings form, the pickers and their benches.

### S1: A saved padding shapes every split placement

**What to build:** A padding saved for the app is what every split gesture uses. Both windows sit inside the usable area with that many points around them and between them. A window that shows later lands in its padded half for the padding the gesture fired with. A change waits for the next fire. No row exists yet: the value is set by tests, or by hand with `defaults write`. Settings saved by 1.2.0 open with padding 0. 1.2.0 opens this version's settings unchanged and never drops the padding.

**Blocked by:** None (can start immediately).

**Requirements:** R5 (saved at once, survives a relaunch), R6, R7, R8, R9, R10 (both apps come to the front and no window moves), R4 (no padding outside 0 to 100 is ever in force, whatever was saved).

**Test scenarios:** T1, T2, T3, T4, T5, T6, T7, T8, T9, T10, T21.

**Skills:** `macos-dev-workflow:swift-testing-pro`, `macos-dev-workflow:swift-concurrency`, `macos-dev-workflow:axiom-data`.

- [ ] T1 to T10 and T21 pass under `make test`.
- [ ] `make test` is green with the existing split, placer and persistence suites unchanged in what they expect: `SplitPlacingTests`, `SplitLateWindowTests`, `SplitFiringTests`, `SplitAssignmentTests`, `PersistenceTests`, `FrontWindowPlacerTests` and `SourcePolicyTests`. Only the places where they build a half or the two rectangles change, to name padding 0.
- [ ] The by-hand checks for S1 under Further Notes give their expected results.

### S2: The Split screen padding row

**What to build:** While a gesture holds two apps, the settings window's first group shows *Split screen padding* after the gesture rows: the number in a bordered field, "pt", and a menu button with the chevron badge. The menu sets None, Small, Medium or Large and ticks the one in force. The field takes any whole number from 0 to 100 by R4's rule, at Return, when focus leaves it, when the menu opens and when the window closes. The row goes when the last second app goes and comes back with the same value. Opening the window focuses nothing.

**Blocked by:** S1.

**Requirements:** R1, R2, R3, R4, R5 (kept while the row is hidden), R10 (the row shows without the permission).

**Test scenarios:** T11, T12, T13, T14, T15, T16, T17, T18, T19, T20.

**Skills:** `macos-dev-workflow:axiom-macos`, `macos-dev-workflow:axiom-swiftui`, `macos-dev-workflow:swift-testing-pro`.

- [ ] The plus button's class takes its picture and label, and `SecondAppPickerTests` passes unchanged, before the padding control is built on it.
- [ ] T11 to T20 pass under `make test`.
- [ ] `make test` is green, `SecondAppPickerTests`, `AppPickerTests` and `SourcePolicyTests` included.
- [ ] The by-hand checks for S2 under Further Notes give their expected results. The repository has no screenshot verification skill, so the capture in steps 2 and 3 is taken and measured by hand, as plan 051 did, against design references 1 and 2.
- [ ] The shell's fit record holds whether the row shows, and step 1's window grows and shrinks with the row.
- [ ] Any value the slice had to pick that the references lack is listed in its report, the gap between the field and "pt" first.
