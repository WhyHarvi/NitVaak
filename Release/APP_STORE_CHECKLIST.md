# NitVaak 1.0 — App Store release checklist

Follows Apple's submission flow in App Store Connect, in order. Copy-ready text for every field is in [APP_STORE_METADATA.md](APP_STORE_METADATA.md).

**Key:** ✅ done in this repo · ⬜ you do this (Apple Developer site / App Store Connect / device) · ⚠️ risk or decision

Status as of 8 Oct 2026.

---

## 1. Developer account and agreements
*Where: App Store Connect → Business, and developer.apple.com → Account.*

- ⬜ Apple Developer Program membership is active for team `FUG68F5666` (Harwinder Singh, Individual).
- ⬜ Accept the latest **Apple Developer Program License Agreement**. Uploads are blocked until you do.
- ⬜ Sign the **Paid Apps Agreement**, and complete **Banking** and **Tax** (W‑9 in the US, otherwise W‑8BEN). Without this, purchases won't load in the live app, even after approval.
- ⬜ Declare your **EU Digital Services Act trader status**. You need it to be available in EU storefronts. A trader (anyone selling in-app purchases is almost certainly one) has their address, phone and email shown publicly on the EU App Store. The alternative is to leave EU countries out of availability in section 7.
- ⚠️ The **seller name** shown on the App Store is your legal name (individual) or company name (organization). Decide before you create the app.

## 2. Identifiers, capabilities and signing
*Where: developer.apple.com → Certificates, IDs & Profiles.*

- ⬜ App ID `com.harvi.NitVaak` with the **App Groups** capability, set to `group.com.harvi.NitVaak.shared`.
- ⬜ App ID `com.harvi.NitVaak.NitVaakWidget` with the same App Group.
- ⬜ Register the App Group `group.com.harvi.NitVaak.shared`. Without it, widgets show "Open NitVaak" forever on real devices.
- ⬜ Confirm **In-App Purchase** is enabled on the app's App ID (it's on by default).
- ✅ Automatic signing and the development team are set in `project.yml`.
- ⚠️ Bundle IDs can't be changed after the first upload.

## 3. Build requirements
- ✅ Xcode 26.5 is installed. Since 28 Apr 2026 Apple requires Xcode 26 and the iOS 26 SDK for every upload.
- ✅ Deployment target is iOS 17.0.
- ✅ **iPhone only** (`TARGETED_DEVICE_FAMILY = 1`), so no iPad screenshots are needed.
- ✅ `ITSAppUsesNonExemptEncryption = NO`. The app uses only HTTPS, so App Store Connect won't ask about export compliance on each build.
- ✅ **Privacy manifest** (`PrivacyInfo.xcprivacy`) in the app and the widget. They declare the App Group UserDefaults reasons `CA92.1` and `1C8F.1`, no tracking, no collected data.
- ✅ **App icon**: 1024×1024, no transparency, no baked-in corners, plus dark and tinted variants for iOS 18 and later.
- ✅ Release builds **fail if `gurbani.sqlite` isn't in the bundle** or has the wrong size. It's gitignored, so a fresh checkout would otherwise ship an app with no Gurbani.
- ⬜ On the archiving Mac, run `Scripts/setup-gurbani-database.sh`, then `xcodegen generate`.
- ⬜ Set version and build. `MARKETING_VERSION` is 1.0 and `CURRENT_PROJECT_VERSION` is 1. Bump `CURRENT_PROJECT_VERSION` in `project.yml` before **every** upload, because App Store Connect rejects duplicate build numbers.
- ⬜ In Xcode, choose **Any iOS Device (arm64)**, then **Product → Archive**, then **Validate App**, then **Distribute App → App Store Connect**.
- ⬜ Read the email App Store Connect sends after processing. Fix any `ITMS-9xxxx` warnings before submitting.
- ⚠️ The app is about 160 MB because the full Shabad OS database is bundled. That's fine (there's no hard cellular limit), but expect it to be listed at roughly that size.

## 4. In-app purchases (Apple's IAP is the payment processor)
*Where: App Store Connect → your app → Monetization. App Review requires Apple's In-App Purchase for digital unlocks (guideline 3.1.1); Stripe, PayPal and similar are not allowed for Premium.*

**Product IDs must match the code (`PremiumPlan` in `StoreService.swift`) exactly:**

| Type | Product ID | Period / level | Placeholder price |
|---|---|---|---|
| Auto-renewable subscription | `com.harvi.NitVaak.premium.yearly` | 1 year · level 1 | $19.99 |
| Auto-renewable subscription | `com.harvi.NitVaak.premium.monthly` | 1 month · level 2 | $2.99 |
| Non-consumable | `com.harvi.NitVaak.premium.lifetime` | — | $39.99 |

- ⬜ Create the subscription group **NitVaak Premium**, with a group display name localization.
- ⬜ Create yearly at level 1 and monthly at level 2 in that group, so moving from monthly to yearly is an immediate upgrade.
- ⬜ Create the Lifetime non-consumable.
- ⬜ For each product, fill in reference name, price for all territories, localized display name and description, a **review screenshot** (a screenshot of the paywall works) and review notes. Each product must reach **Ready to Submit**.
- ⬜ Decide on extras:
  - **Free trial on Yearly** (for example 1 week), an introductory offer. It raises conversion; the paywall would then need trial wording.
  - **Family Sharing.** Once turned on for a product it can't be turned off.
- ⬜ First-time products must be submitted **with the app version**: on the 1.0 version page, under **In-App Purchases and Subscriptions**, select all three.
- ⬜ Create a **Sandbox tester** (Users and Access → Sandbox) and test purchases on a real device or TestFlight (see section 9).
- ✅ The paywall meets guideline 3.1.2: plan title, length and billed price (the most prominent price), auto-renew terms, Terms of Use and Privacy Policy links, and Restore Purchases.
- ✅ Restore Purchases is on the paywall and in Settings. Manage Subscription is in Settings, along with a warning if someone owns Lifetime and is still subscribed.
- ✅ Pending purchases (Ask to Buy) and cancellations are handled with messages. Refunds and expiry remove Premium, and the widgets fall back to the free designs.
- ✅ The local `NitVaak.storekit` config mirrors all three products, for testing in the Simulator.
- ⚠️ Prices are placeholders. Set real ones per territory in App Store Connect.

## 5. Public legal and support pages
- ✅ The privacy policy (`docs/privacy/`), support FAQ (`docs/support/`) and landing page (`docs/`) are written, with contact info.harwinder14@gmail.com.
- ⬜ Commit and push `docs/`, then go to GitHub → WhyHarvi/NitVaak → **Settings → Pages**, set **Deploy from a branch** to `main` and folder `/docs`, and save.
- ⬜ Check that these load, because the app links to them and Apple opens them:
  - https://whyharvi.github.io/NitVaak/privacy/
  - https://whyharvi.github.io/NitVaak/support/
- ✅ Terms of Use uses **Apple's Standard EULA**, linked in the app. ⬜ Leave App Store Connect's License Agreement as the standard one, and keep the `Terms of Use:` line at the end of the description. Reviewers check the metadata, not just the app.

## 6. App Store Connect — create the app and App Information
- ⬜ Go to **Apps → + → New App**: platform iOS, name, primary language, bundle ID `com.harvi.NitVaak`, SKU (for example `NITVAAK-IOS`), and full user access.
- ⬜ **Name** (30 characters) and **Subtitle** (30). See the metadata file.
- ⬜ **Category**: Primary **Reference**, Secondary **Lifestyle**.
- ⬜ **Content Rights**: answer "Yes, contains third-party content", and only once section 10 is settled.
- ⬜ **Age Rating**: answer the questionnaire (Apple's updated version). The expected result is **4+**; the answers are in the metadata file.
- ⬜ **Privacy Policy URL**: https://whyharvi.github.io/NitVaak/privacy/
- ⬜ **App Privacy** (the "nutrition label"): **Data Not Collected**.
  - ⚠️ The Hukamnama Worker has Cloudflare observability logs at 100% sampling (`wrangler.jsonc`). If those logs keep client IP addresses, it's more defensible to turn off invocation logs for the public API before claiming "Data Not Collected". Check what Workers Logs stores in the Cloudflare dashboard.

## 7. Pricing and availability
- ⬜ App price: **Free**, with in-app purchases.
- ⬜ Countries: all, or a subset. EU countries need the DSA status from section 1.
- ⬜ Leave **"Make available on Apple Silicon Macs"** and **Vision Pro** off for v1 unless you've tested them.

## 8. Version 1.0 page (Prepare for Submission)
- ✅ **Screenshots**: 8 new ones for 1.2, uploaded 21 Dec 2026, are in `Release/Screenshots/AppStore/` (1320 × 2868). App Store Connect's **"iPhone with Dynamic Island (medium display)"** slot takes 1206 × 2622, so use the copies in `Release/Screenshots/AppStore/1206x2622/`. They are locked while a version is waiting for review. To remake them: run the `NitVaakScreenshots` scheme on a clean iPhone 17 Pro Max simulator, export the captures, then `python3 Release/Screenshots/build.py <captures folder>`.
- ⬜ App Preview video (optional).
- ⬜ **Promotional text**, **Description**, **Keywords**, **Support URL** and **Marketing URL** (optional): see the metadata file.
- ⬜ **Copyright**: `2026 <your legal name>`.
- ⬜ **Build**: choose the processed build.
- ⬜ **In-App Purchases and Subscriptions**: attach all three (see section 4).
- ⬜ **App Review Information**: sign-in **not required**; contact name, phone and email; **Notes** pasted from the metadata file.
- ⬜ **Version release**: choose **Manually release** for 1.0, so you control launch day.

## 9. Test before you submit (TestFlight on a real iPhone)
- ⬜ **Fresh install, offline** (Airplane Mode): reading and rotation work, and today's Hukamnama shows a clear "not available" state.
- ⬜ **Widgets**: add every size: NitVaak (small, medium, large, Lock Screen inline and rectangular), the translated-verse widget (small, medium, large, Lock Screen rectangular) and the Hukamnama widget (medium, large). Each shows Gurbani after the first launch on a **signed device**, which proves the App Group works.
- ⬜ **Purchases (Sandbox)**:
  - Buy Monthly, then upgrade to Yearly.
  - Buy Lifetime while subscribed and check the Settings warning.
  - Restore on a second device.
  - Ask to Buy shows the pending message.
  - Cancel and let it expire; widgets fall back to free designs.
- ⬜ **Links**: Privacy Policy, Terms of Use, Support and Contact (mailto) all open from the paywall and **Settings → About**.
- ⬜ **Appearance**: Dark Mode, the largest Dynamic Type size, and a basic VoiceOver pass on Home, the paywall and Settings.
- ⬜ **Landscape**: the iPhone app still allows landscape (`project.yml`). Either check every screen in landscape or limit it to portrait.
- ⬜ **iPad compatibility mode**: iPhone-only apps still run on iPad and reviewers sometimes use one, so do a quick check on an iPad simulator.
- ⬜ **No placeholders**, debug UI or "coming soon" text anywhere (guideline 2.1).
- ⬜ Check Xcode → Organizer → Crashes after TestFlight use.

## 10. Content rights and IP (guideline 5.2) — biggest non-code risk
- ⚠️ **SGPC text**: the daily Hukamnama's Punjabi explanation and English translation are published by SGPC. Get written permission (or confirmed terms) from SGPC before launch and keep it on file. App Review can ask for proof under "Content Rights", and you can attach it to the review notes.
- ⚠️ **Shabad OS**: Gurbani is marked public domain, but some supporting material (translations, metadata) can carry attribution or share-alike terms. Confirm where `gurbani-verse-translations.json` and `short_gurbani.json` translations come from and that you're allowed to use them.
- ✅ Sources are credited in **Settings → About**.
- ✅ Font licenses (SIL OFL 1.1) are bundled and viewable in **Settings → About → Typefaces**.
- ⚠️ **Icon**: the new icon is AI-generated from your reference artwork. Make sure you're comfortable owning it, and that it doesn't copy an existing mark.
- ⬜ Search the App Store for apps named **"NitVaak"** before creating the record. App names must be unique.

## 11. Review risks specific to NitVaak (and how they're covered)
- **4.2 Minimum functionality**: more than a widget, with reading, history, favorites and Widget Studio. Make sure the screenshots show that.
- **4.3 Spam**: there are many Gurbani apps. Lead with what's different: verified Hukamnama and designed widgets.
- **2.1 Completeness**: the reviewer may test before the day's Hukamnama is verified. The app then shows "Most Recent Hukamnama" on purpose, and the review notes explain this.
- **Backend uptime**: the Worker at `nitvaak-hukamnama.harvicustom.workers.dev` must be up throughout review.
- **3.1.1 / 3.1.2**: all purchases go through Apple's In-App Purchase, with no external payment links; the paywall disclosures are in place.
- **5.1.1**: there are no accounts, so no account-deletion flow is needed.

## 12. Submit and after
- ⬜ **Add for Review → Submit**. Review usually takes 24 to 48 hours.
- ⬜ If rejected, reply in App Review (the Resolution Center), fix, bump the build number, re-upload and resubmit.
- ⬜ After approval:
  - Release manually.
  - Buy Premium once with a real account to confirm live purchases.
  - Add the App Store link to `docs/index.html`.
  - Watch crashes and reviews.
- ⬜ Later, optionally: App Store Server Notifications and promo or offer codes, plus localizing the listing in Punjabi.
