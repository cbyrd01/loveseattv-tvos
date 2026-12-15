# Setting up

On first launch, LoveseatTV asks for the address of your `loveseattv-server`. It checks the
server's `/health` and, if it answers as a LoveseatTV server of a version the app works with,
shows "Found your server". Nothing is saved between launches yet, so you enter it each time.

## Address forms

Type the address with or without a scheme. The app trims spaces and a trailing slash.

- `https://box.tailnet-name.ts.net`: HTTPS through Tailscale Serve, or any reverse proxy with
  a certificate this Apple TV trusts. Use this when you can: the connection is encrypted.
- `nas.local:8080`: no scheme. The app tries `https://` first. If nothing answers over HTTPS,
  it asks before trying `http://`.
- `http://nas.local:8080`: plain HTTP on your home network. Anything between this Apple TV and
  the server travels unencrypted, so anyone on that network could read it. The app says "Not
  encrypted on your network." after it connects this way.

### Which plain HTTP addresses work

Tested with no App Transport Security keys in the app's `Info.plist`
(`LoveseatTVUITests/PlainHTTPUITests.swift`): on 2026-12-13 in the tvOS 27.2 simulator, and on
2026-12-14 on an Apple TV 4K (3rd generation) running tvOS 27.3 beta (24K5286g), by hand and by
the UI tests:

| Address | Simulator | Apple TV |
|---|---|---|
| `http://127.0.0.1:<port>` | Connects. | Not tried (the Apple TV's own loopback). |
| `http://<IP address on your network>:<port>` | Connects. | Connects. |
| `http://<name>.local:<port>` | Connects. | Connects. |
| `<IP address on your network>:<port>`, no scheme | Asks "Use HTTP?", then connects. | Asks "Use HTTP?", then connects. |

Adding `NSAllowsLocalNetworking` changed none of these in the simulator, so the app doesn't set
it. Plain HTTP to a public-style host name, such as `http://nas.example.com`, wasn't run; the app
shows "This Apple TV won't use that address without encryption." if tvOS blocks an address.
The Apple TV showed no Local Network prompt, and Apple's TN3179 lists tvOS as not supporting
local network privacy. That was one device on one beta build.

Leave the username and password out of the address.

## What each message means

| Message | What happened | What to do |
|---|---|---|
| Enter your server's address. | The field was empty. | Type the address. |
| Use an address that starts with https:// or http://. | The address used another scheme, such as `ftp://`. | Use `https://` or `http://`, or no scheme. |
| Leave the username and password out of the address. | The address had `user:password@` in it. | Remove it. |
| That doesn't look like a server address. | The text isn't a host, or has a bad port. | Check it, then try again. |
| Check the start of the address. It should begin with http:// or https://, or leave that part out. | The address began with `http` or `https` but not `://`, such as `http//nas.local`. | Fix the start, or leave the scheme out. |
| Couldn't find a server by that name. Check that it's on and that the address is right, then try again. | No host has that name: a typo, a `.local` server that's off, or, for a `.ts.net` address, Tailscale not connected on this Apple TV. (A `.ts.net` address gets "Couldn't find that Tailscale name" and a Tailscale hint.) | Check the address and that the server is on (for `.ts.net`, that Tailscale is connected), then try again. The app doesn't offer HTTP: name lookup doesn't depend on the scheme, so HTTP should fail the same way (not tested). |
| Can't reach your server. | Nothing answered in 10 seconds, the server refused the connection, or a secure connection couldn't be set up. | Check that the server is on and on the same network. For a `.ts.net` address, check that Tailscale is connected on this Apple TV. |
| This Apple TV won't use that address without encryption. | tvOS blocked a plain `http://` address. | Use the server's `https://` address. |
| Your server's certificate isn't trusted by this Apple TV. | The HTTPS certificate is self-signed, expired, from an unknown authority or not yet valid. | Fix the certificate, or enter the `http://` address to connect without encryption. |
| Something answered, but it isn't a LoveseatTV server. | The address reached another service. | Check the address and port. If you typed `http://` and your proxy redirects to `https://`, type the `https://` address. |
| Your address answered, but your server behind it didn't. | A proxy or gateway answered 502, 504, or 503 with something other than LoveseatTV's health reply. The usual cause is a server behind it that is off or unreachable. | Check that the server is on, then try again. |
| Your server (version x) is on but not ready. | The server answered 503 while it starts or when a dependency is down. | Check its logs, then try again. |
| Your server is version x; this app needs 0.1. | The versions don't match. | Update the server or the app. |

Try Again runs the check again on the same address. Change Address appears when the address or
the server is what needs fixing: a wrong service, a version mismatch, a certificate problem, or an address nothing answers at
(a mistyped address looks the same as a server that is off).

If HTTPS can't connect, times out or fails to set up a secure connection, and the address had no
scheme, the app asks "Use HTTP?" and waits for your answer. It never switches to HTTP by itself.
It doesn't offer HTTP when no host has that name, after a certificate problem, a gateway error
or an unclassified error, or for a `.ts.net` address (tvOS blocks plain HTTP to it).

## Forget This Server

Arrives with pairing. Once this Apple TV is paired, Settings › Server shows the device's name and
the date it was paired, and a Forget This Server button. Choosing it asks "Forget this server?"
(Forget or Cancel). Forget deletes the pairing from this Apple TV's Keychain, returns to setup and
asks the server to remove the device, best effort: if the server can't be reached, remove the
device from the server yourself. You can pair again later.

When the app opens, it shows the paired screens at once and asks the server about this Apple TV
in the background. Until it answers, Settings › Server shows "Checking your server…" in place of
the name and date. If the server can't be reached, it shows "Couldn't reach your server when the app opened."
instead, and if it answers in a way the app doesn't understand, "Your server answered in a way this
app doesn't understand." The pairing stays either way. The app checks once per launch: to check
again, quit it from the app switcher and open it again. The name shown is the server's, cleaned of
control characters and cut to 64 characters.

If the server has dropped this Apple TV (you removed it there), the app returns to setup the next
time it opens, or as soon as the server says so. The address is filled in, Continue has the focus,
and "This Apple TV is no longer paired." shows above the description. VoiceOver reads it when the
screen appears.
