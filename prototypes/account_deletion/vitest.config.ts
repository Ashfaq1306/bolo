import { defineConfig } from "vitest/config";

// The emulators are slow to answer first, above all on a busy computer.
export default defineConfig({ test: { hookTimeout: 60_000, testTimeout: 60_000 } });
