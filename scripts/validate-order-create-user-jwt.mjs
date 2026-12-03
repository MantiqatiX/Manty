import { readFile } from "node:fs/promises";

export function validateOrderCreateUserJwt(source) {
  const errors = [];
  const requireMatch = (pattern, message) => {
    if (!pattern.test(source)) errors.push(message);
  };

  requireMatch(
    /const allowedOrigin\s*=\s*"https:\/\/mantiqatix\.github\.io";/,
    "Order creation CORS origin must match the canonical GitHub Pages host.",
  );
  requireMatch(
    /const publicKey\s*=\s*Deno\.env\.get\("SUPABASE_ANON_KEY"\)\s*\?\?\s*Deno\.env\.get\("SUPABASE_PUBLISHABLE_KEY"\);/,
    "Order creation must resolve the public Supabase key from the supported environment variables.",
  );
  requireMatch(
    /const userClient\s*=\s*createClient\(url,\s*publicKey,[\s\S]*?global:\s*\{\s*headers:\s*\{\s*Authorization:\s*`Bearer \\?\$\{token\\?\}`\s*\}/,
    "Order creation must create a user-scoped Supabase client carrying the verified bearer JWT.",
  );
  requireMatch(
    /await userClient\.rpc\("create_order_backend"/,
    "create_order_backend must execute with the verified user's JWT.",
  );
  requireMatch(
    /p_customer_id:\s*user\.id/,
    "The RPC customer identity must come from the verified Auth user.",
  );
  requireMatch(
    /admin\.auth\.getUser\(token\)/,
    "The bearer token must be verified before the order RPC is called.",
  );

  if (/await admin\.rpc\("create_order_backend"/.test(source)) {
    errors.push("The customer-bound order RPC must not execute through the service-role client.");
  }
  return errors;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const source = await readFile("supabase/functions/order-create/index.ts", "utf8");
  const errors = validateOrderCreateUserJwt(source);
  if (errors.length) {
    console.error(errors.join("\\n"));
    process.exitCode = 1;
  } else {
    console.log("P5_ORDER_CREATE_USER_JWT=PASS");
  }
}
