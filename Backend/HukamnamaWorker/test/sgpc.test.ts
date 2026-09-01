import { describe, expect, it } from "vitest";
import { dateInAmritsar, parseMukhwak, parsePosts, SGPCSourceError } from "../src/sgpc";

describe("SGPC parser", () => {
  it("extracts the official date, Ang, and only the first paragraph", () => {
    const posts = parsePosts([{
      id: 42,
      date: "2026-08-31T05:22:51",
      slug: "31-aug-2026",
      link: "https://sgpc.net/31-aug-2026/",
      title: { rendered: "31-Aug-2026" },
      content: {
        rendered: "<p>ਧਨਾਸਰੀ<br />ੴ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ ॥<br />ਹਰਿ ਜੀਉ ਕ੍ਰਿਪਾ ਕਰੇ ਤਾ ਨਾਮੁ ਧਿਆਈਐ ਜੀਉ ॥<br />ਸੋਮਵਾਰ (ਅੰਗ: ੬੯੦)</p><p>ਪੰਜਾਬੀ ਵਿਆਖਿਆ</p>",
        protected: false,
      },
    }]);
    const parsed = parseMukhwak(posts[0]!);
    expect(parsed.date).toBe("2026-08-31");
    expect(parsed.ang).toBe(690);
    expect(parsed.gurmukhi).toBe("ਧਨਾਸਰੀ\nੴ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ ॥\nਹਰਿ ਜੀਉ ਕ੍ਰਿਪਾ ਕਰੇ ਤਾ ਨਾਮੁ ਧਿਆਈਐ ਜੀਉ ॥");
    expect(parsed.gurmukhi).not.toContain("ਵਿਆਖਿਆ");
  });

  it("rejects content without an Ang marker", () => {
    const post = parsePosts([{
      id: 42,
      date: "2026-08-31T05:22:51",
      slug: "31-aug-2026",
      link: "https://sgpc.net/31-aug-2026/",
      title: { rendered: "31-Aug-2026" },
      content: { rendered: "<p>ਧਨਾਸਰੀ ਸਤਿਗੁਰ ਪ੍ਰਸਾਦਿ ਜੀਉ ਜੀਉ ਜੀਉ</p>", protected: false },
    }])[0]!;
    expect(() => parseMukhwak(post)).toThrow(SGPCSourceError);
  });

  it("uses the Amritsar civil date", () => {
    expect(dateInAmritsar(new Date("2026-08-30T20:00:00Z"))).toBe("2026-08-31");
  });
});
