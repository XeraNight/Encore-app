'use client'

import { useLanguage, type Locale } from './LanguageProvider'

const OPTIONS: { code: Locale; label: string; ariaLabel: string }[] = [
  { code: 'sk', label: 'SK', ariaLabel: 'SK – Slovenčina' },
  { code: 'en', label: 'EN', ariaLabel: 'EN – English' },
]

export default function LanguageToggle({ className = '' }: { className?: string }) {
  const { locale, setLocale } = useLanguage()

  return (
    <div
      role="group"
      aria-label={locale === 'en' ? 'Language' : 'Jazyk'}
      className={`inline-flex items-center rounded-xl border border-white/15 bg-white/[0.07] p-0.5 backdrop-blur-md ${className}`}
    >
      {OPTIONS.map((option) => {
        const active = locale === option.code
        return (
          <button
            key={option.code}
            type="button"
            lang={option.code}
            aria-pressed={active}
            aria-label={option.ariaLabel}
            onClick={() => setLocale(option.code)}
            className={`min-h-8 min-w-9 rounded-[9px] px-2.5 font-rounded text-xs font-black tracking-wide transition active:scale-95 ${
              active
                ? 'bg-[#FFE088] text-[#140206] shadow-sm'
                : 'text-white/75 hover:text-white'
            }`}
          >
            {option.label}
          </button>
        )
      })}
    </div>
  )
}
