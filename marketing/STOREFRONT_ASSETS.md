# Commitments storefront

[Download the artwork](https://github.com/lanray07/TapLead/releases/tag/storefront-commitments-b47145f). The ZIP contains 650 images. Each storefront has four screenshots each for iPhone (1206 × 2622), Duo inner (2007 × 2853) and Duo outer (1398 × 2034), plus one header PNG (5244 × 2950) reused for search. These are real iPhone simulator screens in localized compositions. The dimensions do not establish testing on Duo hardware.

The [fresh Apple inspection](https://github.com/lanray07/TapLead/actions/runs/52013484386) matched all 600 expected screenshot checksums and COMPLETE states. [Placement readback](https://github.com/lanray07/TapLead/actions/runs/52011772077) verified 50 header and 50 search assignments. The full ledger is store-screenshot-verification.json. The ZIP SHA-256 is 03ee5ff70aa4d85813bef29c9ae47a8d1d4729af285907ee92a8d021b87faf8b.

## Build and verify

1. Run Localized native captures on GitHub Actions. Download the native-* artifacts under artifacts/native-run1/. Put successful retries in artifacts/native-run2/ and subsequent numbered directories. Only use captures matching the intended version.
2. Run `python scripts/collect-store-captures.py`. This selects the most recent complete set per language. The 50 metadata variants use 44 UI languages. Norwegian uses nb on iOS.
3. On Windows with the fonts listed in scripts/validate-store-asset-fonts.cjs, install Sharp for Node and Pillow for Python. Run `node scripts/validate-store-asset-fonts.cjs` then `node scripts/localized-store-assets.cjs`. Update the provenance in the renderer and packaging script before generating a new release. Run `python scripts/package-store-assets.py` to verify and package the export.
4. Review the images and metadata, publish a new artwork tag and update the workflow download reference. Run store-screenshots.yml separately for screenshots and creatives. Keep the previous saved verification ledger until Apple confirms the replacement.
5. Run store-metadata.yml in inspect-assets mode. Pass its screenshot-verification.json and the creative upload ledger to `python scripts/verify-store-screenshots.py <report> --creative-ledger <creatives.json> --output <temporary-proof>`. Replace store-screenshot-verification.json only after a clean comparison.

## Review limits

Public product copy is in store-localizations.json. Machine-assisted translations still need independent linguistic QA. Subscription product metadata is separate. Apple locked edits to the plan localizations and review images during this refresh. The proposed copy and replacement image are in pro-localizations.json and assets/pro-plans-redesign.png. Recheck availability before running update-pro-review again. No submission is triggered by the artwork workflows.

## Historical record from October 2026

# TapLead storefront localization — 10 October 2026

Copy: `store-localizations.json` contains all 50 Apple storefront locales. The API's saved identifiers for newer languages include bn-BD, gu-IN, kn-IN, ml-IN, mr-IN, or-IN, pa-IN, sl-SI, ta-IN, te-IN and ur-PK. The renderer's folder names use the shorter translation keys.

Metadata was saved and read back successfully for all 50 locales in [GitHub workflow 38037913647](https://github.com/lanray07/TapLead/actions/runs/38037913647). `store-metadata-verification.json` records the saved localization IDs. The US name is **TapLead: Business Cards** because Apple reported that **TapLead** was already in use in that locale. Other storefront names remain TapLead. All descriptions include the standard Apple EULA and the GitHub privacy URL.

`scripts/localized-store-assets.cjs` composes translated captions around unchanged real native XCTest captures. Restore the `TapLead-Xcode-results` artifact from [38035209175](https://github.com/lanray07/TapLead/actions/runs/38035209175) into `artifacts/nfc-removal-xcode-38035209175`, including its screenshots manifest, then run the renderer with Node and Sharp on Windows. It uses installed Windows fonts for Pango shaping. It accepts an optional comma-separated list of translation keys.

Each locale has:

- Four Duo inner-size screenshots, 2007 × 2853.
- Four Duo outer-size design samples, 1398 × 2034.
- Four current iPhone screenshots, 1206 × 2622.
- One universal header/search PNG, 5244 × 2950.

The full export has 650 files. All dimensions, absence of alpha channels, SHA-256 hashes and font glyph coverage were verified. Provenance and hashes are in `localized-assets/manifest.json`; generated image files are ignored by Git to avoid repeatedly storing 172 MB of reproducible rasters. Download the complete ZIP from the [GitHub artwork release](https://github.com/lanray07/TapLead/releases/tag/storefront-assets-2026-10-10). The local ZIP is `artifacts/TapLead-storefront-all-50-locales.zip`.

All 50 localized universal headers were assigned in App Store Connect, with **Use header asset in search results** checked and both saved counts confirmed. The same PNG supplies the header and search creative. The screenshot uploader uses the existing GitHub signing credentials and official App Store Connect API; it retains delivered screenshots whose MD5 matches the intended locale export. Allowlisted empty reservations created by an earlier failed upload were removed and recreated. A final audit also found the same Tamil design sample listed under two identifiers. That slot was recreated from the verified original export after cleanup. POST requests are no longer automatically retried after ambiguous failures. Apple's initial reservation response supplies the file-transfer operations; the uploader waits for both processing completion and checksum publication.

The final [fresh API inspection](https://github.com/lanray07/TapLead/actions/runs/38040770052) and local verifier passed: **50 locales, exactly 600 screenshots, 50 headers and 50 search creatives, with zero failures**. Every locale has eight Duo screenshots and four standard iPhone screenshots. Every saved screenshot has the intended locale export's MD5 checksum and Apple's COMPLETE processing state. `store-screenshot-verification.json` records the saved identifiers, counts, hashes and processing states. `scripts/verify-store-screenshots.py` can reproduce the comparison from the inspection artifact and saved UI assignment ledger. Header/search verification uses the visible App Store Connect controls rather than claiming an API checksum read-back.

Native UI captures use the app's ten supported languages where available and real English fallback elsewhere. The four outer-size design samples use real English demo content. This does not claim a new Duo-adapted native layout or functioning paid purchases. Translations are agent-authored; independent native-speaker review is pending.

Uploading assets and saving metadata is separate from submitting App Review. No review submission is part of this marketing task. Pro purchase buttons and verified Sandbox access were subsequently enabled on the backend on 10 October for build 1015 testing; [device acceptance](../docs/TESTFLIGHT_PRO.md) now includes user-reported successful purchase, Pro unlock and restore on a physical iPhone. Renewal, expiration and refund notification acceptance remain unconfirmed.

Apple references: [locale list](https://developer.apple.com/help/app-store-connect/reference/app-information/app-store-localizations), [screenshot sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications), [creative asset sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications), [asset management](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-your-app-store-assets).
