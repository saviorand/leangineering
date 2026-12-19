import { env } from "cloudflare:workers";

// The answers the form offers. They match `signupForm` in Leangineering/Course.lean; anything else
// is stored as no answer.
const choices = {
	language: ["python", "typescript", "java", "csharp", "go", "rust", "c", "ruby", "other"],
	payer: ["employer", "self", "unsure"],
	price: ["under-300", "300-600", "600-1000", "over-1000", "unsure"],
};

const text = (form: FormData, name: string, max: number): string | null => {
	const value = form.get(name);
	return typeof value === "string" && value.trim() ? value.trim().slice(0, max) : null;
};

const choice = (form: FormData, name: keyof typeof choices): string | null => {
	const value = text(form, name, 40);
	return value && choices[name].includes(value) ? value : null;
};

const problem = (status: number, message: string) =>
	new Response(`${message}\n\nGo back and try again, or write to hello@leangineer.com.\n`, {
		status,
		headers: { "Content-Type": "text/plain; charset=utf-8" },
	});

export default {
	async fetch(request) {
		if (request.method !== "POST") return Response.redirect(`${env.SITE}/course/`, 302);

		const ip = request.headers.get("CF-Connecting-IP") ?? "unknown";
		if (!(await env.LIMIT.limit({ key: ip })).success)
			return problem(429, "Too many signups from your network in the last minute.");

		let form: FormData;
		try {
			form = await request.formData();
		} catch {
			return problem(400, "That didn't look like the signup form.");
		}

		const thanks = Response.redirect(`${env.SITE}/course/thanks/`, 303);
		// People never see this field, so only a bot fills it in.
		if (text(form, "website", 10)) return thanks;

		const email = text(form, "email", 255);
		if (!email || email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email))
			return problem(400, "That email address doesn't look right.");

		await env.DB.prepare(
			`INSERT INTO signups (email, language, problem, payer, price, advanced, ref)
			 VALUES (?, ?, ?, ?, ?, ?, ?)`,
		)
			.bind(
				email,
				choice(form, "language"),
				text(form, "problem", 2000),
				choice(form, "payer"),
				choice(form, "price"),
				form.get("advanced") === "yes" ? 1 : 0,
				text(form, "ref", 40),
			)
			.run();
		return thanks;
	},
} satisfies ExportedHandler;
