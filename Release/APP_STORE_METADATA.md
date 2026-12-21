# NitVaak 1.2 — App Store Connect metadata (copy-ready)

Character counts are checked against Apple's limits. Paste each block into the matching App Store Connect field.

## App Information

| Field | Value | Limit |
|---|---|---|
| Name | `NitVaak: Gurbani & Hukamnama` | 28 / 30 |
| Subtitle | `Home & Lock Screen widgets` | 26 / 30 |
| Primary category | Reference | |
| Secondary category | Lifestyle | |
| Privacy Policy URL | https://whyharvi.github.io/NitVaak/privacy/ | |
| Support URL | https://whyharvi.github.io/NitVaak/support/ | |
| Marketing URL | https://whyharvi.github.io/NitVaak/ | |
| SKU | `NITVAAK-IOS` | |

## Keywords (98 / 100)
Comma-separated with no spaces. Words already in the name and subtitle are left out, because Apple indexes those anyway.
```
sikh,sikhi,gurmukhi,punjabi,granth,sahib,guru,nitnem,paath,shabad,ang,widget,verse,prayer,waheguru
```

## Promotional text (144 / 170)
You can change this at any time without a new review.
```
Today's Hukamnama from Sri Harmandir Sahib, verified line by line, and a word of Gurbani on your Home Screen and Lock Screen throughout the day.
```

## Description
```
NitVaak (ਨਿਤ ਵਾਕ, "the daily word") keeps Gurbani with you throughout the day: on your Home Screen, on your Lock Screen, and in a calm, distraction-free place to read.

DAILY HUKAMNAMA, VERIFIED
Every morning NitVaak brings you the Hukamnama Sahib from Sri Harmandir Sahib. Before it appears, it is matched line by line to the Shabad OS Gurbani database built into the app, and that is the text you read. Read it in Gurmukhi alone, or with SGPC's Punjabi explanation or English translation.

GURBANI ON YOUR HOME SCREEN AND LOCK SCREEN
• Small, medium and large Home Screen widgets
• Lock Screen widgets for Gurbani and the day's Hukamnama
• Hukamnama widgets, including a compact one with the opening lines, Ang and date
• A translated-verse widget
• Choose a new verse every hour, every three hours, or once a day

READ, SAVE AND RETURN
• Browse past Hukamnamas by month
• Save verses to your Favorites
• Share the Hukamnama as a picture with family and friends
• Set a daily reminder at the time that suits you
• Short Gurbani lines for quick reflection

PRIVATE AND OFFLINE
No account. No ads. No tracking. The complete Gurbani text is built into the app, so reading and widgets work without a connection.

FREE, WITH EVERY DESIGN INCLUDED
• 11 widget designs, including Darbar, Amrit Vela, Midnight, and Ivory & Gold
• 10 colors, 5 Gurmukhi typefaces and 5 frames
No subscription and no in-app purchases.

Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
Privacy Policy: https://whyharvi.github.io/NitVaak/privacy/
```

## What's New in This Version (1.2)
Version 1.1 was never submitted, so this covers everything since 1.0.
```
• Every widget design, color, typeface and frame is now free.
• Daily reminder: choose a time and your iPhone reminds you to read the Hukamnama.
• Share the Hukamnama as a picture, in any design, with the opening lines or the full text.
• The Hukamnama is now on your Lock Screen too.
• New Compact Hukamnama widget: the opening lines, Ang and date in a smaller size.
• Hukamnama widgets now find each day's new Hukamnama on their own, even if you don't open the app.
• More days have a verified Hukamnama, including those from the Vaars.
• Fixed the medium Hukamnama widget sometimes showing only one short line.
```

## In-app purchases (not used in 1.2; kept in case purchases are turned on later)

| Field | Yearly | Monthly | Lifetime |
|---|---|---|---|
| Product ID | `com.harvi.NitVaak.premium.yearly` | `com.harvi.NitVaak.premium.monthly` | `com.harvi.NitVaak.premium.lifetime` |
| Reference name | NitVaak Premium Yearly | NitVaak Premium Monthly | NitVaak Premium Lifetime |
| Display name | NitVaak Premium Yearly | NitVaak Premium Monthly | NitVaak Premium Lifetime |
| Description | Every widget design, typeface and frame. | Every widget design, typeface and frame. | Every design, typeface and frame, forever. |
| Duration / level | 1 year · level 1 | 1 month · level 2 | — |
| Placeholder price | $19.99 | $2.99 | $39.99 |

- **Subscription group**: reference name and display name both `NitVaak Premium`.
- **Review screenshot**: the paywall (Settings → Unlock Premium) with all three plans visible.
- **Review notes** (the same for all three products):
  > Unlocks premium widget designs, Gurbani typefaces and widget frames. Open Settings → Premium → Unlock Premium, or tap any locked design in the Widgets tab.

## Age rating answers (expected result: 4+)
- **In-app controls**: no parental controls and no age assurance.
- **Capabilities**:
  - Unrestricted web access: No. Links open individual pages in Safari.
  - User-generated content: No.
  - Messaging or chat: No.
  - Advertising: No.
- **Mature themes, violence, sexual content, profanity, horror, gambling, contests, alcohol/tobacco/drugs, medical or wellness topics**: all None.

## App Privacy
- Do you or your third-party partners collect data from this app? **No** (Data Not Collected). Read the Worker-logs note in section 6 of the checklist before answering.

## App Review notes (Version page → App Review Information → Notes)
```
NitVaak has no sign-in; everything is available immediately.

1) HOME: Shows today's Hukamnama Sahib from Sri Harmandir Sahib. It is published each morning in Amritsar (roughly 4:30–9:00 AM IST). Our server only releases it after matching it line by line to the Shabad OS Gurbani database bundled in the app (SGPC's spelling may differ slightly in one phrase); the app always shows the Shabad OS text. If today's has not been verified yet when you test, the app intentionally shows the most recent verified Hukamnama, labelled "Most Recent Hukamnama". We never display unverified scripture.

2) WIDGETS: Long-press the Home Screen → Edit → Add Widget → NitVaak (Home Screen and Lock Screen widgets). Settings → Widgets → "How to add widgets" has an in-app guide. The Widgets tab (Widget Studio) changes the design of all widgets.

3) REMINDER: The bell under the Hukamnama on Home turns on one daily local notification. Permission is requested only when the reminder is switched on.

4) SHARING: The share button beside it makes a picture of the Hukamnama. Photos access is add-only and requested only if "Save Image" is chosen.

5) PURCHASES: This version has no in-app purchases. Every design is free.

CONTENT SOURCES: Gurbani text is from the Shabad OS database. The daily Hukamnama, its Punjabi explanation and its English translation are published by SGPC (sgpc.net). Sources and font licenses are credited in Settings → About.

Contact: info.harwinder14@gmail.com
```

## Screenshots (8, in upload order)
Made by `Release/Screenshots/build.py` from real simulator captures. No price wording such as "free": Apple does not allow it in screenshots (guideline 2.3.7).
1. **The daily Hukamnama from Sri Harmandir Sahib**: the Home tab.
2. **Gurbani widgets for your Home Screen**: Compact Hukamnama, Short Gurbani and NitVaak widgets in the Darbar design.
3. **The Hukamnama on your Lock Screen**: Today's Hukamnama and Short Gurbani widgets.
4. **Share the Hukamnama as a picture**: the share screen.
5. **Read it in full, with the Punjabi explanation**: the reading screen.
6. **Choose from 11 widget designs**: Widget Studio.
7. **A daily reminder at the time you choose**: the reminder on the Lock Screen.
8. **Look back at past Hukamnamas**: the History calendar.

