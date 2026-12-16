-- LAU'S Accesorios · migration 0013 · safe editing of draft purchase orders
-- Draft order lines may be replaced atomically; sent/received orders are immutable here.

CREATE OR REPLACE FUNCTION public.update_purchase_order_draft(
  p_purchase_order_id uuid,
  p_supplier_id uuid,
  p_notes text,
  p_expected_at timestamptz,
  p_items jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_order public.purchase_orders%ROWTYPE;
  v_item jsonb;
  v_product public.products%ROWTYPE;
  v_variant public.product_variants%ROWTYPE;
  v_product_id uuid;
  v_variant_id uuid;
  v_quantity integer;
  v_unit_cost integer;
  v_subtotal bigint := 0;
BEGIN
  IF NOT public.is_laus_admin() THEN RAISE EXCEPTION 'Acceso administrativo requerido'; END IF;
  SELECT * INTO v_order FROM public.purchase_orders WHERE id=p_purchase_order_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'La orden de compra no existe'; END IF;
  IF v_order.status<>'draft' THEN RAISE EXCEPTION 'Solo se pueden editar órdenes en borrador'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.suppliers s WHERE s.id=p_supplier_id AND s.is_active=true) THEN
    RAISE EXCEPTION 'Selecciona un proveedor activo';
  END IF;
  IF jsonb_typeof(p_items) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'La orden debe incluir una lista de productos';
  END IF;
  IF jsonb_array_length(p_items) NOT BETWEEN 1 AND 50 THEN
    RAISE EXCEPTION 'La orden debe incluir entre 1 y 50 productos';
  END IF;

  -- Validate all lines before touching the existing draft.
  FOR v_item IN SELECT value FROM jsonb_array_elements(p_items)
  LOOP
    v_product_id:=NULLIF(v_item ->> 'product_id','')::uuid;
    v_variant_id:=NULLIF(v_item ->> 'variant_id','')::uuid;
    v_quantity:=NULLIF(v_item ->> 'quantity','')::integer;
    v_unit_cost:=NULLIF(v_item ->> 'unit_cost_cop','')::integer;
    IF v_product_id IS NULL OR v_quantity IS NULL OR v_quantity<1 OR v_quantity>100000
       OR v_unit_cost IS NULL OR v_unit_cost<0 THEN
      RAISE EXCEPTION 'Una línea de compra tiene producto, cantidad o costo inválido';
    END IF;
    SELECT * INTO v_product FROM public.products p WHERE p.id=v_product_id;
    IF NOT FOUND THEN RAISE EXCEPTION 'Uno de los productos ya no existe'; END IF;
    IF v_variant_id IS NOT NULL THEN
      SELECT * INTO v_variant FROM public.product_variants pv
      WHERE pv.id=v_variant_id AND pv.product_id=v_product_id AND pv.is_active=true;
      IF NOT FOUND THEN RAISE EXCEPTION 'La variante no pertenece al producto o está inactiva'; END IF;
    END IF;
    v_subtotal:=v_subtotal+v_quantity::bigint*v_unit_cost::bigint;
    IF v_subtotal>2147483647 THEN RAISE EXCEPTION 'El subtotal de la orden supera el límite permitido'; END IF;
  END LOOP;

  UPDATE public.purchase_orders
  SET supplier_id=p_supplier_id,subtotal_cop=v_subtotal::integer,
      notes=COALESCE(p_notes,''),expected_at=p_expected_at,updated_at=now()
  WHERE id=p_purchase_order_id;

  DELETE FROM public.purchase_order_items WHERE purchase_order_id=p_purchase_order_id;
  FOR v_item IN SELECT value FROM jsonb_array_elements(p_items)
  LOOP
    v_product_id:=(v_item ->> 'product_id')::uuid;
    v_variant_id:=NULLIF(v_item ->> 'variant_id','')::uuid;
    v_quantity:=(v_item ->> 'quantity')::integer;
    v_unit_cost:=(v_item ->> 'unit_cost_cop')::integer;
    SELECT * INTO v_product FROM public.products p WHERE p.id=v_product_id;
    IF v_variant_id IS NOT NULL THEN
      SELECT * INTO v_variant FROM public.product_variants pv WHERE pv.id=v_variant_id;
    ELSE
      v_variant:=NULL;
    END IF;
    INSERT INTO public.purchase_order_items(
      purchase_order_id,product_id,variant_id,variant_label,
      product_reference,product_name,quantity_ordered,unit_cost_cop,line_total_cop
    ) VALUES (
      p_purchase_order_id,v_product_id,v_variant_id,COALESCE(v_variant.label,''),
      v_product.reference,v_product.name,v_quantity,v_unit_cost,v_quantity*v_unit_cost
    );
  END LOOP;
  RETURN p_purchase_order_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.update_purchase_order_draft(uuid,uuid,text,timestamptz,jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_purchase_order_draft(uuid,uuid,text,timestamptz,jsonb) TO authenticated;
