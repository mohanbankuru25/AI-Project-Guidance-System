import { describe, expect, it } from "vitest";
import { clampPercentage, parseCommaSeparatedList } from "./projectHelpers";

describe("projectHelpers", () => {
  it("parses and deduplicates comma-separated skills cleanly", () => {
    expect(parseCommaSeparatedList(" Python, React , , python, React, FastAPI ")).toEqual([
      "Python",
      "React",
      "python",
      "FastAPI",
    ]);
  });

  it("clamps percentages safely between 0 and 100", () => {
    expect(clampPercentage(-12)).toBe(0);
    expect(clampPercentage(64.6)).toBe(65);
    expect(clampPercentage(140)).toBe(100);
    expect(clampPercentage(Number.NaN)).toBe(0);
  });
});
