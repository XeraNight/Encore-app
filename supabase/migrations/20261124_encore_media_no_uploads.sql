-- encore-media (Supabase Storage): nothing uploads here any more.
--
-- The app keeps videos on the iPhone and, for sharing, in Cloudflare R2 through the media-share function; it never
-- writes to this bucket. Its policies still let every signed-in user put 100 MB files into his own folder until the
-- 1 GB of Free Storage is full. Without insert and update nothing new can come in; reading and deleting what is
-- already there stays as it was, and the server code (account deletion, data export) uses the service role.
drop policy if exists encore_media_insert on storage.objects;
drop policy if exists encore_media_update on storage.objects;
