import { bindings, defineConfig } from "cf/config";
import * as entrypoint from "./src/index.ts" with { type: "cf-worker" };

// Receives the course page's signup form (leangineer.com/course) and stores it in D1.
export default defineConfig({
	worker: {
		name: "leangineer-signup",
		compatibilityDate: "2026-11-23",
		entrypoint,
		env: {
			DB: bindings.d1({ name: "leangineer-signups", jurisdiction: "eu" }),
			LIMIT: bindings.rateLimit({ namespace: "7301", simple: { limit: 5, period: 60 } }),
			SITE: bindings.text("https://leangineer.com"),
		},
		// The privacy note says IP addresses aren't kept, and request logs would hold them.
		observability: { enabled: false },
		previewUrls: false,
	},
});
