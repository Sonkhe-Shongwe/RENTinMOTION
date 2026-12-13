---
name: fef-components
description: Designs and refines controls, navigation, menus, forms, tables and feedback
  states. Use for component craftsmanship, keyboard interactions and accessible operational
  workflows.
metadata:
  version: 0.1.0
  status: draft
---
# Component craftsmanship
Respect adopted project authority, existing functionality, accessibility, asset rights and cost limits. Do not change production architecture, brand, release status or dependencies outside authorised scope. Label unverified outcomes. Load only the specialist skills necessary for this task.
- Define the component's job, data contract, state matrix and keyboard behaviour before styling. Distinguish default, hover, pressed, focus, selected, disabled, pending, error, empty and success where applicable.
- Use meaningful labels, predictable controls, accessible names, visible focus, and actionable feedback near the source of error. Keep destructive actions proportionate and preserve existing safeguards.
- Distinguish selected from focused and unavailable from loading. Do not make an inert surface resemble a clickable control. Icons support meaning; use text for unfamiliar actions.
- Preserve the user's context and keyboard position when filtering, sorting and opening/closing overlays. Use native semantics or proven accessible primitives where appropriate.
- Test realistic dense and sparse data, long text, mouse, keyboard, rapid repeated actions, Escape and errors. On web, apply relevant WCAG requirements; for native, assess platform accessibility and assistive technology separately.
Output: state matrix, rendered representative states and actual interaction results.
