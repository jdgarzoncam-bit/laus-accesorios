-- LAU'S Accesorios · migration 0015 · atomic stock adjustments and product variant management

CREATE OR REPLACE FUNCTION public.adjust_inventory(
  p_product_id uuid,
  p_variant_id uuid,
  p_quantity_delta integer,
  p_movement_type text,
  p_note text DEFAULT ''
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_inventory_id uuid;
  v_current integer;
  v_next integer;
  v_actor uuid;
BEGIN
  IF NOT public.is_laus_admin() THEN RAISE EXCEPTION 'Acceso administrativo requerido'; END IF;
  IF p_quantity_delta IS NULL OR p_quantity_delta=0 OR ABS(p_quantity_delta)>100000 THEN
    RAISE EXCEPTION 'El ajuste debe ser distinto de cero y no superar 100.000 unidades';
  END IF;
  IF p_movement_type IS NULL OR p_movement_type NOT IN ('opening','restock','adjustment','return','damage') THEN
    RAISE EXCEPTION 'Tipo de movimiento no permitido para un ajuste manual';
  END IF;
  IF p_movement_type IN ('opening','restock','return') AND p_quantity_delta<0 THEN
    RAISE EXCEPTION 'Este tipo de movimiento debe aumentar existencias';
  END IF;
  IF p_movement_type='damage' AND p_quantity_delta>0 THEN
    RAISE EXCEPTION 'Un daño debe reducir existencias';
  END IF;
  IF NOT EXISTS(SELECT 1 FROM public.products p WHERE p.id=p_product_id) THEN
    RAISE EXCEPTION 'El producto seleccionado no existe';
  END IF;
  IF p_variant_id IS NOT NULL AND NOT EXISTS(
    SELECT 1 FROM public.product_variants pv WHERE pv.id=p_variant_id AND pv.product_id=p_product_id
  ) THEN RAISE EXCEPTION 'La variante no pertenece al producto seleccionado'; END IF;

  INSERT INTO public.inventory(product_id,variant_id,quantity_on_hand,low_stock_threshold)
  VALUES(p_product_id,p_variant_id,0,0)
  ON CONFLICT(product_id,variant_id) DO NOTHING;
  SELECT i.id,i.quantity_on_hand INTO v_inventory_id,v_current
  FROM public.inventory i
  WHERE i.product_id=p_product_id AND i.variant_id IS NOT DISTINCT FROM p_variant_id
  FOR UPDATE;
  v_next:=v_current+p_quantity_delta;
  IF v_next<0 THEN RAISE EXCEPTION 'El inventario no puede quedar negativo'; END IF;
  UPDATE public.inventory SET quantity_on_hand=v_next,updated_at=now() WHERE id=v_inventory_id;
  v_actor:=NULLIF(current_setting('request.jwt.claims',true)::jsonb->>'sub','')::uuid;
  INSERT INTO public.inventory_movements(inventory_id,movement_type,quantity_delta,note,actor_user_id)
  VALUES(v_inventory_id,p_movement_type,p_quantity_delta,COALESCE(p_note,''),v_actor);
  RETURN v_inventory_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.sync_product_variants(
  p_product_id uuid,
  p_variants jsonb
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $function$
DECLARE
  v_item jsonb;
  v_id uuid;
  v_type text;
  v_label text;
  v_sku text;
  v_sort integer;
  v_active boolean;
  v_seen uuid[]:=ARRAY[]::uuid[];
  v_count integer:=0;
BEGIN
  IF NOT public.is_laus_admin() THEN RAISE EXCEPTION 'Acceso administrativo requerido'; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.products p WHERE p.id=p_product_id) THEN
    RAISE EXCEPTION 'El producto seleccionado no existe';
  END IF;
  IF jsonb_typeof(p_variants) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'Las variantes deben enviarse como una lista';
  END IF;
  IF jsonb_array_length(p_variants)>50 THEN RAISE EXCEPTION 'Un producto admite máximo 50 variantes'; END IF;

  FOR v_item IN SELECT value FROM jsonb_array_elements(p_variants)
  LOOP
    v_id:=NULLIF(v_item->>'id','')::uuid;
    v_type:=COALESCE(v_item->>'variant_type','other');
    v_label:=BTRIM(COALESCE(v_item->>'label',''));
    v_sku:=NULLIF(BTRIM(COALESCE(v_item->>'sku','')),'');
    v_sort:=COALESCE(NULLIF(v_item->>'sort_order','')::integer,v_count);
    v_active:=COALESCE(NULLIF(v_item->>'is_active','')::boolean,true);
    IF v_type NOT IN ('size','model','color','other') OR v_label='' OR LENGTH(v_label)>120 THEN
      RAISE EXCEPTION 'Cada variante requiere tipo válido y etiqueta de máximo 120 caracteres';
    END IF;
    IF v_id IS NOT NULL THEN
      UPDATE public.product_variants
      SET variant_type=v_type,label=v_label,sku=v_sku,sort_order=v_sort,is_active=v_active
      WHERE id=v_id AND product_id=p_product_id;
      IF NOT FOUND THEN RAISE EXCEPTION 'Una variante no pertenece al producto seleccionado'; END IF;
    ELSE
      INSERT INTO public.product_variants(product_id,variant_type,label,sku,sort_order,is_active)
      VALUES(p_product_id,v_type,v_label,v_sku,v_sort,v_active)
      RETURNING id INTO v_id;
    END IF;
    v_seen:=array_append(v_seen,v_id);
    v_count:=v_count+1;
  END LOOP;

  UPDATE public.product_variants
  SET is_active=false
  WHERE product_id=p_product_id AND NOT (id=ANY(v_seen)) AND is_active=true;
  RETURN v_count;
END;
$function$;

REVOKE ALL ON FUNCTION public.adjust_inventory(uuid,uuid,integer,text,text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.sync_product_variants(uuid,jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.adjust_inventory(uuid,uuid,integer,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.sync_product_variants(uuid,jsonb) TO authenticated;
