-- LAU'S Accesorios · migration 0014 · paginated public inventory snapshot
-- Keeps the storefront complete when the Data API row cap is 100.

CREATE OR REPLACE FUNCTION public.get_public_product_stock_page(
  p_offset integer DEFAULT 0,
  p_limit integer DEFAULT 100
)
RETURNS TABLE(product_id uuid, variant_id uuid, quantity_on_hand integer)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
  SELECT i.product_id,i.variant_id,i.quantity_on_hand
  FROM public.inventory AS i
  INNER JOIN public.products AS p ON p.id=i.product_id
  WHERE p.status='published'
  ORDER BY i.product_id,i.variant_id NULLS FIRST
  LIMIT LEAST(GREATEST(COALESCE(p_limit,100),1),100)
  OFFSET GREATEST(COALESCE(p_offset,0),0);
$function$;

REVOKE ALL ON FUNCTION public.get_public_product_stock_page(integer,integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_public_product_stock_page(integer,integer) TO anonymous, authenticated;
