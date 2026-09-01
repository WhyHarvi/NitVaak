const punctuationPattern = /[\u0964\u0965.,;:'"“”‘’…—–\-()[\]{}]/gu;

export function strictComparable(text: string): string {
  return text.normalize("NFC").replace(/\s/gu, "");
}

export function relaxedComparable(text: string): string {
  return strictComparable(text).replace(punctuationPattern, "");
}

export async function sha256Hex(value: string): Promise<string> {
  const bytes = new TextEncoder().encode(value);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, "0")).join("");
}

export async function fingerprints(text: string): Promise<{ strict: string; relaxed: string }> {
  const [strict, relaxed] = await Promise.all([
    sha256Hex(strictComparable(text)),
    sha256Hex(relaxedComparable(text)),
  ]);
  return { strict, relaxed };
}
