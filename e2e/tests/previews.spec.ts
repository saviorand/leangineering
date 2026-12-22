import { expect, test } from "@playwright/test";

// What LinkedIn, Slack and the like read when somebody shares a link. The tags carry the public
// address, so the picture is fetched from the site under test by its path.
const pages = [
  "",
  "blog/",
  "blog/rattle-and-lean/",
  "blog/lean-anything/",
  "blog/checking-agent-code/",
  "blog/realworld-in-lean/",
  "awesome/",
  "awesome/official/",
  "course/",
  "events/vienna-lean-meetup/",
];

for (const path of pages) {
  test(`/${path} has a link preview with a picture`, async ({ page, request }) => {
    await page.goto(`/${path}`);
    const tag = (name: string) => page.locator(`meta[property="${name}"]`);
    await expect(tag("og:title")).toHaveAttribute("content", /\S/);
    await expect(tag("og:description")).toHaveAttribute("content", /\S/);
    await expect(tag("og:url")).toHaveAttribute("content", `https://leangineer.com/${path}`);
    await expect(page.locator('meta[name="twitter:card"]')).toHaveAttribute("content", "summary_large_image");
    const image = await tag("og:image").getAttribute("content");
    const response = await request.get(new URL(image!).pathname);
    expect(response.status()).toBe(200);
    expect(response.headers()["content-type"]).toContain("image/png");
  });
}
