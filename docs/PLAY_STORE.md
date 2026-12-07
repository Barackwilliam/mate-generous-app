# Kesha la Usiku kwenye Google Play: mwongozo kamili

Kila jibu hapa linalingana na code ilivyo leo. Ukibadilisha kitu kwenye app, kwa mfano ukiongeza analytics, matangazo au ruhusa mpya, sasisha mwongozo huu na fomu za Play Console pia.

---

## A. Kazi zako (lazima zifanyike kabla ya kutuma)

| # | Kazi | Wapi |
|---|------|------|
| 1 | Amua **jina la kifurushi** (applicationId). Sasa ni `com.mategenerous.mate_generous`. Baada ya kupakia mara ya kwanza **haliwezi kubadilishwa milele**. Ukitaka jipya (mf. `com.jamiidigital.keshalausiku`), niambie kabla ya kupakia. | Uamuzi wako na mteja |
| 2 | Fungua akaunti ya **Play Console**. **Organization** inahitaji namba ya D-U-N-S (bure, wiki 1–4). Ukitumia akaunti ya **mtu binafsi** iliyofunguliwa baada ya Nov 2023, utahitaji **testers 12 kwenye Closed testing kwa siku 14 mfululizo** kabla ya kuruhusiwa Production. | play.google.com/console |
| 3 | Kwenye Render → Environment, weka: `LEGAL_CONTACT_EMAIL` (email ya msaada, itaonekana kwenye Sera ya Faragha), `LEGAL_OWNER_NAME` (jina la huduma au kanisa), `REVIEWER_EMAIL` na `REVIEWER_PASSWORD` (akaunti ya mkaguzi; tengeneza nenosiri jipya imara). Kisha bonyeza **Manual Deploy**. | Render |
| 4 | Weka **Brevo** (`EMAIL_HOST`, `EMAIL_PORT`, `EMAIL_HOST_USER`, `EMAIL_HOST_PASSWORD`, `DEFAULT_FROM_EMAIL`). Bila hii, "Umesahau nenosiri?" haitumi email. Mkaguzi akijaribu na isifanye kazi, app inaweza kukataliwa kwa "broken functionality". | Render |
| 5 | Hakikisha **UptimeRobot** inagonga `https://<anwani-ya-render>/health/` kila dakika 5. Server ikilala, app inachelewa kufunguka mara ya kwanza, na mkaguzi anaweza kuikataa. | uptimerobot.com |
| 6 | Kwenye admin, ongeza **jumbe za kutosha** (angalau 15–20) zenye maandishi kamili, na baadhi ziwe na audio. App inayoonekana tupu hukataliwa kwa "minimum functionality". | Dashibodi |
| 7 | Mteja athibitishe kwa maandishi kwamba ana haki ya kutumia **maandiko ya Biblia (SUV)**, **picha ya mchungaji**, na jina "Pastor Makore". SUV ina hakimiliki ya Bible Society; nukuu fupi kwa kawaida zinaruhusiwa, ila uhakika ni muhimu. | Mteja |
| 8 | Rekodi **video fupi (sekunde 30)** kwenye simu: fungua ujumbe wenye audio, bonyeza Sikiliza, funga app (Home), onyesha audio ikiendelea na vidhibiti kwenye notification. Pakia YouTube kama *Unlisted* na weka link kwenye fomu ya Foreground service (sehemu C6). | Simu yako |
| 9 | Tengeneza **picha za Store**: icon 512×512, feature graphic 1024×500, na angalau screenshots 4 za simu (Nyumbani, Msomaji, Sikiliza, Maktaba). Naweza kukutengenezea feature graphic ukiniomba. | — |
| 10 | Pakua **AAB** kutoka Codemagic (`app-release.aab`, sio APK) na uipakie kwenye **Internal testing** kwanza. | Codemagic → Play Console |

---

## B. Store listing

**Jina la app:** Kesha la Usiku

**Kundi (Category):** Books & Reference
**Tags:** Bible, Devotional, Christianity

**Maelezo mafupi (≤ 80):**
- SW: `Ibada ya kila usiku kwa Kiswahili: soma, sikiliza na tafakari Neno la Mungu.`
- EN: `A nightly Swahili devotional: read, listen and reflect on God's Word.`

**Maelezo marefu (SW):**
```
Kesha la Usiku ni ibada ya kila usiku kwa Kiswahili, ya kukusaidia kumaliza siku yako ukiwa na Neno la Mungu.

Kila usiku utapata:
• Andiko la Biblia la siku
• Ujumbe wa kutafakari
• Matumizi kwa maisha ya kila siku
• Sala ya kufunga siku

Unachoweza kufanya:
• Kusoma jumbe za leo na za nyuma, hata bila mtandao
• Kusikiliza jumbe kwa sauti, hata simu ikiwa imefungwa
• Kuhifadhi jumbe unazozipenda kwenye Maktaba yako
• Kupata ukumbusho wa kila usiku kwa muda unaochagua
• Kusoma kwa mwonekano wa usiku au wa karatasi, na kukuza maandishi
• Kutumia app kwa Kiswahili au Kiingereza

Pia kuna idara nyingine: Asubuhi ya Tumaini, Weary Souls, Ndoa na Familia na zaidi.

Baadhi ya maudhui ni kwa wanachama tu.
```

**Full description (EN):**
```
Kesha la Usiku is a nightly devotional in Swahili that helps you end your day with God's Word.

Every night you get:
• A Bible passage for the day
• A message to reflect on
• How to apply it to daily life
• A closing prayer

You can:
• Read today's and past messages, even offline
• Listen to messages as audio, even with the screen off
• Save the messages you love to your Library
• Get a nightly reminder at a time you choose
• Read in night or paper mode, with adjustable text size
• Use the app in Swahili or English

There are more sections too: Asubuhi ya Tumaini, Weary Souls, Marriage & Family and more.

Some content is for members only.
```
> Usiandike bei, tovuti ya malipo, M-Pesa wala "lipia kwenye …" popote kwenye listing. Sheria ya malipo ya Google inahusu listing pia.

---

## C. App content (Policy → App content)

### C1. Privacy policy
`https://<anwani-ya-render>/faragha/` (pia `/privacy/`). Sera hii ipo ndani ya app pia: Menyu → Sera ya Faragha, Akaunti → Sera ya Faragha, na kwenye skrini ya kujisajili.

### C2. App access → "All or some functionality is restricted"
- **Name:** Reviewer account
- **Username:** thamani ya `REVIEWER_EMAIL`
- **Password:** thamani ya `REVIEWER_PASSWORD`
- **Instructions:**
```
1. Open the app. Tap the menu (☰, top left) → "Ingia au jisajili" (Sign in or register).
2. Sign in with the email and password above. This account has an active Premium membership, so every message, audio and the sermon library are unlocked.
3. To switch the app to English: menu (☰) → EN at the bottom.
Membership is not sold inside the app; there are no in-app purchases.
```
> Akaunti hii inarudishwa kwenye Premium kila deploy (`ensure_reviewer`), kwa hiyo haitaisha muda.

### C3. Ads
**No**, my app does not contain ads.

### C4. Content rating (IARC questionnaire)
- Email: email ya msaada
- Category: **All Other App Types** (si Game)
- Violence, fear, sexuality, language, drugs, gambling: **No** kwa yote
- Users interact or exchange content with each other: **No** (kushiriki ni kupitia WhatsApp n.k., nje ya app; hakuna chat)
- Shares user's location: **No**
- Allows users to purchase digital goods: **No** (hakuna malipo ndani ya app)
- Unrestricted internet / web browser: **No**

Matokeo yanayotarajiwa: **Everyone / 3+**.

### C5. Target audience and content
- Age groups: **18 and over** pekee. Usichague chini ya 13: kufanya hivyo kunaleta masharti mazito ya Families Policy.
- Appeals to children? **No**.

### C6. Foreground service permissions (FOREGROUND_SERVICE_MEDIA_PLAYBACK)
- Type: **Media playback**
- Description: `The app plays devotional audio messages. When the user starts an audio message and leaves the app or turns off the screen, playback continues in a foreground service with media controls in the notification, until the user pauses or stops it.`
- Video: link ya YouTube (Unlisted) kutoka kazi A8.

### C7. Data safety
**Overview:**
- Does your app collect or share any of the required user data types? **Yes**
- Is all of the user data collected by your app encrypted in transit? **Yes** (HTTPS pekee)
- Do you provide a way for users to request that their data is deleted? **Yes**
- Account creation: **Username and password** (email au simu + nenosiri)
- Delete account URL: `https://<anwani-ya-render>/account/delete/`

**Data types (zote: Collected = Yes, Shared = No, Processed ephemerally = No):**

| Aina | Lazima au hiari | Purpose |
|------|-----------------|---------|
| Personal info → **Name** | Required | Account management, App functionality |
| Personal info → **Email address** | Required | Account management, App functionality (kutuma namba ya kubadilisha nenosiri) |
| Personal info → **Phone number** | Optional | Account management |
| Financial info → **Purchase history** | Required | App functionality (kujua uanachama wa mtumiaji) |
| App activity → **App interactions** | Required | App functionality (jumbe zilizohifadhiwa, zilizopendwa, maendeleo ya kusoma, streak) |

**Usichague:** location, contacts, photos, audio recording, device IDs, crash logs, diagnostics, advertising ID. App haitumii hata kimoja kati ya hivyo. Nenosiri halihesabiwi kama "data type".
> "Shared = No" ni sahihi kwa sababu Render, Supabase, Brevo na Pesapal ni *service providers* wanaofanya kazi kwa niaba yetu, na Google haiwahesabu kama "sharing".

### C8. Mengine
- Government app: **No**
- Financial features: **None**
- Health apps: **None**
- News app: **No**
- COVID-19: **No**

---

## D. Uchapishaji

1. **Internal testing**: pakia AAB, ongeza email zako, isakinishe kupitia link ya Play, kisha jaribu kuingia, kusoma, kusikiliza, ukumbusho na kufuta akaunti.
2. **Closed testing** (kwa akaunti ya mtu binafsi: testers 12 kwa siku 14).
3. **Production**: countries **Tanzania** (pamoja na Kenya na Uganda ukitaka). Ukaguzi wa kwanza huchukua siku 1–7.
4. Kila toleo jipya: Codemagic inaongeza `versionCode` yenyewe (BUILD_NUMBER). Pakia AAB mpya tu.

## E. Kwa nini haitakataliwa (kilichorekebishwa)

- **Malipo:** app haina bei, M-Pesa, kitufe cha kulipia wala kiungo cha `/lipia/` (Payments policy na anti-steering). Uanachama unaonekana tu kama hali ("Hai hadi …" au "Huna uanachama hai"). Kuna test inayolinda hili.
- **Privacy policy** ipo kwenye wavuti na ndani ya app.
- **Kufuta akaunti** kunawezekana ndani ya app na kwenye wavuti.
- **Ruhusa** ni za lazima tu: Internet, notification (inaombwa kwa maelezo), audio ya background, na kuwasha upya ukumbusho baada ya simu kuzimwa. Hakuna exact alarm, location, contacts wala storage.
- **targetSdk 36**, AAB, na signing key ya kudumu.
- Hakuna matangazo, tracking wala SDK za watu wengine zinazokusanya data.
