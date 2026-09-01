import { describe, expect, it } from "vitest";
import { monthRange } from "../src/index";

describe("monthRange", () => {
  it("returns the first and last day of a 31-day month", () => {
    expect(monthRange("2026-09")).toEqual({ start: "2026-09-01", end: "2026-09-30" });
  });

  it("returns the last day of February in a non-leap year", () => {
    expect(monthRange("2026-02")).toEqual({ start: "2026-02-01", end: "2026-02-28" });
  });

  it("returns the last day of February in a leap year", () => {
    expect(monthRange("2028-02")).toEqual({ start: "2028-02-01", end: "2028-02-29" });
  });

  it("handles a December month correctly", () => {
    expect(monthRange("2026-12")).toEqual({ start: "2026-12-01", end: "2026-12-31" });
  });

  it("rejects malformed input", () => {
    expect(monthRange("2026-9")).toBeUndefined();
    expect(monthRange("2026/09")).toBeUndefined();
    expect(monthRange("")).toBeUndefined();
    expect(monthRange("2026-13")).toBeUndefined();
    expect(monthRange("2026-00")).toBeUndefined();
  });
});
