---
version: 1
slug: "es-explore-presentation-explore-page-dart-e042615e"
primary_target: "lib/features/explore/presentation/explore_page.dart"
related_targets: []
---

Scope: P03 Explore (Jelajahi), a StatefulShellRoute tab; mode Operate; Android-first phone (390dp), web target for demos. Audience: individual donors, often logged out, browsing on a phone. Job: find a credible marine-conservation project to support or save for later. Proof: project title, org, location, funding amount and progress from mock repositories. Constraints: no backend, no login requirement for browsing, offline saved snapshots, bilingual ID/EN, all actions keep their current routes.

Unresolved: interest ids and mock project categories still disagree (only `mangrove` matches); product owner must confirm the revised set.

## Direction contract

THESIS: Explore leads with the donor's own interests, not a generic feed. It refuses the usual "search + filter + undifferentiated card stack" opening: the first decision is which personal cause to support, shown as one dominant deck whose money and evidence are already visible.

OWN-WORLD: Paper-blue canvas, flat white surfaces with hairline borders; ocean blue for structure and amounts, teal for verified progress, coral reserved for one action. Plus Jakarta Sans, 16dp gutters, 16dp card radius, 48dp touch targets, tabular rupiah figures. The signature move is the interest deck: a large cover card where the funding amount is the loudest element on the first screen.

STORY: The donor arrives on a deck for a chosen interest, reads amount, progress and organization at a glance, swipes other matches, then meets a category chip row and compact rows for everything else. Saved scope and the map stay one tap away and keep their filters.

FIRST VIEWPORT: Flat app bar with title, count, search and filter; a small ocean label "Untuk minatmu · Penyu"; one dominant cover deck with title, org/location, progress caption, 8dp ocean→teal bar, 20/800 amount and a dot indicator; category chip row; "Proyek lainnya" heading and the first compact row; fixed four-tab navigation bar below.

FORM: Whole surface inside the established Material 3 world. Interest-first deck, position 3 of 7 grounded structures. seed: seed:b9866f6c0d1cdc1f

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
