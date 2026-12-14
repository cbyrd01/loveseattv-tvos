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

See
[CLAUDE.md](CLAUDE.md) for the rules, and [SECURITY.md](SECURITY.md) to report a vulnerability.

## License

[Apache-2.0](LICENSE)
