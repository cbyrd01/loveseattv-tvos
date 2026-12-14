# LoveseatTV design language

Version 1, 2026-12-13, for tvOS 27. This page is the rule book. The source files it names
live in [`design/`](../design): the colour catalog, the brand mark, the app icon layers and
the static Top Shelf image.

The idea: the living room after the lights go down. A dark, warm room, the screen as the only
bright thing in it, and two people on one sofa. The brand lives in colour, artwork and words.
Everything else is Apple's. Where this document and Apple's Human Interface Guidelines
disagree, the guidelines win, and this document gets fixed.

The general tvOS rules (focus, the remote, the safe area, glass on chrome, accessibility,
attribution, what never gets logged) are in [CLAUDE.md](../CLAUDE.md). This page adds what is
specific to LoveseatTV and doesn't repeat them.

## Principles

| Word | On screen |
|---|---|
| Friendly | Plain, warm words. Rounded titles. Nothing that scolds or nags. |
| Cinema | Artwork is the hero, full bleed. Chrome stays quiet. |
| Cozy | Plum-black, never pure black; cream, never pure white. Warm light. |
| Family | Readable from the sofa by anyone. Each person's things follow their tvOS user. |
| Home | The room is part of the show: lights and scenes one click from what's playing. |
| Together | One switch at the top. Velvet rose marks what two people share, and nothing else. |

Apple first: system focus effects, system text styles, system controls. A custom look is the
exception that needs a reason.

## Colour

Every colour is a named asset in `LoveseatTV/Assets.xcassets` with four values: light, dark, and an
Increase Contrast version of each. Apple asks for light, dark and increased-contrast variants
of every custom colour, even in an app that leans one way, so Liquid Glass can adapt. The
colorsets are the source of truth; the hex values below are for reading. They live in the
app target's asset catalog, `LoveseatTV/Assets.xcassets`, including `AccentColor`.

| Asset | Name | Used for | Dark | Light |
|---|---|---|---|---|
| `Ground` | Night | Screen background | `#15101A` | `#FBF6EF` |
| `Surface` | Dusk | Cards without artwork, grouped rows, Room tiles | `#211926` | `#FFFFFF` |
| `SurfaceRaised` | Lamp | Chips, provider badges, secondary fills | `#2D2333` | `#F3EADF` |
| `Separator` | Seam | Hairlines and outlines, never a focus ring | `#3A2E40` | `#E4D8CB` |
| `TextPrimary` | Cream | Titles and body | `#F7EFE6` | `#241A22` |
| `TextSecondary` | Linen | Metadata | `#C9BCB4` | `#4A3E45` |
| `TextTertiary` | Ash | Captions, attribution | `#B3A6A9` | `#594C52` |
| `AccentColor` | Marquee | App tint: progress, Up Next, selected states | `#F2B35E` | `#7E4806` |
| `OnAccent` | Ember | Text and glyphs on a Marquee fill | `#2A1A08` | `#FFFFFF` |
| `Together` | Velvet | Together on, and shared items | `#F08A98` | `#962E44` |
| `TogetherFill` | Velvet seat | Fill behind white text on a Together badge | `#962E44` | `#962E44` |

Increase Contrast values are in the colorsets.

- **Contrast.** The HIG's floor is 4.5:1 (3:1 for text at 18 pt and up, which is all tvOS
  text), and its Dark Mode page asks custom colours to aim for 7:1. We hold 7:1 as a house
  rule: every text colour we draw reaches it on `Ground` and `Surface`, in both appearances.
  System-drawn text (a text field's placeholder) follows the system's contrast, so the rule
  can't apply to it; the example address lives in the detail line above the field. Accents
  stay above 4.5:1 on all three grounds. Recheck with any new pairing.
- **Appearance.** Follow the system, Auto included; it can switch while the app runs. Night is
  drawn first, Matinee (light) ships too, and there is no in-app appearance setting.
- **Edges in light appearance.** `Surface` sits only slightly off `Ground` (1.08:1, 1.24:1
  with Increase Contrast), so cards and tiles without artwork carry a 1 pt `Separator`
  outline in light appearance. The high-contrast `Separator` reaches 3.3:1 on `Ground`.
- **Focus is not a colour.** No Marquee rings or glows. The system's lift, light and shadow
  say where focus is; on tvOS, colour alone must never show focus.
- **System colours keep their meaning.** Live, on/off and errors use system red, yellow and
  green (`Color.red` and so on, never hard-coded). Brand colours never stand in for status.
- **Never colour alone.** Velvet always travels with `sofa.fill` or the word Together.
- **Tint sparingly.** Liquid Glass gets a tint on one control at most (Together when on), on
  the background, never the label. Since the tvOS 27 SDK, buttons no longer take
  `AccentColor` as their label tint (tvOS 27 release notes), which suits this.
- **Soften whites inside our own images** (icons, illustrations) in dark appearance; source
  artwork stays untouched. Test on several brands of TV.

## Typography

SF Pro at tvOS's built-in text styles. The one brand move: Title 1 to Title 3 use the
system's rounded design, bold (`.fontDesign(.rounded)` and `.bold()`). No custom font ships.

| tvOS style | SwiftUI | Size/leading (pt) | LoveseatTV use |
|---|---|---|---|
| Title 1 | `.title` | 76/96 | Every screen title (setup, placeholders, Settings), through `screenTitle()` |
| Title 2 | `.title2` | 57/66 | Tonight hero title |
| Title 3 | `.title3` | 48/56 | Row titles |
| Headline | `.headline` | 38/46 | Card titles on focus, Room tile names |
| Callout | `.callout` | 31/38 | Tagline on the detail page |
| Body | `.body` | 29/36 | Default: synopsis, settings, alerts |
| Caption 1 | `.caption` | 25/32 | Metadata: year, runtime, rating, airtime |
| Caption 2 | `.caption2` | 23/30 | Attribution and fine print; the floor |

- Default weight is Medium; emphasis comes from `.bold()`. Never Ultralight, Thin or Light.
- Text styles only, never point sizes or fixed text widths. tvOS 27 adds Larger Text up to
  Accessibility XXXL. At accessibility sizes a 6-poster row becomes 4 and side-by-side text
  stacks, as Apple's WWDC26 session 221 shows.
- The SwiftUI-to-tvOS mapping above is assumed from the style names; confirm it in Xcode 27.2.
  We use no other style: the HIG's tvOS table has no Large Title, Subheadline or Footnote, and
  Subtitle 1 (38/46 pt, Regular) would compete with Headline.

## Layout

- **Canvas:** 1920 × 1080 pt (unverified, see Open questions), inside CLAUDE.md's safe area. Rows may run past the safe area
  and scroll; the system keeps the focused item in view.
- **Tab bar:** system-owned: 68 pt high, 46 pt from the top (the HIG says so, and the
  simulator screenshots match). We don't move or restyle it. Tab icons are filled symbols
  (`moon.stars.fill`, `film.fill`, `tv.fill`, `lightbulb.fill`, `gearshape.fill`; Live's
  `dot.radiowaves.left.and.right` has no filled form).
- **Grid:** 40 pt between columns, at least 100 pt between rows, more for titled rows.
  Unfocused widths from the HIG:

  | Columns | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
  |---|---|---|---|---|---|---|---|---|
  | Width (pt) | 860 | 560 | 410 | 320 | 260 | 217 | 184 | 160 |

- **Our card sizes:** backdrops 16:9 in 4 columns (410 × 231 pt); posters 2:3 in 6 columns
  (260 × 390 pt); Room scenes in 3 columns (560 pt wide), Room devices in 4.
- **Artwork:** fetch one image per card, sized for the focused card (about 1.1× its points)
  times `displayScale`, rounded up to the nearest size the source offers (for a 260 pt poster
  on a 4K TV, TMDB's `w780`). Corner radius 16 pt on cards, 24 pt on tiles and panels.
- **Spacing steps:** 8, 12, 16, 20, 24, 40, 60, 80, 100 pt.
- **No scroll indicators** on tvOS.
- Extend full-screen artwork under the tab bar; use a scroll edge effect, not a solid bar
  background.

## Focus, the remote and motion

CLAUDE.md sets the focus and remote rules. On top of them:

- **Focus states:** unfocused, focused, highlighted (pressed), selected, unavailable.
  `.buttonStyle(.card)` for artwork, `.borderless` where an image should lift without a
  platter. A custom focus effect needs a written reason.
- **Selected** is a symbol (a check), never a colour wash. **Unavailable** means what the HIG
  says: it can't take focus or be chosen. A title that isn't on your services stays a
  normal card. Its caption and detail page say so.
- **Back from a tab's root** returns focus to the tab bar first (the HIG's tab bar rule), then
  goes to the Home Screen.
- **No invented gestures**, and no taps during live video. Press and hold opens more options,
  as elsewhere in tvOS.
- **Motion:** system springs only. The hero artwork changes once focus has rested on a card
  for about 200 ms, cross-fading, and loads for cards focus has already left are cancelled;
  no pans or zooms. With Reduce Motion: fades, no parallax drift, no animated blur. No
  trailer autoplays with sound. Interactive overlays over video wait at least 0.5 s and can
  be dismissed.

## Materials and Liquid Glass

- Our chrome is the tab bar, the Together button and player overlays; focused standard
  buttons get glass from the system; that this needs Apple TV 4K (2nd generation) or later
  is unverified (see Open questions). Artwork, video, cards, rows and tiles never do.
- Content-layer overlays use standard materials: `.regular` for partial overlays, `.thick`
  where the overlay needs a dark colour scheme (the HIG's tvOS table).
- Clear glass over bright artwork gets a 35% dark dimming layer; over dark artwork it doesn't.

## Components

Each is a standard SwiftUI control in our colours and words.

- **Top bar:** `TabView` with single-word tabs: Tonight, Live, Movies, Shows, Room, and search
  as `Tab(role: .search)`, then Settings as a `gearshape.fill` icon-only tab at the trailing end, beside
  search. The HIG's [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)
  page lets a tvOS tab bar carry icons "like settings and search", and its
  [Settings](https://developer.apple.com/design/human-interface-guidelines/settings) page keeps
  infrequently changed settings, accounts included, in the app. A Settings bundle can't hold
  About's logo or an action such as forgetting the server. Settings sits under one "Settings" title
  with two panes side by side below the pinned tab bar: a list of Server, Profile and About in
  the leading third (a check marks the chosen one; focus on a row chooses it), and the pane in
  the other two thirds. The rows of the Server pane are read-only, focusable and lift on focus, so the remote
  can move into the pane. Tonight comes first because the app is mostly for browsing and
  resuming; if Live becomes the main use, the HIG's advice for live apps puts it first.
- **Together button:** a `Button` that flips a `Bool`, beside the tab bar, never inside it
  (`Toggle` can't take a glass style on tvOS: SwiftUI's `ButtonToggleStyle` lists no tvOS). Off: `.buttonStyle(.glass)`, outline `sofa`.
  On: `.glassProminent` with `.tint(Color("TogetherFill"))` and `sofa.fill`. It carries
  `.accessibilityAddTraits(.isToggle)` and an `.accessibilityValue` of On or Off, so the
  state doesn't rest on the glyph or the tint. See the open question below.
- **Continue Watching card:** 16:9, `.card` style, progress bar in Marquee over a bottom scrim,
  caption "S2 · E4 · 18 min left".
- **On now card:** 16:9, system red LIVE badge, elapsed-time bar in Cream, caption with channel
  and times.
- **Poster card:** 2:3, title hidden until focus; a Together badge (`TogetherFill`,
  `sofa.fill`, the word Together) marks a shared show.
- **Buttons:** one primary action per screen (Resume, Play); secondary actions as standard
  buttons; icon-only buttons carry an accessibility label.
- **Where to watch:** provider chips on `SurfaceRaised`, the person's services first, then
  rent/buy and broadcast times. Every list ends with the JustWatch credit from CLAUDE.md, in
  Caption 2.
- **Room tiles:** card-style buttons on `Surface`. A light that is on shows system yellow and
  the words "On · 40%". Scenes show what they do in one line.
- **Alerts:** title, optional message, at most three buttons. "Cancel" for cancel; "OK" only
  for information. Back cancels.
- **Player:** `AVPlayerViewController`. Title from `externalMetadata`; Skip Intro as a
  `contextualActions` item; Up Next through `AVContentProposal`. Resume without asking; after
  playback, land on the detail page with Resume. Logos over video stay small.
- **About:** the attribution CLAUDE.md requires, with TMDB's logo as TMDB supplies it, in
  Body on `Surface`. In light appearance the gradient logo is under 2:1 on white, so it sits
  on a rounded plate in TMDB's primary dark blue (`TMDBPlate`, `#0D253F`); dark appearance
  needs none. TMDB's terms ask that its logo be less prominent than the app's own mark, so the
  page uses TMDB's short logo at a quarter of the mark's height, at every text size; the mark
  stays at accessibility sizes (its height capped at 128 pt). At accessibility text sizes the
  attribution text is focusable, with the system highlight, so the remote can scroll to the
  last line.

## Words

- Friendly and short. Second person, present tense: "Pull up a seat.", "Your next episode
  together", "18 min left".
- Title Case for button labels and tab names, as Apple does; sentence case for everything else.
- Name things the way people at home do: Room, not Home Assistant dashboard; Together, not
  shared profile mode.
- Errors say what happened and what to do, without blame: "Can't reach your server. Check
  that it's on, then try again." Error text follows CLAUDE.md's logging rule: nothing it
  keeps out of logs appears on screen either.

## Imagery

- Show the source's artwork untouched: no filters, no tints, no text over faces.
- Text over artwork sits on a scrim from `Ground` (left and bottom gradients), never on
  Liquid Glass.
- Missing artwork falls back to `Surface` with the title in Title 3 rounded, not a stock image.
- Icons are SF Symbols (`play.fill`, `plus`, `lightbulb.fill`, `magnifyingglass`, and
  `sofa` and `sofa.fill`, which are unverified: see Open questions).

## Brand mark

`design/brand/mark.svg`: two people on a velvet loveseat, seen from behind, watching a glowing
TV. Use it in the app icon, the static Top Shelf image and About. Don't repeat it through the
app, don't put it on the launch screen, and keep it small over video.

## App icon

- A layered image stack. The HIG's App icons page (read 2026-12-13) says tvOS icon layers go
  directly into an image stack in Xcode; Icon Composer is for the other platforms.
- `design/app-icon/back.svg` (opaque: a warm wall, the gradient to the bottom edge),
  `middle.svg` (the TV) and `front.svg` (the loveseat), each 800 × 480 px, unmasked. The system rounds the corners and
  separates the layers on focus.
- `swift design/render-assets.swift` renders the icon layers and the static Top Shelf image
  into the asset catalog: the Home Screen icon at 800 × 480 px and 400 × 240 px, the App Store
  stack at 1280 × 768 px (Xcode's slot; the HIG gives only the Home Screen size), and the Top
  Shelf image at 2320 × 720 and 4640 × 1440 px. Rerun it after changing those SVGs and commit the
  PNGs.
- Two stacks: the Home Screen icon and the App Store icon. The HIG, read 2026-12-13, lists the
  layout size as 800 × 480 px; Apple's archived Asset Catalog Format Reference (2018) lists
  400 × 240 pt and 1280 × 768 px for the App Store. Confirm the wells in Xcode 27.2 before exporting PNGs.
- Preview with Parallax Previewer from Apple Design Resources, then on a real TV.

## Top Shelf and launch screen

- **Dynamic Top Shelf:** `TVTopShelfSectionedContent` with two sections, Continue Watching
  (with `playbackProgress`) and Up Next, both 16:9 (`.hdtv`): 908 × 512 pt actual,
  852 × 479 focused, 782 × 440 unfocused, at @1x and @2x. Play resumes; select opens the
  detail page, both through `TVTopShelfAction(url:)` deep links. Nothing already watched, no
  ads, no prices, only the current user's items.
- **Static image:** `design/top-shelf/static.svg`, 2320 × 720 pt (export @1x and @2x). It isn't
  focusable, so nothing in it looks like a button.
- **Launch screen:** static and unbranded: the `Ground` colour only (`UILaunchScreen` in `Info.plist`).

## Accessibility

CLAUDE.md lists the settings every screen respects. In addition:

- Decorative images are hidden from VoiceOver, and an image is grouped with its caption.
- Reduce Transparency too, and each setting checked alone and combined, in both appearances.
- Subtitles and audio descriptions offered wherever the source has them.

## Open questions

- **Together placement.** The HIG says tab bars are for navigation, not actions, while
  allowing icons such as search and settings, so this design puts Together beside the tab
  bar. Whether SwiftUI on tvOS lets a control sit there, how focus reaches it from the tabs,
  and which end of the bar SwiftUI gives the search tab, needs a prototype in Phase 3. The
  fallback is a Together control at the top of Tonight.
- **Play/Pause on browse screens.** CLAUDE.md has it act on the focused media. The HIG only
  describes Play/Pause during playback, so prototype the browse behaviour.
- **Unverified:** the 1920 × 1080 pt screen (implied by the HIG, stated only by third
  parties); the `sofa` and `sofa.fill` SF
  Symbols; that only Apple TV 4K (2nd generation) and later draw the Liquid Glass focus
  edge; the icon and Top Shelf image wells in Xcode 27.2; the numeric safe zone for icon
  layers, which lives in Apple's production templates.

## Sources

Apple Human Interface Guidelines, read on 2026-12-13 at
`https://developer.apple.com/design/human-interface-guidelines/<page>`: designing-for-tvos,
focus-and-selection, remotes, layout, typography, color, dark-mode, materials, accessibility,
motion, app-icons, top-shelf, launching, images, tab-bars, buttons, lockups, collections,
playing-video, alerts, branding, managing-accounts. Also: Adopting Liquid Glass
(`developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass`), the tvOS 26
and 27 release notes, the TVServices documentation, and WWDC26 session 221 (Dynamic Type).
