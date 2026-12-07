"""The privacy policy, in Swahili and English.

One source for the web page (/faragha/) and the app (GET /api/auth/privacy/),
so the two can never disagree. Keep it true to what the code does: if a
feature starts collecting something new, update this file in the same change.
"""

from django.conf import settings
from django.utils.html import escape

UPDATED = "2026-12-07"


def _contact():
    email = escape(settings.LEGAL_CONTACT_EMAIL)
    return f'<a href="mailto:{email}">{email}</a>' if email else "anwani iliyo kwenye ukurasa wa app kwenye Google Play"


def _contact_en():
    email = escape(settings.LEGAL_CONTACT_EMAIL)
    return f'<a href="mailto:{email}">{email}</a>' if email else "the address on the app's Google Play page"


def privacy_html(lang="sw"):
    owner = escape(settings.LEGAL_OWNER_NAME)
    delete_url = escape(settings.PUBLIC_BASE_URL.rstrip("/") + "/account/delete/")
    if lang == "en":
        return f"""
<p>This policy explains what the <b>Kesha la Usiku</b> app and website collect, why, and what you can do about it. The service is run by <b>{owner}</b>. It follows Tanzania's Personal Data Protection Act, 2022.</p>
<h2>What we collect</h2>
<ul>
<li><b>Account:</b> your name, email address, phone number (if you give it) and password. The password is stored only as a secure hash; nobody can read it.</li>
<li><b>Your library:</b> messages you save or mark as favourite, reading and listening progress, and your reading streak, so they follow you to a new phone.</li>
<li><b>Membership and payments:</b> your plan, its dates, and a record of each payment (amount, reference, date, method). Payments are processed by Pesapal; we never see or store card numbers or mobile money PINs.</li>
<li><b>Technical logs:</b> our server briefly records IP addresses and errors to keep the service safe and working.</li>
<li><b>On your phone only:</b> the app keeps a copy of messages for offline reading, your language and theme, and the time of your nightly reminder. These are not sent to us.</li>
</ul>
<p>We do not use advertising, we do not track you across other apps or websites, we do not use your location, contacts, camera or microphone, and we never sell your data.</p>
<h2>Why we use it</h2>
<ul><li>To create your account and sign you in.</li><li>To open the messages your membership includes and keep your library in sync.</li><li>To send password reset codes by email.</li><li>To answer your questions and keep payment records the law requires.</li></ul>
<h2>Who helps us</h2>
<p>Only service providers that run the service for us, under contract: Render (servers), Supabase (database and file storage), Brevo (email) and Pesapal (payments). Data is sent to them over encrypted connections (HTTPS).</p>
<h2>How long we keep it</h2>
<p>As long as your account exists. When you delete your account, your name, email, phone number, password and library are removed at once. Payment records are kept without your name, for as long as tax and audit law requires.</p>
<h2>Your choices and rights</h2>
<ul>
<li>See and correct your details in the app under <b>Account and settings</b>.</li>
<li>Turn the nightly reminder off in the app, or block notifications in your phone's settings.</li>
<li><b>Delete your account</b> in the app (Account and settings → Delete account) or on the web at <a href="{delete_url}">{delete_url}</a>, even after uninstalling the app.</li>
<li>Ask us for a copy of your data or to stop using it: write to {_contact_en()}.</li>
</ul>
<h2>Children</h2>
<p>The service is meant for adults and families, and is not directed at children under 13. If you believe a child under 13 gave us data, contact us and we will delete it.</p>
<h2>Changes</h2>
<p>If this policy changes, we will update this page and the date below. Important changes will also be announced in the app.</p>
<p class="updated">Last updated: {UPDATED}. Contact: {_contact_en()}.</p>
"""
    return f"""
<p>Sera hii inaeleza app na tovuti ya <b>Kesha la Usiku</b> zinakusanya nini, kwa nini, na unachoweza kufanya. Huduma inaendeshwa na <b>{owner}</b>, na inafuata Sheria ya Ulinzi wa Taarifa Binafsi ya Tanzania ya mwaka 2022.</p>
<h2>Tunachokusanya</h2>
<ul>
<li><b>Akaunti:</b> jina lako, barua pepe, namba ya simu (ukiitoa) na nenosiri. Nenosiri linahifadhiwa kwa njia ya siri (hash); hakuna anayeweza kulisoma.</li>
<li><b>Maktaba yako:</b> jumbe ulizohifadhi au kupenda, maendeleo ya kusoma na kusikiliza, na mfululizo wako wa siku (streak), ili vikufuate ukibadilisha simu.</li>
<li><b>Uanachama na malipo:</b> mpango wako, tarehe zake, na kumbukumbu ya kila malipo (kiasi, namba ya kumbukumbu, tarehe, njia). Malipo yanashughulikiwa na Pesapal; hatuoni wala kuhifadhi namba za kadi au PIN za pesa za simu.</li>
<li><b>Kumbukumbu za kiufundi:</b> server yetu inahifadhi kwa muda mfupi anwani za IP na hitilafu, ili huduma iwe salama na ifanye kazi.</li>
<li><b>Kwenye simu yako tu:</b> app inahifadhi nakala ya jumbe ili usome bila mtandao, lugha na mwonekano uliochagua, na muda wa ukumbusho wa usiku. Haya hayatumwi kwetu.</li>
</ul>
<p>Hatuna matangazo, hatukufuatilii kwenye app au tovuti nyingine, hatutumii mahali ulipo, anwani zako, kamera wala kipaza sauti, na hatuuzi taarifa zako kamwe.</p>
<h2>Tunavyozitumia</h2>
<ul><li>Kufungua akaunti yako na kukuingiza.</li><li>Kufungua jumbe zilizo kwenye uanachama wako na kusawazisha maktaba yako.</li><li>Kutuma namba ya kubadilisha nenosiri kwa barua pepe.</li><li>Kujibu maswali yako na kutunza kumbukumbu za malipo zinazotakiwa na sheria.</li></ul>
<h2>Wanaotusaidia</h2>
<p>Ni watoa huduma wanaoendesha huduma hii kwa niaba yetu tu, kwa mkataba: Render (server), Supabase (database na hifadhi ya faili), Brevo (barua pepe) na Pesapal (malipo). Taarifa zinapelekwa kwao kwa njia iliyosimbwa (HTTPS).</p>
<h2>Muda tunaozitunza</h2>
<p>Muda wote akaunti yako ipo. Ukifuta akaunti, jina, barua pepe, namba ya simu, nenosiri na maktaba yako vinafutwa mara moja. Kumbukumbu za malipo zinabaki bila jina lako, kwa muda unaotakiwa na sheria za kodi na ukaguzi.</p>
<h2>Haki na machaguo yako</h2>
<ul>
<li>Kuona na kurekebisha taarifa zako kwenye app, sehemu ya <b>Akaunti na Mipangilio</b>.</li>
<li>Kuzima ukumbusho wa usiku kwenye app, au kuzuia notification kwenye mipangilio ya simu.</li>
<li><b>Kufuta akaunti yako</b> kwenye app (Akaunti na Mipangilio → Futa akaunti) au kwenye wavuti: <a href="{delete_url}">{delete_url}</a>, hata kama umeshaifuta app.</li>
<li>Kuomba nakala ya taarifa zako au tuache kuzitumia: tuandikie {_contact()}.</li>
</ul>
<h2>Watoto</h2>
<p>Huduma hii ni kwa watu wazima na familia, na haikulengwa kwa watoto chini ya miaka 13. Ukiamini mtoto chini ya miaka 13 ametupa taarifa, wasiliana nasi tuzifute.</p>
<h2>Mabadiliko</h2>
<p>Sera hii ikibadilika, tutasasisha ukurasa huu na tarehe iliyo chini. Mabadiliko makubwa yatatangazwa pia kwenye app.</p>
<p class="updated">Ilisasishwa: {UPDATED}. Mawasiliano: {_contact()}.</p>
"""
