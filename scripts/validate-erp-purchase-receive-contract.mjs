import { readFile } from "node:fs/promises";
import { pathToFileURL } from "node:url";
import { pathToFileURL } from "node:url";

export function validateErpPurchaseReceiveContract(source) {
  const errors = [];
  const requireMatch = (pattern, message) => {
    if (!pattern.test(source)) errors.push(message);
  };

  requireMatch(
    /const allowedOrigin\s*=\s*"https:\/\/mantiqatix\.github\.io";/,
    "ERP receiving CORS origin must match the canonical GitHub Pages host.",
  );
  requireMatch(
    /userClient\.auth\.getUser\(\)/,
    "ERP receiving must verify the caller through the forwarded bearer token.",
  );
  requireMatch(
    /serviceClient\.rpc\("receive_purchase_stock_with_order_line_backend"/,
    "ERP receiving must use the line-aware atomic database RPC.",
  );
  requireMatch(
    /p_actor_user_id:\s*user\.id/,
    "The database actor must be derived from the verified Auth user.",
  );
  requireMatch(
    /ATOMIC_RECEIVING_UNAVAILABLE/,
    "Missing atomic RPC or database failures must fail closed with an explicit unavailable response.",
  );

  requireMatch(
    /async function readBoundedBody[\s\S]*?req\.body\?\.getReader\(\)/,
    "ERP receiving must stream the request body instead of buffering it unbounded.",
  );
  requireMatch(
    /totalBytes \+= value\.byteLength[\s\S]*?totalBytes > maxBytes/,
    "ERP receiving must enforce the byte limit while streaming, including chunked bodies.",
  );
  requireMatch(
    /readBoundedBody\(req, 65536\)/,
    "ERP receiving must apply the 64 KiB request-body limit before JSON parsing.",
  );
  requireMatch(
    /TextDecoder\("utf-8", \{ fatal: true \}\)/,
    "ERP receiving must reject invalid UTF-8 instead of silently replacing bytes.",
  );
  if (/await req\.text\(\)/.test(source)) {
    errors.push("ERP receiving must not buffer an unbounded request body with req.text().");
  }


  for (const pattern of [
    /\.from\("stock_balances"\)\s*\.insert\(/,
    /\.from\("stock_balances"\)\s*\.update\(/,
    /\.from\("erp_purchase_receipts"\)\s*\.insert\(/,
    /\.from\("inventory_transactions"\)\s*\.insert\(/,
  ]) {
    if (pattern.test(source)) {
      errors.push("ERP receiving must not fall back to multi-request direct stock/receipt/ledger writes.");
      break;
    }
  }
  return errors;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const source = await readFile("supabase/functions/erp-purchase-receive/index.ts", "utf8");
  const errors = validateErpPurchaseReceiveContract(source);
  if (errors.length) {
    console.error(errors.join("\\n"));
    process.exitCode = 1;
  } else {
    console.log("P5_ERP_PURCHASE_RECEIVE_ATOMIC=PASS");
  }
}
