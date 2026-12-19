import { test as base, expect } from "@playwright/test";

// Every test fails if its page logs an error.
const test = base.extend<{ consoleErrors: string[] }>({
  consoleErrors: [
    async ({ page }, use) => {
      const errors: string[] = [];
      page.on("console", (m) => m.type() === "error" && errors.push(m.text()));
      page.on("pageerror", (e) => errors.push(String(e)));
      await use(errors);
      expect(errors).toEqual([]);
    },
    { auto: true },
  ],
});

test("the header links to the course page, whose button leads to the form", async ({ page }) => {
  await page.goto("./");
  await page.locator(".site-header").getByRole("link", { name: "Course" }).click();
  await expect(page).toHaveURL(/\/course\/?$/);
  await page.getByRole("link", { name: "Tell me you're interested" }).click();
  await expect(page).toHaveURL(/\/course\/?#join$/);
  await expect(page.getByLabel("Your email")).toBeInViewport();
});

test("a signup sends every answer, and the link it came from, to the Worker", async ({ page, baseURL }) => {
  let sent = "";
  // Stands in for the Worker in `worker/`, which has its own tests.
  await page.route("https://leangineer-signup.*.workers.dev/", async (route) => {
    sent = route.request().postData() ?? "";
    await route.fulfill({ status: 303, headers: { Location: `${baseURL}/course/thanks` } });
  });

  await page.goto("course/?ref=linkedin");
  await page.getByLabel("Your email").fill("ada@example.com");
  await page.getByLabel("What do you mostly write?").selectOption("TypeScript or JavaScript");
  await page.getByLabel("What goes wrong with the code your agent writes?").fill("It breaks refunds.");
  await page.getByLabel("Who would pay for a course like this?").selectOption({ label: "Me" });
  await page.getByLabel("What would these four weeks be worth to you?").selectOption("€600 to €1,000");
  await page.getByLabel(/advanced course/).check();
  await page.getByRole("button", { name: "Count me in" }).click();

  await expect(page.getByRole("heading", { name: "You're on the list" })).toBeVisible();
  expect(Object.fromEntries(new URLSearchParams(sent))).toEqual({
    email: "ada@example.com",
    language: "typescript",
    problem: "It breaks refunds.",
    payer: "self",
    price: "600-1000",
    advanced: "yes",
    website: "",
    ref: "linkedin",
  });
});

test("the form isn't sent without an email", async ({ page }) => {
  await page.goto("course/");
  await page.getByRole("button", { name: "Count me in" }).click();
  await expect(page).toHaveURL(/\/course\/?$/);
  expect(await page.getByLabel("Your email").evaluate((i: HTMLInputElement) => i.validity.valueMissing)).toBe(true);
});
