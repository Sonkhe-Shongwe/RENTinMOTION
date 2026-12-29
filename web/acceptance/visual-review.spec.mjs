import { join } from "node:path";
import { test, expect } from "@playwright/test";
import { withIsolatedReview, southAfricanDay as day } from "../scripts/isolated-review.mjs";
import { seedReportingHistory } from "../scripts/test-native-connected.mjs";

const button = (page, name) => page.getByRole("button", { name, exact: true });
const field = (page, name) => page.getByLabel(name, { exact: true });
const heading = (page, name) => page.getByRole("heading", { name, exact: true });

async function signIn(page, account) {
  await button(page, "Use existing access key").click();
  await field(page, "Email address").fill(account.email);
  await field(page, "Access key").fill(account.accessKey);
  await button(page, "Sign in").click();
}

test("Rendered candidate review across customer and staff pages", async ({ browser }, info) => {
  const output = process.env.RIM_VISUAL_OUTPUT;
  test.skip(!output, "Run the visual review with a private capture directory.");
  await withIsolatedReview(async ({ origin, accounts }) => {
    for (const width of [390, 1024, 1366]) {
      const context = await browser.newContext({
        viewport: { width, height: width === 390 ? 844 : 900 },
        locale: "en-ZA", timezoneId: "Africa/Johannesburg", reducedMotion: "reduce",
      });
      const shot = async (page, name, target) => {
        if (target) await expect(target).toBeVisible();
        if (name === "desk-analytics") {
          await expect(page.locator(".trend-plot svg").first()).toBeVisible();
        }
        if (["customer-catalogue", "customer-quote", "desk-fleet", "desk-bookings"].includes(name)) {
          for (const photo of await page.locator("main img").all()) {
            if (await photo.isVisible()) {
              await photo.scrollIntoViewIfNeeded();
              await expect.poll(() => photo.evaluate(image => image.complete && image.naturalWidth > 0)).toBe(true);
            }
          }
          await page.evaluate(() => window.scrollTo(0, 0));
        }
        await page.evaluate(() => document.fonts.ready.then(() => undefined));
        const layout = await page.evaluate(() => ({
          width: document.documentElement.clientWidth,
          scrollWidth: document.documentElement.scrollWidth,
          main: document.querySelectorAll("main").length,
        }));
        expect.soft(layout.scrollWidth, name + " page width").toBeLessThanOrEqual(layout.width);
        expect.soft(layout.main, name + " main landmark").toBe(1);
        await page.screenshot({ path: join(output, name + "-" + width + ".png"), fullPage: true, animations: "disabled" });
      };
      try {
        const portal = await context.newPage();
        await portal.goto(origin);
        await expect(heading(portal, "Kia Picanto")).toBeVisible();
        await portal.keyboard.press("Tab");
        await expect(portal.getByRole("link", { name: "Skip to content" })).toBeFocused();
        await shot(portal, "customer-catalogue", heading(portal, "Explore the fleet"));
        await portal.getByRole("combobox", { name: "Vehicle", exact: true }).selectOption("C005");
        await field(portal, "Pick-up").fill(day(10));
        await field(portal, "Return").fill(day(12));
        await button(portal, "Get a quote").click();
        await shot(portal, "customer-quote", portal.locator(".quote-total"));
        await shot(portal, "customer-sign-in", field(portal, "Password"));
        await signIn(portal, accounts[2]);
        await shot(portal, "customer-bookings-and-account", heading(portal, "My bookings"));
        await button(portal, "Account settings").click();
        await shot(portal, "customer-account-settings", heading(portal, "Sign-in details"));
        await button(portal, "Manage sessions").click();
        await shot(portal, "customer-sessions", heading(portal, "Active sessions"));
        await button(portal.getByRole("group", { name: "Account actions" }), "Sign out").click();

        const desk = await context.newPage();
        await desk.goto(origin + "/desk");
        await shot(desk, "desk-sign-in", field(desk, "Password"));
        await signIn(desk, accounts[0]);
        await shot(desk, "desk-overview", heading(desk, "Operations queue"));
        const nav = desk.getByRole("navigation", { name: "Rental desk sections" });
        await button(nav, "Analytics").click();
        await shot(desk, "desk-analytics", heading(desk, "Performance over time"));
        await button(nav, "Fleet").click();
        await shot(desk, "desk-fleet", heading(desk, "Vehicle details"));
        await button(nav, "Bookings").click();
        await shot(desk, "desk-bookings", heading(desk, "Booking details"));
        await button(nav, "My account").click();
        await shot(desk, "desk-my-account", heading(desk, "My account"));
        await button(desk, "Manage sessions").click();
        await shot(desk, "desk-sessions", heading(desk, "Active sessions"));
        await button(nav, "Accounts").click();
        await shot(desk, "desk-accounts", heading(desk, "Account register"));
        const register = desk.locator("section", { has: heading(desk, "Account register") });
        const choices = register.getByRole("row").filter({ hasText: accounts[2].email }).getByRole("button");
        await choices.click();
        await shot(desk, "desk-account-editor", button(desk, "Reset password").or(button(desk, "Issue setup link")));
        await button(desk, "Reset password").or(button(desk, "Issue setup link")).click();
        await button(desk.getByRole("alertdialog"), "Issue link").click();
        const issued = desk.getByRole("dialog", { name: /Password setup link/ });
        const recovery = new URL(await field(issued, "Password setup link").inputValue());
        expect(recovery.origin).toBe(origin);
        const reset = await context.newPage();
        await reset.goto(recovery.href);
        await shot(reset, "password-recovery", heading(reset, "Set your password"));
        await button(issued, "Done").click();
      } finally {
        await context.close();
      }
    }
  }, { seed: seedReportingHistory });
  await info.attach("capture-directory", { body: Buffer.from(output), contentType: "text/plain" });
});
