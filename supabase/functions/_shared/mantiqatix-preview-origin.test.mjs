import test from "node:test";
import assert from "node:assert/strict";
import { isMantiqatiXPreviewOrigin } from "./mantiqatix-preview-origin.mjs";

test("allows the currently issued MantiqatiX Vercel Preview hostname", () => {
  assert.equal(
    isMantiqatiXPreviewOrigin("https://mnti-demo-mrgr1mvqg-islamnagy2022-6503.vercel.app"),
    true,
  );
});

test("allows the project-scoped Vercel Git branch alias", () => {
  assert.equal(
    isMantiqatiXPreviewOrigin("https://mnti-demo-git-fix-rc931-provider-profile-boundary-main-20261130-islamnagy2022-6503.vercel.app"),
    true,
  );
});

test("rejects arbitrary Vercel projects and workspace suffixes", () => {
  assert.equal(isMantiqatiXPreviewOrigin("https://other-project-abc-islamnagy2022-6503.vercel.app"), false);
  assert.equal(isMantiqatiXPreviewOrigin("https://mnti-demo-abc-someone-else.vercel.app"), false);
  assert.equal(isMantiqatiXPreviewOrigin("https://mnti-demo-abc.vercel.app"), false);
  assert.equal(isMantiqatiXPreviewOrigin("https://mnti-demo-abc-islamnagy2022-6503.evil.example"), false);
});

test("rejects non-HTTPS, ports, credentials and non-origin URLs", () => {
  assert.equal(isMantiqatiXPreviewOrigin("http://mnti-demo-abc-islamnagy2022-6503.vercel.app"), false);
  assert.equal(isMantiqatiXPreviewOrigin("https://mnti-demo-abc-islamnagy2022-6503.vercel.app:8443"), false);
  assert.equal(isMantiqatiXPreviewOrigin("https://user@mnti-demo-abc-islamnagy2022-6503.vercel.app"), false);
  assert.equal(isMantiqatiXPreviewOrigin("https://mnti-demo-abc-islamnagy2022-6503.vercel.app/path"), false);
  assert.equal(isMantiqatiXPreviewOrigin("https://mnti-demo-abc-islamnagy2022-6503.vercel.app?next=/"), false);
});

test("rejects null, empty and malformed origins", () => {
  assert.equal(isMantiqatiXPreviewOrigin(null), false);
  assert.equal(isMantiqatiXPreviewOrigin(""), false);
  assert.equal(isMantiqatiXPreviewOrigin("not a URL"), false);
});
