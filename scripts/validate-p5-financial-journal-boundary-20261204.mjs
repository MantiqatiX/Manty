import { readFile } from "node:fs/promises";
import { pathToFileURL } from "node:url";

export function validateFinancialJournalBoundary(source) {
  const errors = [];
  const requireMatch = (pattern, message) => {
    if (!pattern.test(source)) errors.push(message);
  };

  requireMatch(
    /const allowedOrigin\s*=\s*"https:\/\/mantiqatix\.github\.io";/,
    "Financial journal CORS origin must match the canonical GitHub Pages host.",
  );
  requireMatch(
    /admin\.auth\.getUser\(token\)/,
    "Financial journal must verify the caller's bearer token.",
  );
  requireMatch(
    /if\s*\(authError\s*\|\|\s*!user\s*\|\|\s*user\.is_anonymous\)/,
    "Financial journal must reject missing and anonymous Auth users.",
  );
  requireMatch(
    /admin\.rpc\("post_financial_journal_backend"/,
    "Financial journal must call the actor-bound backend RPC.",
  );
  requireMatch(
    /p_user_id:\s*user\.id/,
    "Financial journal actor must come from the verified Auth user.",
  );

  requireMatch(
    /async function readBoundedBody[\s\S]*?req\.body\?\.getReader\(\)/,
    "Financial journal must stream the request body instead of buffering it unbounded.",
  );
  requireMatch(
    /totalBytes \+= value\.byteLength[\s\S]*?totalBytes > maxBytes/,
    "Financial journal must enforce the byte limit while streaming, including chunked bodies.",
  );
  requireMatch(
    /readBoundedBody\(req, 65536\)/,
    "Financial journal must apply the 64 KiB request-body limit before JSON parsing.",
  );
  requireMatch(
    /TextDecoder\("utf-8", \{ fatal: true \}\)/,
    "Financial journal must reject invalid UTF-8.",
  );
  if (/req\.json\(\)/.test(source)) {
    errors.push("Financial journal must not parse an unbounded request body with req.json().");
  }


  if (/Access-Control-Allow-Origin["']?\s*:\s*["']\*["']/.test(source)) {
    errors.push("Financial journal must not use wildcard CORS.");
  }
  if (/admin\.rpc\("post_financial_journal"/.test(source)) {
    errors.push("Financial journal must not call the legacy auth.uid()-dependent RPC.");
  }
  return errors;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const source = await readFile("supabase/functions/financial-journal/index.ts", "utf8");
  const errors = validateFinancialJournalBoundary(source);
  if (errors.length) {
    console.error(errors.join("\\n"));
    process.exitCode = 1;
  } else {
    console.log("P5_FINANCIAL_JOURNAL_BOUNDARY=PASS");
  }
}
