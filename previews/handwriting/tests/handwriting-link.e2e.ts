import { test } from "@e2e-dev/web"
import { expect } from "e2e"
import { mkdir, writeFile } from "node:fs/promises"
import { join } from "node:path"

test("the private handwriting link opens without adding test drawings to the collection", async ({ app, screen, browser }) => {
  await app.open("about:blank")
  const [response] = await Promise.all([
    browser.waitForResponse("**/api/handwriting/session?writer=*"),
    app.open("/handwriting"),
  ])
  expect(response.status).toBe(200)
  const before = await response.json() as { writerId: string; writerSaved: number; totalSaved: number; writerCount: number }
  await expect(screen.getByLabel("Who’s writing?")).toHaveValue(before.writerId)
  expect(before.writerSaved).toBe(0)
  await expect(screen.getByTestId("writer-progress")).toContainText("saved 0 of 40")
  const collectionProgress = `${before.totalSaved} ${before.totalSaved === 1 ? "sample has" : "samples have"} been saved from ${before.writerCount} ${before.writerCount === 1 ? "writer" : "writers"}`
  await expect(screen.getByTestId("collection-progress")).toHaveText(collectionProgress)
  await expect(screen.getByRole("heading", "Show us how you write")).toBeVisible()
  await expect(screen.getByRole("status")).toContainText("Check that your drawing")
  await expect(screen.getByTestId("sample-expected")).toHaveText("0")
  await expect(screen.getByRole("button", "Save sample", { exact: true })).toBeDisabled()
  await expect(screen.getByRole("button", "New writer", { exact: true })).toBeVisible()
  await app.screenshot("private-handwriting-collection-portrait")
  await browser.setViewport({ width: 874, height: 402 })
  await browser.emulateMedia({ colorScheme: "dark", reducedMotion: "reduce" })
  expect(await browser.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true)
  expect(await browser.evaluate(() => [...document.querySelectorAll('.sample-action-row button')].every(element => { const rect = element.getBoundingClientRect(); return rect.width >= 44 && rect.height >= 44 }))).toBe(true)
  await app.screenshot("private-handwriting-collection-landscape")
  await browser.setViewport({ width: 320, height: 568 })
  expect(await browser.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true)
  const afterResponse = await fetch(`${app.baseUrl}/api/handwriting/session?writer=${before.writerId}`)
  expect(afterResponse.status).toBe(200)
  const after = await afterResponse.json()
  const counts = (value: typeof before) => ({ writerId: value.writerId, writerSaved: value.writerSaved, totalSaved: value.totalSaved, writerCount: value.writerCount })
  const evidence = process.env.PIPCOUNT_PREVIEW_EVIDENCE ?? ".local-preview-artifacts"
  await mkdir(evidence, { recursive: true })
  await writeFile(join(evidence, "handwriting-link-counts.json"), JSON.stringify({ before: counts(before), after: counts(after) }, null, 2))
  expect(counts(after)).toEqual(counts(before))
  await expect(screen.getByTestId("writer-progress")).toContainText("saved 0 of 40")
  await expect(screen.getByTestId("collection-progress")).toHaveText(collectionProgress)
})

test("the Jev page gives a direct route to contribute handwriting", async ({ app, screen }) => {
  await app.open("/setup/jev")
  await screen.getByRole("link", "Add handwriting samples", { exact: true }).tap()
  await expect(screen.getByRole("heading", "Show us how you write")).toBeVisible()
  await expect(screen.getByRole("status")).toContainText("Check that your drawing")
})
