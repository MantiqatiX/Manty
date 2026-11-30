/**
 * Allow only the Vercel Preview hostnames issued for the MantiqatiX mnti-demo
 * project and this workspace. Do not use a broad *.vercel.app CORS wildcard.
 *
 * Examples:
 * - mnti-demo-mrgr1mvqg-islamnagy2022-6503.vercel.app
 * - mnti-demo-git-fix-branch-name-islamnagy2022-6503.vercel.app
 */
export const isMantiqatiXPreviewOrigin = (origin) => {
  if (typeof origin !== "string" || !origin) return false;

  try {
    const url = new URL(origin);
    if (
      url.protocol !== "https:" ||
      url.username ||
      url.password ||
      url.port ||
      url.origin !== origin
    ) return false;

    return /^mnti-demo-(?:[a-z0-9]+-)*[a-z0-9]+-islamnagy2022-6503\.vercel\.app$/i.test(url.hostname);
  } catch {
    return false;
  }
};
