-- BD EXISTENTE: actualización integral. No borrar ni recrear la base.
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


CREATE OR REPLACE FUNCTION public.admin_cargar_catalogo_inicial(p_token text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER
SET search_path = pg_catalog, pg_temp AS $function$
DECLARE
    v_catalogo jsonb := $catalogo${
  "atractivos": [
    {
      "id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d",
      "local_id": 1,
      "nombre": "Museo Arqueológico y Antropológico de Casablanca",
      "descripcion": "Fundado en 1995, el museo conserva colecciones arqueológicas, paleontológicas e históricas del territorio. Sus piezas y archivo relacionan a las primeras comunidades del valle con la vida rural y la memoria de Casablanca.",
      "nombre_en": "Archaeological and Anthropological Museum of Casablanca",
      "descripcion_en": "Founded in 1995, the museum preserves archaeological, palaeontological and historical collections from the area. Its objects and archive connect the valley's earliest communities with rural life and Casablanca's memory.",
      "imagen": "images/museo.jpg",
      "latitud": -33.3206622,
      "longitud": -71.4112624
    },
    {
      "id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec",
      "local_id": 2,
      "nombre": "Plaza de Armas de Casablanca",
      "descripcion": "La plaza articula el centro de Casablanca, villa fundada en 1753 con un trazado en cuadrícula. A su alrededor se relacionan la parroquia, el edificio municipal y el conjunto cultural; sus senderos y monumentos concentran la memoria cívica local.",
      "nombre_en": "Casablanca Main Square",
      "descripcion_en": "The square anchors central Casablanca, founded in 1753 with a grid street plan. The parish church, town hall and cultural complex stand nearby, while its paths and monuments bring together the town’s civic memory.",
      "imagen": "images/plaza.jpg",
      "latitud": -33.32052365,
      "longitud": -71.41010835
    },
    {
      "id": "dda20210-be8b-5063-8849-37c8960d451e",
      "local_id": 3,
      "nombre": "Parroquia Santa Bárbara",
      "descripcion": "La parroquia fue erigida en 1680, antes de la fundación de Casablanca. El edificio actual corresponde a la reconstrucción posterior al terremoto de 1906. Su historia también conserva el matrimonio de Manuel Montt y Rosario Montt, celebrado en esta parroquia en 1839.",
      "nombre_en": "Santa Bárbara Parish",
      "descripcion_en": "The parish was established in 1680, before Casablanca was founded. The present building was reconstructed after the 1906 earthquake. Its history also records the marriage of Manuel Montt and Rosario Montt, celebrated in this parish in 1839.",
      "imagen": "images/parroquia.jpg",
      "latitud": -33.32043946,
      "longitud": -71.41089435
    },
    {
      "id": "0836ef48-946b-5958-b4bc-76b3fa99d611",
      "local_id": 4,
      "nombre": "Biblioteca Pública Alejandro Galaz Jiménez",
      "descripcion": "La Biblioteca Pública Alejandro Galaz Jiménez integra el conjunto cultural de avenida Portales. Su nombre homenajea al poeta ligado a Casablanca y sus servicios acercan la lectura, el conocimiento y la memoria local a la comunidad.",
      "nombre_en": "Alejandro Galaz Jiménez Public Library",
      "descripcion_en": "The Alejandro Galaz Jiménez Public Library forms part of the Portales Avenue cultural complex. Its name honours the poet associated with Casablanca, while its services bring reading, knowledge and local memory to the community.",
      "imagen": "images/biblioteca.jpg",
      "latitud": -33.32085,
      "longitud": -71.4109738
    },
    {
      "id": "1f682273-6957-5dbf-8f87-adb8c349a333",
      "local_id": 5,
      "nombre": "Centro Cultural de Casablanca",
      "descripcion": "El Centro Cultural abrió en 1993 junto a la Plaza de Armas. El conjunto reúne biblioteca, teatro, talleres y museo, donde la arqueología y la historia local permiten continuar el recorrido por la memoria del valle.",
      "nombre_en": "Casablanca Cultural Centre",
      "descripcion_en": "The Cultural Centre opened beside the main square in 1993. The complex brings together a library, theatre, workshops and museum, where archaeology and local history continue the journey through the valley’s memory.",
      "imagen": "images/centroCultural.jpg",
      "latitud": -33.32072069,
      "longitud": -71.41119225
    },
    {
      "id": "59ef1d81-6c45-5bc5-a20e-0c0be94944d6",
      "local_id": 6,
      "nombre": "Teatro Municipal",
      "descripcion": "El Teatro Municipal forma parte del conjunto cultural de avenida Portales 02. Acoge artes escénicas, conciertos y actividades de formación; su programación relaciona la creación artística con la vida cultural de Casablanca. El acceso depende del calendario de actividades.",
      "nombre_en": "Municipal Theatre",
      "descripcion_en": "The Municipal Theatre belongs to the cultural complex at 02 Portales Avenue. It hosts performing arts, concerts and educational activities, connecting artistic creation with Casablanca’s cultural life. Admission depends on the programme of events.",
      "imagen": "images/teatro.png",
      "latitud": -33.3209783,
      "longitud": -71.4110919
    },
    {
      "id": "720bb04e-faea-592a-b546-bcb7e2744ab0",
      "local_id": 7,
      "nombre": "Viña Casas del Bosque",
      "nombre_en": "Viña Casas del Bosque",
      "descripcion": "Fundada por la familia Cúneo Solari en 1993, Casas del Bosque se encuentra en Las Dichas. Su propuesta reúne vinos de clima frío, recorridos por la bodega y gastronomía vinculada al viñedo. Los jardines y el huerto de manejo orgánico forman parte de sus experiencias de visita.",
      "descripcion_en": "Founded by the Cúneo Solari family in 1993, Casas del Bosque lies in Las Dichas. Its visitor experiences combine cool-climate wines, winery tours and vineyard-based dining. Gardens and an organically managed vegetable plot also form part of the estate's visitor offer.",
      "imagen": "images/vinedos.svg",
      "latitud": -33.3174912,
      "longitud": -71.4349889
    },
    {
      "id": "4f16fd54-af53-5203-8cd9-3b8f1ce64a14",
      "local_id": 8,
      "nombre": "Viña Emiliana",
      "nombre_en": "Viña Emiliana",
      "descripcion": "Emiliana inició su transformación hacia la agricultura orgánica y biodinámica en 1998. En Casablanca, las visitas presentan el suelo, la huerta, las variedades de vid y los animales que participan en el manejo del campo. La experiencia vincula la elaboración del vino con la biodiversidad del viñedo.",
      "descripcion_en": "Emiliana began its transition to organic and biodynamic farming in 1998. Its Casablanca visits introduce soils, the vegetable garden, grape varieties and animals involved in managing the estate. The experience connects winemaking with vineyard biodiversity.",
      "imagen": "images/vinedos.svg",
      "latitud": -33.3588889,
      "longitud": -71.3094444
    },
    {
      "id": "54f66a25-1737-5059-9a57-f78c5b06f567",
      "local_id": 9,
      "nombre": "Viñedos Orgánicos Veramonte",
      "nombre_en": "Viñedos Orgánicos Veramonte",
      "descripcion": "Veramonte desarrolla una propuesta de viticultura orgánica en el Valle de Casablanca. Sus recorridos parten en La Casona e incorporan viñedos, bodega y espacios dedicados al suelo y la biodiversidad. Las experiencias con degustación presentan distintas expresiones de sus vinos y requieren reserva.",
      "descripcion_en": "Veramonte develops an organic winegrowing approach in Casablanca Valley. Tours begin at La Casona and include vineyards, the winery and spaces devoted to soil and biodiversity. Tasting experiences present different expressions of the estate's wines and require a booking.",
      "imagen": "images/vinedos.svg",
      "latitud": -33.370378,
      "longitud": -71.294783
    },
    {
      "id": "daeb36a1-bee3-5d28-b0d1-2f41404272b0",
      "local_id": 10,
      "nombre": "Bodegas RE",
      "nombre_en": "Bodegas RE",
      "descripcion": "El proyecto familiar de Bodegas RE comenzó en 2008 y abrió su bodega de Casablanca en 2012. Su propuesta recupera el uso de tinajas de arcilla y lo combina con conocimientos actuales de elaboración. La visita incluye espacios de producción y una bodega subterránea, según la modalidad reservada.",
      "descripcion_en": "The Bodegas RE family project began in 2008 and opened its Casablanca winery in 2012. It combines clay-vessel traditions with contemporary winemaking knowledge. Depending on the booked experience, visits include production spaces and an underground cellar.",
      "imagen": "images/vinedos.svg",
      "latitud": -33.304088,
      "longitud": -71.397765
    }
  ],
  "rutas": [
    {
      "id": "2a92f1d8-b3af-5b37-9d19-2c9ec57f5088",
      "local_id": 1,
      "nombre": "Museo de Casablanca",
      "descripcion": "La visita al museo reúne arqueología, paleontología y memoria campesina. La ficha del establecimiento incorpora una guía por temas y la información práctica de acceso.",
      "nombre_en": "Casablanca Museum",
      "descripcion_en": "The museum visit brings together archaeology, palaeontology and rural memory. The venue details include a thematic guide and practical visitor information.",
      "imagen": "images/museo.jpg",
      "paradas": [
        {
          "key": "museo",
          "order": 1,
          "name": "Museo Arqueológico y Antropológico de Casablanca",
          "description": "Fundado en 1995, el museo conserva colecciones arqueológicas, paleontológicas e históricas del territorio. Sus piezas y archivo relacionan a las primeras comunidades del valle con la vida rural y la memoria de Casablanca.",
          "id": "6a472313-4f88-5442-8fd2-c2111a5f3197",
          "atractivo_id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d",
          "imagen": "images/museo.jpg",
          "latitud": -33.3206622,
          "longitud": -71.4112624,
          "nombre_en": "Museo Arqueológico y Antropológico de Casablanca",
          "descripcion_en": "Founded in 1995, the museum preserves archaeological, palaeontological and historical collections from the area. Its objects and archive connect the valley's earliest communities with rural life and Casablanca's memory."
        }
      ],
      "duracion_estimada_minutos": 60
    },
    {
      "id": "b6875fb0-5938-5ea5-9644-53c7fe5114dc",
      "local_id": 2,
      "nombre": "Casco Histórico",
      "descripcion": "El circuito enlaza doce hitos del centro de Casablanca: plazas, casas, comercio, vida cívica y patrimonio cultural. Su orden parte en El Control y termina en el conjunto del Centro Cultural y Museo.",
      "nombre_en": "Historic Centre",
      "descripcion_en": "This circuit connects twelve landmarks in central Casablanca: squares, houses, shops, civic life and cultural heritage. It begins at El Control and ends at the Cultural Centre and Museum complex.",
      "imagen": "maps/casco-historico.svg",
      "paradas": [
        {
          "key": "el_control",
          "order": 1,
          "name": "El Control",
          "description": "El obelisco recuerda el camino entre Valparaíso y Casablanca y conserva una inscripción fechada en 1930. Este hito abre el circuito histórico y permite reconocer la importancia del tránsito entre el puerto y el valle.",
          "id": "c8fdc6d6-3131-532b-a94c-f2d47f3d6908",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3170602,
          "longitud": -71.4088361,
          "nombre_en": "El Control",
          "descripcion_en": "The obelisk commemorates the road between Valparaíso and Casablanca and bears an inscription dated 1930. This landmark opens the historic circuit and recalls the importance of travel between the port and the valley.",
          "referencia_geografica": "Monolito del antiguo camino, junto a Constitución y Buin.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/node/11596399847"
        },
        {
          "key": "plaza_bicentenario",
          "order": 2,
          "name": "Plaza Bicentenario",
          "description": "La plaza forma parte del sector histórico de calle Chacabuco. Su entorno recuerda el crecimiento del barrio obrero, cuyos sitios comenzaron a entregarse a familias de Casablanca en 1953.",
          "id": "c55c39c9-498f-54a0-9d60-77dc44987103",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3181471,
          "longitud": -71.4050377,
          "nombre_en": "Plaza Bicentenario",
          "descripcion_en": "The square belongs to the historic Chacabuco Street area. Its surroundings recall the growth of the working-class neighbourhood, where plots began to be allocated to Casablanca families in 1953.",
          "referencia_geografica": "Sector de Chacabuco y Chapito indicado en el folleto.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Cruce de Chacabuco y Chapito; referencia del sector de la plaza, sin acceso preciso confirmado.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.3181471&mlon=-71.4050377#map=18/-33.3181471/-71.4050377"
        },
        {
          "key": "casa_jorge_montt",
          "order": 3,
          "name": "Casa Presidente Jorge Montt",
          "description": "Esta parada recuerda a Jorge Montt Álvarez, nacido en Casablanca y presidente de Chile entre 1891 y 1896. Su trayectoria naval y política vincula la memoria de la comuna con la historia nacional.",
          "id": "03a56ada-b600-5767-8e6c-f623e353cbb7",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3195319,
          "longitud": -71.4065159,
          "nombre_en": "Casa Presidente Jorge Montt",
          "descripcion_en": "This stop recalls Jorge Montt Álvarez, born in Casablanca and president of Chile from 1891 to 1896. His naval and political career links the town’s memory with Chilean national history.",
          "referencia_geografica": "Referencia del folleto en Chacabuco, sector Yungay.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Cruce de Chacabuco con Yungay y Roberto Loyola; referencia del sector indicado en el folleto.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.3195319&mlon=-71.4065159#map=18/-33.3195319/-71.4065159"
        },
        {
          "key": "casa_alejandro_galaz",
          "order": 4,
          "name": "Casa Poeta Alejandro Galaz",
          "description": "La parada evoca a Alejandro Galaz Jiménez (1905–1938), poeta estrechamente ligado a Casablanca. Su obra transforma escenas de la infancia y del paisaje cotidiano en poesía; entre sus títulos se encuentra Romance de infancia.",
          "id": "31986bdd-b821-5eeb-af44-58ed6186c187",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.32145155,
          "longitud": -71.4076343,
          "nombre_en": "Casa Poeta Alejandro Galaz",
          "descripcion_en": "This stop recalls Alejandro Galaz Jiménez (1905–1938), a poet closely associated with Casablanca. His work turns childhood scenes and everyday landscapes into poetry; his writings include Romance de infancia.",
          "referencia_geografica": "Referencia del folleto en Chacabuco, entre Portales y Maipú.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Tramo de Chacabuco entre avenida Diego Portales y Maipú; referencia representativa, sin puerta del inmueble confirmada.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.32145155&mlon=-71.4076343#map=18/-33.32145155/-71.4076343"
        },
        {
          "key": "almacen_don_lalo",
          "order": 5,
          "name": "Almacén Don Lalo",
          "description": "Este comercio de calle Chacabuco aparece en el directorio turístico de Casablanca como Tienda Don Lalo. La parada acerca el circuito a la vida comercial del centro y a sus almacenes tradicionales.",
          "id": "cb6fd8be-d278-5cab-8ef7-3869344e848c",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.321789,
          "longitud": -71.4076913,
          "nombre_en": "Almacén Don Lalo",
          "descripcion_en": "This Chacabuco Street shop appears in Casablanca’s tourism directory as Tienda Don Lalo. The stop connects the circuit with the town centre’s commercial life and traditional neighbourhood shops.",
          "referencia_geografica": "Almacén tradicional en calle Chacabuco.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/node/2630721529"
        },
        {
          "key": "casa_julio_montt",
          "order": 6,
          "name": "Casa Julio Montt Salamanca",
          "description": "Esta parada recuerda a Julio Montt Salamanca (1861–1882), subteniente que participó en el combate de La Concepción durante la Guerra del Pacífico. Su memoria también está presente en la plaza y en el nombre de la Primera Compañía de Bomberos.",
          "id": "55eaf218-cecf-5708-9554-ea49309a951b",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.32173425,
          "longitud": -71.4083533,
          "nombre_en": "Casa Julio Montt Salamanca",
          "descripcion_en": "This stop recalls Julio Montt Salamanca (1861–1882), a second lieutenant who fought at La Concepción during the War of the Pacific. His memory is also present in the square and in the name of the First Fire Company.",
          "referencia_geografica": "Sector de avenida Portales, entre Chacabuco y Membrillar.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Tramo de avenida Diego Portales entre Chacabuco y Membrillar; referencia del sector histórico, sin inmueble preciso confirmado.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.32173425&mlon=-71.4083533#map=18/-33.32173425/-71.4083533"
        },
        {
          "key": "cooperativa_agricola",
          "order": 7,
          "name": "Cooperativa Agrícola",
          "description": "La Cooperativa Agrícola y Lechera de Casablanca fue constituida en 1944 por 22 agricultores. Su presencia en avenida Portales recuerda la actividad productiva del valle y la colaboración entre sus habitantes.",
          "id": "5615524f-c114-57ff-8435-798413a6475a",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.321371,
          "longitud": -71.4097634,
          "nombre_en": "Cooperativa Agrícola",
          "descripcion_en": "The Casablanca Agricultural and Dairy Cooperative was established in 1944 by 22 farmers. Its presence on Portales Avenue recalls the valley’s productive life and cooperation among its residents.",
          "referencia_geografica": "Cooperativa Agrícola y Lechera, avenida Diego Portales.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/node/2626982612"
        },
        {
          "key": "plaza_armas",
          "order": 8,
          "name": "Plaza de Armas",
          "description": "La plaza articula el centro de Casablanca, villa fundada en 1753 con un trazado en cuadrícula. A su alrededor se relacionan la parroquia, el edificio municipal y el conjunto cultural; sus senderos y monumentos concentran la memoria cívica local.",
          "id": "8b027a01-40a8-5418-85d1-700c9a6cc3bb",
          "atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec",
          "imagen": "images/plaza.jpg",
          "latitud": -33.32052365,
          "longitud": -71.41010835,
          "nombre_en": "Plaza de Armas",
          "descripcion_en": "The square anchors central Casablanca, founded in 1753 with a grid street plan. The parish church, town hall and cultural complex stand nearby, while its paths and monuments bring together the town’s civic memory.",
          "referencia_geografica": "Plaza central, entre Constitución, Portales, Maipú y Óscar Bonilla.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/27654834"
        },
        {
          "key": "bomberos",
          "order": 9,
          "name": "1.ª Compañía de Bomberos",
          "description": "La Primera Compañía Julio Montt Salamanca fue fundada el 22 de abril de 1949, tras el incendio del Cine y Teatro Lux de 1947. La parada recuerda el antiguo cuartel de calle Maipú, frente a la Plaza de Armas, y el servicio voluntario de sus integrantes.",
          "id": "68f27757-6989-5f34-97f2-759ed97c18b5",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3202179,
          "longitud": -71.409838,
          "nombre_en": "1.ª Compañía de Bomberos",
          "descripcion_en": "The Julio Montt Salamanca First Fire Company was founded on 22 April 1949, following the 1947 Cine y Teatro Lux fire. This stop recalls its former Maipú Street station, facing the main square, and its members’ voluntary service.",
          "referencia_geografica": "Sitio del antiguo cuartel de calle Maipú, frente a la Plaza de Armas.",
          "precision": "approximate",
          "ubicacion_precision": "referencia",
          "ubicacion_referencia": "Frente de calle Maipú junto a la Plaza de Armas, entre Constitución y Óscar Bonilla; referencia del antiguo cuartel.",
          "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.3202179&mlon=-71.409838#map=18/-33.3202179/-71.409838"
        },
        {
          "key": "municipalidad",
          "order": 10,
          "name": "I. Municipalidad de Casablanca",
          "description": "El edificio municipal de avenida Constitución 111 integra el conjunto cívico que rodea la Plaza de Armas. Reconocido en el inventario de conservación histórica, permite observar la continuidad entre patrimonio arquitectónico y administración local.",
          "id": "f1dcc275-90a2-5957-9732-0adcae88b022",
          "atractivo_id": null,
          "imagen": "maps/casco-historico.svg",
          "latitud": -33.3197300133,
          "longitud": -71.4105246733,
          "nombre_en": "I. Municipalidad de Casablanca",
          "descripcion_en": "The town hall at 111 Constitución Avenue forms part of the civic ensemble around the main square. Listed in the historic conservation inventory, it connects architectural heritage with local government.",
          "referencia_geografica": "Edificio consistorial de avenida Constitución 111.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/282697152"
        },
        {
          "key": "parroquia_santa_barbara",
          "order": 11,
          "name": "Parroquia Santa Bárbara",
          "description": "La parroquia fue erigida en 1680, antes de la fundación de Casablanca. El edificio actual corresponde a la reconstrucción posterior al terremoto de 1906. Su historia también conserva el matrimonio de Manuel Montt y Rosario Montt, celebrado en esta parroquia en 1839.",
          "id": "3f52b10f-1aeb-5c7b-bc9b-cf6cd667a93a",
          "atractivo_id": "dda20210-be8b-5063-8849-37c8960d451e",
          "imagen": "images/parroquia.jpg",
          "latitud": -33.3204394615,
          "longitud": -71.4108943538,
          "nombre_en": "Parroquia Santa Bárbara",
          "descripcion_en": "The parish was established in 1680, before Casablanca was founded. The present building was reconstructed after the 1906 earthquake. Its history also records the marriage of Manuel Montt and Rosario Montt, celebrated in this parish in 1839.",
          "referencia_geografica": "Parroquia Santa Bárbara, junto a la Plaza de Armas.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/132380618"
        },
        {
          "key": "centro_cultural_museo",
          "order": 12,
          "name": "Centro Cultural y Museo",
          "description": "El Centro Cultural abrió en 1993 junto a la Plaza de Armas. El conjunto reúne biblioteca, teatro, talleres y museo, donde la arqueología y la historia local permiten continuar el recorrido por la memoria del valle.",
          "id": "cbef465b-5f47-5115-b70d-34a7d2b4c337",
          "atractivo_id": "1f682273-6957-5dbf-8f87-adb8c349a333",
          "imagen": "images/centroCultural.jpg",
          "latitud": -33.3207206875,
          "longitud": -71.41119225,
          "nombre_en": "Centro Cultural y Museo",
          "descripcion_en": "The Cultural Centre opened beside the main square in 1993. The complex brings together a library, theatre, workshops and museum, where archaeology and local history continue the journey through the valley’s memory.",
          "referencia_geografica": "Centro Cultural y Museo, avenida Diego Portales 02.",
          "precision": "cartographic",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/1233828224"
        }
      ],
      "duracion_estimada_minutos": 120
    },
    {
      "id": "6d4f8a88-a6d3-5567-870c-25359cfc7f6f",
      "local_id": 3,
      "nombre": "Plaza de Armas",
      "descripcion": "El recorrido concentra la visita en la Plaza de Armas y su entorno cívico. El trazado de la villa, sus monumentos y los edificios vecinos permiten conocer la formación del centro de Casablanca.",
      "nombre_en": "Main Square",
      "descripcion_en": "This visit focuses on Plaza de Armas and its civic surroundings. The town plan, monuments and neighbouring buildings introduce the development of central Casablanca.",
      "imagen": "images/plaza.jpg",
      "paradas": [
        {
          "key": "plaza_armas",
          "order": 1,
          "name": "Plaza de Armas de Casablanca",
          "description": "La plaza articula el centro de Casablanca, villa fundada en 1753 con un trazado en cuadrícula. A su alrededor se relacionan la parroquia, el edificio municipal y el conjunto cultural; sus senderos y monumentos concentran la memoria cívica local.",
          "id": "8878943e-7d9e-5ec0-a6ec-1db47979149a",
          "atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec",
          "imagen": "images/plaza.jpg",
          "latitud": -33.32052365,
          "longitud": -71.41010835,
          "nombre_en": "Plaza de Armas de Casablanca",
          "descripcion_en": "The square anchors central Casablanca, founded in 1753 with a grid street plan. The parish church, town hall and cultural complex stand nearby, while its paths and monuments bring together the town’s civic memory.",
          "ubicacion_precision": "cartografica",
          "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.",
          "ubicacion_fuente": "https://www.openstreetmap.org/way/27654834"
        }
      ],
      "duracion_estimada_minutos": 60
    }
  ]
}$catalogo$::jsonb;
    v jsonb; s jsonb; v_insertado uuid;
    v_atractivos integer := 0; v_rutas integer := 0; v_paradas integer := 0;
BEGIN
    PERFORM public.exigir_administrador(p_token);
    -- Serializa únicamente dos cargas simultáneas de esta población.
    PERFORM pg_catalog.pg_advisory_xact_lock(20261029, 1);
    FOR v IN SELECT value FROM pg_catalog.jsonb_array_elements(v_catalogo->'atractivos') LOOP
        INSERT INTO public.atractivo(id, estado, imagen_principal, ubicacion)
        VALUES ((v->>'id')::uuid, 'borrador', v->>'imagen',
            CASE WHEN v->>'latitud' IS NOT NULL THEN public.ST_SetSRID(public.ST_MakePoint(
                (v->>'longitud')::double precision, (v->>'latitud')::double precision),4326) END)
        ON CONFLICT (id) DO NOTHING RETURNING id INTO v_insertado;
        IF v_insertado IS NOT NULL THEN
            v_atractivos := v_atractivos + 1;
            INSERT INTO public.atractivo_traduccion(atractivo_id,idioma_codigo,nombre,descripcion)
            VALUES (v_insertado,'es',v->>'nombre',v->>'descripcion'),
                   (v_insertado,'en',v->>'nombre_en',v->>'descripcion_en');
        END IF;
    END LOOP;
    FOR v IN SELECT value FROM pg_catalog.jsonb_array_elements(v_catalogo->'rutas') LOOP
        INSERT INTO public.ruta(id,estado,imagen_principal,duracion_estimada_minutos)
        VALUES ((v->>'id')::uuid,'borrador',v->>'imagen',(v->>'duracion_estimada_minutos')::integer)
        ON CONFLICT (id) DO NOTHING RETURNING id INTO v_insertado;
        IF v_insertado IS NOT NULL THEN
            v_rutas := v_rutas + 1;
            INSERT INTO public.ruta_traduccion(ruta_id,idioma_codigo,nombre,descripcion)
            VALUES (v_insertado,'es',v->>'nombre',v->>'descripcion'),
                   (v_insertado,'en',v->>'nombre_en',v->>'descripcion_en');
            -- Una ruta existente conserva sus paradas, incluso si se editaron o eliminaron.
            FOR s IN SELECT value FROM pg_catalog.jsonb_array_elements(v->'paradas') LOOP
                INSERT INTO public.ruta_parada(id,ruta_id,atractivo_id,orden,imagen_principal,ubicacion)
                VALUES ((s->>'id')::uuid,(v->>'id')::uuid,(s->>'atractivo_id')::uuid,
                    (s->>'order')::integer,s->>'imagen',
                    CASE WHEN s->>'latitud' IS NOT NULL THEN public.ST_SetSRID(public.ST_MakePoint(
                        (s->>'longitud')::double precision,(s->>'latitud')::double precision),4326) END);
                INSERT INTO public.ruta_parada_traduccion(parada_id,idioma_codigo,nombre,descripcion)
                VALUES ((s->>'id')::uuid,'es',s->>'name',s->>'description'),
                       ((s->>'id')::uuid,'en',s->>'nombre_en',s->>'descripcion_en');
                v_paradas := v_paradas + 1;
            END LOOP;
        END IF;
    END LOOP;
    RETURN pg_catalog.jsonb_build_object('atractivos_creados',v_atractivos,
        'rutas_creadas',v_rutas,'paradas_creadas',v_paradas);
END;
$function$;
GRANT INSERT (id,estado,imagen_principal,ubicacion) ON public.atractivo TO casablanca_admin_owner;
GRANT INSERT (id,estado,imagen_principal,duracion_estimada_minutos) ON public.ruta TO casablanca_admin_owner;
GRANT INSERT (id,ruta_id,atractivo_id,orden,imagen_principal,ubicacion) ON public.ruta_parada TO casablanca_admin_owner;
REVOKE ALL ON FUNCTION public.admin_cargar_catalogo_inicial(text) FROM PUBLIC;
GRANT CREATE ON SCHEMA public TO casablanca_admin_owner;
ALTER FUNCTION public.admin_cargar_catalogo_inicial(text) OWNER TO casablanca_admin_owner;
REVOKE CREATE ON SCHEMA public FROM casablanca_admin_owner;
GRANT EXECUTE ON FUNCTION public.admin_cargar_catalogo_inicial(text) TO casablanca_api;


SET LOCAL lock_timeout='10s';
CREATE TABLE IF NOT EXISTS public.actualizacion_aplicada(codigo text PRIMARY KEY,aplicada_en timestamptz NOT NULL DEFAULT statement_timestamp(),detalle jsonb NOT NULL);
REVOKE ALL ON public.actualizacion_aplicada FROM PUBLIC,casablanca_api;
DO $actualizacion$
#variable_conflict use_variable
DECLARE nuevo jsonb := $nuevo${"atractivos": [{"id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d", "local_id": 1, "nombre": "Museo Arqueológico y Antropológico de Casablanca", "descripcion": "Fundado en 1995, el museo conserva colecciones arqueológicas, paleontológicas e históricas del territorio. Sus piezas y archivo relacionan a las primeras comunidades del valle con la vida rural y la memoria de Casablanca.", "nombre_en": "Archaeological and Anthropological Museum of Casablanca", "descripcion_en": "Founded in 1995, the museum preserves archaeological, palaeontological and historical collections from the area. Its objects and archive connect the valley's earliest communities with rural life and Casablanca's memory.", "imagen": "images/museo.jpg", "latitud": -33.3206622, "longitud": -71.4112624}, {"id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec", "local_id": 2, "nombre": "Plaza de Armas de Casablanca", "descripcion": "La plaza articula el centro de Casablanca, villa fundada en 1753 con un trazado en cuadrícula. A su alrededor se relacionan la parroquia, el edificio municipal y el conjunto cultural; sus senderos y monumentos concentran la memoria cívica local.", "nombre_en": "Casablanca Main Square", "descripcion_en": "The square anchors central Casablanca, founded in 1753 with a grid street plan. The parish church, town hall and cultural complex stand nearby, while its paths and monuments bring together the town’s civic memory.", "imagen": "images/plaza.jpg", "latitud": -33.32052365, "longitud": -71.41010835}, {"id": "dda20210-be8b-5063-8849-37c8960d451e", "local_id": 3, "nombre": "Parroquia Santa Bárbara", "descripcion": "La parroquia fue erigida en 1680, antes de la fundación de Casablanca. El edificio actual corresponde a la reconstrucción posterior al terremoto de 1906. Su historia también conserva el matrimonio de Manuel Montt y Rosario Montt, celebrado en esta parroquia en 1839.", "nombre_en": "Santa Bárbara Parish", "descripcion_en": "The parish was established in 1680, before Casablanca was founded. The present building was reconstructed after the 1906 earthquake. Its history also records the marriage of Manuel Montt and Rosario Montt, celebrated in this parish in 1839.", "imagen": "images/parroquia.jpg", "latitud": -33.32043946, "longitud": -71.41089435}, {"id": "0836ef48-946b-5958-b4bc-76b3fa99d611", "local_id": 4, "nombre": "Biblioteca Pública Alejandro Galaz Jiménez", "descripcion": "La Biblioteca Pública Alejandro Galaz Jiménez integra el conjunto cultural de avenida Portales. Su nombre homenajea al poeta ligado a Casablanca y sus servicios acercan la lectura, el conocimiento y la memoria local a la comunidad.", "nombre_en": "Alejandro Galaz Jiménez Public Library", "descripcion_en": "The Alejandro Galaz Jiménez Public Library forms part of the Portales Avenue cultural complex. Its name honours the poet associated with Casablanca, while its services bring reading, knowledge and local memory to the community.", "imagen": "images/biblioteca.jpg", "latitud": -33.32085, "longitud": -71.4109738}, {"id": "1f682273-6957-5dbf-8f87-adb8c349a333", "local_id": 5, "nombre": "Centro Cultural de Casablanca", "descripcion": "El Centro Cultural abrió en 1993 junto a la Plaza de Armas. El conjunto reúne biblioteca, teatro, talleres y museo, donde la arqueología y la historia local permiten continuar el recorrido por la memoria del valle.", "nombre_en": "Casablanca Cultural Centre", "descripcion_en": "The Cultural Centre opened beside the main square in 1993. The complex brings together a library, theatre, workshops and museum, where archaeology and local history continue the journey through the valley’s memory.", "imagen": "images/centroCultural.jpg", "latitud": -33.32072069, "longitud": -71.41119225}, {"id": "59ef1d81-6c45-5bc5-a20e-0c0be94944d6", "local_id": 6, "nombre": "Teatro Municipal", "descripcion": "El Teatro Municipal forma parte del conjunto cultural de avenida Portales 02. Acoge artes escénicas, conciertos y actividades de formación; su programación relaciona la creación artística con la vida cultural de Casablanca. El acceso depende del calendario de actividades.", "nombre_en": "Municipal Theatre", "descripcion_en": "The Municipal Theatre belongs to the cultural complex at 02 Portales Avenue. It hosts performing arts, concerts and educational activities, connecting artistic creation with Casablanca’s cultural life. Admission depends on the programme of events.", "imagen": "images/teatro.png", "latitud": -33.3209783, "longitud": -71.4110919}, {"id": "720bb04e-faea-592a-b546-bcb7e2744ab0", "local_id": 7, "nombre": "Viña Casas del Bosque", "nombre_en": "Viña Casas del Bosque", "descripcion": "Fundada por la familia Cúneo Solari en 1993, Casas del Bosque se encuentra en Las Dichas. Su propuesta reúne vinos de clima frío, recorridos por la bodega y gastronomía vinculada al viñedo. Los jardines y el huerto de manejo orgánico forman parte de sus experiencias de visita.", "descripcion_en": "Founded by the Cúneo Solari family in 1993, Casas del Bosque lies in Las Dichas. Its visitor experiences combine cool-climate wines, winery tours and vineyard-based dining. Gardens and an organically managed vegetable plot also form part of the estate's visitor offer.", "imagen": "images/vinedos.svg", "latitud": -33.3174912, "longitud": -71.4349889}, {"id": "4f16fd54-af53-5203-8cd9-3b8f1ce64a14", "local_id": 8, "nombre": "Viña Emiliana", "nombre_en": "Viña Emiliana", "descripcion": "Emiliana inició su transformación hacia la agricultura orgánica y biodinámica en 1998. En Casablanca, las visitas presentan el suelo, la huerta, las variedades de vid y los animales que participan en el manejo del campo. La experiencia vincula la elaboración del vino con la biodiversidad del viñedo.", "descripcion_en": "Emiliana began its transition to organic and biodynamic farming in 1998. Its Casablanca visits introduce soils, the vegetable garden, grape varieties and animals involved in managing the estate. The experience connects winemaking with vineyard biodiversity.", "imagen": "images/vinedos.svg", "latitud": -33.3588889, "longitud": -71.3094444}, {"id": "54f66a25-1737-5059-9a57-f78c5b06f567", "local_id": 9, "nombre": "Viñedos Orgánicos Veramonte", "nombre_en": "Viñedos Orgánicos Veramonte", "descripcion": "Veramonte desarrolla una propuesta de viticultura orgánica en el Valle de Casablanca. Sus recorridos parten en La Casona e incorporan viñedos, bodega y espacios dedicados al suelo y la biodiversidad. Las experiencias con degustación presentan distintas expresiones de sus vinos y requieren reserva.", "descripcion_en": "Veramonte develops an organic winegrowing approach in Casablanca Valley. Tours begin at La Casona and include vineyards, the winery and spaces devoted to soil and biodiversity. Tasting experiences present different expressions of the estate's wines and require a booking.", "imagen": "images/vinedos.svg", "latitud": -33.370378, "longitud": -71.294783}, {"id": "daeb36a1-bee3-5d28-b0d1-2f41404272b0", "local_id": 10, "nombre": "Bodegas RE", "nombre_en": "Bodegas RE", "descripcion": "El proyecto familiar de Bodegas RE comenzó en 2008 y abrió su bodega de Casablanca en 2012. Su propuesta recupera el uso de tinajas de arcilla y lo combina con conocimientos actuales de elaboración. La visita incluye espacios de producción y una bodega subterránea, según la modalidad reservada.", "descripcion_en": "The Bodegas RE family project began in 2008 and opened its Casablanca winery in 2012. It combines clay-vessel traditions with contemporary winemaking knowledge. Depending on the booked experience, visits include production spaces and an underground cellar.", "imagen": "images/vinedos.svg", "latitud": -33.304088, "longitud": -71.397765}], "rutas": [{"id": "2a92f1d8-b3af-5b37-9d19-2c9ec57f5088", "local_id": 1, "nombre": "Museo de Casablanca", "descripcion": "La visita al museo reúne arqueología, paleontología y memoria campesina. La ficha del establecimiento incorpora una guía por temas y la información práctica de acceso.", "nombre_en": "Casablanca Museum", "descripcion_en": "The museum visit brings together archaeology, palaeontology and rural memory. The venue details include a thematic guide and practical visitor information.", "imagen": "images/museo.jpg", "paradas": [{"key": "museo", "order": 1, "name": "Museo Arqueológico y Antropológico de Casablanca", "description": "Fundado en 1995, el museo conserva colecciones arqueológicas, paleontológicas e históricas del territorio. Sus piezas y archivo relacionan a las primeras comunidades del valle con la vida rural y la memoria de Casablanca.", "id": "6a472313-4f88-5442-8fd2-c2111a5f3197", "atractivo_id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d", "imagen": "images/museo.jpg", "latitud": -33.3206622, "longitud": -71.4112624, "nombre_en": "Museo Arqueológico y Antropológico de Casablanca", "descripcion_en": "Founded in 1995, the museum preserves archaeological, palaeontological and historical collections from the area. Its objects and archive connect the valley's earliest communities with rural life and Casablanca's memory."}], "duracion_estimada_minutos": 60}, {"id": "b6875fb0-5938-5ea5-9644-53c7fe5114dc", "local_id": 2, "nombre": "Casco Histórico", "descripcion": "El circuito enlaza doce hitos del centro de Casablanca: plazas, casas, comercio, vida cívica y patrimonio cultural. Su orden parte en El Control y termina en el conjunto del Centro Cultural y Museo.", "nombre_en": "Historic Centre", "descripcion_en": "This circuit connects twelve landmarks in central Casablanca: squares, houses, shops, civic life and cultural heritage. It begins at El Control and ends at the Cultural Centre and Museum complex.", "imagen": "maps/casco-historico.svg", "paradas": [{"key": "el_control", "order": 1, "name": "El Control", "description": "El obelisco recuerda el camino entre Valparaíso y Casablanca y conserva una inscripción fechada en 1930. Este hito abre el circuito histórico y permite reconocer la importancia del tránsito entre el puerto y el valle.", "id": "c8fdc6d6-3131-532b-a94c-f2d47f3d6908", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.3170602, "longitud": -71.4088361, "nombre_en": "El Control", "descripcion_en": "The obelisk commemorates the road between Valparaíso and Casablanca and bears an inscription dated 1930. This landmark opens the historic circuit and recalls the importance of travel between the port and the valley.", "referencia_geografica": "Monolito del antiguo camino, junto a Constitución y Buin.", "precision": "cartographic", "ubicacion_precision": "cartografica", "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.", "ubicacion_fuente": "https://www.openstreetmap.org/node/11596399847"}, {"key": "plaza_bicentenario", "order": 2, "name": "Plaza Bicentenario", "description": "La plaza forma parte del sector histórico de calle Chacabuco. Su entorno recuerda el crecimiento del barrio obrero, cuyos sitios comenzaron a entregarse a familias de Casablanca en 1953.", "id": "c55c39c9-498f-54a0-9d60-77dc44987103", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.3181471, "longitud": -71.4050377, "nombre_en": "Plaza Bicentenario", "descripcion_en": "The square belongs to the historic Chacabuco Street area. Its surroundings recall the growth of the working-class neighbourhood, where plots began to be allocated to Casablanca families in 1953.", "referencia_geografica": "Sector de Chacabuco y Chapito indicado en el folleto.", "precision": "approximate", "ubicacion_precision": "referencia", "ubicacion_referencia": "Cruce de Chacabuco y Chapito; referencia del sector de la plaza, sin acceso preciso confirmado.", "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.3181471&mlon=-71.4050377#map=18/-33.3181471/-71.4050377"}, {"key": "casa_jorge_montt", "order": 3, "name": "Casa Presidente Jorge Montt", "description": "Esta parada recuerda a Jorge Montt Álvarez, nacido en Casablanca y presidente de Chile entre 1891 y 1896. Su trayectoria naval y política vincula la memoria de la comuna con la historia nacional.", "id": "03a56ada-b600-5767-8e6c-f623e353cbb7", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.3195319, "longitud": -71.4065159, "nombre_en": "Casa Presidente Jorge Montt", "descripcion_en": "This stop recalls Jorge Montt Álvarez, born in Casablanca and president of Chile from 1891 to 1896. His naval and political career links the town’s memory with Chilean national history.", "referencia_geografica": "Referencia del folleto en Chacabuco, sector Yungay.", "precision": "approximate", "ubicacion_precision": "referencia", "ubicacion_referencia": "Cruce de Chacabuco con Yungay y Roberto Loyola; referencia del sector indicado en el folleto.", "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.3195319&mlon=-71.4065159#map=18/-33.3195319/-71.4065159"}, {"key": "casa_alejandro_galaz", "order": 4, "name": "Casa Poeta Alejandro Galaz", "description": "La parada evoca a Alejandro Galaz Jiménez (1905–1938), poeta estrechamente ligado a Casablanca. Su obra transforma escenas de la infancia y del paisaje cotidiano en poesía; entre sus títulos se encuentra Romance de infancia.", "id": "31986bdd-b821-5eeb-af44-58ed6186c187", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.32145155, "longitud": -71.4076343, "nombre_en": "Casa Poeta Alejandro Galaz", "descripcion_en": "This stop recalls Alejandro Galaz Jiménez (1905–1938), a poet closely associated with Casablanca. His work turns childhood scenes and everyday landscapes into poetry; his writings include Romance de infancia.", "referencia_geografica": "Referencia del folleto en Chacabuco, entre Portales y Maipú.", "precision": "approximate", "ubicacion_precision": "referencia", "ubicacion_referencia": "Tramo de Chacabuco entre avenida Diego Portales y Maipú; referencia representativa, sin puerta del inmueble confirmada.", "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.32145155&mlon=-71.4076343#map=18/-33.32145155/-71.4076343"}, {"key": "almacen_don_lalo", "order": 5, "name": "Almacén Don Lalo", "description": "Este comercio de calle Chacabuco aparece en el directorio turístico de Casablanca como Tienda Don Lalo. La parada acerca el circuito a la vida comercial del centro y a sus almacenes tradicionales.", "id": "cb6fd8be-d278-5cab-8ef7-3869344e848c", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.321789, "longitud": -71.4076913, "nombre_en": "Almacén Don Lalo", "descripcion_en": "This Chacabuco Street shop appears in Casablanca’s tourism directory as Tienda Don Lalo. The stop connects the circuit with the town centre’s commercial life and traditional neighbourhood shops.", "referencia_geografica": "Almacén tradicional en calle Chacabuco.", "precision": "cartographic", "ubicacion_precision": "cartografica", "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.", "ubicacion_fuente": "https://www.openstreetmap.org/node/2630721529"}, {"key": "casa_julio_montt", "order": 6, "name": "Casa Julio Montt Salamanca", "description": "Esta parada recuerda a Julio Montt Salamanca (1861–1882), subteniente que participó en el combate de La Concepción durante la Guerra del Pacífico. Su memoria también está presente en la plaza y en el nombre de la Primera Compañía de Bomberos.", "id": "55eaf218-cecf-5708-9554-ea49309a951b", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.32173425, "longitud": -71.4083533, "nombre_en": "Casa Julio Montt Salamanca", "descripcion_en": "This stop recalls Julio Montt Salamanca (1861–1882), a second lieutenant who fought at La Concepción during the War of the Pacific. His memory is also present in the square and in the name of the First Fire Company.", "referencia_geografica": "Sector de avenida Portales, entre Chacabuco y Membrillar.", "precision": "approximate", "ubicacion_precision": "referencia", "ubicacion_referencia": "Tramo de avenida Diego Portales entre Chacabuco y Membrillar; referencia del sector histórico, sin inmueble preciso confirmado.", "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.32173425&mlon=-71.4083533#map=18/-33.32173425/-71.4083533"}, {"key": "cooperativa_agricola", "order": 7, "name": "Cooperativa Agrícola", "description": "La Cooperativa Agrícola y Lechera de Casablanca fue constituida en 1944 por 22 agricultores. Su presencia en avenida Portales recuerda la actividad productiva del valle y la colaboración entre sus habitantes.", "id": "5615524f-c114-57ff-8435-798413a6475a", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.321371, "longitud": -71.4097634, "nombre_en": "Cooperativa Agrícola", "descripcion_en": "The Casablanca Agricultural and Dairy Cooperative was established in 1944 by 22 farmers. Its presence on Portales Avenue recalls the valley’s productive life and cooperation among its residents.", "referencia_geografica": "Cooperativa Agrícola y Lechera, avenida Diego Portales.", "precision": "cartographic", "ubicacion_precision": "cartografica", "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.", "ubicacion_fuente": "https://www.openstreetmap.org/node/2626982612"}, {"key": "plaza_armas", "order": 8, "name": "Plaza de Armas", "description": "La plaza articula el centro de Casablanca, villa fundada en 1753 con un trazado en cuadrícula. A su alrededor se relacionan la parroquia, el edificio municipal y el conjunto cultural; sus senderos y monumentos concentran la memoria cívica local.", "id": "8b027a01-40a8-5418-85d1-700c9a6cc3bb", "atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec", "imagen": "images/plaza.jpg", "latitud": -33.32052365, "longitud": -71.41010835, "nombre_en": "Plaza de Armas", "descripcion_en": "The square anchors central Casablanca, founded in 1753 with a grid street plan. The parish church, town hall and cultural complex stand nearby, while its paths and monuments bring together the town’s civic memory.", "referencia_geografica": "Plaza central, entre Constitución, Portales, Maipú y Óscar Bonilla.", "precision": "cartographic", "ubicacion_precision": "cartografica", "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.", "ubicacion_fuente": "https://www.openstreetmap.org/way/27654834"}, {"key": "bomberos", "order": 9, "name": "1.ª Compañía de Bomberos", "description": "La Primera Compañía Julio Montt Salamanca fue fundada el 22 de abril de 1949, tras el incendio del Cine y Teatro Lux de 1947. La parada recuerda el antiguo cuartel de calle Maipú, frente a la Plaza de Armas, y el servicio voluntario de sus integrantes.", "id": "68f27757-6989-5f34-97f2-759ed97c18b5", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.3202179, "longitud": -71.409838, "nombre_en": "1.ª Compañía de Bomberos", "descripcion_en": "The Julio Montt Salamanca First Fire Company was founded on 22 April 1949, following the 1947 Cine y Teatro Lux fire. This stop recalls its former Maipú Street station, facing the main square, and its members’ voluntary service.", "referencia_geografica": "Sitio del antiguo cuartel de calle Maipú, frente a la Plaza de Armas.", "precision": "approximate", "ubicacion_precision": "referencia", "ubicacion_referencia": "Frente de calle Maipú junto a la Plaza de Armas, entre Constitución y Óscar Bonilla; referencia del antiguo cuartel.", "ubicacion_fuente": "https://www.openstreetmap.org/?mlat=-33.3202179&mlon=-71.409838#map=18/-33.3202179/-71.409838"}, {"key": "municipalidad", "order": 10, "name": "I. Municipalidad de Casablanca", "description": "El edificio municipal de avenida Constitución 111 integra el conjunto cívico que rodea la Plaza de Armas. Reconocido en el inventario de conservación histórica, permite observar la continuidad entre patrimonio arquitectónico y administración local.", "id": "f1dcc275-90a2-5957-9732-0adcae88b022", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.3197300133, "longitud": -71.4105246733, "nombre_en": "I. Municipalidad de Casablanca", "descripcion_en": "The town hall at 111 Constitución Avenue forms part of the civic ensemble around the main square. Listed in the historic conservation inventory, it connects architectural heritage with local government.", "referencia_geografica": "Edificio consistorial de avenida Constitución 111.", "precision": "cartographic", "ubicacion_precision": "cartografica", "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.", "ubicacion_fuente": "https://www.openstreetmap.org/way/282697152"}, {"key": "parroquia_santa_barbara", "order": 11, "name": "Parroquia Santa Bárbara", "description": "La parroquia fue erigida en 1680, antes de la fundación de Casablanca. El edificio actual corresponde a la reconstrucción posterior al terremoto de 1906. Su historia también conserva el matrimonio de Manuel Montt y Rosario Montt, celebrado en esta parroquia en 1839.", "id": "3f52b10f-1aeb-5c7b-bc9b-cf6cd667a93a", "atractivo_id": "dda20210-be8b-5063-8849-37c8960d451e", "imagen": "images/parroquia.jpg", "latitud": -33.3204394615, "longitud": -71.4108943538, "nombre_en": "Parroquia Santa Bárbara", "descripcion_en": "The parish was established in 1680, before Casablanca was founded. The present building was reconstructed after the 1906 earthquake. Its history also records the marriage of Manuel Montt and Rosario Montt, celebrated in this parish in 1839.", "referencia_geografica": "Parroquia Santa Bárbara, junto a la Plaza de Armas.", "precision": "cartographic", "ubicacion_precision": "cartografica", "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.", "ubicacion_fuente": "https://www.openstreetmap.org/way/132380618"}, {"key": "centro_cultural_museo", "order": 12, "name": "Centro Cultural y Museo", "description": "El Centro Cultural abrió en 1993 junto a la Plaza de Armas. El conjunto reúne biblioteca, teatro, talleres y museo, donde la arqueología y la historia local permiten continuar el recorrido por la memoria del valle.", "id": "cbef465b-5f47-5115-b70d-34a7d2b4c337", "atractivo_id": "1f682273-6957-5dbf-8f87-adb8c349a333", "imagen": "images/centroCultural.jpg", "latitud": -33.3207206875, "longitud": -71.41119225, "nombre_en": "Centro Cultural y Museo", "descripcion_en": "The Cultural Centre opened beside the main square in 1993. The complex brings together a library, theatre, workshops and museum, where archaeology and local history continue the journey through the valley’s memory.", "referencia_geografica": "Centro Cultural y Museo, avenida Diego Portales 02.", "precision": "cartographic", "ubicacion_precision": "cartografica", "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.", "ubicacion_fuente": "https://www.openstreetmap.org/way/1233828224"}], "duracion_estimada_minutos": 120}, {"id": "6d4f8a88-a6d3-5567-870c-25359cfc7f6f", "local_id": 3, "nombre": "Plaza de Armas", "descripcion": "El recorrido concentra la visita en la Plaza de Armas y su entorno cívico. El trazado de la villa, sus monumentos y los edificios vecinos permiten conocer la formación del centro de Casablanca.", "nombre_en": "Main Square", "descripcion_en": "This visit focuses on Plaza de Armas and its civic surroundings. The town plan, monuments and neighbouring buildings introduce the development of central Casablanca.", "imagen": "images/plaza.jpg", "paradas": [{"key": "plaza_armas", "order": 1, "name": "Plaza de Armas de Casablanca", "description": "La plaza articula el centro de Casablanca, villa fundada en 1753 con un trazado en cuadrícula. A su alrededor se relacionan la parroquia, el edificio municipal y el conjunto cultural; sus senderos y monumentos concentran la memoria cívica local.", "id": "8878943e-7d9e-5ec0-a6ec-1db47979149a", "atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec", "imagen": "images/plaza.jpg", "latitud": -33.32052365, "longitud": -71.41010835, "nombre_en": "Plaza de Armas de Casablanca", "descripcion_en": "The square anchors central Casablanca, founded in 1753 with a grid street plan. The parish church, town hall and cultural complex stand nearby, while its paths and monuments bring together the town’s civic memory.", "ubicacion_precision": "cartografica", "ubicacion_referencia": "Referencia cartográfica del lugar; el punto no representa necesariamente la puerta de acceso.", "ubicacion_fuente": "https://www.openstreetmap.org/way/27654834"}], "duracion_estimada_minutos": 60}]}$nuevo$; anterior jsonb := $anterior${"atractivos": [{"id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d", "local_id": 1, "nombre": "Museo Arqueológico y Antropológico de Casablanca", "descripcion": "Espacio cultural municipal que exhibe patrimonio arqueológico y antropológico de la comuna.", "nombre_en": "Archaeological and Anthropological Museum of Casablanca", "descripcion_en": "Municipal cultural space displaying the archaeological and anthropological heritage of the commune.", "imagen": "images/museo.jpg", "latitud": -33.3206622, "longitud": -71.4112624}, {"id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec", "local_id": 2, "nombre": "Plaza de Armas de Casablanca", "descripcion": "Plaza central de la comuna, punto de encuentro histórico junto a la Parroquia Santa Bárbara.", "nombre_en": "Casablanca Main Square", "descripcion_en": "The central square, a historic meeting place next to Santa Bárbara Parish.", "imagen": "images/plaza.jpg", "latitud": -33.32052365, "longitud": -71.41010835}, {"id": "dda20210-be8b-5063-8849-37c8960d451e", "local_id": 3, "nombre": "Parroquia Santa Bárbara", "descripcion": "Iglesia principal de Casablanca, dedicada a Santa Bárbara, patrona de la comuna.", "nombre_en": "Santa Bárbara Parish", "descripcion_en": "The main church of Casablanca, dedicated to Santa Bárbara.", "imagen": "images/parroquia.jpg", "latitud": -33.32043946, "longitud": -71.41089435}, {"id": "0836ef48-946b-5958-b4bc-76b3fa99d611", "local_id": 4, "nombre": "Biblioteca Municipal", "descripcion": "Espacio cultural municipal de acceso público ubicado dentro del complejo del Centro Cultural de Casablanca.", "nombre_en": "Municipal Library", "descripcion_en": "A public municipal library within the Casablanca Cultural Centre.", "imagen": "images/biblioteca.jpg", "latitud": -33.32085, "longitud": -71.4109738}, {"id": "1f682273-6957-5dbf-8f87-adb8c349a333", "local_id": 5, "nombre": "Centro Cultural de Casablanca", "descripcion": "Espacio municipal dedicado a actividades y difusión cultural de la comuna.", "nombre_en": "Casablanca Cultural Centre", "descripcion_en": "A municipal space for cultural activities in the commune.", "imagen": "images/centroCultural.jpg", "latitud": -33.32072069, "longitud": -71.41119225}, {"id": "59ef1d81-6c45-5bc5-a20e-0c0be94944d6", "local_id": 6, "nombre": "Teatro Municipal", "descripcion": "Espacio cultural municipal para presentaciones y eventos.", "nombre_en": "Municipal Theatre", "descripcion_en": "A municipal venue for performances and events.", "imagen": "images/teatro.png", "latitud": null, "longitud": null}], "rutas": [{"id": "2a92f1d8-b3af-5b37-9d19-2c9ec57f5088", "local_id": 1, "nombre": "Museo de Casablanca", "descripcion": "Visita al Museo Arqueológico y Antropológico de Casablanca.", "nombre_en": "Casablanca Museum", "descripcion_en": "A visit to the Archaeological and Anthropological Museum of Casablanca.", "imagen": "images/museo.jpg", "paradas": [{"key": "museo", "order": 1, "name": "Museo Arqueológico y Antropológico de Casablanca", "description": "Espacio cultural municipal que exhibe patrimonio arqueológico y antropológico de la comuna.", "id": "6a472313-4f88-5442-8fd2-c2111a5f3197", "atractivo_id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d", "imagen": "images/museo.jpg", "latitud": -33.3206622, "longitud": -71.4112624, "nombre_en": "Museo Arqueológico y Antropológico de Casablanca", "descripcion_en": "Stop 1 on the Casablanca Museum route."}]}, {"id": "b6875fb0-5938-5ea5-9644-53c7fe5114dc", "local_id": 2, "nombre": "Casco Histórico", "descripcion": "Doce paradas por las plazas, casas y espacios culturales del centro de Casablanca.", "nombre_en": "Historic Centre", "descripcion_en": "Twelve stops through the squares, houses and cultural spaces of central Casablanca.", "imagen": "maps/casco-historico.svg", "paradas": [{"key": "el_control", "order": 1, "name": "El Control", "description": "Punto de inicio del circuito del Casco Histórico.", "id": "c8fdc6d6-3131-532b-a94c-f2d47f3d6908", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.3170602, "longitud": -71.4088361, "nombre_en": "El Control", "descripcion_en": "Stop 1 on the Historic Centre route.", "referencia_geografica": "Monolito del antiguo camino, junto a Constitución y Buin.", "precision": "cartographic"}, {"key": "plaza_bicentenario", "order": 2, "name": "Plaza Bicentenario", "description": "Primera plaza del recorrido, antes de continuar por Chacabuco.", "id": "c55c39c9-498f-54a0-9d60-77dc44987103", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": null, "longitud": null, "nombre_en": "Plaza Bicentenario", "descripcion_en": "Stop 2 on the Historic Centre route.", "referencia_geografica": "Sector de Chacabuco y Chapito indicado en el folleto.", "precision": "approximate"}, {"key": "casa_jorge_montt", "order": 3, "name": "Casa Presidente Jorge Montt", "description": "Una de las casas señaladas en el circuito del Casco Histórico.", "id": "03a56ada-b600-5767-8e6c-f623e353cbb7", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": null, "longitud": null, "nombre_en": "Casa Presidente Jorge Montt", "descripcion_en": "Stop 3 on the Historic Centre route.", "referencia_geografica": "Referencia del folleto en Chacabuco, sector Yungay.", "precision": "approximate"}, {"key": "casa_alejandro_galaz", "order": 4, "name": "Casa Poeta Alejandro Galaz", "description": "Parada del recorrido por las casas del centro de Casablanca.", "id": "31986bdd-b821-5eeb-af44-58ed6186c187", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": null, "longitud": null, "nombre_en": "Casa Poeta Alejandro Galaz", "descripcion_en": "Stop 4 on the Historic Centre route.", "referencia_geografica": "Referencia del folleto en Chacabuco, entre Portales y Maipú.", "precision": "approximate"}, {"key": "almacen_don_lalo", "order": 5, "name": "Almacén Don Lalo", "description": "El almacén forma parte del circuito del Casco Histórico.", "id": "cb6fd8be-d278-5cab-8ef7-3869344e848c", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.321789, "longitud": -71.4076913, "nombre_en": "Almacén Don Lalo", "descripcion_en": "Stop 5 on the Historic Centre route.", "referencia_geografica": "Almacén tradicional en calle Chacabuco.", "precision": "cartographic"}, {"key": "casa_julio_montt", "order": 6, "name": "Casa Julio Montt Salamanca", "description": "Casa señalada entre Almacén Don Lalo y la Cooperativa Agrícola.", "id": "55eaf218-cecf-5708-9554-ea49309a951b", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": null, "longitud": null, "nombre_en": "Casa Julio Montt Salamanca", "descripcion_en": "Stop 6 on the Historic Centre route.", "referencia_geografica": "Sector de avenida Portales, entre Chacabuco y Membrillar.", "precision": "approximate"}, {"key": "cooperativa_agricola", "order": 7, "name": "Cooperativa Agrícola", "description": "Parada previa al paso por la Plaza de Armas.", "id": "5615524f-c114-57ff-8435-798413a6475a", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.321371, "longitud": -71.4097634, "nombre_en": "Cooperativa Agrícola", "descripcion_en": "Stop 7 on the Historic Centre route.", "referencia_geografica": "Cooperativa Agrícola y Lechera, avenida Diego Portales.", "precision": "cartographic"}, {"key": "plaza_armas", "order": 8, "name": "Plaza de Armas", "description": "La plaza central de Casablanca, parte del circuito del Casco Histórico.", "id": "8b027a01-40a8-5418-85d1-700c9a6cc3bb", "atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec", "imagen": "images/plaza.jpg", "latitud": -33.32052365, "longitud": -71.41010835, "nombre_en": "Plaza de Armas", "descripcion_en": "Stop 8 on the Historic Centre route.", "referencia_geografica": "Plaza central, entre Constitución, Portales, Maipú y Óscar Bonilla.", "precision": "cartographic"}, {"key": "bomberos", "order": 9, "name": "1.ª Compañía de Bomberos", "description": "El circuito continúa desde la Plaza de Armas hacia la compañía de bomberos.", "id": "68f27757-6989-5f34-97f2-759ed97c18b5", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": null, "longitud": null, "nombre_en": "1.ª Compañía de Bomberos", "descripcion_en": "Stop 9 on the Historic Centre route.", "referencia_geografica": "Sitio del antiguo cuartel de calle Maipú, frente a la Plaza de Armas.", "precision": "approximate"}, {"key": "municipalidad", "order": 10, "name": "I. Municipalidad de Casablanca", "description": "Edificio señalado en el recorrido por la avenida Constitución.", "id": "f1dcc275-90a2-5957-9732-0adcae88b022", "atractivo_id": null, "imagen": "maps/casco-historico.svg", "latitud": -33.3197300133, "longitud": -71.4105246733, "nombre_en": "I. Municipalidad de Casablanca", "descripcion_en": "Stop 10 on the Historic Centre route.", "referencia_geografica": "Edificio consistorial de avenida Constitución 111.", "precision": "cartographic"}, {"key": "parroquia_santa_barbara", "order": 11, "name": "Parroquia Santa Bárbara", "description": "La parroquia es la penúltima parada del circuito.", "id": "3f52b10f-1aeb-5c7b-bc9b-cf6cd667a93a", "atractivo_id": "dda20210-be8b-5063-8849-37c8960d451e", "imagen": "images/parroquia.jpg", "latitud": -33.3204394615, "longitud": -71.4108943538, "nombre_en": "Parroquia Santa Bárbara", "descripcion_en": "Stop 11 on the Historic Centre route.", "referencia_geografica": "Parroquia Santa Bárbara, junto a la Plaza de Armas.", "precision": "cartographic"}, {"key": "centro_cultural_museo", "order": 12, "name": "Centro Cultural y Museo", "description": "El circuito del Casco Histórico termina en el Centro Cultural y Museo.", "id": "cbef465b-5f47-5115-b70d-34a7d2b4c337", "atractivo_id": "1f682273-6957-5dbf-8f87-adb8c349a333", "imagen": "images/centroCultural.jpg", "latitud": -33.3207206875, "longitud": -71.41119225, "nombre_en": "Centro Cultural y Museo", "descripcion_en": "Stop 12 on the Historic Centre route.", "referencia_geografica": "Centro Cultural y Museo, avenida Diego Portales 02.", "precision": "cartographic"}]}, {"id": "6d4f8a88-a6d3-5567-870c-25359cfc7f6f", "local_id": 3, "nombre": "Plaza de Armas", "descripcion": "Un recorrido por la Plaza de Armas de Casablanca.", "nombre_en": "Main Square", "descripcion_en": "A visit to the main square of Casablanca.", "imagen": "images/plaza.jpg", "paradas": [{"key": "plaza_armas", "order": 1, "name": "Plaza de Armas de Casablanca", "description": "Plaza central de la comuna, punto de encuentro histórico junto a la Parroquia Santa Bárbara.", "id": "8878943e-7d9e-5ec0-a6ec-1db47979149a", "atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec", "imagen": "images/plaza.jpg", "latitud": -33.32052365, "longitud": -71.41010835, "nombre_en": "Plaza de Armas de Casablanca", "descripcion_en": "Stop 1 on the Main Square route."}]}]}$anterior$; extra jsonb := $extra${"visitas": [{"atractivo_id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d", "tema": "museo", "direccion": "Avenida Diego Portales 02, Casablanca", "web_url": "https://www.registromuseoschile.cl/663/w3-article-118500.html", "textos": {"es": {"historia": "", "visita": "Ingreso gratuito, sujeto a apertura del establecimiento.", "horario": "El Registro de Museos informa atención de lunes a viernes, de 08:30 a 14:00 y de 15:00 a 17:30. Los cierres extraordinarios se informan por el establecimiento.", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Free admission, subject to the venue being open.", "horario": "The Museum Register lists Monday-to-Friday opening from 08:30 to 14:00 and 15:00 to 17:30. Exceptional closures are announced by the venue.", "narracion": "", "audio_url": ""}}, "guia": [{"id": "huellas_territorio", "textos": {"es": {"titulo": "Huellas del territorio", "texto": "La colección paleontológica permite observar testimonios de ambientes anteriores al poblamiento humano. Los fósiles amplían la historia del valle más allá de las memorias escritas."}, "en": {"titulo": "Traces of the landscape", "texto": "The palaeontological collection holds evidence of environments predating human settlement. Fossils extend the valley's history beyond written records."}}}, {"id": "primeras_comunidades", "textos": {"es": {"titulo": "Primeras comunidades", "texto": "Las piezas de las tradiciones Bato y Aconcagua, junto con testimonios de presencia inca, permiten conocer prácticas de alimentación, alfarería y vida cotidiana de las primeras comunidades."}, "en": {"titulo": "Early communities", "texto": "Objects from the Bato and Aconcagua traditions, alongside evidence of Inca presence, reveal food practices, pottery and everyday life among early communities."}}}, {"id": "vida_campesina", "textos": {"es": {"titulo": "Vida campesina", "texto": "Los objetos de la colección histórica acercan al trabajo y a las costumbres del mundo rural. La exposición permite reconocer transformaciones entre las actividades del campo y la vida del pueblo."}, "en": {"titulo": "Rural life", "texto": "Objects in the historical collection introduce rural work and customs. The displays reveal changes connecting agricultural life with the development of the town."}}}, {"id": "memoria_archivo", "textos": {"es": {"titulo": "Memoria local", "texto": "El Archivo Patrimonial reúne memoria visual, documentos históricos y registros de décima y verso improvisado. Estos testimonios complementan los objetos del museo y conservan expresiones de la identidad local."}, "en": {"titulo": "Local memory", "texto": "The Heritage Archive brings together visual memory, historical documents and records of improvised verse. These testimonies complement the museum's objects and preserve expressions of local identity."}}}], "fuentes": [{"titulo": "RegistroMuseosChile: MuseoArqueológicoyAntropológicoCasablanca, actualizado22enero2026", "url": "https://www.registromuseoschile.cl/663/w3-article-118500.html"}, {"titulo": "Museo Municipal y Archivo Patrimonial", "url": "https://municipalidadcasablanca.cl/index.php?Itemid=101&catid=12&id=38%3Amuseo&option=com_content&view=article"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}, {"atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec", "tema": "patrimonio", "direccion": "Plaza de Armas, Casablanca", "web_url": "https://www.archivonacional.gob.cl/fundacion-de-casablanca", "textos": {"es": {"historia": "", "visita": "La visita exterior respeta los accesos y la actividad del establecimiento.", "horario": "", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Exterior visits respect the venue’s access conditions and activities.", "horario": "", "narracion": "", "audio_url": ""}}, "guia": [], "fuentes": [{"titulo": "Archivo Nacional: Fundación de Casablanca", "url": "https://www.archivonacional.gob.cl/fundacion-de-casablanca"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}, {"atractivo_id": "dda20210-be8b-5063-8849-37c8960d451e", "tema": "patrimonio", "direccion": "Plaza de Armas, Casablanca", "web_url": "https://biblioredes.gob.cl/bibliotecas/casablanca/contenidos-locales", "textos": {"es": {"historia": "", "visita": "La visita exterior respeta los accesos y la actividad del establecimiento.", "horario": "", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Exterior visits respect the venue’s access conditions and activities.", "horario": "", "narracion": "", "audio_url": ""}}, "guia": [], "fuentes": [{"titulo": "BibliotecaPúblicaCasablanca/BiblioRedes: ParroquiaSantaBárbara", "url": "https://biblioredes.gob.cl/bibliotecas/casablanca/contenidos-locales"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}, {"atractivo_id": "0836ef48-946b-5958-b4bc-76b3fa99d611", "tema": "patrimonio", "direccion": "Avenida Diego Portales 02, Casablanca", "web_url": "https://www.biblioredes.gob.cl/bibliotecas/casablanca/noticias/cuenta-cuentos", "textos": {"es": {"historia": "", "visita": "La visita exterior respeta los accesos y la actividad del establecimiento.", "horario": "", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Exterior visits respect the venue’s access conditions and activities.", "horario": "", "narracion": "", "audio_url": ""}}, "guia": [], "fuentes": [{"titulo": "BiblioRedes: BibliotecaAlejandroGalaz, programa delectura,2009", "url": "https://www.biblioredes.gob.cl/bibliotecas/casablanca/noticias/cuenta-cuentos"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}, {"atractivo_id": "1f682273-6957-5dbf-8f87-adb8c349a333", "tema": "patrimonio", "direccion": "Avenida Diego Portales 02, Casablanca", "web_url": "https://municipalidadcasablanca.cl/index.php?Itemid=101&catid=12&id=37%3Acentro-cultural&option=com_content&view=article", "textos": {"es": {"historia": "", "visita": "La visita exterior respeta los accesos y la actividad del establecimiento.", "horario": "", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Exterior visits respect the venue’s access conditions and activities.", "horario": "", "narracion": "", "audio_url": ""}}, "guia": [], "fuentes": [{"titulo": "Municipalidad deCasablanca: CentroCultural", "url": "https://municipalidadcasablanca.cl/index.php?Itemid=101&catid=12&id=37%3Acentro-cultural&option=com_content&view=article"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}, {"atractivo_id": "59ef1d81-6c45-5bc5-a20e-0c0be94944d6", "tema": "patrimonio", "direccion": "Avenida Diego Portales 02, Casablanca", "web_url": "https://municipalidadcasablanca.cl/index.php?Itemid=101&catid=12&id=36%3Ateatro-municipal&option=com_content&view=article", "textos": {"es": {"historia": "", "visita": "La visita exterior respeta los accesos y la actividad del establecimiento.", "horario": "", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Exterior visits respect the venue’s access conditions and activities.", "horario": "", "narracion": "", "audio_url": ""}}, "guia": [], "fuentes": [{"titulo": "Municipalidad: TeatroMunicipal", "url": "https://municipalidadcasablanca.cl/index.php?Itemid=101&catid=12&id=36%3Ateatro-municipal&option=com_content&view=article"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}, {"atractivo_id": "720bb04e-faea-592a-b546-bcb7e2744ab0", "tema": "enoturismo", "direccion": "Hijuela Nº 2, Ex Fundo Santa Rosa, sector Las Dichas, Casablanca", "web_url": "https://casasdelbosque.cl/es/content/86-enoturismo", "textos": {"es": {"historia": "", "visita": "Los recorridos y restaurantes se reservan directamente con la viña. El acceso a sectores interiores depende de la experiencia contratada y de su disponibilidad.", "horario": "", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Tours and restaurant visits are booked directly with the estate. Access to internal areas depends on the booked experience and availability.", "horario": "", "narracion": "", "audio_url": ""}}, "guia": [], "fuentes": [{"titulo": "Sitio oficial del establecimiento", "url": "https://casasdelbosque.cl/es/blog/2022/nueva-apuesta-de-enoturismo-en-casablanca-ahora-te-toca-a-ti-en-casas-del-bosque"}, {"titulo": "Sitio oficial del establecimiento", "url": "https://casasdelbosque.cl/es/content/86-enoturismo"}, {"titulo": "Sitio oficial del establecimiento", "url": "https://casasdelbosque.cl/es/content/106-contacto"}, {"titulo": "Sitio oficial del establecimiento", "url": "https://casasdelbosque.cl/es/content/41-restaurant"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}, {"atractivo_id": "4f16fd54-af53-5203-8cd9-3b8f1ce64a14", "tema": "enoturismo", "direccion": "Ruta 68, kilómetro 60,7, Casablanca", "web_url": "https://www.emiliana.cl/visitanos/tours-degustaciones/", "textos": {"es": {"historia": "", "visita": "La visita se coordina con la viña. La tienda y los recorridos tienen horarios diferenciados por temporada; la reserva oficial informa la disponibilidad.", "horario": "", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Visits are arranged with the winery. Shop and tour schedules vary by season; current availability is provided by the official booking service.", "horario": "", "narracion": "", "audio_url": ""}}, "guia": [], "fuentes": [{"titulo": "Sitio oficial del establecimiento", "url": "https://www.emiliana.cl/nosotros/historia/"}, {"titulo": "Sitio oficial del establecimiento", "url": "https://www.emiliana.cl/visitanos/tours-degustaciones/"}, {"titulo": "Sitio oficial del establecimiento", "url": "https://www.emiliana.cl/wp6/wp-content/uploads/2015/06/mapa-wineshop-emiliana.pdf"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}, {"atractivo_id": "54f66a25-1737-5059-9a57-f78c5b06f567", "tema": "enoturismo", "direccion": "Ruta 68, kilómetro 66, Valle de Casablanca", "web_url": "https://vinedosveramonte.cl/visitanos/", "textos": {"es": {"historia": "", "visita": "Las condiciones, disponibilidad y modalidades de visita se consultan en la reserva oficial. Los espacios de producción se recorren conforme a las indicaciones del establecimiento.", "horario": "", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Visit conditions, availability and options are listed through the official booking service. Production areas are visited according to the estate's instructions.", "horario": "", "narracion": "", "audio_url": ""}}, "guia": [], "fuentes": [{"titulo": "Sitio oficial del establecimiento", "url": "https://vinedosveramonte.cl/visitanos/"}, {"titulo": "Sitio oficial del establecimiento", "url": "https://veramonte.tourpay.cl/es/tours/"}, {"titulo": "Referencia cartográfica de visita", "url": "https://www.enoturismochile.cl/vinas-abiertas-al-turismo/valle-de-casablanca/veramonte/"}, {"titulo": "Referencia cartográfica de visita", "url": "https://www.openstreetmap.org/way/110483184"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}, {"atractivo_id": "daeb36a1-bee3-5d28-b0d1-2f41404272b0", "tema": "enoturismo", "direccion": "Camino Lo Ovalle, kilómetro 1, Casablanca", "web_url": "https://bodegasre.cl/categoria/enoturismo/", "textos": {"es": {"historia": "", "visita": "La disponibilidad se confirma directamente con la bodega. Las visitas de domingo pueden ofrecer un recorrido distinto del programa de los demás días.", "horario": "", "narracion": "", "audio_url": ""}, "en": {"historia": "", "visita": "Availability is confirmed directly with the winery. Sunday visits may follow a different programme from those offered on other days.", "horario": "", "narracion": "", "audio_url": ""}}, "guia": [], "fuentes": [{"titulo": "Sitio oficial del establecimiento", "url": "https://bodegasre.cl/"}, {"titulo": "Sitio oficial del establecimiento", "url": "https://bodegasre.cl/familia-re/"}, {"titulo": "Sitio oficial del establecimiento", "url": "https://bodegasre.cl/producto/tour-re/"}, {"titulo": "Referencia cartográfica de visita", "url": "https://www.openstreetmap.org/node/4324423389"}], "aviso": {"es": {"texto": ""}, "en": {"texto": ""}}, "cierre_desde": null, "cierre_hasta": null, "tipo_aviso": "informacion"}], "servicios": [{"id": "60f6d87b-6075-5015-ac01-d84198ba5ece", "tipo": "bano", "activo": true, "textos": {"es": {"nombre": "Baño del museo", "descripcion": "El museo declara un baño entre sus servicios al público. Su uso depende de la apertura y de las indicaciones del establecimiento."}, "en": {"nombre": "Museum restroom", "descripcion": "The museum lists a restroom among its visitor facilities. Access depends on opening times and the venue's instructions."}}, "direccion": "Avenida Diego Portales 02, Casablanca", "web_url": "https://www.registromuseoschile.cl/663/w3-article-118500.html", "latitud": -33.320763, "longitud": -71.411184, "fuente": "https://www.registromuseoschile.cl/663/w3-article-118500.html", "atractivo_id": "79e650f2-a038-5ac3-90b4-fe77e5a8fd6d"}, {"id": "cdd852e8-86cd-5d57-bbc3-fb08593237e4", "tipo": "gastronomia", "activo": true, "textos": {"es": {"nombre": "Restaurante Tanino", "descripcion": "El restaurante de Casas del Bosque vincula su cocina con los vinos de la viña y productos de su huerto. La atención se coordina mediante reserva."}, "en": {"nombre": "Tanino Restaurant", "descripcion": "The Casas del Bosque restaurant connects its cuisine with the estate's wines and garden produce. Dining is arranged through a booking."}}, "direccion": "Viña Casas del Bosque, Hijuela Nº2, Ex Fundo Santa Rosa, Casablanca", "web_url": "https://casasdelbosque.cl/es/content/41-restaurant", "latitud": -33.3174912, "longitud": -71.4349889, "fuente": "https://casasdelbosque.cl/es/content/41-restaurant", "atractivo_id": "720bb04e-faea-592a-b546-bcb7e2744ab0"}], "eventos": [{"id": "75c8c4f2-219a-5b24-b9cf-26cd98253709", "estado": "publicado", "textos": {"es": {"nombre": "Feria Navideña de Casablanca 2026", "descripcion": "La convocatoria municipal establece una feria de emprendedores, productores locales y artesanos en la Plaza de Armas, del 11 al 24 de diciembre de 2026."}, "en": {"nombre": "Casablanca Christmas Fair 2026", "descripcion": "The municipal announcement schedules a fair for entrepreneurs, local producers and craftspeople in Plaza de Armas from 11 to 24 December 2026."}}, "desde": "2026-12-11", "hasta": "2026-12-24", "horario": "", "lugar": "Plaza de Armas de Casablanca", "web_url": "https://municipalidadcasablanca.cl/index.php?Itemid=372&id=60%3Aconvocatoria-emprendedores-feria-navidena-2026&option=com_phocadownload&view=category", "latitud": -33.32052365, "longitud": -71.41010835, "fuente": "https://municipalidadcasablanca.cl/index.php?Itemid=372&id=60%3Aconvocatoria-emprendedores-feria-navidena-2026&option=com_phocadownload&view=category", "atractivo_id": "6ecf2149-2edf-51b4-ae35-dca4d813c0ec"}]}$extra$;
 v jsonb; o jsonb; s jsonb; t jsonb; x jsonb; idioma text; nombre text; descripcion text; nombre_old text; descripcion_old text; id uuid; rid uuid; cid uuid; hay boolean; fresca boolean; creada boolean; nuevas integer:=0; textos integer:=0; conservados integer:=0; estados integer:=0; v_nuevos uuid[]:=ARRAY[]::uuid[];
BEGIN
 IF EXISTS(SELECT 1 FROM public.actualizacion_aplicada WHERE codigo='2026_11_30_integral') THEN RAISE NOTICE 'La actualización de contenido ya fue aplicada; se conservan las ediciones posteriores.'; RETURN; END IF;
 SELECT NOT EXISTS(SELECT 1 FROM public.atractivo) AND NOT EXISTS(SELECT 1 FROM public.ruta) INTO fresca;
 FOR v IN SELECT value FROM jsonb_array_elements(nuevo->'atractivos') LOOP
  id:=(v->>'id')::uuid;SELECT value INTO o FROM jsonb_array_elements(anterior->'atractivos') WHERE value->>'id'=v->>'id';
  SELECT EXISTS(SELECT 1 FROM public.atractivo WHERE atractivo.id=id) INTO hay;
  IF NOT hay AND o IS NOT NULL AND NOT fresca THEN CONTINUE; END IF;
  creada:=NOT hay;
  INSERT INTO public.atractivo(id,estado,imagen_principal,ubicacion) VALUES(id,'borrador',v->>'imagen',public.ST_SetSRID(public.ST_MakePoint((v->>'longitud')::float8,(v->>'latitud')::float8),4326)) ON CONFLICT DO NOTHING;
  IF creada THEN nuevas:=nuevas+1;v_nuevos:=array_append(v_nuevos,id); END IF;
  UPDATE public.atractivo SET ubicacion=public.ST_SetSRID(public.ST_MakePoint((v->>'longitud')::float8,(v->>'latitud')::float8),4326) WHERE atractivo.id=id AND ubicacion IS NULL;
  FOREACH idioma IN ARRAY ARRAY['es','en'] LOOP
   nombre:=v->>CASE WHEN idioma='es' THEN 'nombre' ELSE 'nombre_en' END;descripcion:=v->>CASE WHEN idioma='es' THEN 'descripcion' ELSE 'descripcion_en' END;
   nombre_old:=o->>CASE WHEN idioma='es' THEN 'nombre' ELSE 'nombre_en' END;descripcion_old:=o->>CASE WHEN idioma='es' THEN 'descripcion' ELSE 'descripcion_en' END;
   INSERT INTO public.atractivo_traduccion(atractivo_id,idioma_codigo,nombre,descripcion) VALUES(id,idioma,nombre,descripcion) ON CONFLICT DO NOTHING;
   UPDATE public.atractivo_traduccion SET nombre=CASE WHEN atractivo_traduccion.nombre=nombre_old THEN nombre ELSE atractivo_traduccion.nombre END,descripcion=CASE WHEN atractivo_traduccion.descripcion=descripcion_old THEN descripcion ELSE atractivo_traduccion.descripcion END WHERE atractivo_id=id AND idioma_codigo=idioma;
   textos:=textos+1;
  END LOOP;
  IF creada THEN UPDATE public.atractivo SET estado='publicado' WHERE atractivo.id=id;estados:=estados+1; ELSE conservados:=conservados+1; END IF;
 END LOOP;
 FOR v IN SELECT value FROM jsonb_array_elements(nuevo->'rutas') LOOP
  rid:=(v->>'id')::uuid;SELECT value INTO o FROM jsonb_array_elements(anterior->'rutas') WHERE value->>'id'=v->>'id';
  SELECT EXISTS(SELECT 1 FROM public.ruta WHERE ruta.id=rid) INTO hay;
  IF NOT hay AND NOT fresca THEN CONTINUE; END IF;
  creada:=NOT hay;
  INSERT INTO public.ruta(id,estado,imagen_principal,duracion_estimada_minutos) VALUES(rid,'borrador',v->>'imagen',(v->>'duracion_estimada_minutos')::integer) ON CONFLICT DO NOTHING;
  PERFORM 1 FROM public.ruta WHERE ruta.id=rid FOR UPDATE;
  UPDATE public.ruta SET duracion_estimada_minutos=(v->>'duracion_estimada_minutos')::integer WHERE ruta.id=rid AND duracion_estimada_minutos IS NULL;
  FOREACH idioma IN ARRAY ARRAY['es','en'] LOOP
   nombre:=v->>CASE WHEN idioma='es' THEN 'nombre' ELSE 'nombre_en' END;descripcion:=v->>CASE WHEN idioma='es' THEN 'descripcion' ELSE 'descripcion_en' END;
   nombre_old:=o->>CASE WHEN idioma='es' THEN 'nombre' ELSE 'nombre_en' END;descripcion_old:=o->>CASE WHEN idioma='es' THEN 'descripcion' ELSE 'descripcion_en' END;
   INSERT INTO public.ruta_traduccion(ruta_id,idioma_codigo,nombre,descripcion) VALUES(rid,idioma,nombre,descripcion) ON CONFLICT DO NOTHING;
   UPDATE public.ruta_traduccion SET nombre=CASE WHEN ruta_traduccion.nombre=nombre_old THEN nombre ELSE ruta_traduccion.nombre END,descripcion=CASE WHEN ruta_traduccion.descripcion=descripcion_old THEN descripcion ELSE ruta_traduccion.descripcion END WHERE ruta_id=rid AND idioma_codigo=idioma;
  END LOOP;
  FOR s IN SELECT value FROM jsonb_array_elements(v->'paradas') LOOP
   id:=(s->>'id')::uuid;SELECT value INTO t FROM jsonb_array_elements(o->'paradas') WHERE value->>'id'=s->>'id';
   SELECT EXISTS(SELECT 1 FROM public.ruta_parada WHERE ruta_parada.id=id AND ruta_id=rid) INTO hay;
   IF NOT hay AND NOT creada THEN CONTINUE; END IF;
   INSERT INTO public.ruta_parada(id,ruta_id,orden,atractivo_id,imagen_principal,ubicacion) VALUES(id,rid,(s->>'order')::integer,(s->>'atractivo_id')::uuid,s->>'imagen',CASE WHEN s->>'latitud' IS NOT NULL THEN public.ST_SetSRID(public.ST_MakePoint((s->>'longitud')::float8,(s->>'latitud')::float8),4326) END) ON CONFLICT ON CONSTRAINT ruta_parada_pk DO NOTHING;
   UPDATE public.ruta_parada SET ubicacion=public.ST_SetSRID(public.ST_MakePoint((s->>'longitud')::float8,(s->>'latitud')::float8),4326),ubicacion_precision=coalesce(s->>'ubicacion_precision','cartografica'),ubicacion_referencia=coalesce(s->>'ubicacion_referencia',''),ubicacion_fuente=coalesce(s->>'ubicacion_fuente','') WHERE ruta_parada.id=id AND ubicacion IS NULL AND s->>'latitud' IS NOT NULL;
   UPDATE public.ruta_parada SET ubicacion_precision=coalesce(s->>'ubicacion_precision','cartografica'),ubicacion_referencia=coalesce(s->>'ubicacion_referencia',''),ubicacion_fuente=coalesce(s->>'ubicacion_fuente','') WHERE ruta_parada.id=id AND ubicacion_referencia='' AND s->>'latitud' IS NOT NULL AND public.ST_X(ubicacion)=(s->>'longitud')::float8 AND public.ST_Y(ubicacion)=(s->>'latitud')::float8;
   FOREACH idioma IN ARRAY ARRAY['es','en'] LOOP
    nombre:=s->>CASE WHEN idioma='es' THEN 'name' ELSE 'nombre_en' END;descripcion:=s->>CASE WHEN idioma='es' THEN 'description' ELSE 'descripcion_en' END;
    nombre_old:=t->>CASE WHEN idioma='es' THEN 'name' ELSE 'nombre_en' END;descripcion_old:=t->>CASE WHEN idioma='es' THEN 'description' ELSE 'descripcion_en' END;
    INSERT INTO public.ruta_parada_traduccion(parada_id,idioma_codigo,nombre,descripcion) VALUES(id,idioma,nombre,descripcion) ON CONFLICT DO NOTHING;
    UPDATE public.ruta_parada_traduccion SET nombre=CASE WHEN ruta_parada_traduccion.nombre=nombre_old THEN nombre ELSE ruta_parada_traduccion.nombre END,descripcion=CASE WHEN ruta_parada_traduccion.descripcion=descripcion_old THEN descripcion ELSE ruta_parada_traduccion.descripcion END WHERE parada_id=id AND idioma_codigo=idioma;
   END LOOP;
  END LOOP;
  IF creada THEN UPDATE public.ruta SET estado='publicado' WHERE ruta.id=rid; END IF;
 END LOOP;
 -- Las categorías existentes se reutilizan por código; no se sustituyen nombres o iconos editados.
 FOR x IN SELECT value FROM jsonb_array_elements('[{"codigo":"patrimonio","es":"Patrimonio","en":"Heritage","icono":"landmark"},{"codigo":"cultura","es":"Cultura","en":"Culture","icono":"book"},{"codigo":"enoturismo","es":"Enoturismo","en":"Wine tourism","icono":"wine"},{"codigo":"naturaleza","es":"Naturaleza","en":"Nature","icono":"tree"},{"codigo":"gastronomia","es":"Gastronomía","en":"Gastronomy","icono":"utensils"}]'::jsonb) LOOP
  INSERT INTO public.categoria_atractivo(codigo,icono_codigo,activo) VALUES(x->>'codigo',x->>'icono',false) ON CONFLICT(codigo) DO NOTHING;
  SELECT categoria_atractivo.id INTO cid FROM public.categoria_atractivo WHERE codigo=x->>'codigo';
  INSERT INTO public.categoria_atractivo_traduccion(categoria_id,idioma_codigo,nombre) VALUES(cid,'es',x->>'es'),(cid,'en',x->>'en') ON CONFLICT DO NOTHING;
  -- La activación previa de una categoría personal no se altera.
  IF NOT EXISTS(SELECT 1 FROM public.atractivo_categoria WHERE categoria_id=cid) THEN UPDATE public.categoria_atractivo SET activo=true WHERE categoria_atractivo.id=cid; END IF;
  FOR v IN SELECT value FROM jsonb_array_elements(nuevo->'atractivos') LOOP
   IF (x->>'codigo'='enoturismo' AND (v->>'local_id')::integer>=7) OR (x->>'codigo'='cultura' AND (v->>'local_id')::integer IN (1,4,5,6)) OR (x->>'codigo'='patrimonio' AND (v->>'local_id')::integer IN (2,3)) OR (x->>'codigo'='naturaleza' AND (v->>'local_id')::integer IN (8,9)) OR (x->>'codigo'='gastronomia' AND (v->>'local_id')::integer=7) THEN
    IF EXISTS(SELECT 1 FROM public.atractivo WHERE atractivo.id=(v->>'id')::uuid) AND ((v->>'id')::uuid=ANY(v_nuevos) OR NOT EXISTS(SELECT 1 FROM public.atractivo_categoria WHERE atractivo_id=(v->>'id')::uuid)) THEN INSERT INTO public.atractivo_categoria(atractivo_id,categoria_id) VALUES((v->>'id')::uuid,cid) ON CONFLICT DO NOTHING; END IF;
   END IF;
  END LOOP;
 END LOOP;
 FOR v IN SELECT value FROM jsonb_array_elements(extra->'visitas') LOOP
  IF EXISTS(SELECT 1 FROM public.atractivo WHERE atractivo.id=(v->>'atractivo_id')::uuid) THEN INSERT INTO public.informacion_visita(atractivo_id,datos) VALUES((v->>'atractivo_id')::uuid,v-'atractivo_id') ON CONFLICT DO NOTHING; END IF;
 END LOOP;
 FOR v IN SELECT value FROM jsonb_array_elements(extra->'servicios') LOOP
  IF v->>'atractivo_id' IS NULL OR EXISTS(SELECT 1 FROM public.atractivo WHERE atractivo.id=(v->>'atractivo_id')::uuid) THEN
  INSERT INTO public.servicio_cercano(id,atractivo_id,datos) VALUES((v->>'id')::uuid,(v->>'atractivo_id')::uuid,v-'id'-'atractivo_id') ON CONFLICT DO NOTHING;
  END IF;
 END LOOP;
 FOR v IN SELECT value FROM jsonb_array_elements(extra->'eventos') LOOP
  IF v->>'atractivo_id' IS NULL OR EXISTS(SELECT 1 FROM public.atractivo WHERE atractivo.id=(v->>'atractivo_id')::uuid) THEN
  INSERT INTO public.evento_turistico(id,atractivo_id,datos) VALUES((v->>'id')::uuid,(v->>'atractivo_id')::uuid,v-'id'-'atractivo_id') ON CONFLICT DO NOTHING;
  END IF;
 END LOOP;
 UPDATE public.atractivo_traduccion tr SET imagen_texto_alternativo=CASE WHEN idioma_codigo='es' THEN 'Ilustración de viñedos' ELSE 'Illustration of vineyards' END FROM public.atractivo a WHERE a.id=tr.atractivo_id AND a.imagen_principal='images/vinedos.svg' AND tr.imagen_texto_alternativo IS NULL;
 UPDATE public.ruta_parada_traduccion tr SET imagen_texto_alternativo=CASE WHEN idioma_codigo='es' THEN 'Mapa ilustrado del Casco Histórico' ELSE 'Illustrated map of the Historic Centre' END FROM public.ruta_parada p WHERE p.id=tr.parada_id AND p.imagen_principal='maps/casco-historico.svg' AND tr.imagen_texto_alternativo IS NULL;
 INSERT INTO public.actualizacion_aplicada(codigo,detalle) VALUES('2026_11_30_integral',jsonb_build_object('atractivos_nuevos',nuevas,'fichas_previas_conservadas',conservados,'fechas_fuentes','2026-11-30'));
 RAISE NOTICE 'Contenido actualizado; % fichas nuevas. Se conservaron identidades, estados previos y textos administrativos distintos del catálogo original.',nuevas;
END;
$actualizacion$;

COMMIT;
