-- Actualización integral 30/11/2026. Ejecutar como administrador sobre la BD existente.
BEGIN;
SET LOCAL lock_timeout = '10s';
CREATE OR REPLACE FUNCTION public.experiencia_url_valida(p_url text)
RETURNS boolean LANGUAGE sql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $$
 SELECT p_url IS NOT NULL AND length(p_url)<=2048 AND (p_url='' OR p_url ~ '^https://[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?(:[0-9]{1,5})?([/?#][^[:space:]]*)?$');
$$;
CREATE OR REPLACE FUNCTION public.experiencia_textos_validos(p_datos jsonb,p_campos text[],p_requeridos text[] DEFAULT ARRAY[]::text[])
RETURNS boolean LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $$
DECLARE idioma text; campo text; fila jsonb;
BEGIN
 IF jsonb_typeof(p_datos) IS DISTINCT FROM 'object' OR EXISTS(SELECT 1 FROM jsonb_object_keys(p_datos) k WHERE k NOT IN ('es','en')) THEN RETURN false; END IF;
 FOREACH idioma IN ARRAY ARRAY['es','en'] LOOP
  fila:=coalesce(p_datos->idioma,'{}'::jsonb);
  IF jsonb_typeof(fila) IS DISTINCT FROM 'object' OR EXISTS(SELECT 1 FROM jsonb_object_keys(fila) k WHERE NOT(k=ANY(p_campos))) THEN RETURN false; END IF;
  FOREACH campo IN ARRAY p_campos LOOP
   IF fila ? campo AND (jsonb_typeof(fila->campo)<>'string' OR length(fila->>campo)>12000) THEN RETURN false; END IF;
   IF campo=ANY(p_requeridos) AND coalesce(btrim(fila->>campo),'')='' THEN RETURN false; END IF;
   IF campo='audio_url' AND NOT public.experiencia_url_valida(coalesce(fila->>campo,'')) THEN RETURN false; END IF;
  END LOOP;
 END LOOP;
 RETURN true;
END; $$;
CREATE OR REPLACE FUNCTION public.experiencia_documento_valido(p_tipo text,p_datos jsonb)
RETURNS boolean LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $$
DECLARE campos text[]; campo text; fila jsonb; lat double precision; lon double precision;
BEGIN
 IF jsonb_typeof(p_datos) IS DISTINCT FROM 'object' OR octet_length(p_datos::text)>180000 THEN RETURN false; END IF;
 IF p_tipo='visitas' THEN
  campos:=ARRAY['tema','direccion','web_url','textos','guia','fuentes','aviso','cierre_desde','cierre_hasta','tipo_aviso'];
  IF coalesce(p_datos->>'tema','') NOT IN ('general','museo','enoturismo','patrimonio','naturaleza') OR NOT public.experiencia_textos_validos(p_datos->'textos',ARRAY['historia','visita','horario','narracion','audio_url']) THEN RETURN false; END IF;
  IF NOT public.experiencia_textos_validos(coalesce(p_datos->'aviso','{}'),ARRAY['texto']) OR coalesce(p_datos->>'tipo_aviso','informacion') NOT IN ('informacion','cierre_temporal','horario_especial') THEN RETURN false; END IF;
  IF coalesce(p_datos#>>'{aviso,es,texto}','')<>'' OR coalesce(p_datos#>>'{aviso,en,texto}','')<>'' THEN
   IF coalesce(p_datos#>>'{aviso,es,texto}','')='' OR coalesce(p_datos#>>'{aviso,en,texto}','')='' OR p_datos->>'cierre_desde' IS NULL THEN RETURN false; END IF;
  END IF;
  IF p_datos->>'cierre_desde' IS NOT NULL AND (NOT isfinite((p_datos->>'cierre_desde')::timestamptz) OR (p_datos->>'cierre_desde')!~'(Z|[+-][0-9]{2}:[0-9]{2})$') THEN RETURN false; END IF;
  IF p_datos->>'cierre_hasta' IS NOT NULL AND (p_datos->>'cierre_desde' IS NULL OR NOT isfinite((p_datos->>'cierre_hasta')::timestamptz) OR (p_datos->>'cierre_hasta')::timestamptz<=(p_datos->>'cierre_desde')::timestamptz) THEN RETURN false; END IF;
  IF jsonb_typeof(coalesce(p_datos->'guia','[]'))<>'array' OR jsonb_array_length(coalesce(p_datos->'guia','[]'))>30 THEN RETURN false; END IF;
  FOR fila IN SELECT value FROM jsonb_array_elements(coalesce(p_datos->'guia','[]')) LOOP
   IF jsonb_typeof(fila)<>'object' OR EXISTS(SELECT 1 FROM jsonb_object_keys(fila) k WHERE k NOT IN ('id','textos')) OR NOT public.experiencia_textos_validos(fila->'textos',ARRAY['titulo','texto'],ARRAY['titulo','texto']) THEN RETURN false; END IF;
  END LOOP;
  IF jsonb_typeof(coalesce(p_datos->'fuentes','[]'))<>'array' OR jsonb_array_length(coalesce(p_datos->'fuentes','[]'))>20 THEN RETURN false; END IF;
  FOR fila IN SELECT value FROM jsonb_array_elements(coalesce(p_datos->'fuentes','[]')) LOOP
   IF jsonb_typeof(fila)<>'object' OR EXISTS(SELECT 1 FROM jsonb_object_keys(fila) k WHERE k NOT IN ('titulo','url')) OR jsonb_typeof(fila->'titulo') IS DISTINCT FROM 'string' OR coalesce(btrim(fila->>'titulo'),'')='' OR length(fila->>'titulo')>200 OR coalesce(fila->>'url','')='' OR NOT public.experiencia_url_valida(fila->>'url') THEN RETURN false; END IF;
  END LOOP;
 ELSIF p_tipo IN ('servicios','eventos') THEN
  campos:=CASE WHEN p_tipo='servicios' THEN ARRAY['tipo','activo','textos','direccion','web_url','latitud','longitud','fuente','atractivo_id'] ELSE ARRAY['estado','textos','desde','hasta','horario','lugar','web_url','latitud','longitud','fuente','atractivo_id'] END;
  IF NOT public.experiencia_textos_validos(p_datos->'textos',ARRAY['nombre','descripcion'],ARRAY['nombre','descripcion']) OR coalesce(p_datos->>'fuente','')='' OR NOT public.experiencia_url_valida(p_datos->>'fuente') THEN RETURN false; END IF;
  IF (p_datos->>'latitud' IS NULL)<>(p_datos->>'longitud' IS NULL) THEN RETURN false; END IF;
  IF p_datos->>'latitud' IS NOT NULL THEN
   IF jsonb_typeof(p_datos->'latitud')<>'number' OR jsonb_typeof(p_datos->'longitud')<>'number' THEN RETURN false; END IF;
   lat:=(p_datos->>'latitud')::double precision; lon:=(p_datos->>'longitud')::double precision;
   IF NOT(lat BETWEEN -90 AND 90 AND lon BETWEEN -180 AND 180) THEN RETURN false; END IF;
  END IF;
  IF p_tipo='servicios' THEN
   IF coalesce(p_datos->>'tipo','') NOT IN ('informacion','bano','gastronomia','alojamiento','naturaleza','compras') OR jsonb_typeof(p_datos->'activo') IS DISTINCT FROM 'boolean' OR ((p_datos->>'activo')::boolean AND p_datos->>'latitud' IS NULL) THEN RETURN false; END IF;
  ELSE
   IF coalesce(p_datos->>'estado','') NOT IN ('borrador','publicado','archivado') OR coalesce(p_datos->>'desde','')!~'^[0-9]{4}-[0-9]{2}-[0-9]{2}$' OR coalesce(p_datos->>'hasta','')!~'^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN RETURN false; END IF;
   IF (p_datos->>'hasta')::date<(p_datos->>'desde')::date OR coalesce(btrim(p_datos->>'lugar'),'')='' THEN RETURN false; END IF;
  END IF;
 ELSE RETURN false;
 END IF;
 IF EXISTS(SELECT 1 FROM jsonb_object_keys(p_datos) k WHERE NOT(k=ANY(campos))) THEN RETURN false; END IF;
 IF NOT public.experiencia_url_valida(coalesce(p_datos->>'web_url','')) THEN RETURN false; END IF;
 FOREACH campo IN ARRAY ARRAY['direccion','horario','lugar'] LOOP
  IF p_datos ? campo AND (jsonb_typeof(p_datos->campo)<>'string' OR length(p_datos->>campo)>1000) THEN RETURN false; END IF;
 END LOOP;
 RETURN true;
EXCEPTION WHEN invalid_text_representation OR datetime_field_overflow OR invalid_datetime_format THEN RETURN false;
END; $$;
-- La precisión pertenece al punto geográfico, no a la ilustración.
ALTER TABLE public.ruta_parada ADD COLUMN IF NOT EXISTS ubicacion_precision varchar(20) NOT NULL DEFAULT 'cartografica' CHECK(ubicacion_precision IN ('cartografica','referencia'));
ALTER TABLE public.ruta_parada ADD COLUMN IF NOT EXISTS ubicacion_referencia varchar(400) NOT NULL DEFAULT '';
ALTER TABLE public.ruta_parada ADD COLUMN IF NOT EXISTS ubicacion_fuente text NOT NULL DEFAULT '' CHECK(public.experiencia_url_valida(ubicacion_fuente));
GRANT SELECT(ubicacion_precision,ubicacion_referencia,ubicacion_fuente),UPDATE(ubicacion_precision,ubicacion_referencia,ubicacion_fuente) ON public.ruta_parada TO casablanca_admin_owner;
CREATE OR REPLACE FUNCTION public.admin_guardar_referencia_parada(p_token text,p_id uuid,p_precision text,p_referencia text,p_fuente text)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,pg_temp AS $$
DECLARE v_ruta uuid;
BEGIN
 PERFORM public.exigir_administrador(p_token);
 IF p_precision IS NULL OR p_precision NOT IN ('cartografica','referencia') OR p_referencia IS NULL OR length(p_referencia)>400 OR NOT public.experiencia_url_valida(p_fuente) THEN RAISE EXCEPTION 'Referencia inválida' USING ERRCODE='22023'; END IF;
 SELECT ruta_id INTO v_ruta FROM public.ruta_parada WHERE id=p_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Parada inexistente' USING ERRCODE='P0002'; END IF;
 PERFORM public.admin_bloquear_ruta_edicion(p_token,v_ruta);
 UPDATE public.ruta_parada SET ubicacion_precision=p_precision,ubicacion_referencia=p_referencia,ubicacion_fuente=p_fuente WHERE id=p_id;
 RETURN true;
END; $$;
GRANT CREATE ON SCHEMA public TO casablanca_admin_owner;
ALTER FUNCTION public.admin_guardar_referencia_parada(text,uuid,text,text,text) OWNER TO casablanca_admin_owner;
REVOKE CREATE ON SCHEMA public FROM casablanca_admin_owner;
REVOKE ALL ON FUNCTION public.admin_guardar_referencia_parada(text,uuid,text,text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_guardar_referencia_parada(text,uuid,text,text,text) TO casablanca_api;
-- Tres documentos editoriales; las identidades y asociaciones permanecen relacionales.
CREATE TABLE IF NOT EXISTS public.informacion_visita (
 atractivo_id uuid PRIMARY KEY REFERENCES public.atractivo(id) ON DELETE CASCADE,
 datos jsonb NOT NULL CHECK(public.experiencia_documento_valido('visitas',datos)),
 actualizado_en timestamptz NOT NULL DEFAULT statement_timestamp()
);
CREATE TABLE IF NOT EXISTS public.servicio_cercano (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 atractivo_id uuid REFERENCES public.atractivo(id) ON DELETE SET NULL,
 datos jsonb NOT NULL CHECK(public.experiencia_documento_valido('servicios',datos)),
 actualizado_en timestamptz NOT NULL DEFAULT statement_timestamp()
);
CREATE TABLE IF NOT EXISTS public.evento_turistico (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 atractivo_id uuid REFERENCES public.atractivo(id) ON DELETE SET NULL,
 datos jsonb NOT NULL CHECK(public.experiencia_documento_valido('eventos',datos)),
 actualizado_en timestamptz NOT NULL DEFAULT statement_timestamp()
);
COMMENT ON TABLE public.informacion_visita IS 'Información editorial de visita, guías bilingües, fuentes y avisos con vigencia.';
COMMENT ON TABLE public.servicio_cercano IS 'Servicios verificables para la consulta geográfica; no gestiona reservas ni prestadores.';
COMMENT ON TABLE public.evento_turistico IS 'Ediciones confirmadas de actividades, con fechas y fuente; sin recurrencia automática.';
REVOKE ALL ON public.informacion_visita, public.servicio_cercano, public.evento_turistico FROM PUBLIC,casablanca_api;
GRANT SELECT,INSERT,UPDATE,DELETE ON public.informacion_visita, public.servicio_cercano, public.evento_turistico TO casablanca_admin_owner;
CREATE OR REPLACE FUNCTION public.admin_guardar_experiencia(p_token text,p_tipo text,p_id uuid,p_datos jsonb)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
 PERFORM public.exigir_administrador(p_token);
 IF p_id IS NULL OR NOT public.experiencia_documento_valido(p_tipo,p_datos) THEN RAISE EXCEPTION 'Información de visita inválida' USING ERRCODE='23514'; END IF;
 IF p_tipo='visitas' THEN
  INSERT INTO public.informacion_visita(atractivo_id,datos) VALUES(p_id,p_datos)
  ON CONFLICT(atractivo_id) DO UPDATE SET datos=excluded.datos,actualizado_en=statement_timestamp();
 ELSIF p_tipo='servicios' THEN
  INSERT INTO public.servicio_cercano(id,atractivo_id,datos) VALUES(p_id,(p_datos->>'atractivo_id')::uuid,p_datos-'atractivo_id')
  ON CONFLICT(id) DO UPDATE SET atractivo_id=excluded.atractivo_id,datos=excluded.datos,actualizado_en=statement_timestamp();
 ELSIF p_tipo='eventos' THEN
  INSERT INTO public.evento_turistico(id,atractivo_id,datos) VALUES(p_id,(p_datos->>'atractivo_id')::uuid,p_datos-'atractivo_id')
  ON CONFLICT(id) DO UPDATE SET atractivo_id=excluded.atractivo_id,datos=excluded.datos,actualizado_en=statement_timestamp();
 ELSE RAISE EXCEPTION 'Tipo inválido' USING ERRCODE='22023'; END IF;
 RETURN p_id;
END; $$;
CREATE OR REPLACE FUNCTION public.admin_eliminar_experiencia(p_token text,p_tipo text,p_id uuid)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
 PERFORM public.exigir_administrador(p_token);
 IF p_tipo='servicios' THEN DELETE FROM public.servicio_cercano WHERE id=p_id;
 ELSIF p_tipo='eventos' THEN DELETE FROM public.evento_turistico WHERE id=p_id;
 ELSE RAISE EXCEPTION 'Tipo inválido' USING ERRCODE='22023'; END IF;
 IF NOT FOUND THEN RAISE EXCEPTION 'Registro inexistente' USING ERRCODE='P0002'; END IF;
 RETURN true;
END; $$;
CREATE OR REPLACE FUNCTION public.leer_experiencias(p_token text DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE v_admin boolean:=p_token IS NOT NULL;
BEGIN
 IF v_admin THEN PERFORM public.exigir_administrador(p_token); END IF;
 RETURN jsonb_build_object(
 'ubicaciones',coalesce((SELECT jsonb_agg(jsonb_build_object('parada_id',p.id,'precision',p.ubicacion_precision,'referencia',p.ubicacion_referencia,'fuente',p.ubicacion_fuente)) FROM public.ruta_parada p JOIN public.ruta r ON r.id=p.ruta_id WHERE v_admin OR r.estado='publicado'),'[]'::jsonb),
 'visitas',coalesce((SELECT jsonb_agg(v.datos||jsonb_build_object('atractivo_id',v.atractivo_id,'actualizado_en',v.actualizado_en) ORDER BY v.atractivo_id) FROM public.informacion_visita v JOIN public.atractivo a ON a.id=v.atractivo_id WHERE v_admin OR a.estado='publicado'),'[]'::jsonb),
 'servicios',coalesce((SELECT jsonb_agg(s.datos||jsonb_build_object('id',s.id,'atractivo_id',s.atractivo_id) ORDER BY s.id) FROM public.servicio_cercano s LEFT JOIN public.atractivo a ON a.id=s.atractivo_id WHERE v_admin OR ((s.datos->>'activo')::boolean AND (s.atractivo_id IS NULL OR a.estado='publicado'))),'[]'::jsonb),
 'eventos',coalesce((SELECT jsonb_agg(e.datos||jsonb_build_object('id',e.id,'atractivo_id',e.atractivo_id) ORDER BY e.datos->>'desde',e.id) FROM public.evento_turistico e LEFT JOIN public.atractivo a ON a.id=e.atractivo_id WHERE v_admin OR (e.datos->>'estado'='publicado' AND (e.atractivo_id IS NULL OR a.estado='publicado'))),'[]'::jsonb));
END; $$;
GRANT CREATE ON SCHEMA public TO casablanca_admin_owner;
ALTER FUNCTION public.admin_guardar_experiencia(text,text,uuid,jsonb) OWNER TO casablanca_admin_owner;
ALTER FUNCTION public.admin_eliminar_experiencia(text,text,uuid) OWNER TO casablanca_admin_owner;
ALTER FUNCTION public.leer_experiencias(text) OWNER TO casablanca_admin_owner;
REVOKE CREATE ON SCHEMA public FROM casablanca_admin_owner;
REVOKE ALL ON FUNCTION public.admin_guardar_experiencia(text,text,uuid,jsonb),public.admin_eliminar_experiencia(text,text,uuid),public.leer_experiencias(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_guardar_experiencia(text,text,uuid,jsonb),public.admin_eliminar_experiencia(text,text,uuid),public.leer_experiencias(text) TO casablanca_api;
-- No convierte edades existentes ni las sustituye por 18. La regla se aplica a nuevas escrituras.
ALTER TABLE public.perfil_turista DROP CONSTRAINT IF EXISTS perfil_turista_edad_valida;
ALTER TABLE public.perfil_turista DROP CONSTRAINT IF EXISTS perfil_turista_edad_adulta;
ALTER TABLE public.perfil_turista ADD CONSTRAINT perfil_turista_edad_adulta CHECK(edad_declarada BETWEEN 18 AND 90) NOT VALID;

CREATE OR REPLACE FUNCTION public.registrar_turista(
    p_email text,
    p_password_hash text,
    p_nombre text,
    p_edad integer,
    p_nacionalidad_codigo text,
    p_genero_codigo text,
    p_genero_detalle text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO pg_catalog, pg_temp
AS $function$
DECLARE
    v_usuario_id uuid;
    v_rol_id uuid;
BEGIN
    -- El backend debe generar el hash real.
    -- Verificar el prefijo no demuestra su autenticidad.
    IF p_password_hash IS NULL
       OR char_length(p_password_hash) > 1024
       OR p_password_hash NOT LIKE '$argon2id$%' THEN
        RAISE EXCEPTION 'Se requiere un hash Argon2id'
            USING ERRCODE = '22023';
    END IF;

    -- Valida antes de convertir integer a smallint.
    IF p_edad IS NULL OR p_edad NOT BETWEEN 18 AND 90 THEN
        RAISE EXCEPTION 'La edad debe estar entre 18 y 90'
            USING ERRCODE = '22023';
    END IF;

    -- El cliente no puede elegir el rol.
    SELECT id INTO STRICT v_rol_id
    FROM public.rol
    WHERE codigo = 'turista';

    -- Conserva los valores por defecto:
    -- estado pendiente y correo sin verificar.
    INSERT INTO public.usuario (email, password_hash, nombre)
    VALUES (
        lower(btrim(p_email)),
        p_password_hash,
        btrim(p_nombre)
    )
    RETURNING id INTO v_usuario_id;

    INSERT INTO public.usuario_rol (usuario_id, rol_id)
    VALUES (v_usuario_id, v_rol_id);

    -- CHECK, NOT NULL y claves foráneas siguen aplicándose.
    -- Las fechas se generan con los valores por defecto.
    INSERT INTO public.perfil_turista (
        usuario_id,
        edad_declarada,
        nacionalidad_codigo,
        genero_codigo,
        genero_detalle
    )
    VALUES (
        v_usuario_id,
        p_edad::smallint,
        upper(btrim(p_nacionalidad_codigo)),
        lower(btrim(p_genero_codigo)),
        nullif(btrim(p_genero_detalle), '')
    );

    RETURN v_usuario_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emitir_verificacion_email(p_usuario_id uuid)
RETURNS TABLE (
    correo_destino text,
    token_original text,
    vence_en timestamptz
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
    v_correo text;
    v_estado text;
    v_verificado_en timestamptz;
    v_ahora timestamptz;
    v_ultima_emision timestamptz;
    v_emisiones bigint;
    v_token text;
    v_expira_en timestamptz;
BEGIN
    -- Serializa las solicitudes de una misma cuenta.
    -- La función de confirmación deberá bloquear primero esta misma fila.
    SELECT u.email, u.estado, u.email_verificado_en
    INTO v_correo, v_estado, v_verificado_en
    FROM public.usuario AS u
    WHERE u.id = p_usuario_id
    FOR UPDATE;

    -- Sin emisión para cuentas inexistentes, bloqueadas o verificadas.
    IF NOT FOUND
       OR v_estado <> 'pendiente'
       OR v_verificado_en IS NOT NULL THEN
        RETURN;
    END IF;

    -- Hora real tomada después de obtener el bloqueo.
    v_ahora := clock_timestamp();

    SELECT
        max(v.creado_en),
        count(*) FILTER (
            WHERE v.creado_en > v_ahora - interval '1 hour'
        )
    INTO v_ultima_emision, v_emisiones
    FROM public.verificacion_email AS v
    WHERE v.usuario_id = p_usuario_id;

    -- Si se alcanza un límite, no modifica tokens existentes.
    IF v_ultima_emision > v_ahora - interval '1 minute'
       OR v_emisiones >= 5 THEN
        RETURN;
    END IF;

    -- 32 bytes aleatorios: 256 bits, representados en hexadecimal.
    v_token := encode(public.gen_random_bytes(32), 'hex');
    v_expira_en := v_ahora + interval '24 hours';

    -- Invalida los registros anteriores sin consumir ni revocar.
    UPDATE public.verificacion_email AS v
    SET revocado_en = v_ahora
    WHERE v.usuario_id = p_usuario_id
      AND v.consumido_en IS NULL
      AND v.revocado_en IS NULL;

    -- Solo el hash queda almacenado.
    INSERT INTO public.verificacion_email (
        usuario_id, token_hash, creado_en, expira_en
    )
    VALUES (
        p_usuario_id,
        encode(public.digest(v_token, 'sha256'), 'hex'),
        v_ahora,
        v_expira_en
    );

    RETURN QUERY SELECT v_correo, v_token, v_expira_en;
END;
$$;

CREATE OR REPLACE FUNCTION public.actualizar_mi_perfil(
    p_token text,
    p_edad integer,
    p_nacionalidad_codigo text,
    p_genero_codigo text,
    p_genero_detalle text DEFAULT NULL
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
    v_usuario_id uuid;
BEGIN
    v_usuario_id := public.validar_sesion(p_token);

    -- No modifica datos si la sesión no es válida.
    IF v_usuario_id IS NULL THEN
        RETURN false;
    END IF;

    -- Valida antes de convertir integer a smallint.
    IF p_edad IS NULL OR p_edad NOT BETWEEN 18 AND 90 THEN
        RAISE EXCEPTION 'La edad debe estar entre 18 y 90'
            USING ERRCODE = '22023';
    END IF;

    -- Las restricciones de la tabla siguen aplicándose.
    -- El trigger mantiene las fechas de actualización.
    UPDATE public.perfil_turista
    SET edad_declarada = p_edad::smallint,
        nacionalidad_codigo = upper(btrim(p_nacionalidad_codigo)),
        genero_codigo = lower(btrim(p_genero_codigo)),
        genero_detalle = nullif(btrim(p_genero_detalle), '')
    WHERE usuario_id = v_usuario_id;

    RETURN FOUND;
END;
$$;
COMMIT;
