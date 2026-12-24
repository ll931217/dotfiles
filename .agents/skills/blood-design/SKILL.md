---
name: blood-design
description: Apply the visual identity of Anomaly’s Blood website to apps, overlays, icons, and motion. Use when the user asks for Blood styling or a Blood-inspired redesign. Writing code in the Blood language alone does not imply this visual style.
---

# Blood design

Use [Blood’s homepage](https://blood-lang.org) and [red wordmark](https://github.com/anomalyco/blood/blob/625e8c74f8938a2f727e59770f5039bdccac9a8c/docs/assets/blood.svg) as the default visual reference. The rounded release checklist in the native UI examples illustrates widget behavior. Use that look only when requested.

## Make the identity unmistakable

- Set a near-black `#0a0a0a` canvas, white type and crimson `#dc1f3a` ink. Reserve crimson for the mark, large accents, progress and a few moving indicators. For small action stamps, start with near-black lettering on `#ff465a`. Check normal text against its actual background for at least 4.5:1 contrast in each state.
- Pair a solid red silhouette with an uppercase Anton wordmark. Choose a simple cutout related to the product. Path of Bao uses a winding path through a droplet. Keep the silhouette legible at 16, 24 and 48 px. Use the same mark in the launcher, header, empty state and overlay. Match its visible height to the capital letters.
- Use OpenMono Kinky for body copy and OpenMono Bold for actions, numbers and short headings. A desktop starting point is 38 px Anton, 24 px headings, 15 px body and 13–14 px controls. Retain mixed case for names and running text. Use JetBrains Mono or a system monospace as fallback and test non-Latin text.
- [Upstream typefaces and licenses](https://github.com/anomalyco/blood/tree/625e8c74f8938a2f727e59770f5039bdccac9a8c/site/vendor/landing-base/public/fonts) include `anton`, `openmono-kinky-400` and `openmono-brand-700`. Preserve both OFLs when distributing. For GTK3 on Linux, register local TTFs privately with Fontconfig before Pango starts. Verify actual family names with fc-scan.

## Choose the renderer

Prefer **native Blood UI** (`pkg/ui`) for new Blood desktop apps and migrations to Blood rendering. Keep the existing toolkit when the user only requests a visual restyle. Check `blood guide ui` against the project’s pinned compiler.

- Use `ui.app` for a standalone window. For a resident launcher with its own IPC loop, use `ui.Window`, `ui.Scene` and `ui.View`. Open a hidden activating floating panel. Poll without blocking, route input in order, invalidate changed content and present only when needed. Preserve window class, monitor placement, focus restoration and hotkey toggling.
- Register bundled fonts with `Window.font`. Use explicit `ui.Style` colors and `.Sharp` corners. Give the native text field a single placeholder, fit long labels at grapheme boundaries, and keep secrets out of rendered text and accessibility labels. Upload decoded RGBA icons to the window and bound the texture cache. Keep clipboard, app discovery and icon decoding independent of rendering.
- For text copy and paste, use the resident Blood window. Keep polling while hidden so X11 selection requests are served. On Wayland, verify focus and input serial requirements before relying on a background copy. Test transfers against a second client, including a new owner after dismissal. Keep history opt-in and independent of explicit transfers.
- On Linux, follow the [native UI build notes](https://github.com/anomalyco/blood/tree/v0.0.22/pkg/ui) for the pinned version. Blood 0.0.22 needs wgpu-native v29, Vulkan and a compatible Clang. If external package compilation rejects the host’s inline assembly, use the matching official UI sources as workspace members. Pin and verify downloads. In x-cast use `make check lint test build` and `make integration`.
- Check the executable and loaded libraries for GTK dependencies after migration. Exercise actual input and rendering on an isolated display first. Software Vulkan under Xvfb tests X11 behavior. Separately check the target window manager, GPU, input method and clipboard before replacing a running launcher.

## Lay out a working interface

Start from an 8 px grid with 16 px between related groups and 24–32 px outer margins. Use a continuous surface and thin charcoal rules. Let typography organize the page. Avoid nested cards, glowing edges, pills and decorative gradients.

- Give selectable rows, number stamps, tab underlines and progress tracks **0 px corner radius**. Keep buttons and fields square or use at most 2 px. Give the primary action a solid red stamp and secondary actions a quiet outline.
- Fill the selected row from edge to edge within the list. Put spacing inside it. Use a flat tint with a straight red leading edge or an inverted number. Keep keyboard focus visible and distinguish completion and errors with a mark or text.
- Keep the same square geometry in normal, hover, pressed, selected, focused and inactive states, including combinations. In GTK3, scope rules to the app’s list and its `list > row` nodes. Explicitly reset inherited margins, radius, borders, background images and shadows before adding selection and focus cues. In Blood UI, set `ui.Style` radius and state backgrounds explicitly and check parent clipping and corner overrides.

For an overlay, reduce the brand to about 21 px, prioritize the current task and keep the next step visible. Preserve click-through, focus and hotkeys. Ellipsize low-priority metadata before instructions. Keep long content scrollable.

## Preserve desktop icons

Use the product mark for its own identity. Keep third-party app icons in their original proportions and colors. Reserve a consistent logical size and load at the display scale.

For launcher results, resolve the desktop entry’s `Icon` through the active icon theme or load its trusted absolute image path. Match windows to desktop entries by app ID, `StartupWMClass` or window class and instance. Avoid constructing paths from window titles or arbitrary metadata. Clear recycled images and use a recognizable fallback for the item type when lookup or decoding fails.

Prefer `image.decode` and `image.resample` for raster art and `svg.render` for supported vectors. Bound input bytes and pixels, fit the longer side and center straight RGBA in a transparent square. Recolor only symbolic icons. Stock Blood 0.0.22 can silently skip SVG stylesheets, clipping, masks, filters and radial gradients. Check the project’s renderer extensions before adding a decoder. In x-cast, keep icon decoding in Blood and extend the pinned SVG package through `extensions/svg/` and `patches/`. Reject unsupported artwork without fetching external resources. Compare installed icons at normal and double scale and check alpha, outlines and labels before removing a fallback.

## Motion

- Retarget the underline from its current position, animate progress toward the new fraction and reveal changed content briefly. Keep labels fixed. Use 120–200 ms hover and switch transitions. Avoid repeating decorative motion.
- With Blood’s motion package, start with SNAP for selection, REFLOW for progress and SETTLE for content. Use monotonic elapsed time, clamp overshoot to control bounds, and stop repainting when settled. Respect system reduced motion and make the settled state immediate.

## Verify the rendered result

- Compare the running interface with the reference. Check the active profile, desktop theme, icon theme and scale. If using an isolated display, reproduce those settings where possible and report which checks ran there and which ran on the live desktop.
- Inspect all four selection corners and both edges while navigating by keyboard and pointer, including hover over selection and loss of focus. Check real themed icons, absolute paths, a missing icon and a window matched to an app. Change the query to expose stale images.
- Exercise applicable flows at compact and expanded sizes. Check long labels and confirmations, missing fonts, non-Latin input, empty and error states, rapid reversals and reduced motion. For launchers, open, dismiss and reopen with the hotkey. Verify input focus on open and focus restoration on dismissal.
