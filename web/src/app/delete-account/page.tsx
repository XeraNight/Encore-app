import type { Metadata } from 'next'
import DeleteAccountPageClient from './DeleteAccountPageClient'

export const metadata: Metadata = {
  title: 'Zmazanie účtu',
  description: 'Postup zmazania účtu a žiadosť o úplný výmaz osobných údajov z aplikácie Encore v súlade s Apple Guideline 5.1.1(v) a GDPR.',
}

export default function DeleteAccountPage() {
  return <DeleteAccountPageClient />
}
