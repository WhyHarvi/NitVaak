import { describe, expect, it } from "vitest";
import { fingerprints, relaxedComparable, strictComparable } from "../src/fingerprint";

describe("Gurbani matching fingerprints", () => {
  it("ignores layout whitespace without changing Gurbani", () => {
    expect(strictComparable("ੴ  ਸਤਿਗੁਰ\nਪ੍ਰਸਾਦਿ ॥")).toBe(strictComparable("ੴਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ ॥"));
  });

  it("keeps strict punctuation and offers an explicit relaxed fallback", async () => {
    const strictA = await fingerprints("ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ ॥");
    const strictB = await fingerprints("ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ");
    expect(strictA.strict).not.toBe(strictB.strict);
    expect(strictA.relaxed).toBe(strictB.relaxed);
    expect(relaxedComparable("ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ ॥")).toBe("ਸਤਿਗੁਰਪ੍ਰਸਾਦਿ");
  });
});
