import type { Metadata } from 'next'
import NotFoundClient from '@/components/NotFoundClient'

export const metadata: Metadata = {
  title: 'Stránka sa nenašla (404)',
  robots: { index: false, follow: false },
}

export default function NotFound() {
  return <NotFoundClient />
}
