-- LAUS Accesorios · migration 0009 · product supplier relationship
ALTER TABLE public.products ADD COLUMN IF NOT EXISTS supplier_id uuid REFERENCES public.suppliers(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS products_supplier_idx ON public.products(supplier_id);
