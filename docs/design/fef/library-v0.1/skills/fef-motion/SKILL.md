---
name: fef-motion
description: Designs purposeful, interruptible micro-interactions, spatial transitions
  and motion tokens. Use for animations, feedback, navigation, panels, or software
  that feels sluggish or static.
metadata:
  version: 0.1.0
  status: draft
---
# Motion and interaction
Respect adopted project authority, existing functionality, accessibility, asset rights and cost limits. Do not change production architecture, brand, release status or dependencies outside authorised scope. Label unverified outcomes. Load only the specialist skills necessary for this task.
- Ask what motion communicates. If it only delays a repeated action, remove it. Distinguish immediate acknowledgement, pending state and verified completion.
- Starting points: press feedback 80-120 ms, hover/selection 120-180 ms, menus 180-240 ms, spatial transitions 240-320 ms. These are tuning ranges, not gates. Frequent keyboard actions may need no animation.
- Use controlled ease-out for prompt arrival, smooth easing for relocation, and linear only for genuinely constant movement. Consider a spring when continuous retargeting helps; avoid excessive bounce for operational tools.
- Anchor menus to their trigger and preserve continuity between selected and detailed objects. Coordinate related elements, rather than applying identical staggered entrances everywhere.
- Motion must reverse or redirect from the current visual state. Do not queue obsolete transitions. Honour reduced-motion preferences and preserve all information with motion disabled.
- Test fast repeated actions, direction changes, Escape, resizing and real data changes. Capture recordings or frame evidence; profile real rendering on target hardware. Theoretical frame intervals are not measured performance.
Output: motion state map, product-specific personality, runtime evidence and explicit unverified conditions.
