# OpenCode notifications and macOS text-to-speech

This guide describes the notification integration in [vibe-sandbox](https://github.com/anatolyw/vibe-sandbox). OpenCode 2 runs inside Docker; terminal bells and native macOS speech notify the developer when the agent needs attention or completes work. Speech is optional; the development environment can run without Hammerspoon.

## Architecture

![Illustrative architecture diagram](images/hammerspoon-architecture.png)

The receiver listens on localhost, port `37421`. Docker Desktop provides access through `host.docker.internal`. No additional MCP server, Docker image changes, audio device forwarding or cloud TTS service is required. The Node.js 22 forwarder sends JSON with event, message, project name and session ID; Hammerspoon currently speaks the message only.

## Repository files

| File | Purpose |
| --- | --- |
| [`.env.template`](../.env.template) | Notification URL and token placeholders |
| [`.vibe-home/opencode/config/opencode.jsonc`](../.vibe-home/opencode/config/opencode.jsonc) | Registers `@mohak34/opencode-notifier@latest` |
| [`.vibe-home/opencode/config/cli.json`](../.vibe-home/opencode/config/cli.json) | Disables duplicate built-in CLI notifications |
| [`.vibe-home/opencode/config/opencode-notifier.json`](../.vibe-home/opencode/config/opencode-notifier.json) | Event routing and message configuration |
| [`.vibe-home/opencode/config/opencode-notifier.mjs`](../.vibe-home/opencode/config/opencode-notifier.mjs) | Authenticated HTTP forwarding with a five-second timeout |
| [`scripts/start-notifier.sh`](../scripts/start-notifier.sh) | Optional host service startup and health check |
| [`start.sh`](../start.sh), [`start-python.sh`](../start-python.sh) | Invoke the notification startup script before Docker startup |
| [`configs/hammerspoon/init.lua`](../configs/hammerspoon/init.lua) | Host module initialization (proposed repository location) |
| [`configs/hammerspoon/opencode-notifier.lua`](../configs/hammerspoon/opencode-notifier.lua) | Host HTTP receiver, speech and menu controls (proposed repository location) |

The two Lua files must be added to the repository from the working host installation. Do not commit the token, `Spoons/`, or unrelated personal Hammerspoon configuration. In `.vibe-home/.gitignore`, allow only the intended notifier configuration and forwarding script rather than the broad `opencode-notifier**` exception. Runtime files such as `opencode-notifier-state.json` and mute markers should remain local. If already tracked, remove the state file from the index with `git rm --cached .vibe-home/opencode/config/opencode-notifier-state.json`.

## 1. Enable terminal audio

### iTerm2 or another system terminal

Run on macOS and then inside the Docker interactive shell:

```bash
printf '\a'
```

An audible bell should play. If not, enable the audible bell in the terminal profile and check macOS output volume and device. A visual flash alone is not sufficient.

### VS Code integrated terminal

Open the Command Palette (`Cmd+Shift+P`), choose **Preferences: Open Settings (UI)**, search for:
 - `terminal.integrated.enableBell`, and set it to **true**;
 - `accessibility.signals.terminalBell`, and set its sound to **on**. 

The visual bell setting is independent; enabling it alone does not produce audio. Repeat `printf '\a'` in the integrated terminal, including inside Docker. If necessary, reload the VS Code window and reconnect the container. Check accessibility signal volume if the sound is too quiet.

### OpenCode bell test

Start the interactive `opencode` UI. The plugin is installed automatically from the configuration. Use `/notify` to toggle notifications, ensuring they are enabled. Ask the agent to calculate the sum of integers 1–100 without tools. Expect a bell at completion. Ask it to use its interactive question tool to offer TypeScript, Python or Swift and wait for an answer. Expect a bell when the question appears. Permission and plan-review events can also be tested when supported by the selected agent and its permission settings.

## 2. Verify native macOS speech

Run outside Docker:

```bash
say "OpenCode has a question for you."
say -v '?'
say -v Samantha -r 180 "OpenCode needs your attention."
say -v Anna "OpenCode benötigt Ihre Aufmerksamkeit."
say -v Milena "OpenCode ожидает вашего ответа."
```

The voice list shows available voices and languages. The examples require the corresponding installed voices; choose another voice if necessary. The Lua module defaults to Samantha at 180 words per minute. Change its voice setting to customize speech. No API key is needed.

## 3. Install and configure Hammerspoon

On macOS:

```bash
brew install --cask hammerspoon
open -a Hammerspoon
mkdir -p ~/.hammerspoon
```

Optionally enable Launch Hammerspoon at login in its preferences. This integration does not use microphone or screen recording functionality.

From the repository root, after the Lua files have been added:

```bash
cp configs/hammerspoon/opencode-notifier.lua ~/.hammerspoon/
```

If no `~/.hammerspoon/init.lua` exists, copy the repository's `configs/hammerspoon/init.lua` there. Otherwise merge its module initialization into the existing file; do not overwrite unrelated configuration.

Generate a unique token locally (only on initial setup or intentional rotation):

```bash
(umask 077; openssl rand -hex 32 > ~/.hammerspoon/opencode-notifier.token)
chmod 600 ~/.hammerspoon/opencode-notifier.token
```

The token contains 64 hexadecimal characters plus a newline. Keep it private. Select **Reload Config** from Hammerspoon's menu bar. The OpenCode menu should appear.

![Illustrative OpenCode notification menu](images/hammerspoon-notifier-menu.svg)

The menu provides Start Server, Stop Server, Mute Speech, Test Speech, Stop Speech and Reload Configuration. The mute setting persists across reloads. Select **Test Speech** and verify audio. The menu's started state is not a substitute for an HTTP health check.

## 4. Test Hammerspoon from the macOS host

Authenticated health check:

```bash
curl -sS -H "Authorization: Bearer $(cat ~/.hammerspoon/opencode-notifier.token)" \
  http://localhost:37421/health
```

Expect HTTP 200 with `status: running`, `muted: false`, `speaking: false` when idle and unmuted.

Speech test:

```bash
curl -i -X POST \
  -H "Authorization: Bearer $(cat ~/.hammerspoon/opencode-notifier.token)" \
  -H 'Content-Type: application/json' \
  -d '{"message":"OpenCode has a question for you."}' \
  http://localhost:37421/notify
```

Expect HTTP 202, `status: accepted`, and audible speech. Acceptance means speech was started, not that playback has completed.

Unauthorized request:

```bash
curl -i http://localhost:37421/health
```

Expect HTTP 401 and `error: Unauthorized`. Stop the server using the menu and verify that the health request fails to connect. Start it again and verify recovery. Enable Mute Speech and repeat the POST: expect HTTP 200 with `status: muted` and no speech. Unmute afterwards.

## 5. Configure Docker and test connectivity

Before configuring authentication, verify network access from the repository root:

```bash
docker compose exec vibe curl -i --connect-timeout 3 \
  http://host.docker.internal:37421/health
```

HTTP 401 is the expected successful connectivity result. This was observed in the development environment with the receiver bound to localhost. Do not broaden the listener to all interfaces unnecessarily.

Copy the URL and token settings from `.env.template` into your local `.env`. Set `OPENCODE_NOTIFIER_URL` to `http://host.docker.internal:37421` and `OPENCODE_NOTIFIER_TOKEN` to the contents of the local token file. Never commit `.env` or the actual token. The existing Compose `env_file` configuration supplies both variables to the `vibe` service.

Recreate the container to load the environment changes:

```bash
docker compose up -d --no-deps --force-recreate vibe
docker compose exec vibe zsh
```

Inside Docker, check configuration without printing the secret:

```bash
printf 'URL: %s\nToken length: %s\n' "$OPENCODE_NOTIFIER_URL" "${#OPENCODE_NOTIFIER_TOKEN}"
curl -sS -H "Authorization: Bearer ${OPENCODE_NOTIFIER_TOKEN}" \
  "${OPENCODE_NOTIFIER_URL}/health"
```

Expect token length 64 and an authenticated health response.

Test speech from Docker:

```bash
curl -i -X POST \
  -H "Authorization: Bearer ${OPENCODE_NOTIFIER_TOKEN}" \
  -H 'Content-Type: application/json' \
  -d '{"message":"Hello from the OpenCode Docker container."}' \
  "${OPENCODE_NOTIFIER_URL}/notify"
```

Expect HTTP 202 and speech through the Mac speakers.

## 6. Test the notification forwarder and OpenCode

Inside Docker:

```bash
node --check /home/node/.config/opencode/opencode-notifier.mjs
node /home/node/.config/opencode/opencode-notifier.mjs \
  question "OpenCode has a question for you." "Test Project" "test-session"
```

Expect `[OpenCode Notifier] question: notification delivered` and audible speech when unmuted. Restart the interactive OpenCode UI to load the updated notifier configuration.

| Event | Bell | Speech |
| --- | --- | --- |
| Permission request | Yes | Yes |
| Interactive question | Yes | Yes |
| Task completion | Yes | Yes |
| Error | Yes | Yes |
| Plan exit | Yes | Yes |
| Subagent completion, cancellation, session start, user message, client connection | No | No |

Repeat the completion and interactive-question prompts from section 1. To test permissions, use an agent/tool configured to request approval for a harmless command such as `pwd`. For plan review, use the Plan agent and request a short implementation plan without implementing it. A plan exit notification depends on the agent actually emitting that event.

| Control | Expected behavior |
| --- | --- |
| Hammerspoon running and unmuted | Bell and speech |
| Hammerspoon muted | Bell only |
| Hammerspoon server stopped | Bell only; forwarding may log an error |
| OpenCode notifications disabled with `/notify` | Neither channel |

## 7. Automatic startup

Both repository startup scripts invoke `scripts/start-notifier.sh` as a separate optional process. It skips non-macOS hosts, launches Hammerspoon if needed, and checks the authenticated health endpoint. If the HTTP server was manually stopped, the script reports OFFLINE instead of overriding that decision. Docker startup continues if the notification service is unavailable.

Test from the repository root:

```bash
./scripts/start-notifier.sh
./start.sh
```

For the Python development image, use `./start-python.sh` instead. A healthy service reports `OpenCode notification service: RUNNING`.

## Troubleshooting

| Symptom | Check or resolution |
| --- | --- |
| Terminal flashes but no sound | Enable VS Code accessibility terminal bell sound or the system terminal audible bell. Check output volume. |
| `say` fails for a voice | List installed voices with `say -v '?'`; select an installed voice. |
| Hammerspoon menu missing | Check `init.lua`, token file, and Hammerspoon Console for Lua errors; reload configuration. |
| HTTP connection refused or timeout | Check server status, port 37421, Docker Desktop host routing and firewall. Test on macOS first. |
| HTTP 401 without a token | Expected; proves connectivity. |
| HTTP 401 with a token | Verify both token copies match and recreate Docker after changing `.env`. Reload Hammerspoon after rotating the token. |
| HTTP 400 | Check JSON payload and nonempty message; receiver limit is 4,000 bytes. |
| HTTP 409 | Speech already running; wait and retry manually. |
| HTTP 200 but no speech | Check for `status: muted`, menu mute state and audio output. |
| Node syntax error at shebang | Ensure `#!/usr/bin/env node` is on the first line with no preceding blank line, or remove it; the plugin invokes Node explicitly. Use `node --check`. |
| Forwarder missing environment variables | Check `.env` and recreate the container. |
| Bell works but OpenCode speech does not | Test HTTP and Node forwarding independently; check notifier command configuration, `which node`, and restart OpenCode. |
| Neither notification channel works | Check `/notify`, interactive CLI mode, plugin loading and terminal bell independently. |
| Startup health check fails | Inspect Hammerspoon Console and run the authenticated host curl test. Older curl versions may not support `--retry-connrefused`. |

## Security and limitations

- The HTTP receiver uses bearer authentication and a loopback listener. HTTP is not TLS-encrypted; this configuration is intended for local Docker-to-host use, not remote network exposure.
- The forwarder serializes JSON and the receiver passes speech text to native `say` through standard input rather than shell interpolation.
- The forwarder has a five-second timeout and no automatic retries. Overlapping speech is rejected rather than queued.
- The spoken question notification is a formatted alert, not the actual interactive question or its answer options. Full question extraction and voice input are outside the current implementation.
- The host speech receiver is macOS-specific. Terminal bells can work on other supported hosts; the HTTP forwarding protocol is portable.
- The plugin uses `@latest`; pin a tested version if reproducible builds are required. The current configuration should be revalidated after plugin updates.

## References

- [OpenCode notifier plugin](https://github.com/mohak34/opencode-notifier)
- [Hammerspoon](https://www.hammerspoon.org/)
- [Hammerspoon HTTP server API](https://www.hammerspoon.org/docs/hs.httpserver.html)
- [Hammerspoon task API](https://www.hammerspoon.org/docs/hs.task.html)
- [Docker Desktop networking](https://docs.docker.com/desktop/features/networking/)
