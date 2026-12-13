# Aesthetic Excellence | Macro 1 composition studies (196)

Status: provisional visual exploration under DEC-047, not native application, final concept selection, brand change, acceptance, or release. Compare with [plan](../../AESTHETIC_EXCELLENCE_PLAN.md), [approved brief](../../MASTER_DESIGN_BRIEF.md), [prior Cobalt study](../d1-cobalt-photo-v18/DESIGN_REVIEW.md), and [integrated baseline](../../../engineering/FEF_INTEGRATION_195.json). Candidate D remains the approved fallback. Source baseline 1980d9320688e23c6deb9c42d940ba25c3ebbe77; planning parent 9844b2bcd121ac8ec74f9f702e08bd7c9d064f57. Main QML blob 42fb66363aa198ec83a300ab29c049ed5d896a09. Reviewed live QML/DesignTokens, fixture rows, design brief, archived D1/FEF studies and recorded Candidate D evidence; did not retrieve a fresh native screenshot or independently review integrated archive bytes. The existing Cobalt/D pilot observations (conventional card grid and heterogeneous documentary photography) guide this exploration; no fresh matched native comparison claimed.

## Alternative composition

| Direction | Hierarchy and composition | Trade-off |
|---|---|---|
| Apex | Graphite editorial shell, horizontal workspace navigation, large selected media stage and vertical vehicle list; urgency first in Overview and large contextual contract detail | Strong visual focus, fewer simultaneously visible vehicles, dark palette needs careful contrast |
| Gridline | Quiet green/neutral operations palette, persistent expanded rail, register-first density and narrower right detail inspector | Best repeated register workflow hypothesis, less differentiated visual character |
| Grand Tour | Warm neutral and navy, gallery-led selection with bottom action strip, readiness-first Overview, left contract detail/right register | Broad image-led identity, strong dependence on consistent licensed model photography and compact layout |

Same fictional fixture: 131 total, 130 available, 1 active, R1,400 active booked value (not revenue), R001/C002 overdue by 14 days as of pinned 13 November 2026, R002 returned. Six visible catalogue records are an excerpt. Generic original car outlines are explicitly labelled photo-slot illustrations, not model photos. No new external artwork, rights or dependencies. Proposed nav/compositions and palette are not final identity. All buttons are static indications, not executable domain operations; compact More is a layout hypothesis, not an implemented menu. Preserve the actual existing navigation (including Lab and other tools), both gallery and table, edit/retire/photo/disclosure, canonical selection, filters/sort, error/empty states, quote/revalidation/save/return/archive gates. Selected/empty and compact representations are not complete feature or state coverage.

## Reproduce and inspect

The exact editable SVG generator is archived as [concepts.mjs.gz](concepts.mjs.gz), Git blob ea0fc1e58c24a1331edd2e73a89c0d201aa10d8d, gzip SHA-256 5260f1e1e5a7669d3918d8ff05674724801416d84bc7f973824bf1a435116699; uncompressed source SHA-256 0dfdfbcbe7bac24835483db447561424739c80ab0fddc75ec6daa8ac62696ed1. In the existing Git checkout, unpack to a temporary review directory and run Node 22 there (no installation or additional owner download prescribed). For example from this folder in a Linux shell: `mkdir -p /tmp/rim196 && gzip -dc concepts.mjs.gz > /tmp/rim196/concepts.mjs && (cd /tmp/rim196 && node concepts.mjs)`. PowerShell can use existing Python gzip and Node if available. SVGs are generated deterministically and editable; the compressed source is preserved byte-for-byte, not the individual PNGs or SVG files. Review boards were rendered in-session. Expected frame hashes:

```
6692da8dc7c747c8ebf65b512e375c288c17a90a2e2e5ea891342c76e5acf35d  apex-compact-empty.svg
a8de79f1ad38218a5e2990d211ca479fe6a7bd77bcbba2050920437420c92b83  apex-compact-selected.svg
bfeced5f98399d021b2ed8325499b26be034e21c62548630d408624595c0f932  apex-fleet.svg
44db391f509b016dbe5e29119e39b8faa137f0273f55769572f692630e7cdd9e  apex-overview.svg
29c3fe51f01081ff677b7ec38d1909b3e37d4344816eba767b014d8a8cabdd7a  apex-rentals.svg
acc57d22fc72ff4d9cace83c4d58ad2533d655c8b75f1530c02cd7e9530480a2  grandtour-compact-empty.svg
5efa93c280f71fa63ec0b5f679536258cc9ea547648c8bfa4eb65763edb935bd  grandtour-compact-selected.svg
4fd510f5c34deb0fa6f4b673a583f5e51f11c3bd765dff9179e4c854fc9be54c  grandtour-fleet.svg
a67f38ac66e3087c69d9fa8f544958f3f01079263e63dd588c3a46034e1c0c3d  grandtour-overview.svg
acca77804c59e9a5b296c2e16acf56f864bce5bb3dd1a4b4f2d82589397ff86b  grandtour-rentals.svg
64d559a46846b659154e65983c7ae2c3ce50f03f8779d4884ce960923e2f02b6  gridline-compact-empty.svg
372b515ebd39415de0e2bfd8c001a7716bcaaab8ee5375db17352a0cd30c99b8  gridline-compact-selected.svg
99434d6cdcda83a254096e7771a67e83516697505beb7c6c45e052c395a7f762  gridline-fleet.svg
f959c4462061931cbfd4c9455219ecb1e357a36ea1b264508e6cdfe9f050861e  gridline-overview.svg
c10ce7c37e73198875daa385826682800d32be2e57f411c4272c421f2fdc9e06  gridline-rentals.svg
```

## Verification and review

Node 22 generated 15 SVGs: three wide 1500x860 core workspaces per direction; 1280x720 selected Fleet and 1024x660 empty Fleet per direction. Linux lxml parsed all 15, checked all rectangle extents; CairoSVG rendered all 15; Chromium/Playwright inline SVG getBBox checks yielded no viewport text violations or pairwise text intersections greater than 2 px horizontal and 3 px vertical. Initial 12 frames reviewed; sparse panels and weak gallery selection were identified, then detail data, readiness excerpt, explicit selection and additional compact frames added and regenerated. Self-review only. Generic media slots, uniform overview metric structure, residual white space, incomplete actions and absence of full model photos mean these are **preliminary composition studies**, not exceptional/high-fidelity concepts. Compact selection and empty states have static geometry evidence only, not actual responsive native layouts. No full matched native render, independent critique, contrast, keyboard, motion, performance or functionality verification; no new visual quality score. No production code changed. Native evidence remains source-pinned in the integration record. Automatic main run 49144165311 was still in progress at inspection; no new native pass inferred. Three secondary branches were behind main with no unique commits, zero open PRs; no visibility into unpublished owner-local changes. No new kit, cost, downloads required of owner, manual dispatch, FEF adoption, release or reweighting.

## Review decision

Recommend Grand Tour for further refinement if aesthetic distinction is the dominant aim; Gridline if efficiency takes precedence; Apex if the preferred product is a dark editorial workspace. Recommendation is a design hypothesis, not a measured superiority or approval. Review these studies with the owner; refine the preferred composition with actual existing model photographs and matched Candidate D views before claiming high-fidelity completion. Native changes require explicit direction authorization, then isolated implementation and affected verification. The owner may reject all three and request another iteration. No new points (97/100, REL 0/3).
