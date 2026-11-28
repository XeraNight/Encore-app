import type { Metadata } from 'next'
import PrivacyPageClient from './PrivacyPageClient'

export const metadata: Metadata = {
  title: 'Zásady ochrany osobných údajov',
  description: 'Zásady ochrany osobných údajov a pravidlá spracúvania dát pre aplikáciu Encore – Dance Routine Studio.',
}

export default function PrivacyPolicyPage() {
  return <PrivacyPageClient />
}
