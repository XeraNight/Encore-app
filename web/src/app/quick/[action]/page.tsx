import type { Metadata } from 'next'
import { notFound, redirect } from 'next/navigation'

// Mirrors QuickAction.allCases in Encore/App/QuickActions.swift.
const VALID_QUICK_ACTIONS = new Set(['video', 'voice', 'text', 'ksis', 'results'])

interface QuickActionPageProps {
  params: Promise<{ action: string }>
}

export const metadata: Metadata = {
  title: 'Rýchla akcia',
  robots: { index: false, follow: false },
}

export default async function QuickActionPage({ params }: QuickActionPageProps) {
  const { action } = await params
  const normalized = action.trim().toLowerCase()

  if (!VALID_QUICK_ACTIONS.has(normalized)) {
    notFound()
  }

  // Fallback for browsers without Encore installed: route to the platform-aware download handler.
  redirect('/download')
}
