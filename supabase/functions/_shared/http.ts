export type BoundedJsonResult =
  | { ok: true; value: unknown }
  | { ok: false; status: number; code: string };

export async function readBoundedJson(
  req: Request,
  maxBytes: number,
): Promise<BoundedJsonResult> {
  if (!Number.isSafeInteger(maxBytes) || maxBytes < 1) {
    return { ok: false, status: 500, code: "INVALID_BODY_LIMIT" };
  }

  const declaredLength = req.headers.get("content-length");
  if (declaredLength !== null) {
    if (!/^\\d+$/.test(declaredLength)) {
      return { ok: false, status: 400, code: "INVALID_CONTENT_LENGTH" };
    }
    const declaredBytes = Number(declaredLength);
    if (!Number.isSafeInteger(declaredBytes)) {
      return { ok: false, status: 400, code: "INVALID_CONTENT_LENGTH" };
    }
    if (declaredBytes > maxBytes) {
      return { ok: false, status: 413, code: "REQUEST_TOO_LARGE" };
    }
  }

  const reader = req.body?.getReader();
  if (!reader) return { ok: false, status: 400, code: "INVALID_JSON" };

  const chunks: Uint8Array[] = [];
  let totalBytes = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      if (!value) continue;
      totalBytes += value.byteLength;
      if (totalBytes > maxBytes) {
        await reader.cancel().catch(() => undefined);
        return { ok: false, status: 413, code: "REQUEST_TOO_LARGE" };
      }
      chunks.push(value);
    }
  } catch {
    return { ok: false, status: 400, code: "INVALID_REQUEST_BODY" };
  }

  const bytes = new Uint8Array(totalBytes);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }

  let text: string;
  try {
    text = new TextDecoder("utf-8", { fatal: true }).decode(bytes);
  } catch {
    return { ok: false, status: 400, code: "INVALID_UTF8" };
  }

  try {
    return { ok: true, value: JSON.parse(text) as unknown };
  } catch {
    return { ok: false, status: 400, code: "INVALID_JSON" };
  }
}
