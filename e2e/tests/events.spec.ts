import { test, expect } from "@playwright/test";

test("the Vienna event page links to Luma and loads its cover", async ({ page }) => {
  await page.goto("events/vienna-lean-meetup/");
  await expect(page.getByRole("heading", { name: "Vienna Lean Meetup" })).toBeVisible();

  await expect(page.getByRole("link", { name: "Register on Luma" })).toHaveAttribute(
    "href",
    "https://luma.com/3075kvc9",
  );
  await expect(page.locator('meta[property="og:url"]')).toHaveAttribute(
    "content",
    "https://leangineer.com/events/vienna-lean-meetup/",
  );

  const cover = page.locator('img[alt="Leangineer Vienna Lean Meetup cover"]');
  await expect(cover).toBeVisible();
  await expect.poll(() => cover.evaluate((img: HTMLImageElement) => img.naturalWidth)).toBeGreaterThan(0);
});
