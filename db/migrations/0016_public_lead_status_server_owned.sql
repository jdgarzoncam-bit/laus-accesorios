-- LAU'S Accesorios · migration 0016 · keep public lead workflow state server-owned
-- The storefront does not need to set status; PostgreSQL defaults it to pending.
REVOKE INSERT (status) ON public.whatsapp_leads FROM anonymous;
