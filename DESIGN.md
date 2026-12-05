---
name: BlueTrack
description: A calm, evidence-led marine conservation donation platform.
colors:
  ocean: "#0284C7"
  ocean-deep: "#075985"
  teal: "#14B8A6"
  teal-deep: "#0F766E"
  coral: "#FF6F61"
  coral-deep: "#B5423A"
  canvas: "#F6F9FC"
  surface: "#FFFFFF"
  ink: "#0F172A"
  slate: "#64748B"
  hairline: "#E2E8F0"
  success: "#16A34A"
  success-deep: "#15803D"
  warning: "#F59E0B"
  danger: "#DC2626"
  inactive: "#64748B"
typography:
  display:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "38px"
    fontWeight: 800
    lineHeight: 1.1
  headline:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "24px"
    fontWeight: 800
    lineHeight: 1.25
  title:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "18px"
    fontWeight: 700
    lineHeight: 1.3
  body:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "12px"
    fontWeight: 600
    lineHeight: 1.2
  button:
    fontFamily: "PlusJakartaSans, sans-serif"
    fontSize: "16px"
    fontWeight: 700
    lineHeight: 1.2
rounded:
  sm: "12px"
  md: "16px"
  pill: "999px"
  chip: "8px"
  sheet: "24px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  xxl: "32px"
components:
  button-primary:
    backgroundColor: "{colors.coral}"
    textColor: "{colors.surface}"
    typography: "{typography.button}"
    rounded: "{rounded.md}"
    padding: "0 16px"
    height: "52px"
  button-primary-ocean:
    backgroundColor: "{colors.ocean}"
    textColor: "{colors.surface}"
    typography: "{typography.button}"
    rounded: "{rounded.md}"
    padding: "0 16px"
    height: "52px"
  button-outlined:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ocean}"
    typography: "{typography.button}"
    rounded: "{rounded.md}"
    padding: "0 16px"
    height: "52px"
  input:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.md}"
    padding: "14px 16px"
    height: "52px"
  chip-selected:
    backgroundColor: "#E1F0F8"
    textColor: "{colors.ocean-deep}"
    typography: "{typography.label}"
    rounded: "{rounded.chip}"
    padding: "8px"
    height: "32px"
  chip-unselected:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.slate}"
    typography: "{typography.label}"
    rounded: "{rounded.chip}"
    padding: "8px"
    height: "32px"
  card:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.md}"
    padding: "16px"
  nav-bar:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ocean}"
    typography: "{typography.label}"
    height: "68px"
---

# Design System: BlueTrack

## Overview

**Creative North Star: "The Tide Ledger"**

BlueTrack should feel like a well-kept ledger carried across open water: calm, legible, and accountable. The ocean is present as a system of color and rhythm, never as decoration for its own sake. A donor should be able to read a screen the way they read a receipt — find the amount, find the evidence, find the next step — without noise competing for attention.

The interface is mobile-first, light, and quietly dense. White cards sit on a cool paper-blue canvas, separated by a hairline rather than a shadow. Ocean blue carries structure and navigation; teal marks verification and progress; coral is held back for the single action that matters on a screen. Numbers are allowed to be the loudest element on the page because the product's promise is that numbers can be trusted.

The visual rejection is deliberate: no campaign-poster gradients, no gamified badges, no celebratory confetti around money, no dark patterns that push a donation. Trust is communicated through restraint, adjacency of evidence, and consistent repetition — not through urgency.

**Key Characteristics:**
- Cool paper-blue canvas with white, hairline-bordered cards.
- One typeface, used with discipline; financial figures carry the hierarchy.
- Ocean for structure, teal for proof, coral for the single primary action.
- Flat surfaces; depth from tone and border, not shadow.
- Generous 16dp gutters and 48dp touch targets.
- Indonesian-first copy, calm and factual in both languages.

**Theme scope.** Release 1 ships and tests one light scheme. Dark appearance is a documented release exclusion, not an oversight; if it is added later, it must design surface elevation and contrast explicitly instead of inverting this palette.

## Colors

A cool, marine palette with one warm accent; saturation is concentrated in small areas, not spread across surfaces.

### Primary
- **Ocean Blue** (#0284C7): brand and structure. App bar accents, active tab, links, progress, selected chips, and every primary amount. This is the color a donor associates with BlueTrack.
- **Deep Ocean** (#075985): reserved for high-emphasis text on light ocean tints and for pressed/deep states; it keeps the brand from becoming neon.

### Secondary
- **Verification Teal** (#14B8A6): proof and growth. Verified badges, completed checklist icons, the far end of the funding-progress gradient, and positive confirmation. Teal is never used for a call to action. Small verified text and icons use **Deep Teal** (#0F766E) so they clear 4.5:1; the bright teal stays for fills and the progress gradient.

### Tertiary
- **Coral** (#FF6F61): the action accent. Primary CTA fill (donate, continue, sign in where the action is the point), notification counts, and small moments of human warmth. It is a signal, not a surface. Deep Coral (#B5423A) carries small text and map pins whose white glyph must clear contrast.

### Neutral
- **Paper Blue** (#F6F9FC): the app canvas. Every scrollable page sits on it.
- **Surface White** (#FFFFFF): cards, inputs, app bars, bottom navigation.
- **Ink** (#0F172A): primary text; also the floating snackbar fill.
- **Slate** (#64748B): secondary text, metadata, unselected labels.
- **Hairline** (#E2E8F0): 1px card borders, input borders, dividers, progress track.
- **Inactive Slate** (#64748B): unselected bottom-nav icons and labels (4.76:1, AA). The former #94A3B8 measured 2.56:1 and is retired.
- **Signal colors:** success #16A34A, warning #F59E0B (offline banner), danger #DC2626 (errors only, never for a failed grant selection).

### Named Rules
**The One Coral Rule.** Coral marks the single primary action on a screen. It may fill a button or a small badge; it never becomes a page background, a large card, or decorative chrome. If two coral elements compete, one of them is wrong.

**The Legible Marker Rule.** Map pins keep their category hue but use the deep variant when the fill carries a white category glyph: Penyu uses Deep Teal, Karang uses Deep Coral. Bright category colour stays in chips and pickers where the label names the category.

**The Ocean Means Structure Rule.** Ocean blue is the default for navigation, links, selected states, and financial figures. Small ocean text (labels, percentages, compact amounts) uses Deep Ocean (#075985) so it clears AA; bright ocean stays for large figures, fills, and icons. Teal means "verified or progressing"; using teal for a normal button erodes its evidentiary meaning.

## Typography

**Display Font:** Plus Jakarta Sans (with system sans-serif fallback)
**Body Font:** Plus Jakarta Sans (same family; weights 400–800)
**Label Font:** Plus Jakarta Sans

**Character:** One humanist geometric family, tightly weighted. The voice is friendly but not playful: 400 for reading, 600 for labels, 700 for titles and buttons, 800 for figures and page-level emphasis. There is no second typeface and no italic voice.

### Hierarchy
- **Display** (800, 38/30, 1.1): hero financial figures only — donation amount, trace total. Never a page title.
- **Headline** (800, 24/20, 1.25): page and section headings; 20 is the app-bar title.
- **Title** (700, 18/16, 1.3): project-card titles, sheet titles, list-item names.
- **Body** (400, 14/12, 1.5): standard copy and metadata; 12 is the floor for readable body text.
- **Label** (600–700, 12/11, 1.2): chips, badges, nav labels, progress captions. 11 is reserved for compact badges, not paragraphs.
- **Button** (700, 16, 1.2): every filled and outlined action.

### Named Rules
**The Numbers Carry the Hierarchy Rule.** When a screen contains an amount, a percentage, or a date that proves impact, that figure gets the largest weight on the page. Decorative headings step back.

**The One Family Rule.** Plus Jakarta Sans is the only typeface. New screens do not introduce a display serif, a mono face, or a second sans.

## Layout

Compact Android phone is the design target. Content uses a 16dp horizontal gutter (`AppDimens.padding`) and a vertical rhythm of 4 / 8 / 12 / 16 / 24 / 32dp, with 8 and 12 dominant between related elements. Cards are full-width within the gutter; gallery media is 16:9 and clips to the card's top corners.

Primary screens follow one of two shapes: a scrolling feed of cards (Explore, Impact, Profile) or a single-column task flow with a sticky bottom action (Donation, Report). Bottom actions are 48–52dp tall and sit above the system navigation inset. On compact widths the app shell reserves 68dp for the Material 3 navigation bar; at 600dp and wider a rail replaces it. The offline banner sits above content, never over it.

The layout is single-column on compact widths, with the bottom NavigationBar. At 600dp and wider the shell switches to a NavigationRail with the same four destinations, and Explore's list becomes two columns; content stays capped at 840dp so a tablet is never a stretched phone.

Explore's reading order is count/view switch → category rail → personal deck → list. A label belongs tightly to its content (8dp below a section label, 12dp between list rows); distinct groups get 16–24dp above their heading. Section headings share one role (`titleMedium`, 16/700), including "Untuk minatmu"; the deck's category pills carry the personalisation detail. At 320dp titles in compact rows wrap to two lines and the category rail scrolls horizontally, with "Semua" as a text-only chip.

## Elevation & Depth

The system is flat. Structure comes from three layers only: the paper-blue canvas, the white surface, and the hairline border. Cards use `elevation: 0`; the app bar is flat at rest and only reaches 0.5 elevation when content scrolls under it. There is no ambient drop shadow on cards, buttons, or the nav bar.

The few shadows that exist are functional, not structural: the category pill over a project gallery casts a soft 6dp shadow so its white control remains legible on arbitrary photography, and map pins carry a small soft shadow so they read over any basemap. Bottom sheets use Material 3's scrim and a 24dp top radius instead of a shadow. Map overlays (layer card, count badge, zoom buttons) are flat surfaces with a hairline border, never raised panels.

### Shadow Vocabulary
- **Gallery control lift** (`AppColors.galleryControlShadow`, `0 2px 6px`): only for the white category pill floating over imagery; the deck/full bookmark is a bare white icon on the existing top scrim; compact rows use the same bare white icon with a soft shadow over the thumbnail.
- **Map pin lift** (`AppColors.mapPinShadow`, `0 2px 4px`): only for circular project/cluster pins.
- **Gallery top scrim** (`AppColors.galleryTopScrim`): 60% black gradient behind white gallery controls.
- **Scrolled app bar** (`elevation: 0.5`): a hint that content continues underneath, not a decorative elevation.

### Named Rules
**The Flat Water Rule.** Structural surfaces are flat. If a card needs a shadow to be understood, the border, spacing, or background tone is wrong.

## Shapes

The form language is soft and rounded, never pill-shaped for containers and never sharp. Primary containers — cards, filled buttons, outlined buttons, inputs — use a 16dp radius (`AppDimens.cardRadius`). Nested tiles, thumbnails, and compact info blocks use 12dp. Pills, chips, badges, and the save button use a full 999dp radius. Bottom sheets use 24dp on the top corners only. Progress bars are fully rounded (height ÷ 2).

Radii are not decorative variation: 16 means "this is a primary surface", 12 means "this sits inside one", 999 means "this is a token or a control".

### Named Rules
**The 16/12/999 Rule.** Primary surfaces are 16dp, nested surfaces are 12dp, and pills are fully rounded. A new radius needs a reason, not a preference.

## Components

### Buttons
- **Icon buttons:** one shared language — 48dp target, 20dp Material icon, ocean foreground, surface fill, 16dp radius; the active/selected state uses the same 12% ocean tonal fill. Category artwork (24dp) stays distinct as identity, not as a control style.
- **Icon scale:** 20dp for header, chip and card controls; 16dp for inline facts; 24dp for bottom navigation; 36dp for map markers. Category artwork is 20dp in chips, 32dp in the picker, and 36dp inside a map pin. Optical size stays constant across surfaces.
- **Shape:** 16dp radius, 52dp minimum height, full-width by default in task flows.
- **Primary (coral):** `PrimaryButton` default. One per screen, reserved for the action the screen exists to perform.
- **Primary (ocean):** the same button with `color: AppColors.ocean`, used when the action belongs to the brand/navigation layer — sign-in, login prompt, donate-from-card.
- **Outlined:** white fill, 1px ocean border, ocean label; for secondary actions that must remain visible.
- **Loading:** the label is replaced by a 22dp white circular indicator; the button stays at full height and becomes disabled.
- **Hover / Focus:** Material ripple and focus overlay; no custom hover color.

### Chips
- **Style:** Material 3 `ChoiceChip` / `FilterChip` / `ActionChip` / `InputChip`; 32dp container, 8dp corner radius, 14/600 label (`labelLarge`), 18dp leading icon, 8dp padding. No shadow.
- **State:** selected = `primaryContainer` fill with an `onPrimaryContainer` label, a leading checkmark and no outline; unselected = white with an `outlineVariant` hairline and `onSurfaceVariant` label. Category identity comes from the artwork in the chip avatar until the checkmark takes that slot.
- **Touch:** padded Material tap target keeps the hit area at 48dp even though the chip is 32dp; 8dp gap between chips.
- **Active filters:** Material 3 input chips with the standard delete affordance; "clear all" is a `TextButton`.
- **Not chips:** status and metadata pills (`ActionStatusChip`, `ReportMetadataChip`, verification badges) are badges, not interactive chips; they keep their compact badge treatment.

### Action calendar
- **Range:** one month before the current month through the latest action month; the current month is always included. Older actions belong to an archive/list rather than month-by-month calendar navigation.
- **Container:** a white surface with a 28dp date-picker corner and an `outlineVariant` hairline.
- **Header:** `labelLarge` “Agenda aksi” help text above a `headlineLarge` selected/today date in `onSurface`, with a `bodyMedium` month summary (“3 aksi bulan ini”). This replaces the generic “Pilih tanggal” framing; no input-mode toggle.
- **Month row:** a tappable `titleSmall` month/year selector anchored to a Material 3 menu with 48dp `MenuItemButton`s; the menu has a 4dp M3 corner, 240dp minimum width, 20dp horizontal item padding, a `surfaceContainerLow` surface with soft elevation shadow, and the current month is indicated by a `primaryContainer` highlight rather than a checkmark. The today icon sits alone at the trailing edge.
- **Month navigation:** the previous/next chevrons sit centered at the bottom of the card, directly above the `Aksi / Diikuti` legend, leaving the month row for the month selector and today shortcut.
- **Grid:** Material 3 date picker conventions — a fixed six-week block so the month controls never move between months, 48dp day rows at six weeks (shorter months stretch their rows evenly to fill the block instead of leaving a blank week), three-letter weekday labels (`bodySmall`/500) to disambiguate Senin/Selasa/Sabtu without competing with the day numbers, `bodyLarge` day numbers (600 today/selected, 500 on action days, 400 otherwise), a 40dp `primaryContainer`/`onPrimaryContainer` circle for the selected day and a 1dp primary outline for today. On phones below 360dp the card uses 4dp gutters and the grid spans the full card width so all seven weekdays stay visible (~45dp cells) instead of hiding a column.
- **Today shortcut:** a `today_outlined` icon at the trailing edge of the month row; it returns to the current month and highlights today. It stays enabled so the shortcut can always re-select today.
- **Day tap:** a day with events opens the day sheet immediately. A day with no events first highlights that date; a second tap opens the empty-day sheet. The legend stays visible, so an empty date never replaces it with a separate notice. Press feedback uses a circular primary tint, never a gray rectangular highlight.
- **Day sheet:** the date is `titleLarge`/800 with a `bodySmall` action count, followed by a flat list of rows. Every row has the same anatomy: a full-width `titleSmall`/700 action title, one state line pairing the status chip with an optional Deep Coral `check_circle` + `Terdaftar` label in `labelMedium`/700, then the time/type and location in `bodySmall`/`onSurfaceVariant`. The state line exists on every row, so joining an action never adds a line or changes the row height; the status is never squeezed beside the title.
- **Content extension:** one 6dp action marker per day, a Deep Coral `check_circle` when the user joined an action that day, and the day count are added because this is an event calendar, not a modal date picker. The grid stays inline and a day opens the day sheet; there are no Cancel/OK actions.
- **Status icons:** the icon mirrors the text, never replaces it — `event_available_outlined` Terbuka, `groups_outlined` Penuh, `play_circle_outline` Berlangsung, and `task_alt_outlined` Selesai. A completed activity never uses `event_busy`, which reads as cancelled/unavailable; that icon is reserved for an empty date.
- **Legend:** a blue dot means an action; a Deep Coral check means the user has joined at least one action. Both legend items are always shown, including months with no joined actions, so the legend never changes between months.
- **Type filter:** the type rail sits below the calendar card under a `labelLarge`/700 “Jenis aksi” label, so it no longer competes with the first reading line. Selected chips use a `primaryContainer` fill with an `onPrimaryContainer` label and checkmark (not Material 3’s default `onSecondaryContainer`, which reads green against this palette). An empty filtered month offers “Tampilkan semua jenis”.
- **Upcoming preview:** a `titleMedium`/700 section heading over a different surface from the day sheet, not a duplicate of it: the first five upcoming actions become compact date-led cards with a 48×56 date tile (day + uppercase short month), full-width title, status chip, time/type and location. A joined action carries a small Deep Coral `check_circle` in the metadata line instead of a `Terdaftar` text row, so the card stays compact. If more than five exist, the count reads “5 dari N” instead of silently hiding them.
- **Accessibility:** every day announces its full date and action count; empty days add “Tekan lagi untuk membuka detail”, and the decorative weekday row is grouped under one localised label.

### View switch
- **Style:** a single Material 3 `SegmentedButton` with two mutually exclusive segments (Daftar / Peta or Daftar / Kalender); default 40dp visual height with a 48dp tap target, stadium shape, outline, 14dp label and a leading checkmark on the selected segment.
- **State:** selected = `primaryContainer` fill with an `onPrimaryContainer` label and checkmark; unselected = surface with an ink label. Shape, height, padding and outline stay at Material 3 defaults.
- **Responsive:** icon + label at normal text scale. When the Explore results row cannot fit the category chip and the switch on one line, the switch moves to a second line instead of dropping its icons or truncating labels. At text scale ≥ 1.3 it becomes icon-only with tooltip and semantics.
- **Placement:** the switch scrolls with the agenda content in both list and calendar modes, starting at the same 12dp top inset so switching views never makes it jump. It is never pinned above the list or calendar.

### Filter sheet
- **Style:** Material 3 bottom sheet with drag handle; one `RadioGroup` per dimension rendered as `RadioListTile` rows with 14px labels.
- **Unselected radio:** `AppColors.textSecondary` outline (4.76:1), never the 2.56:1 inactive tab grey.
- **Footer:** outlined "Atur ulang" and filled "Terapkan" from the shared button theme; the filled button previews the result count.
- **Simulation disclosure:** one 12px caption in the sheet explains that distances use a sample location; never put "(mock)" inside a factual distance label.

### Cards / Containers
- **Corner Style:** 16dp for primary app cards; the Material 3 outlined Action card uses 12dp.
- **Background:** white on paper blue.
- **Shadow Strategy:** none; see Elevation & Depth.
- **Border:** 1px hairline #E2E8F0.
- **Internal Padding:** 16dp standard; 20dp for the centered login-prompt card.
- **Media:** 16:9 gallery clipped to the top corners, with a 60%-black top gradient behind white overlay controls.
- **Action card:** Material 3 outlined card — 12dp radius, `outlineVariant` border, 16dp content padding, 16:9 media, a single card-wide tap target and one compact, left-aligned action row. The type badge sits on the media; the activity status sits beside the title so it remains visible after the cover scrolls away. Type and registration badges are flat, 8dp tokens without shadows.

### Inputs / Fields
- **Style:** white fill, 16dp radius, 1px hairline border, 14dp vertical padding, 16dp horizontal padding.
- **Focus:** 2px ocean border; no glow or shadow.
- **Error:** 1px danger border plus the field's error text; never color alone.
- **Disabled:** Material default reduced-emphasis treatment; do not invent a new gray.

### Top app bar
- **Style:** one shared `AppPageBar` (with Explore's custom header matching it): 64dp toolbar, surface fill, hairline bottom border, 20/800 `titleLarge` title, 16dp gutters and 16dp action padding.
- **Width:** on windows wider than 840dp the leading slot, title, actions and tab bar align to the same centered 840dp content column as Explore. The bar background still spans the window.
- **Leading:** a 56dp back slot; detail pages keep the standard back affordance and tab pages start the title at the 16dp gutter.
- **Tabs:** `TabBar` sits inside the 840dp column and drops its own divider so the app bar hairline is the only separator.

### Navigation
- **Style:** Material 3 `NavigationBar`, 68dp tall, white surface, four destinations in Release 1.
- **Selected:** deep-ocean icon and 700 label on a 12%-ocean indicator pill (12/700 ocean measured 4.10:1 and is retired for selected labels).
- **Unselected:** #64748B icon and 500 label (4.76:1, AA).
- **Behavior:** each tab preserves its own scroll position and history; the bar is never hidden on scroll. At 600dp and wider the same destinations render as a `NavigationRail` with all labels and the bottom bar is removed; in landscape this is the navigation, so content is never letterboxed.

### Signature: Project Card
The recurring unit of Explore and the organization profile. A 16:9 cover (report photo when the project has evidence, wave artwork otherwise) carries a category pill (top-left) and a 48dp bare bookmark (top-right, white over the top scrim); compact rows carry the same bare white bookmark with a soft shadow on the 96dp thumbnail. The body reads top-to-bottom as a ledger: title (16/700), organization (14) with a compact teal verified icon, location (12), funding percentage (12/700 deep ocean), an 8dp ocean→teal progress bar, raised amount (22/800 ocean; compact rows use a 96dp cover with a bare white bookmark (20dp icon, soft shadow), a 15/600 title, a 12 org with a 14 verified icon, a 15/700 deep-ocean price, and a 6dp progress bar with a 12/700 percent at its right; zero funding reads "Belum ada donasi", full funding shows a green "Tercapai" chip), target (12 slate), and a 48dp deep-ocean donate button whose 16/700 white label clears AA. The card is the product's thesis in miniature: claim, proof, amount, action.

### Signature: Interest Deck
Explore opens with the donor's interests, not a general feed. A flat app bar (title, saved-scope toggle, bell, search, filter) sits above the results line and the category rail. Directly under the Daftar/Peta switch, the category rail is one horizontally scrollable row of every FilterChip; "Semua" is text-only and the other categories keep their artwork, so nothing hides behind a More entry. Beneath the rail, a single 16/700 "For you" heading introduces the personal deck; the cards' category pills carry the categories, so the heading never over-promises. The search field and filter use a tonal paper-blue surface with no rest border; the focus ring is the only hairline. When no project matches a selected interest, say so inline instead of showing a deck sorted by a different interest. One dominant swipeable card shows a wide cover, two-line title, organization, progress caption, 8dp ocean→teal bar, the raised amount as the largest figure, and the target as a compact caption. Only a narrow strip of the next card peeks in; dots below show position. Then "More projects" and compact rows whose titles may wrap to two lines at 320dp. The saved toggle is an icon-only 48dp bookmark with a count badge; it fills and takes the primary container while active, so the header carries no text label. Map mode keeps the same controls and skips the deck when there is nothing personal to show. The category picker floats over the map under the conservation-layer control, so the fixed results line stays a single row of count + Daftar/Peta switch.

### Signature: Verified Badge
A teal 10%-opacity pill with a 14dp verified icon and a deep-teal 11/700 label; compact mode is the 16dp icon alone, but its invisible hit area is 48dp so it wins over the parent card's tap without changing row height. Tapping opens a bottom sheet that explains what verification means and lists the four checks. The badge is never decorative: it always has an explanation one tap away.

### Signature: Progress Bar
An 8dp fully rounded track in hairline, filled by a horizontal ocean→teal gradient. The gradient is the only place the two brand colors blend; it reads as "money turning into verified progress".

### Offline Banner
Full-width warning #F59E0B strip above shell content, with a 16dp cloud-off icon and 12/600 ink text (8.3:1; white measured 2.15:1). It is informational, not blocking; saved projects and reports remain usable underneath.

## Do's and Don'ts

### Do:
- **Do** use `AppColors` and `AppDimens`; a raw hex or radius in a widget is a bug in the system.
- **Do** keep 16dp page gutters and 8/12dp gaps between related elements.
- **Do** use 16dp for primary surfaces, 12dp for nested surfaces, 999dp for pills.
- **Do** let the financial figure or the evidence be the largest, loudest element on the screen.
- **Do** use deep ocean and deep teal for small text and badges; bright ocean and teal are for large figures, fills, and progress.
- **Do** keep one coral primary action per screen and use ocean for structural actions.
- **Do** give every verification badge, progress figure, and impact number a visible explanation or source.
- **Do** keep every touch target at least 48dp and test at large system font sizes.
- **Do** use Material 3 components and Material Icons; theme them, don't replace them.

### Don't:
- **Don't** add drop shadows to cards, buttons, or the nav bar for structure.
- **Don't** use coral for page backgrounds, large cards, or decoration.
- **Don't** introduce a second typeface, a mono face, or a new display style.
- **Don't** invent a new radius, font size, or spacing step per screen.
- **Don't** use teal for ordinary actions; it means verified or progressing.
- **Don't** show the word "ditolak" for a failed grant selection; use "Belum lolos seleksi siklus ini".
- **Don't** assume a dark theme exists; the app currently ships a light-only scheme.
- **Don't** let content sit under the status bar, navigation bar, or keyboard.
