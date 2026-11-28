import type { Metadata } from 'next'
import TermsPageClient from './TermsPageClient'

export const metadata: Metadata = {
  title: 'Podmienky používania',
  description: 'Zmluvné podmienky používania, licenčná zmluva EULA a právne vyhlásenia aplikácie Encore.',
}

export default function TermsPage() {
  return <TermsPageClient />
}
