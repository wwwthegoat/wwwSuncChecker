# WWW sUNC Checker

A small, clean sUNC-style checker for Roblox executors. It runs a set of function tests and shows what your executor **passes**, what **fails**, and what is **missing**.

**Made by WWW**

---

## Features

- Tests around 100 executor functions across 12 categories (Cache, Closures, Crypt, Debug, Filesystem, Input, Instances, Metatable, Miscellaneous, Scripts, WebSocket, Drawing)
- Three clear results per function:
  - **PASS**: exists and behaves correctly
  - **FAIL**: exists but errors or returns the wrong result (the reason is shown)
  - **MISS**: not found, including common aliases like `http_request` or `queueonteleport`
- Stacked pass/fail/missing bar and a score percentage
- Filter tabs with live counts, plus a search box
- Copy report button that exports the missing and failed list
- Draggable window, minimize and close buttons
- `RightShift` hides and shows the UI
- Monospace, flat design with easy-to-edit colors

## Usage

Paste this into your executor and run it:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/YOUR_USERNAME/YOUR_REPO/main/WWW_sUNC_Checker.lua"))()
```

Or copy the contents of `WWW_sUNC_Checker.lua` and run it directly.

The tests start automatically when the window opens. Press **run again** to re-test.

## Controls

| Action | How |
| --- | --- |
| Hide / show UI | `RightShift` |
| Move window | Drag the title bar |
| Filter results | Click a tab (All / Passed / Failed / Missing) |
| Search | Type in the search box |
| Export results | Click **copy report** |

## Screenshot

<!-- Add a screenshot here -->
![preview](preview.png)

## Customizing

All colors are in the `C` table in the UI section of the script, so you can retheme it in one place. Tests are added with the `add(category, name, testFunction, aliases)` helper.

## Notes

- This is a **sUNC-style** checker and **not** the official sUNC test suite. The score may not match the official number exactly, but it shows what your executor is missing.
- Some functions (`mouse1click`, `fireclickdetector`, `messagebox`, etc.) can't be tested safely, so they are only checked for existence.
- The `request` test makes one request to `httpbin.org`.
- The filesystem tests create and delete temporary files in your executor's workspace folder.

## Credits

**Made by WWW.**

If you use, modify or share this project, please keep credit to **WWW** and link back to this repository. Do not remove the credit header from the script or claim it as your own.

## License

Released under the MIT License. See [LICENSE](LICENSE). The copyright notice and credit must be kept in all copies and forks.
