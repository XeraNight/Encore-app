'use client'

import { APP_STORE_PATH } from '@/lib/site'
import { useLanguage } from '@/components/LanguageProvider'
import { IconApple } from './Icons'

/** Black App Store button in the shape and wording of Apple's badge. */
export default function AppStoreButton({ size = 'large' }: { size?: 'large' | 'small' }) {
  const { locale } = useLanguage()
  const large = size === 'large'
  const isEn = locale === 'en'

  return (
    // A plain link: next/link would prefetch the redirect to apps.apple.com, which the CSP blocks.
    <a
      href={APP_STORE_PATH}
      className={`group inline-flex items-center gap-3 rounded-2xl border border-white/25 bg-black text-white transition hover:border-white/50 active:scale-[0.97] ${
        large ? 'h-14 px-5' : 'h-10 px-3.5'
      }`}
      aria-label={isEn ? 'Download Encore on the App Store' : 'Stiahnuť Encore v App Store'}
    >
      <IconApple className={large ? 'h-7 w-7' : 'h-5 w-5'} />
      <span className="flex flex-col items-start leading-none">
        <span className={large ? 'text-[11px] text-white/80' : 'text-[9px] text-white/80'}>
          {isEn ? 'Download on the' : 'Stiahnuť v'}
        </span>
        <span className={`font-semibold tracking-tight ${large ? 'text-[21px]' : 'text-[15px]'}`}>App Store</span>
      </span>
    </a>
  )
}
