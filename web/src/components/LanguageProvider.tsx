'use client'

import { createContext, useCallback, useContext, useEffect, useState, type ReactNode } from 'react'

export type Locale = 'sk' | 'en'

const STORAGE_KEY = 'encore_lang'

interface LanguageContextValue {
  locale: Locale
  setLocale: (next: Locale) => void
}

const LanguageContext = createContext<LanguageContextValue>({
  locale: 'sk',
  setLocale: () => {},
})

function detectBrowserLocale(): Locale {
  if (typeof navigator === 'undefined') return 'sk'
  const langs = navigator.languages?.length ? navigator.languages : [navigator.language]
  const primary = (langs[0] || '').toLowerCase()
  if (primary.startsWith('sk') || primary.startsWith('cs')) return 'sk'
  return primary ? 'en' : 'sk'
}

export function LanguageProvider({ children }: { children: ReactNode }) {
  const [locale, setLocaleState] = useState<Locale>('sk')

  useEffect(() => {
    let initial: Locale = 'sk'
    try {
      const saved = window.localStorage.getItem(STORAGE_KEY)
      if (saved === 'sk' || saved === 'en') {
        initial = saved
      } else {
        initial = detectBrowserLocale()
      }
    } catch {
      initial = detectBrowserLocale()
    }
    setLocaleState(initial)
    document.documentElement.lang = initial
  }, [])

  const setLocale = useCallback((next: Locale) => {
    setLocaleState(next)
    document.documentElement.lang = next
    try {
      window.localStorage.setItem(STORAGE_KEY, next)
    } catch {
      // Ignore storage quota or private-mode errors
    }
  }, [])

  return (
    <LanguageContext.Provider value={{ locale, setLocale }}>
      {children}
    </LanguageContext.Provider>
  )
}

export function useLanguage() {
  return useContext(LanguageContext)
}

export function useDocumentTitle(skTitle: string, enTitle: string) {
  const { locale } = useLanguage()
  useEffect(() => {
    document.title = locale === 'en' ? enTitle : skTitle
  }, [locale, skTitle, enTitle])
}
