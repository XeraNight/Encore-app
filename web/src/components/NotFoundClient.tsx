'use client'

import Link from 'next/link'
import { useDocumentTitle, useLanguage } from '@/components/LanguageProvider'
import LandingNavbar from '@/components/landing/LandingNavbar'
import LandingFooter from '@/components/landing/LandingFooter'

export default function NotFoundClient() {
  const { locale } = useLanguage()
  const isEn = locale === 'en'

  useDocumentTitle('Stránka sa nenašla (404) · Encore', 'Page Not Found (404) · Encore')

  return (
    <div className="relative flex min-h-screen flex-col overflow-x-clip bg-[#140206] text-[#F5F5F5]">
      <div
        aria-hidden="true"
        className="pointer-events-none fixed inset-0 bg-[radial-gradient(75%_55%_at_50%_18%,rgba(154,13,31,0.42),rgba(120,5,20,0.2)_52%,transparent_80%),radial-gradient(50%_40%_at_82%_14%,rgba(212,175,55,0.08),transparent_70%)]"
      />

      <LandingNavbar />

      <main className="relative mx-auto flex w-full max-w-2xl flex-1 items-center px-5 pb-24 pt-28 sm:px-6 sm:pt-36">
        <section
          aria-labelledby="not-found-heading"
          className="w-full rounded-[20px] border border-white/10 bg-white/[0.07] p-7 backdrop-blur-md sm:p-10"
        >
          <p className="font-rounded text-xs font-black uppercase tracking-[0.16em] text-[#FFE088]">
            {isEn ? 'ERROR 404' : 'CHYBA 404'}
          </p>
          <h1
            id="not-found-heading"
            className="font-rounded mt-3 text-3xl font-black tracking-tight text-white sm:text-5xl"
          >
            {isEn ? 'We couldn’t find that page on the floor' : 'Túto stránku sme na parkete nenašli'}
          </h1>
          <p className="mt-4 text-base leading-relaxed text-white/75">
            {isEn
              ? 'The link may be outdated, mistyped, or moved. Head back to the homepage or reach out to support.'
              : 'Odkaz môže byť zastaraný, nesprávne napísaný alebo sa stránka presunula. Skús sa vrátiť na úvod alebo napíš na podporu.'}
          </p>

          <div className="mt-8 flex flex-wrap items-center gap-3">
            <Link href="/" className="encore-gold-btn">
              {isEn ? 'Back to homepage' : 'Späť na úvod'}
            </Link>
            <Link
              href="/support"
              className="inline-flex min-h-[50px] items-center justify-center rounded-[1.625rem] border border-white/15 bg-white/[0.07] px-6 py-3 font-rounded text-sm font-bold text-white transition hover:bg-white/[0.12] active:scale-[0.98]"
            >
              {isEn ? 'Support →' : 'Podpora →'}
            </Link>
          </div>
        </section>
      </main>

      <LandingFooter />
    </div>
  )
}
