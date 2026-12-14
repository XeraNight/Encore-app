'use client'

import { createContext, useContext, useEffect, useSyncExternalStore, type ReactNode } from 'react'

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

// The chosen language lives outside React: read once from localStorage (or the browser), changed by
// setLocale. The server and the hydrating render always use 'sk', so the HTML matches.
let currentLocale: Locale | null = null
const listeners = new Set<() => void>()

function readInitialLocale(): Locale {
  try {
    const saved = window.localStorage.getItem(STORAGE_KEY)
    if (saved === 'sk' || saved === 'en') return saved
  } catch {
    // Storage blocked (private mode): fall back to the browser language
  }
  return detectBrowserLocale()
}

function getLocale(): Locale {
  currentLocale ??= readInitialLocale()
  return currentLocale
}

function subscribe(listener: () => void) {
  listeners.add(listener)
  return () => {
    listeners.delete(listener)
  }
}

function setLocale(next: Locale) {
  currentLocale = next
  try {
    window.localStorage.setItem(STORAGE_KEY, next)
  } catch {
    // Ignore storage quota or private-mode errors
  }
  listeners.forEach((listener) => listener())
}

export function LanguageProvider({ children }: { children: ReactNode }) {
  const locale = useSyncExternalStore(subscribe, getLocale, () => 'sk' as Locale)

  useEffect(() => {
    document.documentElement.lang = locale
  }, [locale])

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
