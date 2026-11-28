import type { Metadata } from 'next'
import HomePageClient from '@/components/landing/HomePageClient'
import { FAQ, SITE_URL } from '@/lib/site'

export const metadata: Metadata = {
  title: { absolute: 'Encore – tréningový denník pre spoločenské tance' },
  description:
    'Zostavy na parkete, poznámky od trénera, tréningový plán a výsledky z KSIS v jednej aplikácii pre iPhone. Pre tanečníkov a páry štandardných a latinskoamerických tancov.',
  alternates: { canonical: '/' },
  openGraph: {
    title: 'Encore – tréningový denník pre spoločenské tance',
    description: 'Zostavy, poznámky od trénera, plán a výsledky zo súťaží. Aplikácia pre iPhone.',
    type: 'website',
    url: SITE_URL,
    locale: 'sk_SK',
    images: [{ url: '/og/encore-og-1200x630.jpg', width: 1200, height: 630, alt: 'Encore – tréningový denník pre spoločenské tance' }],
  },
  twitter: {
    card: 'summary_large_image',
    title: 'Encore – tréningový denník pre spoločenské tance',
    description: 'Zostavy, poznámky od trénera, plán a výsledky zo súťaží. Aplikácia pre iPhone.',
    images: ['/og/encore-og-1200x630.jpg'],
  },
}

const JSON_LD = {
  '@context': 'https://schema.org',
  '@graph': [
    {
      '@type': 'SoftwareApplication',
      name: 'Encore',
      operatingSystem: 'iOS',
      applicationCategory: 'SportsApplication',
      inLanguage: ['sk', 'en'],
      url: SITE_URL,
      offers: { '@type': 'Offer', price: '0', priceCurrency: 'EUR' },
    },
    {
      '@type': 'FAQPage',
      mainEntity: FAQ.map((item) => ({
        '@type': 'Question',
        name: item.q,
        acceptedAnswer: { '@type': 'Answer', text: item.a },
      })),
    },
  ],
}

export default function HomePage() {
  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(JSON_LD) }} />
      <HomePageClient />
    </>
  )
}
