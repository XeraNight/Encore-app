import { useSyncExternalStore } from 'react'

const neverChanges = () => () => {}

/** False on the server and on the first (hydrating) render, true after it. */
export function useHydrated(): boolean {
  return useSyncExternalStore(neverChanges, () => true, () => false)
}

/** True on iPhone, iPad or iPod. False on the server and on the first (hydrating) render. */
export function useIsAppleMobile(): boolean {
  return useSyncExternalStore(
    neverChanges,
    () => /iPhone|iPad|iPod/i.test(navigator.userAgent),
    () => false,
  )
}
