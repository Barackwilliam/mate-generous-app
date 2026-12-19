# CLAUDE.md — Kesha la Usiku (Mate Generous App)

Faili hili ni "kumbukumbu" ya project. Linasomwa kiotomatiki mwanzoni mwa kila session. Ni chanzo kikuu cha ukweli kuhusu project hii: lisome kwanza, liamini, na liweke likiwa sahihi.

## 🔒 SHERIA ZA KUDUMU (Claude: soma na fuata hizi kila session)

**A. Mwanzo wa session**
- Soma faili hili lote kabla ya kufanya kitu chochote.
- Kama sehemu zilizo chini bado zina [placeholders]: chunguza code, jaza kila sehemu, commit na push, kisha nieleze kwa ufupi ulichojaza.
- Kama faili tayari limejazwa: nieleze kwa mistari 3-5 hali ilivyo sasa na hatua inayofuata, kisha niulize tuanze na nini. Usianze kazi kabla sijajibu.
- Usisome files nyingi bila sababu. Soma tu zinazohitajika kwa kazi iliyopo, ili kuokoa token.

**B. Wakati wa kazi**
- Fuata Maamuzi muhimu na Conventions zilizo hapa chini. Usizijadili upya bila sababu.
- Ukitaka kufanya kitu kinachopingana na faili hili, niulize kwanza.
- Kabla ya mabadiliko makubwa (kufuta files, kubadilisha database schema, kubadilisha stack, ku-install dependencies mpya), nieleze mpango kwa ufupi na usubiri nikubali.
- Kazi ikiwa na hatua nyingi, fanya hatua moja baada ya nyingine na uthibitishe kila moja inafanya kazi.
- Majibu yawe mafupi na ya moja kwa moja. Usirudie code nzima kama umebadilisha mistari michache tu.

**C. Ku-update faili hili (kiotomatiki)**
- Kila unapokamilisha kazi kamili (feature, bug fix, refactor, au badiliko la muundo), update faili hili KABLA ya ku-commit, na mabadiliko yake yaingie kwenye commit ile ile.
- Sehemu za ku-update: Hali ilivyo sasa, Hatua zinazofuata, Maamuzi muhimu, Bugs zinazojulikana, na Stack / Muundo / Commands / Env vars zikibadilika.
- Usi-update kwa kila badiliko dogo (typo, mstari mmoja). Ni kwa kila kazi iliyokamilika tu.
- Nikisema "tumemaliza", fanya update ya mwisho, commit, push, kisha nionyeshe kwa ufupi ulichobadilisha.

**D. Ubora wa faili hili**
- Andika hali ya sasa tu, sio historia.
- Lisizidi mistari ~200. Likikaribia, fupisha na ondoa maelezo yaliyopitwa na wakati.
- Usiguse sehemu ambazo hazijabadilika.
- KAMWE usiweke password, API keys, tokens, au data binafsi humu.

**E. Git**
- Commit messages ziwe wazi, kwa mfano: `feat: ongeza login ya Google`, `fix: rekebisha hesabu ya bei`.
- Usi-push kwenye main moja kwa moja kama project inatumia branches. Angalia sehemu ya Conventions.
- Usi-commit .env au files zenye siri.

## 📌 Project ni nini
App ya Android ya maktaba ya Kikristo kwa Kiswahili (na Kiingereza), yenye ibada ya kila usiku **Kesha la Usiku** kama bidhaa kuu, pamoja na idara nyingine (Asubuhi ya Tumaini, Weary Souls, Ndoa & Familia, Unabii, Mahubiri…). Ni ya mteja wa Jamii Digital Agency. Lengo: kusoma na kusikiliza ibada, maudhui ya bure na ya kulipia (subscriptions), na admin anayeongeza idara na maudhui bila kutoa toleo jipya la app.

## 🛠️ Tech stack
- Lugha: Python 3.13 (backend), Dart (app)
- Frontend: Flutter 3.50 (Material 3 kupitia `package:material_ui`), Android pekee kwa Phase One
- Backend: Django 5.1 + Django REST Framework, JWT (simplejwt), admin ya Unfold
- Database: Supabase Postgres (session pooler); SQLite ukiwa local
- Auth: JWT ya backend yenyewe (email au namba ya simu + nenosiri), kurejesha nenosiri kwa namba ya tarakimu 6 kwa email
- Hosting / Deploy: Render (free, `render.yaml`), APK kupitia Codemagic (`codemagic.yaml`, mashine ya bure `mac_mini_m2`)
- Huduma za nje: Supabase Storage (picha public, audio private kwa signed URLs), Brevo SMTP (email), UptimeRobot (kuzuia Render isilale). Malipo: Pesapal API 3.0 kwenye ukurasa wa wavuti `/lipia/` (sandbox ya Pesapal hadi funguo za mteja ziwekwe); app bado inatumia sandbox gateway

## 📁 Muundo wa project
```
backend/config/          # settings (UNFOLD: rangi, menyu ya Kiswahili), urls, dashboard.py (data ya ukurasa wa mwanzo)
backend/templates/admin/ # index.html (dashibodi) na login.html (Kiswahili) zinazofunika za Unfold
backend/apps/accounts/   # users, login, kurejesha nenosiri, kufuta akaunti (deletion.py, /account/delete/), Sera ya Faragha (legal.py → /faragha/ na /api/auth/privacy/), ensure_reviewer
backend/apps/catalog/    # idara, series, maudhui, home sections, Kuhusu Sisi (AboutPage + AboutService, /api/about/), import ya JSON, seed ya sampuli, ukurasa wa Pakia audio, static/kesha (CSS + logo ya admin)
backend/apps/library/    # bookmarks, favourites, historia, streak
backend/apps/subscriptions/ # plans, subscriptions, purchases, entitlements.py (nani anafungua nini)
backend/apps/payments/   # transactions, gateways.py (sandbox + Pesapal), web.py + templates/payments + static/kesha/pay.css (ukurasa wa /lipia/)
backend/apps/audit/      # audit log ya hatua za mkono
backend/content/         # JSON za series za majaribio (Biblia kwa Sauti, Filamu ya Yesu), zinarudishwa na migration 0010
mobile/lib/screens/      # screens zote za app
mobile/lib/api/          # ApiClient (offline-first cache), models
mobile/lib/i18n/strings.dart # maneno yote ya UI (SW + EN)
mobile/lib/theme/palette.dart # rangi na theme
mobile/lib/widgets/      # common, art (picha/icons), live (data inayojisasisha), shell (header + menyu)
mobile/lib/audio/        # AudioController (player) + AudioStore (audio zilizohifadhiwa kwenye simu)
mobile/lib/reminder/     # daraja la ukumbusho wa usiku (MethodChannel `kesha/reminder`)
mobile/lib/links/        # kufungua email, simu na WhatsApp (MethodChannel `kesha/links`)
mobile/android/.../kotlin/ # MainActivity (channels reminder + links) + Reminder.kt (AlarmManager + notification, bila plugin)
mobile/assets/           # fonts (Lora, Plus Jakarta Sans, Cinzel ya jina), images (flat: covers, icons, hali tupu/offline; logo; pastor)
docs/                    # ARCHITECTURE, API, PAYMENTS, CONTENT_IMPORT, PLAY_STORE (majibu ya fomu zote za Play Console), screenshots
```

## ▶️ Jinsi ya ku-run
```
cd backend && python3 -m venv ../.venv && . ../.venv/bin/activate && pip install -r requirements.txt
DJANGO_DEBUG=1 python manage.py migrate && DJANGO_DEBUG=1 python manage.py runserver
DJANGO_DEBUG=1 python manage.py test
python manage.py import_content faili.json [--replace-samples] [--dry-run] [--if-empty]

cd mobile && flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
flutter analyze && flutter test
flutter build apk --release --dart-define=API_BASE_URL=https://kesha-la-usiku.onrender.com
```

## 🔑 Environment variables
Backend (Render): `DJANGO_DEBUG`, `DJANGO_SECRET_KEY`, `DJANGO_ALLOWED_HOSTS` / `DJANGO_CSRF_TRUSTED_ORIGINS` / `PUBLIC_BASE_URL` (si lazima: zinachukuliwa zenyewe kutoka `RENDER_EXTERNAL_HOSTNAME`; ziweke kwa domain yako tu), `DJANGO_SECURE_SSL_REDIRECT`, `DATABASE_URL`, `CORS_ALLOWED_ORIGINS`, `SHARE_BASE_URL`, `PAYMENT_GATEWAY`, `PAYMENT_CALLBACK_SECRET`, `ALLOW_SANDBOX_PAYMENTS`, `PESAPAL_ENV` (sandbox/live), `PESAPAL_CONSUMER_KEY`, `PESAPAL_CONSUMER_SECRET`, `PESAPAL_IPN_ID` (si lazima), `LEGAL_OWNER_NAME`, `LEGAL_CONTACT_EMAIL`, `REVIEWER_EMAIL`, `REVIEWER_PASSWORD` (akaunti ya mkaguzi wa Google, inaundwa kila deploy), `SUPABASE_S3_ENDPOINT`, `SUPABASE_S3_REGION`, `SUPABASE_S3_ACCESS_KEY_ID`, `SUPABASE_S3_SECRET_ACCESS_KEY`, `SUPABASE_PUBLIC_BUCKET`, `SUPABASE_PRIVATE_BUCKET`, `SIGNED_URL_SECONDS`, `AUDIO_MAX_MB` (default 50), `EMAIL_HOST`, `EMAIL_PORT`, `EMAIL_HOST_USER`, `EMAIL_HOST_PASSWORD`, `EMAIL_USE_TLS`, `DEFAULT_FROM_EMAIL`, `DJANGO_SUPERUSER_EMAIL`, `DJANGO_SUPERUSER_FULL_NAME`, `DJANGO_SUPERUSER_PASSWORD`.
App (build): `API_BASE_URL` (`--dart-define`).
Codemagic (kundi `android_signing`, secure): `CM_KEYSTORE`, `CM_KEYSTORE_PASSWORD`, `CM_KEY_ALIAS`, `CM_KEY_PASSWORD`.

## 🧭 Maamuzi muhimu
- Idara, series, home sections na plans zinaendeshwa na admin, kwa sababu mteja anataka kuongeza vitu bila app mpya.
- `entitlements.py` pekee ndiyo inaamua kufungua maudhui (free / subscriber / premium + purchases), ili sheria zisitofautiane.
- Purchase ni tofauti na Subscription, ili vitu vilivyonunuliwa vibaki usajili ukiisha.
- Kila hatua ya mkono ya kifedha au entitlement inaandikwa kwenye AuditLog, kwa sababu ni sharti la mteja.
- Malipo yanapitia gateway adapter, ili kubadilisha gateway kusiguse sehemu nyingine.
- Malipo ya kweli ni Pesapal **nje ya app** (ukurasa wa wavuti `/lipia/`: ingia → chagua mpango → checkout ya Pesapal ndani ya fremu yetu → matokeo), ili app ibaki ndani ya sheria za Google Play Billing. IPN na callback ni ishara tu: hali inasomwa kwa `GetTransactionStatus` kabla ya kuwasha usajili (kiasi lazima kilingane).
- **Sheria ya Google Play:** app HAINA bei, M-Pesa, kitufe cha kulipia wala kiungo/maelekezo ya `/lipia/` (anti-steering). Skrini ya **Uanachama** (`membership_screen.dart`) inaonyesha faida na hali tu; test ya `widget_test.dart` inazuia maneno ya kuuza. Sera ya Faragha inatoka server (`legal.py`) ili wavuti na app zisitofautiane. Codemagic inajenga AAB (ya Play) na APK (ya majaribio).
- App ni offline-first (cache kwenye simu + prefetch ya jumbe 60), kwa sababu Render ya bure inalala na mtandao si wa uhakika.
- Bei za plans zinatoka admin (sio kwenye app), kwa uamuzi wa mteja.
- Jina la app ni **Kesha la Usiku**; header: ☰ kushoto, jina katikati, 🔍 kulia; SW/EN ndogo kwenye menyu, sio juu (mrejesho wa mteja).
- Kushiriki ujumbe ni kwa wenye usajili hai tu (mrejesho wa mteja).
- Muonekano ni **flat slate-navy** (kama sampuli ya "Today in the Word" ya mteja; Des 2026, baada ya management kusema ya zamani ilionekana "AI tupu"): rangi tambarare bila gradient, maandishi meupe, dhahabu `F2B544` kwa vitufe. Home: kadi ya "Neno la Leo" (andiko + kadi nyeupe ya kichwa), safu za orodha, vigae vya Makundi, kadi ya "Kutoka kwa Mchungaji"; nav ya chini tambarare yenye maandishi makubwa (NYUMBANI · MAKUNDI · SIKILIZA · MAKTABA). Makundi/Gundua: duara 3 kwa mstari, kila idara na ikoni na rangi yake (`CategoryStyle` kwenye `art.dart`: kwanza slug, kisha jina la ikoni la admin, mfano `nights_stay` → msalaba; idara mpya inapata kitabu + rangi ya akiba). Picha za AI zimeondolewa; picha za `assets/images` ni flat (zinazalishwa kwa HTML+SVG). Msomaji ni cream kwa default.
- Splash: anga la navy + nyota, jina kwa Cinzel juu, logo ya mteja katikati, Zaburi 119:105 chini. Jina la app linaandikwa kwa Cinzel kila mahali.
- **Mwezi wa bure:** kila akaunti mpya inapata premium bure (plan `free-trial` "Mwezi wa bure", siku 30, `is_active=False` ili isiuzwe), mara moja tu kwa akaunti. Siku zinabadilishwa kwenye dashibodi (Plans); 0 inazima. API `/api/subscriptions/me/` inarudisha `is_trial`; Uanachama inaonyesha siku zilizobaki. Akaunti za zamani hazipati.
- Dashibodi ya admin ni Unfold yenye muonekano wa Kesha: usiku (dark) kwa default, zambarau + dhahabu, Cinzel, Kiswahili kote. `static/kesha/theme.css` inazalishwa na `scripts/make_admin_theme.py` (rangi za kijivu za Unfold → zambarau; iendeshwe tena Unfold ikisasishwa); `admin.css` ina brand, login (`kl-*`), kadi za orodha kwenye simu na `kd-*`/`ku-*`; `admin.js` inaweka usiku mara ya kwanza, jina kwenye sidebar, na upau wa chini wa simu (Mwanzo · Jumbe · ➕ · Audio · Menyu). Tafsiri za maneno ya Unfold ziko `locale/sw` (`.mo` inajengwa na `scripts/compile_po.py`). Hakuna ikoni ya mwezi (swichi ya usiku inaonyesha nusu duara).
- **Dashibodi rahisi** (ombi la mteja, Des 2026): menyu "Kila siku" ina vitu 7 (Mwanzo, Jumbe, Andika ujumbe, Pakia audio, Idara, Mfululizo, Kuhusu Sisi); vingine vyote viko chini ya "Zaidi" (inajifunga). Mwanzo: vitufe 4 vikubwa + takwimu 3 + hatua 3 + Zinasubiri audio. Fomu ya ujumbe ni ukurasa mmoja (Kichwa, Idara, Mfululizo, Andiko, Ujumbe, Maombi, Audio, Nani anasoma); vingine viko kwenye "Mipangilio ya ziada" (inafungwa na `admin.js`, Unfold haina collapse). Hakuna sehemu ya "Hali": vitufe **Chapisha / Hifadhi rasimu** (`templates/admin/catalog/content/submit_line.html`) vinaamua, na `save_model` inajaza muhtasari, kipande cha kushiriki na aina. "Series" inaitwa **Mfululizo**.
- Audio ina kikomo cha **50 MB** (`AUDIO_MAX_MB`, sawa na kikomo cha Supabase ya bure). Kupakia kukishindikana (fomu au Pakia audio), dashibodi inaonyesha ujumbe wa Kiswahili badala ya Server Error (500), na kosa linaandikwa kwenye log.
- Audio inapakiwa hasa kupitia ukurasa wa **Pakia audio** (`/admin/catalog/content/upload-audio/`): hatua 3, kutafuta ujumbe, buruta faili, urefu unajazwa wenyewe, upau wa maendeleo (XHR). Pia ndani ya ujumbe (kichupo Audio) kwa widget ya `catalog/admin_audio.py`. Hakuna package mpya.
- Ukumbusho wa usiku umejengwa kwa Kotlin (AlarmManager isiyo-exact + notification ya mfumo) badala ya plugin, kwa sababu dependency mpya hazikuruhusiwa. Upo ON kwa default saa 21:00; ruhusa inaombwa mara moja baada ya kufungua app.
- Kufuta akaunti hakufuti kumbukumbu za malipo (sheria ya kodi/ukaguzi): data binafsi na library zinafutwa, akaunti inazimwa, namba ya simu kwenye malipo inafichwa, na AuditLog inaandikwa.
- Hakuna mwezi kama alama (hata spinner yenye umbo la mwezi mchanga); msalaba ndio utambulisho, kwa sababu ni app ya Kikristo.
- Kila APK inasainiwa kwa upload key moja ya kudumu, ili kusasisha bila kufuta app.
- **Logo ni ya mteja na inatumika nzima** (badge ya duara: kitabu + KESHA LA USIKU + NA PASTOR MAKORE, `assets/images/logo.webp`) kwenye icon ya app, splash ya mfumo, menyu na Ingia. Usiikate wala kuibadilisha: mteja alilalamika ilipobaki kitabu pekee.
- **Kuhusu Sisi** ni ukurasa mmoja tu (`AboutPage`, pk=1) unaohaririwa kwenye dashibodi (Maudhui → Kuhusu Sisi): picha, jina, cheo, andiko, hadithi, maono, huduma (inline, ikoni 10 za kuchagua) na mawasiliano, SW + EN. Maandishi ya mfano (cheo, hadithi, maono, mahali, huduma 4) yamerudishwa na migration 0010 (sehemu tupu tu; alichoandika mteja hakiguswi); bila picha, app inaonyesha `assets/images/pastor.webp`. Sehemu tupu hazionekani. Email/simu/WhatsApp zinafunguliwa kwa Intent ya Kotlin (bila `url_launcher`); ikishindikana, zinanakiliwa.
- **Deploy kwenye database mpya:** migrations zinaweka idara, plans na Home tu; maudhui yote yanaongezwa na mteja. Maudhui ya AI (jumbe 8, Biblia kwa Sauti, Filamu ya Yesu, sampuli) yanafutwa na migration `catalog/0009` (kwa slug; ya mteja hayaguswi), na maandishi ya sampuli ya Kuhusu Sisi yanafutwa yakiwa bado hayajabadilishwa. Migration `catalog/0010` (`catalog/restore.py`) inarudisha series za majaribio **Biblia kwa Sauti** (6) na **Filamu ya Yesu** kutoka `backend/content/*.json`, na kuunganisha kila ujumbe na faili lake la audio likikutwa kwenye bucket (kwa jina, mfano `zaburi`/`psalms`); haiendeshwi kwenye tests. `import_content --if-empty` inaruka faili lisilokuwepo. `seed_sample_content --once` haifanyi kitu kama kuna maudhui yoyote. Anwani ya server inatoka `RENDER_EXTERNAL_HOSTNAME`, kwa hiyo kuhamia akaunti/huduma nyingine ya Render hakuhitaji kubadilisha settings.
- Fonti ziko ndani ya app (OFL), ili zifanye kazi bila mtandao.
- **Audio offline:** `AudioStore` inapakua audio **10 za karibuni** ambazo mtumiaji ana ruhusa nazo (zilizofungwa hazipakuliwi) baada ya kila sync (kufungua app, kurudi kwenye app, kuvuta Sikiliza); nyingine zinahifadhiwa zikichezwa mara ya kwanza. Faili ziko `appSupport/audio/<slug>.audio`; player inacheza faili la simu kwanza. Hakuna data na hakuna mtandao → "Washa intaneti" (`ErrorRetry`); Sikiliza inaonyesha zinazopakuliwa / zinazosubiri mtandao. Kikomo cha 10 ni kwa ajili ya nafasi ya simu (uamuzi wa mteja).
- **"Hakuna mtandao" ni kwa simu isiyo na intaneti tu.** Ombi likishindikana, `ApiClient` inaangalia intaneti (`hasInternet`: DNS lookup ya google.com kwenye `main.dart`). Kama intaneti ipo, kosa ni `server`; 70s zikiisha ni `slow`; ukurasa wa HTML wa 5xx kutoka Render pia ni `server`. Hayo yanaonyesha "Seva inaamka" (`isServerBusy`), na `LiveData` inajaribu tena yenyewe mara 3 kila sekunde 8. `isOffline` ni `offline` pekee.
- APK za majaribio zinajengwa `--split-per-abi` (~20 MB kila moja badala ya ~60 MB); simu nyingi zinatumia `app-arm64-v8a-release.apk`. Play Store inatumia AAB, ambayo Google inaigawa yenyewe.

## 📐 Conventions
- Naming: Python `snake_case`; Dart `camelCase` kwa variables, `PascalCase` kwa classes/widgets.
- Mtindo wa code: maneno yote ya UI yapitie `context.s` (`lib/i18n/strings.dart`), rangi zipitie `context.pal`; data ya skrini ipitie `LiveData` ili ijisasishe kutoka cache.
- Lugha ya UI: **Kiingereza ni default** (uamuzi wa mtumiaji, Des 2026) kwa anayefungua app mara ya kwanza; Kiswahili kinachaguliwa kwenye menyu na kinakumbukwa. Maudhui yanabaki lugha yaliyoandikwa. Tests za UI zinaweka `lang: 'sw'` wazi.
- Git workflow: kazi kwenye branch `claude/eloquent-wright-9fvnov`; push inakwenda kwenye branch hiyo **na** `main` kwa pamoja (Render na Codemagic zinadeploy kutoka hapo). Commit author: anwani ya GitHub noreply.
- Tests: backend `manage.py test`, app `flutter test` (pamoja na test ya simu ndogo 360px kwa SW na EN) zipite kabla ya push; hakuna GitHub Actions (iliondolewa: account ilifungwa kwa billing), kwa hiyo tests zinaendeshwa hapa kabla ya kila push.
- Epuka: ku-commit `.env`, `key.properties`, `*.jks`; golden tests kwenye repo (zinatofautiana kati ya Linux na Mac ya Codemagic); jina "Mate Generous" kwenye UI; picha za mwezi.

## ✅ Hali ilivyo sasa (toleo 0.8.0, ~67% ya Phase One kwa mteja)
Imekamilika:
- Backend: auth, kurejesha nenosiri, idara/series/maudhui, home sections, search, topics, library + streak, subscription engine, payments (sandbox kwa app + Pesapal kwenye ukurasa wa premium `/lipia/`, simu na kompyuta), audit log, import ya JSON kwenye admin, Supabase Storage, kupakia audio kwenye admin (preview, urefu wenyewe, kichujio "Ina audio"), kufuta akaunti (API + ukurasa wa wavuti kwa Google Play), dashibodi ya admin ya premium (usiku + dhahabu kila ukurasa, login ya kifahari yenye picha ya mchungaji, upau wa chini kama app kwenye simu, orodha kama kadi, Pakia audio ya hatua 3, fomu kwa vichupo, Kiswahili kote).
- App: muonekano wa template kwenye screens zote, header + menyu ya pembeni, SW/EN, msomaji (cream/usiku, Aa), audio player ya background, offline cache, Shiriki kwa wanachama, splash ya HD "Neno ni Taa" yenye mchungaji na Zaburi 119:105, logo ya mteja (badge nzima) kwenye icon, splash ya mfumo, menyu na Ingia, ukumbusho wa kila usiku (muda unabadilika, SW/EN), Futa akaunti kwenye Akaunti na Mipangilio, skrini ya Uanachama (bila malipo ndani ya app), Sera ya Faragha ndani ya app (menyu, Akaunti, usajili), Kuhusu Sisi (picha ya mchungaji, hadithi, maono, huduma, mawasiliano; yote kutoka dashibodi), audio 10 za karibuni zinapakuliwa zenyewe na kucheza bila mtandao, muonekano mpya wa flat navy (Home ya "Neno la Leo", nav tambarare, picha zisizo za AI), mwezi wa bure kwa akaunti mpya. Toleo 0.8.0.
- Deploy: Render (auto kutoka push), Codemagic (auto kupitia webhook), signing ya kudumu. Server imehamia Render + Supabase mpya: `https://kesha-la-usiku.onrender.com` (APK zinazojengwa sasa zinaelekea huko).
- Maudhui: ya AI yamefutwa (migration 0009); Biblia kwa Sauti + Filamu ya Yesu (audio za majaribio) na maandishi ya Kuhusu Sisi yamerudishwa (migration 0010).

Inaendelea:
- Mteja kuweka maudhui halisi (jumbe na audio) kupitia dashibodi.

## 🐛 Bugs zinazojulikana
- APK za split zina versionCode kubwa (ABI × 1000 + build): mtu aliyesakinisha APK ya majaribio atahitaji kuifuta kabla ya kusakinisha kutoka Play Store.
- App kwenye simu haijisasishi yenyewe: Codemagic inajenga APK, lakini lazima ipakuliwe na kusakinishwa kwa mkono; email ya testers kwenye `codemagic.yaml` bado ni `tester@example.com`.
- Picha za idara zimekatwa kutoka kolaji (resolution ndogo); picha ya mchungaji ni ndogo (iliboreshwa kwa upscale), ya asili kubwa ingesaidia.
- Jina "NA PASTOR MAKORE" kwenye splash na mwandishi "Mch. Mate Generous" kwenye maudhui bado hayajathibitishwa na mteja.
- Ukumbusho na code ya Kotlin hujengwa kwenye Codemagic tu (hakuna Android SDK kwenye mazingira ya Claude); ukumbusho haujajaribiwa bado kwenye simu halisi.
- Bila vigezo vya Supabase Storage kwenye Render, faili zinazopakiwa hupotea kila deploy; bila vya Brevo, email za nenosiri hazitumwi.
- Pesapal haijajaribiwa dhidi ya server yao halisi (mtandao wa mazingira ya Claude unaizuia); imejaribiwa kwa majibu yaliyoigwa ya API v3. Funguo za Render bado hazijawekwa, kwa hiyo `/lipia/` inaonyesha hitilafu ya kufungua malipo hadi ziwekwe.
- Build command ya Render (iliyowekwa kwa mkono) bado inataja `content/kesha-1.json`; haina madhara (inarukwa), ila inaweza kuondolewa kwenye Settings.
- Audio ambazo faili lake halikukutwa kwenye bucket zinahitaji kupakiwa tena kupitia Pakia audio (Render inaonyesha kwenye log ya deploy: "audio bado haijapakiwa").
- "Swali la Kutafakari" na streak 🔥 ya kwenye sampuli hazijajengwa (hakuna chanzo cha data bado).

## 🎯 Hatua zinazofuata (kwa kipaumbele)
0. Baada ya kuhamia: UptimeRobot ielekee `kesha-la-usiku.onrender.com/health/`, sakinisha APK mpya, mteja aweke maudhui halisi kwenye dashibodi, APK mpya yenye muonekano mpya ipelekwe kwa management.
1. Pesapal: mteja afungue akaunti ya Pesapal Business, funguo (consumer key/secret) ziwekwe kwenye Render, jaribio la sandbox, kisha `PESAPAL_ENV=live`. Kuamua jinsi wasomaji watajua kuhusu `/lipia/` (si ndani ya app).
2. Mteja ajaze Kuhusu Sisi kwenye dashibodi (maandishi kamili, mawasiliano, picha kubwa ya mchungaji); uamuzi wa `applicationId` kabla ya Play Store.
3. Play Store: fuata `docs/PLAY_STORE.md` sehemu A (kazi za mtumiaji: applicationId, akaunti ya Play Console, vigezo vya LEGAL_* na REVIEWER_* kwenye Render, Brevo, video ya audio, picha za store), kisha pakia AAB kwenye Internal testing.
4. Kuweka Supabase Storage na Brevo kwenye Render (lazima kabla ya kupakia audio); email za testers kwenye Codemagic.
5. Kupakia maudhui (archive ya nyuma + idara zote) na audio (sauti ya mchungaji au Azure TTS).

Ilisasishwa mwisho: 2026-12-19
