---
name: trocly-ux-craft
description: Use for focused UX and visual improvements in Trocly Mobile, especially accessibility, dark mode, and Arabic/French support. Avoid generic redesigns and decorative filler.
---

# trocly-ux-craft

Improve the specific user experience requested while preserving Trocly's established product identity.

## Workflow

1. Inspect the target screen, its navigation and state handling, existing design tokens, and nearby screens before proposing or changing UI.
2. Identify the concrete user problem and the smallest change that resolves it. Keep existing hierarchy and interaction patterns unless they are the source of the problem.
3. Reuse `AppColors`, `AppTypography`, and existing widgets. Use adaptive color helpers for theme-sensitive surfaces and text; do not introduce one-off colors when a token or helper fits.
4. Preserve the warm, practical Trocly visual language. Avoid ornamental gradients, stacked cards, gratuitous badges, excessive animation, generic marketing copy, and controls that do not serve the task.
5. Treat French and Moroccan Arabic as first-class layouts: use translations, verify right-to-left flow, and avoid hardcoded user-facing strings.
6. Check normal text contrast at 4.5:1 minimum, large text and meaningful icons at 3:1 minimum, and make interactive targets comfortably tappable.
7. Cover loading, empty, error, and success states when the change affects them. Keep image loading and caching consistent with the existing `TroclyImage` component.
8. Add a focused test for new behavior or the reported visual regression. Run the smallest relevant Flutter checks and inspect both light and dark themes when applicable.

## Quality bar

Every visual change should have a clear user benefit, fit the existing screen, and remain understandable without explanation. Prefer calm hierarchy and readable content over novelty. Report any unverified visual assumptions rather than claiming pixel-level validation.
