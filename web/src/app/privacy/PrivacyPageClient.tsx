'use client'

import Link from 'next/link'
import { useDocumentTitle, useLanguage } from '@/components/LanguageProvider'
import LandingNavbar from '@/components/landing/LandingNavbar'
import LandingFooter from '@/components/landing/LandingFooter'

export default function PrivacyPageClient() {
  const { locale } = useLanguage()
  const isEn = locale === 'en'

  useDocumentTitle('Zásady ochrany osobných údajov · Encore', 'Privacy Policy · Encore')

  return (
    <div className="relative min-h-screen overflow-x-clip bg-[#140206] text-[#F5F5F5]">
      <div
        aria-hidden="true"
        className="pointer-events-none fixed inset-0 bg-[radial-gradient(75%_55%_at_50%_18%,rgba(154,13,31,0.42),rgba(120,5,20,0.2)_52%,transparent_80%),radial-gradient(50%_40%_at_82%_14%,rgba(212,175,55,0.08),transparent_70%)]"
      />

      <LandingNavbar />

      <main className="relative mx-auto max-w-3xl px-5 pb-24 pt-28 sm:px-6 sm:pt-36">
        {isEn ? (
          <article className="space-y-10 text-sm leading-relaxed text-white/80 sm:text-base">
            <div>
              <p className="font-rounded text-xs font-black uppercase tracking-[0.16em] text-[#FFE088]">
                LEGAL INFORMATION &amp; PRIVACY (GDPR)
              </p>
              <h1 className="font-rounded mt-3 text-3xl font-black tracking-tight text-white sm:text-4xl">
                Privacy Policy
              </h1>
              <p className="mt-2 text-xs text-white/60">
                Last updated: December 16, 2026 • Version 1.4 (iOS / Web)
              </p>
              <p className="mt-3 rounded-xl border border-[#FFE088]/20 bg-white/[0.05] px-4 py-2.5 text-xs text-white/70">
                English translation provided for convenience. In the event of any discrepancy, the Slovak version is legally binding.
              </p>
            </div>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">1. Data Controller</h2>
              <p>
                The mobile application <strong>Encore</strong> and its accompanying website are operated by Jakub Kalina (natural person, hereinafter the “<strong>Operator</strong>”). We respect and protect your privacy in accordance with Regulation (EU) 2016/679 (GDPR) and Slovak Act No. 18/2018 Coll. on Personal Data Protection.
              </p>
              <p>
                Contact email for privacy inquiries and GDPR requests:{' '}
                <a href="mailto:support@encore-sk.com" className="text-[#D4AF37] underline hover:opacity-80">
                  support@encore-sk.com
                </a>.
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">2. What Personal Data We Process and Why</h2>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li>
                  <strong>Account &amp; registration data:</strong> Name or nickname and email address (provided directly or via Sign in with Apple / Google). Used solely for authentication and delivering the service. Legal basis: performance of a contract (Art. 6(1)(b) GDPR).
                </li>
                <li>
                  <strong>Year of birth (year only, not full date):</strong> If a user may be under 16 years of age, parental consent is required at registration (Art. 8 GDPR and Slovak Act No. 18/2018 Coll., where the digital consent age in Slovakia is 16) and other users can find them only by Dancer ID or QR code, never by name. Legal basis: contract performance and Art. 8 GDPR.
                </li>
                <li>
                  <strong>Dance materials &amp; routines:</strong> Routines, choreographies, personal notes, and figure recordings. Visible only to you and the people you explicitly share them with.
                </li>
                <li>
                  <strong>Journal, Planner &amp; Notes backup:</strong> Text entries from your Journal (post-practice reflections), Planner (practices, competitions, weekly schedule, Top 3 priorities), and Home notes are stored on Supabase servers in the EU so they restore on a new iPhone. Videos and photos remain on your iPhone. Only you can view them, and they are deleted with your account.
                </li>
                <li>
                  <strong>Training videos &amp; reference comparison:</strong> Videos stay in your device’s Photos library. When comparing with a reference video, you draw alignment lines manually; the app does not detect bodies or faces, performs no biometric identification, and runs no automated posture analysis. Training videos are not uploaded to our servers.
                </li>
                <li>
                  <strong>Microphone, voice notes &amp; dictation:</strong> Recorded voice notes stay on your iPhone, and we keep copies in Encore’s private storage so they restore on a new iPhone; they are deleted when you delete the note or your account. When you dictate instead of typing, Apple’s speech recognition turns speech into text, and Apple may process the audio under its privacy policy. Encore does not store dictation audio; only the text is saved.
                </li>
                <li>
                  <strong>Public competition data (SZTŠ / ksis.eu):</strong> Public results from KSIS (szts.ksis.eu) that you save from a KSIS page opened inside the app: your KSIS identity (license number, name, club, classes), your partnerships, and for your competitions: class, points, finals, placements, and adjudicator recall marks. Names of other dancers and couples are not stored.
                </li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">3. Retention &amp; Deletion</h2>
              <p>
                We retain your data while you use the app until you delete your account. At any time you can go to <strong>Profile → Settings</strong> in Encore and tap <strong>“Delete account and personal data”</strong>, which permanently deletes all your server-side data and signs you out.
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">4. Your Rights Under GDPR</h2>
              <p>As a data subject under the GDPR, you have the right to:</p>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li><strong>Access</strong> your personal data and information about how it is processed,</li>
                <li><strong>Rectify</strong> inaccurate or incomplete data,</li>
                <li><strong>Erase</strong> your data (“right to be forgotten”) directly in the app,</li>
                <li><strong>Data portability:</strong> download a copy of your data anytime in-app via <strong>Profile → Settings → Download my data</strong>,</li>
                <li>
                  <strong>Lodge a complaint</strong> with the supervisory authority: <strong>Office for Personal Data Protection of the Slovak Republic</strong> (Hraničná 12, 820 07 Bratislava 27, statny.dozor@pdp.gov.sk).
                </li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">5. Storage, Security &amp; Processors (Third Parties)</h2>
              <p>
                Encore <strong>never sells, rents, or shares</strong> personal data with ad brokers or advertising networks. We do not track you across other apps or websites (App Tracking Transparency = No Tracking).
              </p>
              <p>
                Data is stored securely in <strong>Supabase</strong> under a valid Data Processing Agreement (DPA) on servers located in the European Union (Ireland). Traffic is encrypted with TLS/HTTPS and database access is protected by strict Row Level Security (RLS) policies. On iPhone, local data is isolated inside Apple’s Sandbox and auth sessions are stored in the system Keychain.
              </p>
              <p>
                We do not store user profile photos or payment card details on our servers. Cloud video sharing is disabled in version 1; training videos remain strictly in Photos on your iPhone.
              </p>
              <p>We use the following providers to operate the service:</p>
              <ul className="list-disc space-y-2 pl-5">
                <li><strong>Supabase</strong> (Ireland, EU): user accounts, authentication, text backups, and TLS-encrypted database.</li>
                <li><strong>Cloudflare</strong> (EU data centers): domain management, network security, and storage of voice note copies (Cloudflare R2, in Europe).</li>
                <li><strong>Resend</strong> (Plus Five Five, Inc.): sends sign-up confirmation and password recovery emails. It receives your email address and the message and stores them in the USA; the transfer is protected by EU Standard Contractual Clauses, the EU–US Data Privacy Framework, and a data processing agreement.</li>
                <li><strong>Apple</strong> &amp; <strong>Google</strong>: Sign in with Apple or Google when chosen.</li>
                <li><strong>Vercel</strong> (Vercel Inc., USA): hosts this website and the server that creates your Apple Wallet pass. When you add or refresh the pass, the app sends that server your sign-in token, and the server prepares the pass details from your account (such as name, club, and invitation QR code). When someone opens this website, Vercel processes technical visit data such as the IP address, and Vercel Web Analytics counts page visits without cookies (the app has no analytics). Data may be processed in the USA under the EU–US Data Privacy Framework.</li>
                <li><strong>Formspree</strong>: processes messages sent through the contact form on this website (name, email, message).</li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">6. Public Sports Data (SZTŠ / ksis.eu)</h2>
              <p>
                When you open a KSIS page inside the app, the page is sent to our server, which extracts only data relating to you: your KSIS identity (license number, name, club, and classes when you select yourself in the member list), your partnerships (including past ones), and for your competitions: class, points, finals, placements, and adjudicator recall marks. Names of other members and couples are never stored. You save partnerships with your partner’s consent and may remove any partnership and its results at any time. If you turn on Show my results to connections in Settings, people you are connected with see the class, points, and saved competitions of your couples. It is off by default. Legal basis: legitimate interest (Art. 6(1)(f) GDPR), tracking your own athletic performance. The sole official and binding source of results is the Slovak DanceSport Federation (SZTŠ).
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">7. Account Deletion &amp; Data Portability (GDPR &amp; Apple 5.1.1(v))</h2>
              <p>
                Under GDPR and Apple App Store Review Guideline 5.1.1(v), you may download your data or permanently delete your account and all associated records at any time:
              </p>
              <div className="my-3 space-y-3 rounded-xl border border-[#D4AF37]/20 bg-[#121118] p-5">
                <h3 className="font-medium text-white">Manage or delete data directly in the app:</h3>
                <ul className="list-disc space-y-1.5 pl-5 text-sm text-zinc-400">
                  <li>
                    <strong>Download data (portability):</strong> Go to <strong>Profile → Settings → Download my data</strong> in Encore for an immediate copy of your stored records.
                  </li>
                  <li>
                    <strong>Delete account (erasure):</strong> Go to <strong>Profile → Settings → Delete account and personal data</strong>. Your login credentials, text backups, voice note copies, routines, and profile are permanently removed.
                  </li>
                </ul>
                <div className="border-t border-[#D4AF37]/10 pt-2">
                  <Link href="/delete-account" className="text-xs font-semibold text-[#D4AF37] hover:underline">
                    View full account deletion instructions or submit a web request →
                  </Link>
                </div>
              </div>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">8. Privacy Contact</h2>
              <p>
                For any privacy questions or to exercise your GDPR rights, email us at{' '}
                <a href="mailto:support@encore-sk.com" className="text-[#D4AF37] underline hover:opacity-80">
                  support@encore-sk.com
                </a>{' '}
                or visit our{' '}
                <Link href="/support" className="text-[#D4AF37] underline hover:opacity-80">
                  support page
                </Link>.
              </p>
            </section>
          </article>
        ) : (
          <article className="space-y-10 text-sm leading-relaxed text-white/80 sm:text-base">
            <div>
              <p className="font-rounded text-xs font-black uppercase tracking-[0.16em] text-[#FFE088]">
                PRÁVNE INFORMÁCIE &amp; OCHRANA SÚKROMIA (GDPR)
              </p>
              <h1 className="font-rounded mt-3 text-3xl font-black tracking-tight text-white sm:text-4xl">
                Zásady ochrany osobných údajov (Privacy Policy)
              </h1>
              <p className="mt-2 text-xs text-white/60">
                Posledná aktualizácia: 16. 12. 2026 • Verzia 1.4 (iOS / Web)
              </p>
            </div>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">1. Prevádzkovateľ a správca osobných údajov</h2>
              <p>
                Prevádzkovateľom mobilnej aplikácie <strong>Encore</strong> a pridruženej webovej platformy je Jakub Kalina (fyzická osoba, ďalej len „<strong>prevádzkovateľ</strong>“). Vaše súkromie rešpektujeme a chránime v súlade s Nariadením Európskeho parlamentu a Rady (EÚ) 2016/679 (GDPR) a zákonom č. 18/2018 Z. z. o ochrane osobných údajov.
              </p>
              <p>
                Kontaktný e-mail pre otázky a uplatnenie práv dotknutých osôb podľa GDPR:{' '}
                <a href="mailto:support@encore-sk.com" className="text-[#D4AF37] underline hover:opacity-80">
                  support@encore-sk.com
                </a>.
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">2. Aké osobné údaje spracúvame a prečo</h2>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li>
                  <strong>Registračné údaje a účet:</strong> Meno alebo prezývka a e-mailová adresa (zadané priamo alebo cez prihlásenie Google či Apple). Slúžia výlučne na autentifikáciu a poskytovanie služby. Právny základ: plnenie zmluvy o poskytovaní služby (čl. 6 ods. 1 písm. b GDPR).
                </li>
                <li>
                  <strong>Rok narodenia (len rok, nie celý dátum):</strong> Ak môže mať používateľ menej ako 16 rokov, pri registrácii súhlasí rodič (v zmysle čl. 8 GDPR a zákona č. 18/2018 Z. z., kde je na Slovensku hranica 16 rokov) a ostatní používatelia ho v aplikácii nájdu len podľa ID tanečníka alebo QR kódu, nie podľa mena. Právny základ: plnenie zmluvy a čl. 8 GDPR.
                </li>
                <li>
                  <strong>Tanečné materiály a zostavy:</strong> Zostavy, choreografie, vlastné poznámky a nahrávky figúr. Vidí ich len používateľ a ľudia, s ktorými ich sám zdieľa.
                </li>
                <li>
                  <strong>Záloha Denníka, Plánu a poznámok:</strong> Text zápisov z Denníka (reflexie po tréningu), Plánu (tréningy, súťaže, týždenný režim, Top 3 priority) a poznámok z Domova ukladáme na server Supabase v EÚ, aby sa vrátili na novom iPhone. Videá a fotky ostávajú v iPhone. Vidí ich len používateľ a zmažú sa spolu s účtom.
                </li>
                <li>
                  <strong>Tréningové videá a porovnanie so vzorom:</strong> Videá sú uložené vo Fotkách na zariadení používateľa. Pri porovnaní so vzorom kreslí čiary a sklon používateľ sám; aplikácia nerozpoznáva postavu ani tvár, videá nepoužíva na biometrickú identifikáciu a nevykonáva žiadnu automatickú analýzu postoja. Tréningové videá sa na servery neukladajú.
                </li>
                <li>
                  <strong>Mikrofón, hlasové poznámky a diktovanie:</strong> Nahraté hlasové poznámky ostávajú v iPhone a ich kópie ukladáme v súkromnom úložisku Encore, aby sa vrátili na novom iPhone; zmažú sa, keď zmažete poznámku alebo účet. Keď niečo namiesto písania nadiktujete, reč prevádza na text rozpoznávanie reči od Apple a zvuk pri tom môže spracovať Apple podľa svojich zásad ochrany súkromia. Zvuk z diktovania Encore neukladá, uloží sa len text.
                </li>
                <li>
                  <strong>Verejné súťažné dáta (SZTŠ / ksis.eu):</strong> Súťažné dáta z verejného systému KSIS (szts.ksis.eu), ktoré si používateľ uloží zo stránky KSIS otvorenej v aplikácii: kto ste v KSIS (osobné číslo z preukazu, meno, klub, triedy), Vaše páry a pri Vašich súťažiach trieda, body, finále a výsledky vrátane krížikov porotcov. Mená ostatných tanečníkov a párov sa neukladajú.
                </li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">3. Doba uchovávania a zmazanie údajov</h2>
              <p>
                Vaše údaje uchovávame, kým aplikáciu používate a kým používateľ účet nezmaže. Kedykoľvek môžete v aplikácii v <strong>Profile → Nastavenia</strong> ťuknúť na <strong>„Zmazať účet a osobné dáta“</strong>. Tým sa natrvalo zmažú všetky Vaše údaje zo serverov a zruší sa prihlásenie.
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">4. Vaše práva podľa GDPR</h2>
              <p>Ako dotknutá osoba máte podľa nariadenia GDPR právo na:</p>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li><strong>Prístup k osobným údajom</strong> a informácie o ich spracúvaní,</li>
                <li><strong>Opravu</strong> nesprávnych alebo neúplných údajov,</li>
                <li><strong>Vymazanie</strong> (právo „na zabudnutie“) priamo v aplikácii,</li>
                <li><strong>Prenosnosť</strong> a kópiu svojich údajov kedykoľvek (v aplikácii <strong>Profil → Nastavenia → Stiahnuť moje dáta</strong>),</li>
                <li>
                  <strong>Podanie sťažnosti</strong> na dozorný orgán, ktorým je <strong>Úrad na ochranu osobných údajov SR</strong> (Hraničná 12, 820 07 Bratislava 27, statny.dozor@pdp.gov.sk).
                </li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">5. Úložisko dát, bezpečnosť a spracovatelia (tretie strany)</h2>
              <p>
                Aplikácia Encore <strong>nepredáva, neprenajíma ani neposkytuje</strong> žiadne osobné údaje reklamným brokerom ani reklamným sieťam. Žiadne osobné údaje nesledujeme naprieč inými aplikáciami (App Tracking Transparency = No Tracking).
              </p>
              <p>
                Dáta sú bezpečne ukladané v databáze <strong>Supabase</strong> s platnou zmluvou o spracovaní údajov (DPA) a servermi umiestnenými v Európskej únii (Írsko). Komunikácia je šifrovaná pomocou TLS/HTTPS a prístup k databáze chránia striktné bezpečnostné politiky Row Level Security (RLS). Na iPhone sú dáta izolované v systéme Apple Sandbox a autentifikačná relácia je bezpečne uložená v systémovej Kľúčenke (Keychain).
              </p>
              <p>
                Aplikácia na servery neukladá žiadne profilové fotky používateľov ani žiadne údaje o nákupoch a platbách. Zdieľanie videí je vo verzii 1 vypnuté; tréningové videá ostávajú výlučne vo Fotkách na Vašom iPhone.
              </p>
              <p>Na prevádzku služby využívame týchto poskytovateľov:</p>
              <ul className="list-disc space-y-2 pl-5">
                <li><strong>Supabase</strong> (Írsko, EÚ): používateľské účty, autentifikácia, textové zálohy a databáza so šifrovaním TLS.</li>
                <li><strong>Cloudflare</strong> (dátové centrá v EÚ): správa domény, bezpečnosť siete a úložisko kópií hlasových poznámok (Cloudflare R2, v Európe).</li>
                <li><strong>Resend</strong> (Plus Five Five, Inc.): posiela e-maily na potvrdenie registrácie a obnovu hesla. Dostane od nás Vašu e-mailovú adresu a obsah správy a ukladá ich v USA; prenos chránia štandardné zmluvné doložky EÚ, rámec EU–US Data Privacy Framework a zmluva o spracovaní údajov.</li>
                <li><strong>Apple</strong> a <strong>Google</strong>: prihlásenie cez Apple alebo Google, ak si ho zvolíte.</li>
                <li><strong>Vercel</strong> (Vercel Inc., USA): prevádzkuje tento web a server, ktorý vytvára lístok do Apple Peňaženky. Keď si lístok pridávate alebo obnovujete, aplikácia mu pošle Váš prihlasovací token a server z Vášho účtu pripraví údaje na lístku (napríklad meno, klub a QR kód pozvánky). Keď niekto otvorí tento web, Vercel spracúva technické údaje o návšteve, ako je IP adresa, a Vercel Web Analytics počíta návštevy stránok bez cookies (aplikácia žiadnu analytiku nemá). Údaje môže spracúvať v USA a riadi sa rámcom EU–US Data Privacy Framework.</li>
                <li><strong>Formspree</strong>: spracúva správy z kontaktného formulára na tejto webstránke (meno, e-mail, text správy).</li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">6. Verejné športové dáta (SZTŠ / ksis.eu)</h2>
              <p>
                Keď v aplikácii otvoríte stránku KSIS, aplikácia ju pošle na náš server, ktorý z nej prečíta len údaje o Vás. Uloží: kto ste v KSIS (osobné číslo z preukazu, meno, klub a triedy, keď sa sami vyberiete v zozname členov), Vaše páry vrátane skončených a pri Vašich súťažiach triedu, body, finále, umiestnenia a krížiky porotcov. Mená ostatných členov a párov sa neukladajú. Páry ukladáte so súhlasom partnera alebo partnerky a každý pár aj s jeho výsledkami môžete kedykoľvek odstrániť. Ak v nastaveniach zapnete Ukazovať moje výsledky spojeniam, používatelia, s ktorými ste spojení, uvidia triedu, body a uložené súťaže Vašich párov. Predvolene je to vypnuté. Právny základ: oprávnený záujem (čl. 6 ods. 1 písm. f GDPR), evidencia vlastnej športovej výkonnosti. Jediným oficiálnym a záväzným zdrojom výsledkov je Slovenský zväz tanečného športu (SZTŠ).
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">7. Zmazanie účtu a prenosnosť dát (GDPR &amp; Apple 5.1.1(v))</h2>
              <p>
                V súlade s nariadením GDPR a smernicou Apple App Store Review Guideline 5.1.1(v) máte plné právo kedykoľvek stiahnuť svoje dáta alebo požiadať o trvalé zmazanie svojho účtu a všetkých asociovaných dát:
              </p>
              <div className="my-3 space-y-3 rounded-xl border border-[#D4AF37]/20 bg-[#121118] p-5">
                <h3 className="font-medium text-white">Správa a vymazanie dát priamo v aplikácii:</h3>
                <ul className="list-disc space-y-1.5 pl-5 text-sm text-zinc-400">
                  <li>
                    <strong>Stiahnutie dát (prenosnosť):</strong> V Encore prejdite do <strong>Profil → Nastavenia → Stiahnuť moje dáta</strong> pre okamžité stiahnutie kópie Vašich uložených údajov.
                  </li>
                  <li>
                    <strong>Zmazanie účtu (právo na vymazanie):</strong> V Encore prejdite do <strong>Profil → Nastavenia → Zmazať účet a osobné dáta</strong>. Týmto krokom sa okamžite a trvalo vymažú Vaše prihlasovacie údaje, textové zálohy, kópie hlasových poznámok, choreografie a profil.
                  </li>
                </ul>
                <div className="border-t border-[#D4AF37]/10 pt-2">
                  <Link href="/delete-account" className="text-xs font-semibold text-[#D4AF37] hover:underline">
                    Zobraziť podrobný návod na zmazanie účtu alebo poslať webovú žiadosť →
                  </Link>
                </div>
              </div>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">8. Kontakt pre otázky ochrany osobných údajov</h2>
              <p>
                V prípade akýchkoľvek otázok, uplatnenia práv dotknutých osôb alebo pripomienok nás kontaktujte na:{' '}
                <a href="mailto:support@encore-sk.com" className="text-[#D4AF37] underline hover:opacity-80">
                  support@encore-sk.com
                </a>{' '}
                alebo navštívte našu stránku{' '}
                <Link href="/support" className="text-[#D4AF37] underline hover:opacity-80">
                  zákazníckej podpory
                </Link>.
              </p>
            </section>
          </article>
        )}
      </main>

      <LandingFooter />
    </div>
  )
}
