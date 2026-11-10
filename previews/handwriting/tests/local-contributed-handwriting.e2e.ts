import { test } from "e2e"
import { expect } from "e2e"
import { execFile } from "node:child_process"
import { readFile, writeFile, mkdir } from "node:fs/promises"
import { promisify } from "node:util"
import { join } from "node:path"
import { createHash } from "node:crypto"

if (process.env.PIPCOUNT_CONTRIBUTED_LOCAL === "1") {
  test("measure contributed handwriting using only the local recognition models", { timeout: 180000 }, async () => {
    const evidence = process.env.PIPCOUNT_JEV_EVIDENCE!
    const manifest = process.env.PIPCOUNT_JEV_MANIFEST!
    const script = process.env.PIPCOUNT_LOCAL_EVALUATOR!
    await mkdir(evidence, { recursive: true })
    const samples = JSON.parse(await readFile(manifest, "utf8")) as { id: string; expected: number; independent: boolean; split: string }[]
    expect(samples.length).toBeGreaterThan(0)
    expect(new Set(samples.map(row => row.id)).size).toBe(samples.length)
    expect(samples.every(row => row.independent === false && row.split === "reviewed-regression")).toBe(true)
    await writeFile(join(evidence, "manifest-snapshot.json"), JSON.stringify(samples, null, 2))
    await writeFile(join(evidence, "local-invocation.json"), JSON.stringify({ script, manifest, scriptSHA256: createHash("sha256").update(await readFile(script)).digest("hex") }, null, 2))
    const result = await promisify(execFile)(
      join(process.cwd(), ".runtime/digits-env/bin/python"),
      [script, manifest, evidence],
      { cwd: process.cwd(), timeout: 150000, maxBuffer: 1048576 },
    ).catch(async (error: { stdout?: string; stderr?: string }) => {
      await writeFile(join(evidence, "runner.stdout"), error.stdout ?? "")
      await writeFile(join(evidence, "runner.stderr"), error.stderr ?? "")
      throw error
    })
    await writeFile(join(evidence, "runner.stdout"), result.stdout)
    await writeFile(join(evidence, "runner.stderr"), result.stderr)
    const report = JSON.parse(await readFile(join(evidence, "local-evaluation.json"), "utf8"))
    const rows = report.rows as { id: string; expected: number; local: { status: string; value?: number } }[]
    const expected = new Map(samples.map(sample => [sample.id, sample.expected]))
    expect(rows.length).toBe(samples.length)
    expect(new Set(rows.map(row => row.id)).size).toBe(samples.length)
    for (const row of rows) {
      expect(expected.has(row.id), row.id).toBe(true)
      expect(row.expected, row.id).toBe(expected.get(row.id))
      expect(["ready", "unreadable"], row.id).toContain(row.local.status)
    }
    const correct = rows.filter(row => row.local.status === "ready" && row.local.value === expected.get(row.id))
    const wrong = rows.filter(row => row.local.status === "ready" && row.local.value !== expected.get(row.id))
    const minimumCoverage = 64 / 65
    await writeFile(join(evidence, "local-accuracy.json"), JSON.stringify({
      samples: samples.length, correct: correct.length, wrongAccepted: wrong.length,
      coverage: correct.length / samples.length, minimumCoverage, maximumWrongAccepted: 0,
      wrong, rejected: rows.filter(row => row.local.status === "unreadable"),
    }, null, 2))
    expect(wrong.length).toBe(0)
    expect(correct.length / samples.length).toBeGreaterThanOrEqual(minimumCoverage)
  })
}
