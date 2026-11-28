'use client'

import Link from 'next/link'
import { useDocumentTitle, useLanguage } from '@/components/LanguageProvider'
import LandingNavbar from '@/components/landing/LandingNavbar'
import LandingFooter from '@/components/landing/LandingFooter'

export default function TermsPageClient() {
  const { locale } = useLanguage()
  const isEn = locale === 'en'

  useDocumentTitle('Podmienky používania · Encore', 'Terms of Use · Encore')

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
                LEGAL INFORMATION &amp; LICENSE AGREEMENT
              </p>
              <h1 className="font-rounded mt-3 text-3xl font-black tracking-tight text-white sm:text-4xl">
                Terms of Use &amp; End User License Agreement (EULA)
              </h1>
              <p className="mt-2 text-xs text-white/60">
                Last updated: October 1, 2026 • Version 1.0 (iOS / Web)
              </p>
              <p className="mt-3 rounded-xl border border-[#FFE088]/20 bg-white/[0.05] px-4 py-2.5 text-xs text-white/70">
                English translation provided for convenience. In the event of any discrepancy, the Slovak version is legally binding.
              </p>
            </div>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">1. General Provisions &amp; Acceptance</h2>
              <p>
                These Terms of Use and End User License Agreement (“<strong>Terms</strong>” or “<strong>EULA</strong>”) govern access to and use of the <strong>Encore</strong> mobile application and its accompanying website. By downloading, installing, or using the app, you agree to be bound by these Terms.
              </p>
              <p>
                The application is also subject to Apple Inc.’s Standard End User License Agreement (Standard Apple EULA) together with these supplementary terms from the Operator.
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">2. Subscriptions &amp; In-App Purchases (Apple StoreKit)</h2>
              <p>
                Encore offers a free tier (Free) and optional auto-renewing subscriptions (<strong>Encore Plus</strong> and <strong>Encore Premium</strong>):
              </p>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li><strong>Billing:</strong> Payment is charged to your Apple ID account upon purchase confirmation.</li>
                <li>
                  <strong>Auto-renewal:</strong> Subscriptions renew automatically for the same price and period unless canceled at least 24 hours before the end of the current billing period.
                </li>
                <li>
                  <strong>Management &amp; cancellation:</strong> You may manage or cancel your subscription anytime in iPhone Settings (<em>Settings → Your Apple ID → Subscriptions</em>).
                </li>
                <li>
                  <strong>Refunds:</strong> All payments and refund requests are governed by Apple’s policies and handled directly through <code>reportaproblem.apple.com</code>.
                </li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">3. Community Guidelines &amp; Zero Tolerance for Objectionable Content (UGC)</h2>
              <p>
                In compliance with Apple App Store Review Guideline 1.2, Encore enforces a <strong>strict zero-tolerance policy</strong> toward any abusive, defamatory, offensive, explicit, or unlawful content.
              </p>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li>Sharing routines, videos, and messages between dancers is strictly for sports training and educational purposes.</li>
                <li>Every user may block abusive users or report objectionable content directly in the app or via support email.</li>
                <li>Reports are reviewed within 24 hours and violating accounts are permanently suspended without delay.</li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">4. Intellectual Property &amp; Copyright</h2>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li>
                  <strong>Your routines &amp; videos:</strong> You retain 100% copyright and exclusive ownership of your choreographies, videos, and notes. You grant the Operator only the technical license required to store and sync your content.
                </li>
                <li>
                  <strong>Dance figure names:</strong> Standardized ballroom terminology (e.g. <em>Natural Spin Turn</em>, <em>Open Hip Twist</em>) comes from public international syllabi (WDSF, ISTD) and is free to use.
                </li>
                <li>
                  <strong>Audio synthesis:</strong> The built-in metronome generates sound via mathematical PCM synthesis directly in device RAM.
                </li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">5. Age Restriction &amp; Protection of Minors (GDPR)</h2>
              <p>
                Encore is designed for dancers of all ages, including juniors and youth. Users under 16 years old may use the app and create an account only with the consent of their parent or legal guardian in accordance with GDPR Article 8 and Slovak Act No. 18/2018 Coll.
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">6. Disclaimers</h2>
              <div className="my-3 space-y-3 rounded-xl border border-[#D4AF37]/25 bg-[#121118] p-5">
                <p className="text-xs font-medium uppercase tracking-wider text-[#D4AF37]">
                  Health &amp; Safety Disclaimer:
                </p>
                <p className="text-sm text-zinc-300">
                  Encore provides training assistance tools and does not replace a certified coach, physiotherapist, or physician. You engage in physical training at your own risk. The Operator is not liable for injuries or health issues arising during practice.
                </p>

                <p className="pt-2 text-xs font-medium uppercase tracking-wider text-[#D4AF37]">
                  Competition Points Disclaimer (SZTŠ / ksis.eu):
                </p>
                <p className="text-sm text-zinc-300">
                  Competition results and points saved from the public ksis.eu system are for informational purposes only. The Slovak DanceSport Federation (SZTŠ) remains the sole official and binding source of competition results.
                </p>
              </div>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">7. Contact &amp; Legal Support</h2>
              <p>
                For legal inquiries or to report a violation of these Terms, contact us at{' '}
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
                PRÁVNE INFORMÁCIE &amp; LICENČNÁ ZMLUVA
              </p>
              <h1 className="font-rounded mt-3 text-3xl font-black tracking-tight text-white sm:text-4xl">
                Podmienky používania &amp; Licenčná zmluva (EULA)
              </h1>
              <p className="mt-2 text-xs text-white/60">
                Posledná aktualizácia: 1. októbra 2026 • Verzia 1.0 (iOS / Web)
              </p>
            </div>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">1. Všeobecné ustanovenia a akceptácia</h2>
              <p>
                Tieto Podmienky používania a Licenčná zmluva s koncovým používateľom (ďalej len „<strong>Podmienky</strong>“ alebo „<strong>EULA</strong>“) upravujú prístup a používanie mobilnej aplikácie <strong>Encore</strong> a pridruženej webovej platformy. Stiahnutím, inštaláciou alebo používaním aplikácie vyjadrujete svoj neodvolateľný súhlas s týmito Podmienkami.
              </p>
              <p>
                Aplikácia podlieha štandardným licenčným podmienkam spoločnosti Apple Inc. (Standard Apple EULA) v spojení s týmito doplňujúcimi pravidlami prevádzkovateľa.
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">2. Predplatné a In-App platby (Apple StoreKit)</h2>
              <p>
                Encore ponúka bezplatnú verziu (Free) a voliteľné prémiové balíky s automatickým obnovovaním (<strong>Encore Plus</strong> a <strong>Encore Premium</strong>):
              </p>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li><strong>Fakturácia:</strong> Platba sa zúčtuje na Váš účet Apple ID pri potvrdení nákupu.</li>
                <li>
                  <strong>Automatické obnovovanie:</strong> Predplatné sa automaticky obnovuje za rovnakú cenu a na rovnaké obdobie, pokiaľ ho nezrušíte najmenej 24 hodín pred uplynutím aktuálneho predplatného obdobia.
                </li>
                <li>
                  <strong>Správa a zrušenie:</strong> Používateľ môže predplatné kedykoľvek spravovať alebo zrušiť v systémových nastaveniach iPhonu (<em>Nastavenia → Vaše Apple ID → Predplatné</em>).
                </li>
                <li>
                  <strong>Vrátenie peňazí:</strong> Všetky platby a prípadné žiadosti o refundáciu podliehajú pravidlám spoločnosti Apple a vybavujú sa priamo cez portál <code>reportaproblem.apple.com</code>.
                </li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">3. Pravidlá komunity a nulová tolerancia nevhodného obsahu (UGC)</h2>
              <p>
                V súlade so smernicou Apple App Store Review Guideline 1.2 uplatňuje Encore politiku <strong>striktnej nulovej tolerancie</strong> voči akémukoľvek nevhodnému, hanlivému, urážlivému, erotickému alebo protiprávnemu obsahu.
              </p>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li>Zdieľanie choreografií, video nahrávok a správ medzi tanečníkmi je vyhradené výlučne na športové a vzdelávacie účely.</li>
                <li>Každý používateľ má právo zablokovať nevhodného používateľa alebo nahlásiť závadný obsah priamo v aplikácii alebo prostredníctvom e-mailu podpory.</li>
                <li>Nahlásené podnety prevádzkovateľ prešetrí do 24 hodín a účty porušujúce pravidlá budú bezodkladne trvalo zablokované.</li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">4. Duševné vlastníctvo a autorské práva</h2>
              <ul className="list-disc space-y-2 pl-5 text-zinc-300">
                <li>
                  <strong>Vaše choreografie a videá:</strong> Používateľ si ponecháva 100% autorské práva a výlučné vlastníctvo k svojim choreografiám, videozáznamom a poznámkam. Prevádzkovateľovi udeľuje iba nevyhnutnú technickú licenciu na zabezpečenie synchronizácie a ukladania.
                </li>
                <li>
                  <strong>Názvy tanečných figúr:</strong> Štandardizované tanečné termíny (napr. <em>Natural Spin Turn</em>, <em>Open Hip Twist</em>) vychádzajú z verejných medzinárodných sylabov (WDSF, ISTD) a ich použitie je voľné.
                </li>
                <li>
                  <strong>Zvukový obsah:</strong> Metronóm generuje zvuk matematickou PCM syntézou priamo v RAM pamäti zariadenia.
                </li>
              </ul>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">5. Vekové obmedzenie a ochrana mladistvých (GDPR)</h2>
              <p>
                Aplikácia Encore je určená pre tanečníkov všetkých vekových kategórií vrátane juniorov a mládeže. Používatelia mladší ako 16 rokov môžu aplikáciu používať a zakladať si účet výhradne so súhlasom svojho zákonného zástupcu (rodiča) v súlade s článkom 8 nariadenia GDPR a zákonom č. 18/2018 Z. z. o ochrane osobných údajov.
              </p>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">6. Zrieknutie sa zodpovednosti (Disclaimers)</h2>
              <div className="my-3 space-y-3 rounded-xl border border-[#D4AF37]/25 bg-[#121118] p-5">
                <p className="text-xs font-medium uppercase tracking-wider text-[#D4AF37]">
                  Zdravotné vyhlásenie:
                </p>
                <p className="text-sm text-zinc-300">
                  Aplikácia Encore poskytuje asistenčné tréningové nástroje. Nenahrádza certifikovaného trénera, fyzioterapeuta ani lekára. Športovú aktivitu vykonávate na vlastné riziko. Prevádzkovateľ nenesie zodpovednosť za úrazy či zdravotné komplikácie vzniknuté pri tréningu.
                </p>

                <p className="pt-2 text-xs font-medium uppercase tracking-wider text-[#D4AF37]">
                  Vyhlásenie k súťažným bodom (SZTŠ / ksis.eu):
                </p>
                <p className="text-sm text-zinc-300">
                  Súťažné dáta a body importované z verejného systému ksis.eu majú informatívny charakter. Jediným oficiálnym a záväzným zdrojom súťažných výsledkov je Slovenský zväz tanečného športu (SZTŠ).
                </p>
              </div>
            </section>

            <section className="space-y-3">
              <h2 className="text-lg font-semibold text-white">7. Kontaktné údaje a právna podpora</h2>
              <p>
                V prípade akýchkoľvek právnych otázok alebo nahlásenia porušenia podmienok nás kontaktujte na:{' '}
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
