---
name: blood-design
description: Apply the visual identity of Anomaly’s Blood website to apps, overlays, icons, and motion. Use when the user asks for Blood styling or a Blood-inspired redesign. Writing code in the Blood language alone does not imply this visual style.
---

# Blood design

Use [Blood’s homepage](https://blood-lang.org) and [red wordmark](https://github.com/anomalyco/blood/blob/625e8c74f8938a2f727e59770f5039bdccac9a8c/docs/assets/blood.svg) as the default visual reference. The rounded release checklist in the native UI examples illustrates widget behavior. Use that look only when requested.

## Make the identity unmistakable

- Set a near-black `#0a0a0a` canvas, white type and crimson `#dc1f3a` ink. Reserve red for the mark, the main action, progress and a few moving indicators. Use black lettering on bright red stamps. Check contrast at the actual text size and brighten small stamps as needed.
- Pair a solid red silhouette with an uppercase Anton wordmark. Choose a simple cutout related to the product. Path of Bao uses a winding path through a droplet. Keep the silhouette legible at 16, 24 and 48 px. Use the same mark in the launcher, header, empty state and overlay. Match its visible height to the capital letters.
- Use OpenMono Kinky for body copy and OpenMono Bold for actions, numbers and short headings. A desktop starting point is 38 px Anton, 24 px headings, 15 px body and 13–14 px controls. Retain mixed case for names and running text. Use JetBrains Mono or a system monospace as fallback and test non-Latin text.
- [Upstream typefaces and licenses](https://github.com/anomalyco/blood/tree/625e8c74f8938a2f727e59770f5039bdccac9a8c/site/vendor/landing-base/public/fonts) include `anton`, `openmono-kinky-400` and `openmono-brand-700`. Preserve both OFLs when distributing. For GTK3 on Linux, register local TTFs privately with Fontconfig before Pango starts. Verify actual family names with fc-scan.

## Lay out a working interface

Use the product’s existing toolkit. Start from an 8 px grid with 16 px between related groups and 24–32 px outer margins. Use a continuous surface, thin charcoal rules and square or 2 px corners. Let typography organize the page. Avoid nested cards, glowing edges, large pills and decorative gradients.

Give the most important action a solid red stamp. Use quiet outlined secondary actions, a sliding red underline for the active tab, a thin square progress track and a numbered margin for ordered tasks. A selected row can have a tinted background and an inverted number. Distinguish focus, selection and completion using shape or text as well as color.

For an overlay, reduce the brand to about 21 px, prioritize the current task and keep the next step visible. Preserve click-through, focus and hotkeys. Ellipsize low-priority metadata before instructions. Keep long content scrollable.

## Motion and verification

- Retarget the underline from its current position, animate progress toward the new fraction and reveal changed content briefly. Keep labels fixed. Use 120–200 ms hover and switch transitions. Avoid repeating decorative motion.
- With Blood’s motion package, start with SNAP for selection, REFLOW for progress and SETTLE for content. Use monotonic elapsed time, clamp overshoot to control bounds, and stop repainting when settled. Respect system reduced motion and make the settled state immediate.
- Inspect rendered output alongside the reference. Check compact and expanded sizes, long labels, missing fonts, empty and error states, dialogs, keyboard focus, rapid reversals and reduced motion. For native applications, inspect real toolkit windows. Distinguish isolated display tests from live desktop verification.
