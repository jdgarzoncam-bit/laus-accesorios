-- LAUS Accesorios · migration 0011 · consent-gated analytics configuration
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS analytics_enabled boolean NOT NULL DEFAULT false;
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS ga4_measurement_id text NOT NULL DEFAULT '';
ALTER TABLE public.store_settings ADD COLUMN IF NOT EXISTS meta_pixel_id text NOT NULL DEFAULT '';
