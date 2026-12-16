'use client'

import { useEffect, useRef, useState, useSyncExternalStore } from 'react'
import { useHydrated } from '@/lib/device'

const REDUCED_MOTION = '(prefers-reduced-motion: reduce)'

function subscribeToMotion(onChange: () => void) {
  const motion = window.matchMedia(REDUCED_MOTION)
  motion.addEventListener('change', onChange)
  return () => motion.removeEventListener('change', onChange)
}

/**
 * A short silent loop (`<src>.webm`, `.mp4` and the `.jpg` poster). Renders the still poster <img> on SSR to guarantee
 * crisp LCP and avoid browser-extension hydration mismatches on <video>, then mounts <video> on the client and plays
 * only while visible, never by itself with Reduce Motion.
 */
export default function LoopVideo({
  src,
  width,
  height,
  alt,
  priority = false,
  active = true,
}: {
  src: string
  width: number
  height: number
  alt: string
  priority?: boolean
  active?: boolean
}) {
  const videoRef = useRef<HTMLVideoElement>(null)
  // The first client render matches the server's poster <img>; the <video> comes after hydration.
  const mounted = useHydrated()
  const reducedMotion = useSyncExternalStore(
    subscribeToMotion,
    () => window.matchMedia(REDUCED_MOTION).matches,
    () => false,
  )
  const [visible, setVisible] = useState(false)
  const playing = mounted && active && visible && !reducedMotion

  useEffect(() => {
    if (!mounted) return
    const video = videoRef.current
    if (!video) return
    const observer = new IntersectionObserver(([entry]) => setVisible(entry.isIntersecting), {
      threshold: 0.25,
      rootMargin: '120px 0px',
    })
    observer.observe(video)
    return () => observer.disconnect()
  }, [mounted])

  useEffect(() => {
    const video = videoRef.current
    if (!video) return
    video.muted = true
    if (playing) void video.play().catch(() => {})
    else video.pause()
  }, [playing])

  if (!mounted) {
    return (
      // eslint-disable-next-line @next/next/no-img-element
      <img
        src={`${src}.jpg`}
        alt={alt}
        width={width}
        height={height}
        fetchPriority={priority ? 'high' : 'low'}
        loading={priority ? 'eager' : 'lazy'}
        decoding={priority ? 'sync' : 'async'}
        className="h-full w-full object-cover"
      />
    )
  }

  return (
    <video
      ref={videoRef}
      suppressHydrationWarning
      width={width}
      height={height}
      className="h-full w-full object-cover"
      poster={`${src}.jpg`}
      muted
      loop
      playsInline
      preload="none"
      aria-label={alt}
    >
      <source src={`${src}.webm`} type="video/webm" />
      <source src={`${src}.mp4`} type="video/mp4" />
    </video>
  )
}
