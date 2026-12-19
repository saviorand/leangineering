import { env } from "cloudflare:workers";
import { SELF, applyD1Migrations, type D1Migration } from "cloudflare:test";
import { beforeEach, expect, inject, it } from "vite-plus/test";

declare module "vitest" {
	interface ProvidedContext {
		migrations: D1Migration[];
	}
}

beforeEach(async () => {
	await applyD1Migrations(env.DB, inject("migrations"));
	await env.DB.exec("DELETE FROM signups");
});

// Each test signs up from its own address, so the rate limit counts them apart.
let network = 0;
const post = (fields: Record<string, string>, ip = `198.51.100.${++network}`) =>
	SELF.fetch("https://signup.example/", {
		method: "POST",
		body: new URLSearchParams(fields),
		headers: { "CF-Connecting-IP": ip },
		redirect: "manual",
	});
const rows = async () => (await env.DB.prepare("SELECT * FROM signups").all()).results;

it("stores a signup and sends the reader to the thanks page", async () => {
	const response = await post({
		email: " ada@example.com ",
		language: "typescript",
		problem: "It breaks refunds.",
		payer: "employer",
		price: "600-1000",
		advanced: "yes",
		ref: "linkedin",
		website: "",
	});
	expect(response.status).toBe(303);
	expect(response.headers.get("Location")).toBe("https://leangineer.com/course/thanks/");
	expect(await rows()).toMatchObject([
		{
			email: "ada@example.com",
			language: "typescript",
			problem: "It breaks refunds.",
			payer: "employer",
			price: "600-1000",
			advanced: 1,
			ref: "linkedin",
		},
	]);
});

it("needs only an email, and drops answers the form doesn't offer", async () => {
	expect((await post({ email: "ada@example.com", language: "cobol" })).status).toBe(303);
	expect(await rows()).toMatchObject([
		{ language: null, problem: null, payer: null, price: null, advanced: 0, ref: null },
	]);
});

it("refuses a bad email", async () => {
	for (const email of ["", "ada", "ada@example", "a b@example.com", `${"a".repeat(250)}@example.com`])
		expect((await post({ email })).status).toBe(400);
	expect(await rows()).toEqual([]);
});

it("thanks a bot that fills in the hidden field, and stores nothing", async () => {
	expect((await post({ email: "bot@example.com", website: "spam" })).status).toBe(303);
	expect(await rows()).toEqual([]);
});

it("refuses a burst from one address", async () => {
	const statuses = [];
	for (let i = 0; i < 7; i++)
		statuses.push((await post({ email: "ada@example.com" }, "203.0.113.9")).status);
	expect(statuses.slice(0, 5)).toEqual([303, 303, 303, 303, 303]);
	expect(statuses).toContain(429);
});

it("sends a visitor to the course page", async () => {
	const response = await SELF.fetch("https://signup.example/", { redirect: "manual" });
	expect(response.headers.get("Location")).toBe("https://leangineer.com/course/");
});
