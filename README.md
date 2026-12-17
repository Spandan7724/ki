# ki

A small popup for asking questions about text. Highlight text anywhere on your desktop (a
line of your code, a compiler error, a sentence in the docs), press **Ctrl+Space**, and
ask about it, or press **Enter** to have it explained. ki explains and asks you
questions back; it gives a fix only when you ask for one, and then **Ctrl+Enter** pastes
it over your selection. **Esc** closes it and nothing is left behind.

ki is one native Rust binary

## Requirements

- **Hyprland** 0.57 or newer (Lua config), started through **uwsm** or anything else that
  activates `graphical-session.target` (needed for start at login)
- `wl-clipboard` (`wl-paste`, `wl-copy`) and `wtype`
- a Secret Service keyring (GNOME Keyring or KeePassXC) is recommended for API keys;
  without one, keys go to `~/.local/share/ki/auth.json` (readable only by you)
- to build: `rustup` (the repository pins Rust 1.100.0; rustup installs it on first build)

On Arch Linux: `sudo pacman -S wl-clipboard wtype gnome-keyring rustup`.

## Install

```sh
git clone <this repository> ki
cd ki
./install.sh
```

`install.sh` builds the release binary, installs it to `~/.local/bin/ki` and adds
**ki** to your app launcher. That's the only command you need.

### Windows (new; tested in a Windows 11 VM so far)

Needs Windows 10 or 11, `rustup`, and the Visual Studio Build Tools with "Desktop
development with C++". Then, in PowerShell:

```powershell
git clone <this repository> ki
cd ki
powershell -ExecutionPolicy Bypass -File install.ps1
```

`install.ps1` builds ki, installs it to `%LOCALAPPDATA%\Programs\ki` and adds it to
the Start menu. Open **ki** from the Start menu; setup works as below (start at login
uses the `Run` registry key). On Windows:

- the selection is read through UI Automation. Apps that don't offer it get a Ctrl+C,
  with your clipboard put back afterwards, except in terminals (where Ctrl+C stops the
  running program) and while Shift, Alt or Win is held
- the card is opaque: nothing blurs what's behind it yet

## Setup is automatic

Open **ki** from your app launcher. A small card asks for three things:

- **Shortcut** (default `ctrl space`): Enter, then press the combination you want
- **Model**: pick one (there is no default); providers without a key show `add key`
- **Start at login**: Enter turns it on

From then on, the shortcut opens the popup in any app. Nothing in your config files is
edited. What ki does to your session:

- **Shortcut and blur:** applied to the running Hyprland session with `hyprctl eval`
  (a runtime `hl.bind` and an `hl.layer_rule` for namespace `ki`) each time ki
  starts, and again after `hyprctl reload`.
- **Start at login:** a systemd user service, `~/.config/systemd/user/ki.service`
  (`WantedBy=graphical-session.target`).
- **Launcher entry:** `~/.local/share/applications/ki.desktop`.

To remove all of it, open settings (`Ctrl+,` in the popup) and choose **Remove from this
computer**. Your settings and keys stay; delete
`~/.config/ki` and `~/.local/share/ki` too if you want them gone.

**About Ctrl+Space:** while ki runs, Hyprland takes Ctrl+Space from every app (Zed
uses it for completions and "stage all"). Pick another shortcut in settings if you need
it. Hyprland doesn't tell left and right Ctrl apart.

## Using it

| Key                     | In the popup                                                               |
| ----------------------- | -------------------------------------------------------------------------- |
| `Enter`                 | ask, or explain the selection when nothing is typed                        |
| `Ctrl+Enter`            | replace the selection with the proposed fix (shown only when there is one) |
| `Esc`, or click outside | close                                                                      |
| `Ctrl+,`                | settings                                                                   |
| `Ctrl+D`                | detach the project (when one is shown at the right of the input)           |
| `Backspace`             | with nothing typed, drop the quoted selection (before you ask)             |

**Replace** behaves exactly like a manual paste: the fix goes to the clipboard, focus
returns to your window, and ki sends Ctrl+V. Editable fields get it, read-only places
ignore it, and the text stays on the clipboard either way. Ctrl+Z undoes it.

**Your project.** When the selection comes from a coding project, ki finds it (from
the window's working folder, a file name in the title, or the selected text itself) and
the agent may read files there. Its tools are read-only; it can't write or run anything.
A sentence in the docs, highlighted shortly after you worked in a project, can be
connected to your code.

## Providers and keys

Choose the model in settings (`Ctrl+,`): type to filter, `↑`/`↓` and `Enter` to choose,
`←`/`→` for the reasoning level.

| Provider                                                   | How to connect                                                                                                                                                                                       |
| ---------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ChatGPT plan (Go, Plus, Pro, Business)                     | `ChatGPT plan · sign in` in settings opens the browser. Uses OpenAI's official "Sign in with ChatGPT" for open-source apps; this is a **preview**, and plan limits apply                             |
| Anthropic, OpenAI, Gemini, Inception, OpenCode Go          | `<Provider> · add key` in settings, then paste the key                                                                                                                                               |
| OpenRouter, Groq, DeepSeek, Mistral, Cerebras, Moonshot AI | the same                                                                                                                                                                                             |
| Ollama, LM Studio                                          | nothing; they appear when they're running                                                                                                                                                            |
| **Any OpenAI-compatible endpoint**                         | `Add OpenAI-compatible endpoint` in settings: a name, the base URL (e.g. `https://api.groq.com/openai/v1`) and a key (empty for local servers). ki lists its models; if it can't, type a model id |

Keys are resolved in this order: the keyring (keys pasted in settings), then
`api_key_cmd` in the config (run by `sh` on Linux, by `cmd` on Windows; its output is the
key), then the provider's environment variable (for example `INCEPTION_API_KEY`). A daemon started at login only sees your session's environment,
so prefer the keyring.

## Files

| What                     | Where                                                                 |
| ------------------------ | --------------------------------------------------------------------- |
| Settings (no secrets)    | `~/.config/ki/config.toml`                                         |
| Keys and ChatGPT sign-in | system keyring (fallback `~/.local/share/ki/auth.json`, mode 0600) |
| Model list cache         | `~/.cache/ki/models.json`                                          |

On Windows: settings in `%APPDATA%\ki`, the key file fallback in
`%LOCALAPPDATA%\ki`, the model cache in `%LOCALAPPDATA%\ki\cache`.

## Troubleshooting

- **The shortcut does nothing:** open ki from the launcher once (it starts ki);
  settings shows the shortcut line. If the combination is taken by one of your own
  binds, ki says so and doesn't take it.
- **No blur:** the blur rule needs Hyprland 0.57+; ki applies it at every start.
- **Start at login says unavailable:** your session doesn't activate
  `graphical-session.target`; use the manual fallback below.
- **Logs for a bug report:** `systemctl --user stop ki`, then run
  `KI_DEBUG=1 ~/.local/bin/ki daemon` in a terminal and reproduce the problem.

## Manual fallback (only without uwsm/`graphical-session.target`)

Add this to your Hyprland Lua config if you prefer to manage it yourself:

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("~/.local/bin/ki daemon")
end)
hl.bind("CTRL + Space", hl.dsp.exec_cmd("~/.local/bin/ki"), { description = "ki" })
hl.layer_rule({ match = { namespace = "^ki$" }, blur = true, ignore_alpha = 0.5, no_anim = true })
```

## Building from source

```sh
cargo build --release      # target/release/ki
tests/check.sh             # formatting, lints and every test that needs no desktop
```

`cargo build` also builds `ki-dev`, which the tests use (scripted asks, model lists,
opening a popup directly). It isn't installed; ki itself is used only through its popup.

The workspace has two crates: `app` (the `ki` binary: popup, settings, platform) and
`agent` (`ki-agent`: providers, tools, the session loop; no UI dependency).
[tests/README.md](tests/README.md) covers the desktop, eval and performance tests.
