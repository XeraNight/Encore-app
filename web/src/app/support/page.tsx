import type { Metadata } from 'next'
import SupportPageClient from './SupportPageClient'

export const metadata: Metadata = {
  title: 'Podpora',
  description: 'Technická podpora, pomoc a odpovede na časté otázky k aplikácii Encore.',
}

export default function SupportPage() {
  return <SupportPageClient />
}
