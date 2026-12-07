# WWW sUNC Checker

A small, clean sUNC-style checker for Roblox executors. It runs a set of function tests and shows what your executor **passes**, what **fails**, and what is **missing**.

Made with ❤️ by **WWW**

![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)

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
- Draggable window with minimize and close buttons
- `RightShift` hides and shows the UI
- Monospace, flat design with easy-to-edit colors

## Usage

Paste this into your executor and run it:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/wwwthegoat/wwwSuncChecker/main/WWW_sUNC_Checker.luau"))()
```

Or copy the contents of `WWW_sUNC_Checker.luau` and run it directly.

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

![preview](preview.png)

## Customizing

All colors are in the `C` table in the UI section of the script, so you can retheme it in one place. Tests are added with the `add(category, name, testFunction, aliases)` helper.

## Notes

- This is a **sUNC-style** checker, **not** the official sUNC test suite. The score may not match the official number exactly, but it shows what your executor is missing.
- Some functions (`mouse1click`, `fireclickdetector`, `messagebox`, etc.) can't be tested safely, so they are only checked for existence.
- The `request` test makes one request to `httpbin.org`.
- The filesystem tests create and delete temporary files in your executor's workspace folder.

## Credits

Made with ❤️ by **WWW** (`wwwthegoat`)

If you fork, modify or redistribute this project, you must keep the original credit to **WWW** and the copyright notice in the script header.

## License

This project is licensed under the **GNU General Public License v3.0**. See the [LICENSE](LICENSE) file for the full text.

In short, you are free to use, study, modify and share this project, but:

- Any modified version you distribute must also be released under **GPL-3.0**
- You must make the source code available
- You must keep the original copyright and credit notices
- You must clearly state what you changed

Copyright (C) 2025 WWW
