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

See
[CLAUDE.md](CLAUDE.md) for the rules, and [SECURITY.md](SECURITY.md) to report a vulnerability.

## License

[Apache-2.0](LICENSE)
