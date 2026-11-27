# corrector

Fix the grammar of any text on your screen with one hotkey. Select text in any app, press **Win+Alt+J**, pick an action, and the result replaces your selection.

It runs a small AI model **on your own PC** through [Ollama](https://ollama.com). It is free, needs no account or API key, and your text never leaves your machine.

Actions in the menu: **Fix grammar**, **Make formal**, **Make shorter**.

## Setup

Windows 10 or 11 with [winget](https://learn.microsoft.com/windows/package-manager/winget/) (included in current Windows). You need about 7 GB of free disk space (Ollama is about 3 GB, the model 2.5 GB, plus the installer download) and a few minutes for the first download.

```powershell
git clone https://github.com/anshthakur0999/corrector.git
cd corrector
.\setup.cmd
```

No git? Click **Code > Download ZIP** on GitHub, extract it, and double-click `setup.cmd`. If Windows SmartScreen warns you, choose **More info > Run anyway**.

`setup.cmd` installs whatever is missing (Python, AutoHotkey v2, Ollama), downloads the model, adds the script to Windows Startup, and starts it. Approve the Windows permission prompt when it appears. It is safe to run again, and running it again fixes most problems (for example after you upgrade or remove Python).

## Use

1. Select text in any app (Notepad, browser, chat, ...).
2. Press **Win+Alt+J**. A menu appears at your mouse pointer.
3. Pick an action. Wait a few seconds, and the corrected text replaces your selection.

Made a mistake? Press `Ctrl+Z` in that app to undo. If anything goes wrong, nothing is pasted and your text is left alone.

## Customize

| What | How |
|---|---|
| Hotkey | In `corrector.ahk`, change the `$#!j::` line. `#` is Win, `!` is Alt, `^` is Ctrl, `+` is Shift. Then run `setup.cmd` again to reload. |
| Model | Change `MODEL` at the top of `corrector.py`, then run `setup.cmd` again to download it. |
| Prompts and actions | Edit `TASKS` in `corrector.py`, and the `Actions` list in `corrector.ahk`. |

### Choosing a model

`bench.py` runs the sentences in `cases.txt` through any model and prints accuracy and time per sentence. Add sentences from your own writing to `cases.txt` first.

```powershell
ollama pull qwen2.5:3b
python bench.py phi4-mini qwen2.5:3b
```

Results on a laptop CPU (Intel i7-1165G7, no GPU), 21 test sentences:

| Model | Exact matches | Avg time | Problem |
|---|---|---|---|
| gemma3:1b | 9 | 3.4 s | Answered questions instead of fixing them |
| qwen2.5:1.5b | 12 | 2.8 s | Answered questions, over-edited |
| qwen2.5:3b | 13 | 3.2 s | Obeyed a command inside the text |
| **phi4-mini** (default) | 16 | 3.4 s | Under-corrects some errors |

All models took about 3 seconds per sentence, so the smallest was not faster. Larger models should be more accurate but slower; I have not measured them.

## Limits

- Each paragraph is a separate model call: about 3-10 seconds on a CPU, longer for long selections. Selections over 4,000 characters are refused: select one section at a time. The first use after 30 idle minutes also reloads the model.
- A small model misses some errors (for example "since three years" or "thanks alot") and can occasionally follow instructions written inside your text.
- Windows apps running as administrator do not receive the paste.
- VS Code copies the whole line when nothing is selected, so select the text first.
- Terminals are not supported. Ctrl+C in a terminal stops the running program, so the hotkey does nothing in Windows Terminal or console windows. It cannot detect VS Code's built-in terminal, so do not use it there.

## Uninstall

1. Delete `Corrector.lnk` from the folder that opens with `Win+R`, then `shell:startup`, and exit the script from the AutoHotkey tray icon.
2. Optional: `winget uninstall Ollama.Ollama`, `winget uninstall AutoHotkey.AutoHotkey`, `winget uninstall Python.Python.3.12`.

## License

[MIT](LICENSE)

## How it works

`corrector.ahk` copies your selection, asks `corrector.py` to rewrite it, and pastes the result back. `corrector.py` sends the text to Ollama's local API with a strict prompt, then refuses output that looks wrong (empty, cut off, or much longer than the input) so it never replaces your text with garbage.
