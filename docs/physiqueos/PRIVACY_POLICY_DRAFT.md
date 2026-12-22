# Privacy policy (draft)

**Not published, and not legal advice.** Written from what the code does; have
it reviewed before publishing. Everything in `[square brackets]` is for the
publisher to fill in.

The app still links to **upstream's** policy, which names another owner and
other services. Before release:

1. fill in and publish this text at a public address;
2. put that address in `lib/core/utils/url_const.dart` (`privacyPolicyURLEn`,
   and `privacyPolicyURLDe` for a German version or the same address), as a
   marked seam;
3. give the same address to Google Play, and answer its forms as under
   [For Google Play](#for-google-play);
4. change this text **before** a release that turns on crash reports, a food
   backend or steps from Health Connect.

---

## PhysiqueOS privacy policy

Last updated: [date]

PhysiqueOS is published by [name or company, address]. Questions:
[contact address].

### In short

What you record stays on your phone. PhysiqueOS has no account and no server of
ours. It sends something out only when you search for or scan a product, or use
an optional feature described below. There are no ads and no analytics.

### What is kept on your phone

- your profile: birthday, sex, height, weight, activity level and goals;
- what you log: food, water, fasting, activities, workouts, steps, weight,
  notes and photos;
- your own foods, recipes, templates, targets, and whether you avoid dairy;
- settings, and copies of products you looked up.

This is kept in the app's private storage, encrypted with a key in the phone's
secure storage. Photos, and the calorie figures shown by the home screen
widget, are in the app's private storage without that extra encryption. The app
is excluded from Android's automatic cloud backup.

### What leaves your phone

**Open Food Facts** (openfoodfacts.org). When you search for food, the words you
typed and your language are sent. When you scan or open a packaged product, its
barcode is sent. Product pictures are loaded from their servers. As with any
website, they see your internet address, and the app's name, version and
platform. They are independent of us; see their privacy policy. The built-in
list of foods is searched on your phone.

**AI assistance**, only if you set it up with your own key or your own server.
The meal text or meal photo you submit is sent to the service you chose:
OpenAI, Anthropic, OpenRouter, or the server you entered. Your agreement with
that service applies. Your key is kept in the phone's secure storage.

**Speech input**, only when you use the microphone. Your phone's speech service
turns speech into text, and may do so on its maker's servers. PhysiqueOS keeps
only the text.

**Links and sharing.** Web links open in your browser. A backup or a meal goes
wherever you send it. **A backup file is not encrypted**, and holds everything
listed above except your profile details and AI keys. Your progress photos are
in it only if you turned that on. Keep it somewhere safe. A comparison of
progress photos is shared only after you confirm.

**Barcode scanning** happens on your phone with a Google component (ML Kit).
Google states that it may collect technical and performance data about the
component. Pictures are not sent.

**Crash reports** are not sent by this version, even with the setting on.

### Permissions

| Permission | For |
|---|---|
| Camera | scanning barcodes, taking photos |
| Microphone | speech input |
| Notifications, start after a restart | the daily reminder, if you turn it on |
| Physical activity | counting steps with the phone, if you turn it on |
| Health Connect: exercise and calories burned | importing workouts, if you turn it on |
| Internet | the services above |

Each can be refused or taken back in Android's settings; the rest of the app
keeps working.

### Health Connect

If you allow it, PhysiqueOS reads exercise sessions and calories burned, to add
workouts to your diary. They are kept on your phone, never sent to anyone, and
never used for advertising. PhysiqueOS writes nothing to Health Connect.

### Deleting your data

Settings can delete everything in the current profile. Your own foods, recipes,
activity templates and copies of products stay, because all profiles on the
phone share them; removing the app, or clearing its storage in Android's
settings, deletes those too. We cannot delete what Open Food Facts or an AI
service received; ask them.

### Not medical advice

Calorie, dairy and other information can be wrong or incomplete. Do not rely on
PhysiqueOS for an allergy or a medical condition.

### Children

[Decide the minimum age; it must match Google Play's target audience.]

### Your rights

[Depends on where the publisher and the users are, for example the GDPR or
India's Digital Personal Data Protection Act.]

### Changes

[How users are told. The app can show a notice on a new `policyRevision`.]

---

## For Google Play

What the code supports. The declarant answers for them; check Play's wording
when filling in the forms. Reasons are in `docs/play-data-safety.md`, which is
about upstream's app (it also has a backend and crash reports).

| Data | Collected | Shared | Why |
|---|---|---|---|
| App activity: in-app search history | yes, required for search | yes | search words and barcodes go to Open Food Facts |
| App activity: other user-generated content | yes, optional | yes | meal text to the chosen AI service |
| Photos | yes, optional | yes | meal photo to the chosen AI service |
| Audio | check | check | speech goes to the phone's own service, not through the app |
| Health and fitness | no | no | never leaves the phone |
| Crash logs, diagnostics | check | check | Sentry is off; ML Kit's own disclosure says what to declare for it |
| Location | no | no | no permission; nothing derives it |

- **Health apps declaration:** needed for `READ_EXERCISE` and
  `READ_TOTAL_CALORIES_BURNED`. If it is refused, both have to be removed.
  `READ_STEPS` is not in the app.
- **Encrypted in transit:** every address above is HTTPS, except an AI server
  the user runs in their own network, which may be plain HTTP.
- **Account deletion:** there are no accounts.
