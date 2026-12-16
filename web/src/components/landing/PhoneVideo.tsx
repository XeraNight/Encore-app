import LoopVideo from './LoopVideo'

/** A short loop of the real app inside the phone frame (/video/app/app-<name>.webm, .mp4 and .jpg). */
export default function PhoneVideo({
  name,
  alt,
  priority = false,
  active = true,
}: {
  name: string
  alt: string
  priority?: boolean
  active?: boolean
}) {
  return (
    <LoopVideo src={`/video/app/app-${name}`} width={1179} height={2556} alt={alt} priority={priority} active={active} />
  )
}
