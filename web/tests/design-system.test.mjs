import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const read = path => readFileSync(new URL(path, import.meta.url), "utf8");

test("web Royal Graphite aliases match the desktop design tokens", () => {
  const native = read("../../spikes/qtquick_p2/DesignTokens.qml");
  const web = read("../src/design-system.css");
  const nativeTokens = Object.fromEntries(
    [...native.matchAll(/readonly property (?:color|int) (\w+): "?([#A-Fa-f0-9]+)"?\s*$/gm)]
      .map(([, name, value]) => [name, value]),
  );
  const webTokens = Object.fromEntries(
    [...web.matchAll(/--rg-([a-z-]+):\s*([^;]+);/g)].map(([, name, value]) => [name, value]),
  );
  const shared = {
    paper: "overviewPaper", ink: "overviewInk", muted: "overviewMuted", rule: "overviewRule",
    surface: "surface", metal: "whiteMetal", hover: "overviewHover", pressed: "feedbackPressed",
    "input-edge": "inputBorder", selection: "selectionSurface", "selection-edge": "selectionEdge",
    disabled: "disabledSurface", "disabled-ink": "disabledInk", shell: "shell",
    "shell-text": "shellText", "shell-muted": "shellMuted", "shell-border": "shellBorder",
    "shell-hover": "shellHover", "shell-selected": "shellSelected", "shell-selected-edge": "shellSelectedBorder",
    "shell-focus": "shellFocus", inspector: "materialDark", "photo-matte": "grandTourPhotoMatte",
    "primary-hover": "cobaltHover", active: "activeInk", "active-surface": "activeSurface",
    "active-dot": "activeDot", success: "cobaltSuccess", "success-surface": "cobaltSuccessSoft",
    "success-dot": "successDot", warning: "warningInk", "warning-surface": "warningSurface",
    "warning-dot": "warningDot", "neutral-dot": "neutralDot", danger: "cobaltDanger", "danger-surface": "dangerSoft",
    "control-radius": "controlRadius", "photo-radius": "imageRadius", "panel-radius": "panelRadius",
    "shell-radius": "shellControlRadius", target: "minimumTouchTarget", "focus-width": "focusWidth",
    "hover-duration": "hoverFeedbackMs", "press-duration": "pressFeedbackMs",
  };

  for (const [alias, key] of Object.entries(shared)) {
    const nativeValue = nativeTokens[key];
    assert.ok(nativeValue, `missing native token ${key}`);
    const unit = nativeValue.startsWith("#") ? "" : alias.endsWith("duration") ? "ms" : "px";
    assert.equal(webTokens[alias], nativeValue + unit, `--rg-${alias} must match ${key}`);
  }

  assert.match(native, /"Segoe UI"/);
  assert.match(web, /--rg-font: "Segoe UI", system-ui, sans-serif;/);
});

test("web catalogue maps every demo model to its accepted desktop photo", () => {
  const coverage = read("../../docs/design/VEHICLE_IMAGE_COVERAGE.tsv");
  const expected = Object.fromEntries(coverage.trim().split(/\r?\n/).slice(1).map(row => {
    const [, make, model, , , path] = row.split("\t");
    return [`${make} ${model}`, path];
  }));
  const fleet = read("../src/fleet.ts");
  const paths = Object.fromEntries([...fleet.matchAll(/import (\w+) from "\.\.\/\.\.\/([^"]+)";/g)]
    .map(([, alias, path]) => [alias, path]));
  const images = Object.fromEntries([...fleet.matchAll(/^\s+(\w+): (\w+),$/gm)]
    .map(([, key, alias]) => [key, paths[alias]]));
  const models = {
    ford_ranger: "Ford Ranger", kia_picanto: "Kia Picanto", suzuki_swift: "Suzuki Swift",
    toyota_corolla_cross: "Toyota Corolla Cross", yamaha_mt07: "Yamaha MT-07", honda_cb500f: "Honda CB500F",
  };

  for (const [key, model] of Object.entries(models)) {
    assert.ok(expected[model], `missing desktop photo for ${model}`);
    assert.equal(images[key], expected[model], model);
  }
});
