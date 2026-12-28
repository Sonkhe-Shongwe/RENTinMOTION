import { defineConfig } from "@playwright/test";

export default defineConfig({
  testDir: "./acceptance",
  timeout: 180_000,
  expect: { timeout: 10_000 },
  workers: 1,
  forbidOnly: Boolean(process.env.CI),
  retries: 0,
  outputDir: process.env.RIM_BROWSER_ARTIFACTS ?? "../build/acceptance-playwright",
  reporter: process.env.GITHUB_ACTIONS
    ? [["json", { outputFile: process.env.RIM_BROWSER_REPORT ?? "../build/playwright-ci.json" }]]
    : process.env.RIM_BROWSER_REPORT
      ? [["list"], ["json", { outputFile: process.env.RIM_BROWSER_REPORT }]]
      : "list",
  use: {
    browserName: "chromium",
    channel: process.env.RIM_BROWSER_CHANNEL || undefined,
    viewport: { width: 1366, height: 900 },
    locale: "en-ZA",
    timezoneId: "Africa/Johannesburg",
    actionTimeout: 10_000,
    navigationTimeout: 20_000,
    screenshot: "only-on-failure",
    trace: "retain-on-failure",
  },
});
