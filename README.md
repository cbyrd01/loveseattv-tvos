# LoveseatTV for Apple TV

A cozy media hub for the sofa: what's on, what's next and where to watch it, with your Home
Assistant home a click away. Each person's profile follows the Apple TV user, and a Together
mode keeps what you watch as a couple.

**Status:** early. The tooling is in place; the app is being built. It needs a
[loveseattv-server](https://github.com/cbyrd01/loveseattv-server) you host yourself.

## Attribution

This product uses the TMDB API but is not endorsed or certified by TMDB. Streaming
availability data is provided by JustWatch.

## Documentation

See [docs/](docs/README.md).

## Development

Xcode 27.2. `mise install && mise run setup`, then `mise run gate`. The app's logic lives in
the `LoveseatKit` package; its tests run on the tvOS simulator:

```sh
xcodebuild test -workspace LoveseatKit -scheme LoveseatKit \
    -destination 'platform=tvOS Simulator,name=Apple TV 4K (4th generation)'
```

The app is `LoveseatTV.xcodeproj` (targets `LoveseatTV` and `LoveseatTVTopShelf`). It needs the
tvOS 27 simulator runtime that ships with Xcode 27.2. Build settings live in `Config/*.xcconfig`;
put your signing team in `Config/Local.xcconfig` (git-ignored) as `DEVELOPMENT_TEAM = <team id>`.
Don't pick a team from the Team pop-up in Signing & Capabilities: Xcode writes it into the
project file. The capabilities the app has today come from each target's `.entitlements` file;
when it needs a new one, the maintainer adds it in Signing & Capabilities.

To let Claude Code use Xcode's tools, set Xcode › Settings › Intelligence › "Allow External
Agents to Use Xcode Tools" to While Xcode is Open, run
`claude mcp add --transport stdio xcode -- xcrun mcpbridge` once, and keep the project open in
Xcode ([Apple's guide](https://developer.apple.com/documentation/xcode/giving-external-agents-access-to-xcode)).

The UI tests (`LoveseatTVUITests`, XCTest because UI automation has no Swift Testing form) drive
the setup screens and the tabs in the simulator and attach a screenshot of each state. The shared
`LoveseatTV` scheme's Test action runs them, so ⌘U in Xcode works too. They need the stand-in
server from `LoveseatTVUITests/Support/health-server.py`:

```sh
python3 LoveseatTVUITests/Support/health-server.py --bind 127.0.0.1 --port 18080 &
xcodebuild test -project LoveseatTV.xcodeproj -scheme LoveseatTV \
    -destination 'platform=tvOS Simulator,name=Apple TV 4K (4th generation)' \
    -resultBundlePath ui.xcresult
xcrun xcresulttool export attachments --path ui.xcresult --output-path shots
```

The plain-HTTP tests skip unless you set `TEST_RUNNER_EXPECT_HTTP=found` (or `blocked`), and for
the last two `TEST_RUNNER_TEST_SERVER_LAN=<ip>:18080` and
`TEST_RUNNER_TEST_SERVER_MDNS=<name>.local:18080`. Those two runs need the server started with
`--bind 0.0.0.0`, which exposes it to your network while it runs. Stop the server when you finish.

See
[CLAUDE.md](CLAUDE.md) for the rules, and [SECURITY.md](SECURITY.md) to report a vulnerability.

## License

[Apache-2.0](LICENSE)
