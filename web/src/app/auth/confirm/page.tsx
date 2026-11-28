'use client'

import React, { useEffect, useState, Suspense } from 'react'
import Image from 'next/image'
import Link from 'next/link'
import { useSearchParams } from 'next/navigation'
import { APP_STORE_PATH } from '@/lib/site'
import { useDocumentTitle, useLanguage } from '@/components/LanguageProvider'
import LanguageToggle from '@/components/LanguageToggle'

function AuthConfirmContent() {
  const { locale } = useLanguage()
  const isEn = locale === 'en'
  const searchParams = useSearchParams()
  const [isIOS, setIsIOS] = useState(false)

  useDocumentTitle('Overenie účtu · Encore', 'Account Verification · Encore')

  const errorParam = searchParams.get('error')
  const rawType = searchParams.get('type') || 'login'
  const type = rawType === 'recovery' ? 'recovery' : 'login'
  const hasError = Boolean(errorParam)

  const appSchemeUrl = `encore://auth-callback?type=${encodeURIComponent(type)}`

  useEffect(() => {
    if (hasError) return
    const ua = navigator.userAgent || ''
    const isApple = /iPhone|iPad|iPod/i.test(ua)
    setIsIOS(isApple)

    if (isApple) {
      const timer = setTimeout(() => {
        window.location.href = appSchemeUrl
      }, 500)
      return () => clearTimeout(timer)
    }
  }, [appSchemeUrl, hasError])

  if (hasError) {
    return (
      <div className="relative z-10 flex w-full max-w-md flex-col items-center gap-6 rounded-[20px] border border-white/10 bg-white/[0.07] p-8 text-center shadow-2xl backdrop-blur-xl">
        <div className="relative h-16 w-16">
          <Image src="/logo_mark.svg" alt="Encore" fill className="object-contain" priority />
        </div>
        <div className="space-y-2">
          <p className="font-rounded text-xs font-black uppercase tracking-[0.16em] text-[#FFE088]">
            {isEn ? 'ACCOUNT VERIFICATION' : 'OVERENIE ÚČTU'}
          </p>
          <h1 className="font-rounded text-2xl font-black tracking-tight text-white">
            {isEn ? 'Link expired or already used' : 'Odkaz vypršal alebo bol použitý'}
          </h1>
          <p className="text-sm leading-relaxed text-white/75">
            {isEn
              ? 'This verification link is no longer valid. Open Encore on your iPhone and request a new 6-digit code.'
              : 'Tento overovací odkaz už nie je platný. Otvor aplikáciu Encore na iPhone a nechaj si poslať nový 6-miestny kód.'}
          </p>
        </div>
        <div className="mt-2 flex w-full flex-col gap-3">
          <a href="encore://" className="encore-gold-btn w-full">
            {isEn ? 'Open Encore' : 'Otvoriť Encore'}
          </a>
          <Link
            href="/support"
            className="inline-flex min-h-11 w-full items-center justify-center rounded-2xl border border-white/15 bg-white/[0.07] px-5 py-3 text-sm font-semibold text-white/85 transition hover:border-[#FFE088]/40 hover:text-white"
          >
            {isEn ? 'Need help?' : 'Potrebuješ pomoc?'}
          </Link>
        </div>
      </div>
    )
  }

  return (
    <div className="relative z-10 flex w-full max-w-md flex-col items-center gap-6 rounded-[20px] border border-white/10 bg-white/[0.07] p-8 text-center shadow-2xl backdrop-blur-xl">
      <div className="relative h-16 w-16">
        <Image src="/logo_mark.svg" alt="Encore" fill className="object-contain" priority />
      </div>

      <div className="space-y-2">
        <p className="font-rounded text-xs font-black uppercase tracking-[0.16em] text-[#FFE088]">
          {isEn ? 'ENCORE AUTHENTICATION' : 'AUTENTIFIKÁCIA ENCORE'}
        </p>
        <h1 className="font-rounded text-2xl font-black tracking-tight text-white sm:text-3xl">
          {type === 'recovery'
            ? isEn
              ? 'Password recovery'
              : 'Obnova hesla'
            : isEn
              ? 'Account verified'
              : 'Účet je overený'}
        </h1>
        <p className="text-sm leading-relaxed text-white/75">
          {isIOS
            ? isEn
              ? 'Your account is verified. Opening Encore...'
              : 'Tvoj účet je overený. Otvárame aplikáciu Encore...'
            : isEn
              ? 'Your account is ready. Open Encore on your iPhone to get back to training.'
              : 'Tvoj účet je pripravený. Otvor aplikáciu Encore na svojom iPhone a pokračuj v tréningu.'}
        </p>
      </div>

      <div className="mt-2 flex w-full flex-col gap-3">
        <a href={appSchemeUrl} className="encore-gold-btn w-full">
          {isEn ? 'Open Encore app' : 'Otvoriť aplikáciu Encore'}
        </a>

        <Link
          href={APP_STORE_PATH}
          className="inline-flex min-h-11 w-full items-center justify-center rounded-2xl border border-white/15 bg-white/[0.07] px-5 py-3 text-sm font-semibold text-white/85 transition hover:border-[#FFE088]/40 hover:text-white"
        >
          {isEn ? 'Don’t have the app yet? Download on the App Store' : 'Ešte nemáš aplikáciu? Stiahnuť v App Store'}
        </Link>
      </div>

      <div className="flex w-full justify-between border-t border-white/10 pt-4 text-xs text-white/60">
        <Link href="/" className="hover:text-[#FFE088] transition">
          {isEn ? '← Home' : '← Domov'}
        </Link>
        <Link href="/support" className="hover:text-[#FFE088] transition">
          {isEn ? 'Support' : 'Podpora'}
        </Link>
      </div>
    </div>
  )
}

export default function AuthConfirmPage() {
  return (
    <main className="relative flex min-h-screen flex-col items-center justify-center overflow-hidden bg-[#140206] p-5 text-[#F5F5F5]">
      <div className="fixed right-4 top-4 z-20">
        <LanguageToggle />
      </div>
      <div
        aria-hidden
        className="pointer-events-none fixed inset-0 bg-[radial-gradient(75%_55%_at_50%_20%,rgba(154,13,31,0.44),rgba(120,5,20,0.22)_52%,transparent_80%),radial-gradient(50%_40%_at_82%_14%,rgba(212,175,55,0.08),transparent_70%)]"
      />
      <Suspense
        fallback={
          <div className="relative z-10 flex w-full max-w-md flex-col items-center justify-center rounded-[20px] border border-white/10 bg-white/[0.07] p-8 text-center backdrop-blur-xl">
            <p className="text-sm text-white/75">Verifying sign-in...</p>
          </div>
        }
      >
        <AuthConfirmContent />
      </Suspense>
    </main>
  )
}
