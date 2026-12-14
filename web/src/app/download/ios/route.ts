import { NextResponse } from 'next/server'
import { APP_STORE_URL } from '@/lib/site'

// The site's own short link to Encore in the App Store (buttons and QR codes point here).
export async function GET() {
  return NextResponse.redirect(APP_STORE_URL, {
    status: 307,
    headers: {
      'Cache-Control': 'no-cache',
    },
  })
}
