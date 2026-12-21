import { describe, expect, it } from "vitest";
import { type CorpusShabad, incomingClauses, matchClauses } from "../src/clauses";
import days from "./fixtures/clause-matches.json";

interface Day { date: string; ang: number; gurmukhi: string; shabads: CorpusShabad[] }

/** Real SGPC posts, each with the corpus fingerprints around its Ang. */
const fixtures = days as unknown as Day[];

async function match(date: string, allowSpelling = false, change = (day: Day) => day) {
  const day = change(structuredClone(fixtures.find(item => item.date === date)!));
  return matchClauses(await incomingClauses(day.gurmukhi), day.shabads, day.ang, allowSpelling);
}

describe("line-by-line matching of real posts", () => {
  it("joins a salok with the pauri that follows it", async () => {
    expect(await match("2026-12-19")).toEqual({
      shabadID: "AGU", startLineID: "6ND3", endLineID: "RKTF", method: "lines",
    });
    expect(await match("2026-12-07")).toMatchObject({ shabadID: "ZKW", startLineID: "X8ND", endLineID: "08DT" });
    expect(await match("2026-11-24")).toBeDefined();
  });

  it("leaves out a section heading SGPC repeats", async () => {
    expect(await match("2026-12-14")).toMatchObject({ shabadID: "KH0", startLineID: "75HK", endLineID: "CFUD" });
    expect(await match("2026-11-07")).toBeDefined();
  });

  it("matches a passage that is only part of a database entry", async () => {
    expect(await match("2026-10-24")).toMatchObject({ shabadID: "BLU" });
  });

  it("rejects a differently spelled clause unless allowed, and then says so", async () => {
    expect(await match("2026-12-17")).toBeUndefined();
    expect(await match("2026-12-17", true)).toEqual({
      shabadID: "Q04", startLineID: "70PW", endLineID: "Q96J", method: "lines-spelling",
    });
  });

  it("rejects missing, reordered or extra lines, and a passage on another Ang", async () => {
    const lines = (day: Day) => day.gurmukhi.split("॥");
    for (const allowSpelling of [false, true]) {
      expect(await match("2026-12-19", allowSpelling, day => {
        day.gurmukhi = lines(day).filter((_, index) => index !== 3).join("॥");
        return day;
      })).toBeUndefined();
      expect(await match("2026-12-19", allowSpelling, day => {
        const parts = lines(day);
        [parts[2], parts[3]] = [parts[3]!, parts[2]!];
        day.gurmukhi = parts.join("॥");
        return day;
      })).toBeUndefined();
      expect(await match("2026-12-19", allowSpelling, day => {
        day.gurmukhi += "ਇਹ ਵਾਧੂ ਪੰਕਤੀ ਹੈ ॥";
        return day;
      })).toBeUndefined();
      expect(await match("2026-12-19", allowSpelling, day => ({ ...day, ang: 12 }))).toBeUndefined();
    }
  });

  it("refuses to choose between two identical passages", async () => {
    expect(await match("2026-12-14", false, day => {
      day.shabads.push(structuredClone(day.shabads.find(item => item.shabadID === "KH0")!));
      return day;
    })).toBeUndefined();
  });
});
