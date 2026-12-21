---
name: defold-overlay-zfighting
description: Prevents Z-fighting on decals, ground shadows, traffic light lenses, and coplanar overlays in Defold using separate model and overlay render predicates with COMPARE_FUNC_LEQUAL and depth write disabled.
---

# Defold Overlay Render Pass (Prevent Z-Fighting)

Whenever adding or fixing decals, ground shadows, blood splatters, traffic light lenses, road markings, or any coplanar overlay geometry in this Defold project:

1. **Use the `overlay` material tag**:
   - Do **not** rely solely on large physical Z/Y offsets to hide Z-fighting.
   - Assign `tags: "overlay"` to the overlay's `.material` file (for example, `assets/materials/shadow_quad.material` for alpha-blended textures or `assets/materials/overlay_unlit.material` for solid/emissive overlays).

2. **Render order in `assets/render/custom.render_script`**:
   - First draw the base `model` predicate with `STATE_DEPTH_TEST` enabled, `graphics.COMPARE_FUNC_LESS`, and `render.set_depth_mask(true)`.
   - Second draw the `overlay` predicate with `STATE_BLEND` enabled (`SRC_ALPHA, ONE_MINUS_SRC_ALPHA`), `render.set_depth_mask(false)`, and `render.set_depth_func(graphics.COMPARE_FUNC_LEQUAL)`.
   - Third draw `particle`, then disable depth test and reset depth mask for `gui` and `text`.

3. **Camera lookup in `.render_script`**:
   - Always use `camera.get_cameras()` rather than hardcoded `msg.url(nil, "/player", "camera")` (which resolves to the `@render:` socket).
