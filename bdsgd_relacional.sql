--
-- PostgreSQL database dump
--

\restrict VsHtWdDgqG24CH8ox6inekpo6b5dHq0Hlw2vGdG7kW7G8FdfzCbnuGVp272EJWH

-- Dumped from database version 17.11
-- Dumped by pg_dump version 17.11

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: fn_contrato_misma_unidad_nivel(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_contrato_misma_unidad_nivel() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_nivel bigint;
BEGIN
    IF NEW.activo THEN
        SELECT id_nivel_contribucion INTO v_nivel
        FROM public.hcm_cargos
        WHERE id_cargo = NEW.id_cargo;

        PERFORM pg_advisory_xact_lock(hashtext(NEW.id_persona::text));

        IF EXISTS (
            SELECT 1
            FROM public.hcm_contratos c
            JOIN public.hcm_cargos cg ON cg.id_cargo = c.id_cargo
            WHERE c.id_persona = NEW.id_persona
              AND c.activo
              AND c.id_contrato IS DISTINCT FROM NEW.id_contrato
              AND (c.id_unidad <> NEW.id_unidad
                   OR cg.id_nivel_contribucion <> v_nivel)
        ) THEN
            RAISE EXCEPTION
                'La persona ya tiene un contrato activo en otra unidad o con otro nivel de contribución. Sus contratos activos deben compartir la misma unidad y el mismo nivel.';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.fn_contrato_misma_unidad_nivel() OWNER TO postgres;

--
-- Name: fn_limite_contratos_activos(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_limite_contratos_activos() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_max   constant integer := 2;   -- cambiar aqui si la regla cambia
    v_total integer;
BEGIN
    IF NEW.activo THEN
        -- Evita que dos inserciones simultaneas se salten el limite
        PERFORM pg_advisory_xact_lock(hashtext(NEW.id_persona::text));

        SELECT count(*) INTO v_total
        FROM public.hcm_contratos
        WHERE id_persona = NEW.id_persona
          AND activo
          AND id_contrato IS DISTINCT FROM NEW.id_contrato;

        IF v_total >= v_max THEN
            RAISE EXCEPTION 'La persona ya tiene % contratos activos (maximo permitido: %)',
                v_total, v_max;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.fn_limite_contratos_activos() OWNER TO postgres;

--
-- Name: fn_set_updated_date(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_set_updated_date() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_date := now();
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.fn_set_updated_date() OWNER TO postgres;

--
-- Name: set_updated_date(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.set_updated_date() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_date = NOW();
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.set_updated_date() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: cfg_categorias; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cfg_categorias (
    id_categoria bigint NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.cfg_categorias OWNER TO postgres;

--
-- Name: cfg_categorias_id_categoria_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cfg_categorias_id_categoria_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cfg_categorias_id_categoria_seq OWNER TO postgres;

--
-- Name: cfg_categorias_id_categoria_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cfg_categorias_id_categoria_seq OWNED BY public.cfg_categorias.id_categoria;


--
-- Name: cfg_ciudades; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cfg_ciudades (
    id_ciudad bigint NOT NULL,
    id_departamento bigint NOT NULL,
    nombre character varying(100) NOT NULL,
    codigo character varying(5),
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.cfg_ciudades OWNER TO postgres;

--
-- Name: cfg_ciudades_id_ciudad_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cfg_ciudades_id_ciudad_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cfg_ciudades_id_ciudad_seq OWNER TO postgres;

--
-- Name: cfg_ciudades_id_ciudad_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cfg_ciudades_id_ciudad_seq OWNED BY public.cfg_ciudades.id_ciudad;


--
-- Name: cfg_departamentos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cfg_departamentos (
    id_departamento bigint NOT NULL,
    id_pais bigint NOT NULL,
    nombre character varying(100) NOT NULL,
    codigo character varying(5),
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.cfg_departamentos OWNER TO postgres;

--
-- Name: cfg_departamentos_id_departamento_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cfg_departamentos_id_departamento_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cfg_departamentos_id_departamento_seq OWNER TO postgres;

--
-- Name: cfg_departamentos_id_departamento_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cfg_departamentos_id_departamento_seq OWNED BY public.cfg_departamentos.id_departamento;


--
-- Name: cfg_lista_valores; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cfg_lista_valores (
    id_valor bigint NOT NULL,
    id_categoria bigint NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    orden integer DEFAULT 0,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.cfg_lista_valores OWNER TO postgres;

--
-- Name: cfg_lista_valores_id_valor_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cfg_lista_valores_id_valor_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cfg_lista_valores_id_valor_seq OWNER TO postgres;

--
-- Name: cfg_lista_valores_id_valor_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cfg_lista_valores_id_valor_seq OWNED BY public.cfg_lista_valores.id_valor;


--
-- Name: cfg_paises; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cfg_paises (
    id_pais bigint NOT NULL,
    nombre character varying(100) NOT NULL,
    iso2 character varying(2),
    iso3 character varying(3),
    codigo character varying(3),
    codigo_telefonico character varying(6),
    bandera character varying(10),
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.cfg_paises OWNER TO postgres;

--
-- Name: cfg_paises_id_pais_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cfg_paises_id_pais_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cfg_paises_id_pais_seq OWNER TO postgres;

--
-- Name: cfg_paises_id_pais_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cfg_paises_id_pais_seq OWNED BY public.cfg_paises.id_pais;


--
-- Name: hcm_cargos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hcm_cargos (
    id_cargo bigint NOT NULL,
    codigo character varying(50) NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    id_nivel_contribucion bigint NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.hcm_cargos OWNER TO postgres;

--
-- Name: hcm_cargos_id_cargo_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.hcm_cargos_id_cargo_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.hcm_cargos_id_cargo_seq OWNER TO postgres;

--
-- Name: hcm_cargos_id_cargo_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.hcm_cargos_id_cargo_seq OWNED BY public.hcm_cargos.id_cargo;


--
-- Name: hcm_contratos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hcm_contratos (
    id_contrato bigint NOT NULL,
    id_persona uuid NOT NULL,
    tipo bigint NOT NULL,
    codigo_contrato character varying(50) NOT NULL,
    fecha_ini date NOT NULL,
    fecha_fin date,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL,
    id_unidad bigint NOT NULL,
    id_cargo bigint NOT NULL,
    id_nivel_contribucion bigint,
    CONSTRAINT ck_contrato_fechas CHECK (((fecha_fin IS NULL) OR (fecha_fin >= fecha_ini)))
);


ALTER TABLE public.hcm_contratos OWNER TO postgres;

--
-- Name: hcm_contratos_id_contrato_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.hcm_contratos_id_contrato_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.hcm_contratos_id_contrato_seq OWNER TO postgres;

--
-- Name: hcm_contratos_id_contrato_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.hcm_contratos_id_contrato_seq OWNED BY public.hcm_contratos.id_contrato;


--
-- Name: hcm_correos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hcm_correos (
    id_correo bigint NOT NULL,
    id_persona uuid NOT NULL,
    tipo_correo bigint NOT NULL,
    correo character varying(150) NOT NULL,
    principal boolean DEFAULT false NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_correo_formato CHECK (((correo)::text ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text))
);


ALTER TABLE public.hcm_correos OWNER TO postgres;

--
-- Name: hcm_correos_id_correo_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.hcm_correos_id_correo_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.hcm_correos_id_correo_seq OWNER TO postgres;

--
-- Name: hcm_correos_id_correo_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.hcm_correos_id_correo_seq OWNED BY public.hcm_correos.id_correo;


--
-- Name: hcm_direcciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hcm_direcciones (
    id_direccion bigint NOT NULL,
    id_persona uuid NOT NULL,
    tipo_direccion bigint NOT NULL,
    id_ciudad bigint NOT NULL,
    direccion character varying(200) NOT NULL,
    complemento character varying(100),
    barrio character varying(100),
    codigo_postal character varying(10),
    referencia text,
    principal boolean DEFAULT false NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.hcm_direcciones OWNER TO postgres;

--
-- Name: hcm_direcciones_id_direccion_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.hcm_direcciones_id_direccion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.hcm_direcciones_id_direccion_seq OWNER TO postgres;

--
-- Name: hcm_direcciones_id_direccion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.hcm_direcciones_id_direccion_seq OWNED BY public.hcm_direcciones.id_direccion;


--
-- Name: hcm_identificaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hcm_identificaciones (
    id_identificacion bigint NOT NULL,
    id_persona uuid NOT NULL,
    tipo bigint NOT NULL,
    identificacion character varying(20) NOT NULL,
    f_expedicion date,
    l_expedicion bigint,
    principal boolean DEFAULT false NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.hcm_identificaciones OWNER TO postgres;

--
-- Name: hcm_identificaciones_id_identificacion_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.hcm_identificaciones_id_identificacion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.hcm_identificaciones_id_identificacion_seq OWNER TO postgres;

--
-- Name: hcm_identificaciones_id_identificacion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.hcm_identificaciones_id_identificacion_seq OWNED BY public.hcm_identificaciones.id_identificacion;


--
-- Name: hcm_nivel_contribuciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hcm_nivel_contribuciones (
    id_nivel_contribucion bigint NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.hcm_nivel_contribuciones OWNER TO postgres;

--
-- Name: hcm_nivel_contribuciones_id_nivel_contribucion_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.hcm_nivel_contribuciones_id_nivel_contribucion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.hcm_nivel_contribuciones_id_nivel_contribucion_seq OWNER TO postgres;

--
-- Name: hcm_nivel_contribuciones_id_nivel_contribucion_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.hcm_nivel_contribuciones_id_nivel_contribucion_seq OWNED BY public.hcm_nivel_contribuciones.id_nivel_contribucion;


--
-- Name: hcm_personas; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hcm_personas (
    id_persona uuid DEFAULT gen_random_uuid() NOT NULL,
    nombre character varying(100) NOT NULL,
    p_nombre character varying(25) NOT NULL,
    s_nombre character varying(25),
    p_apellido character varying(25) NOT NULL,
    s_apellido character varying(25),
    f_nacimiento date,
    l_nacimiento bigint,
    genero bigint,
    gs_rh bigint,
    estado_civil bigint,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.hcm_personas OWNER TO postgres;

--
-- Name: hcm_telefonos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hcm_telefonos (
    id_telefono bigint NOT NULL,
    id_persona uuid NOT NULL,
    tipo_telefono bigint NOT NULL,
    id_pais bigint NOT NULL,
    numero character varying(15) NOT NULL,
    extension character varying(10),
    principal boolean DEFAULT false NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_telefono_numero CHECK (((numero)::text ~ '^[0-9]{6,15}$'::text))
);


ALTER TABLE public.hcm_telefonos OWNER TO postgres;

--
-- Name: hcm_telefonos_id_telefono_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.hcm_telefonos_id_telefono_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.hcm_telefonos_id_telefono_seq OWNER TO postgres;

--
-- Name: hcm_telefonos_id_telefono_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.hcm_telefonos_id_telefono_seq OWNED BY public.hcm_telefonos.id_telefono;


--
-- Name: hcm_unidades; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hcm_unidades (
    id_unidad bigint NOT NULL,
    codigo character varying(50) NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    id_supervisor uuid,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.hcm_unidades OWNER TO postgres;

--
-- Name: hcm_unidades_id_unidad_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.hcm_unidades_id_unidad_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.hcm_unidades_id_unidad_seq OWNER TO postgres;

--
-- Name: hcm_unidades_id_unidad_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.hcm_unidades_id_unidad_seq OWNED BY public.hcm_unidades.id_unidad;


--
-- Name: iam_modulos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.iam_modulos (
    id_modulos integer NOT NULL,
    nombre character varying(50) NOT NULL,
    descripcion character varying(100) NOT NULL,
    icono text,
    endpoint character varying(50) NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.iam_modulos OWNER TO postgres;

--
-- Name: iam_modulos_id_modulos_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.iam_modulos_id_modulos_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.iam_modulos_id_modulos_seq OWNER TO postgres;

--
-- Name: iam_modulos_id_modulos_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.iam_modulos_id_modulos_seq OWNED BY public.iam_modulos.id_modulos;


--
-- Name: iam_permisos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.iam_permisos (
    id_permisos integer NOT NULL,
    modulo_id integer NOT NULL,
    accion character varying(100) NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.iam_permisos OWNER TO postgres;

--
-- Name: iam_permisos_id_permisos_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.iam_permisos_id_permisos_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.iam_permisos_id_permisos_seq OWNER TO postgres;

--
-- Name: iam_permisos_id_permisos_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.iam_permisos_id_permisos_seq OWNED BY public.iam_permisos.id_permisos;


--
-- Name: iam_rol_permisos; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.iam_rol_permisos (
    id_rol_permisos integer NOT NULL,
    rol_id integer NOT NULL,
    permiso_id integer NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.iam_rol_permisos OWNER TO postgres;

--
-- Name: iam_rol_permisos_id_rol_permisos_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.iam_rol_permisos_id_rol_permisos_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.iam_rol_permisos_id_rol_permisos_seq OWNER TO postgres;

--
-- Name: iam_rol_permisos_id_rol_permisos_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.iam_rol_permisos_id_rol_permisos_seq OWNED BY public.iam_rol_permisos.id_rol_permisos;


--
-- Name: iam_roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.iam_roles (
    id_rol bigint NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.iam_roles OWNER TO postgres;

--
-- Name: iam_roles_id_rol_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.iam_roles_id_rol_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.iam_roles_id_rol_seq OWNER TO postgres;

--
-- Name: iam_roles_id_rol_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.iam_roles_id_rol_seq OWNED BY public.iam_roles.id_rol;


--
-- Name: iam_usuario_roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.iam_usuario_roles (
    id_usuario_rol bigint NOT NULL,
    id_usuario uuid NOT NULL,
    id_rol bigint NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.iam_usuario_roles OWNER TO postgres;

--
-- Name: iam_usuario_roles_id_usuario_rol_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.iam_usuario_roles_id_usuario_rol_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.iam_usuario_roles_id_usuario_rol_seq OWNER TO postgres;

--
-- Name: iam_usuario_roles_id_usuario_rol_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.iam_usuario_roles_id_usuario_rol_seq OWNED BY public.iam_usuario_roles.id_usuario_rol;


--
-- Name: iam_usuarios; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.iam_usuarios (
    id_usuario uuid DEFAULT gen_random_uuid() NOT NULL,
    usuario character varying(100) NOT NULL,
    clave text NOT NULL,
    nombre character varying(100) NOT NULL,
    correo character varying(100) NOT NULL,
    imagen text DEFAULT 'avatar/avatar.png'::text NOT NULL,
    id_persona uuid,
    token_activation text,
    token_activation_expires_date timestamp without time zone,
    token_reset text,
    token_reset_expires_date timestamp without time zone,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone DEFAULT now() NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.iam_usuarios OWNER TO postgres;

--
-- Name: sgd_ayuda_pregunta_evaluaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sgd_ayuda_pregunta_evaluaciones (
    id_ayuda_pregunta_evaluaciones integer NOT NULL,
    pregunta_evaluaciones_id integer NOT NULL,
    palabras_clave text,
    explicacion text NOT NULL,
    orientacion text NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user bigint NOT NULL,
    created_date timestamp without time zone NOT NULL,
    updated_user bigint NOT NULL,
    updated_date timestamp without time zone NOT NULL
);


ALTER TABLE public.sgd_ayuda_pregunta_evaluaciones OWNER TO postgres;

--
-- Name: sgd_ayuda_pregunta_evaluacion_id_ayuda_pregunta_evaluacione_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sgd_ayuda_pregunta_evaluacion_id_ayuda_pregunta_evaluacione_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sgd_ayuda_pregunta_evaluacion_id_ayuda_pregunta_evaluacione_seq OWNER TO postgres;

--
-- Name: sgd_ayuda_pregunta_evaluacion_id_ayuda_pregunta_evaluacione_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sgd_ayuda_pregunta_evaluacion_id_ayuda_pregunta_evaluacione_seq OWNED BY public.sgd_ayuda_pregunta_evaluaciones.id_ayuda_pregunta_evaluaciones;


--
-- Name: sgd_categoria_evaluaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sgd_categoria_evaluaciones (
    id_categoria_evaluaciones integer NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    imagen text NOT NULL,
    fondo text NOT NULL,
    tipo_informe character varying(100) NOT NULL,
    tipo_evaluacion_id integer NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user bigint NOT NULL,
    created_date timestamp without time zone NOT NULL,
    updated_user bigint NOT NULL,
    updated_date timestamp without time zone NOT NULL
);


ALTER TABLE public.sgd_categoria_evaluaciones OWNER TO postgres;

--
-- Name: sgd_categoria_evaluaciones_id_categoria_evaluaciones_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sgd_categoria_evaluaciones_id_categoria_evaluaciones_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sgd_categoria_evaluaciones_id_categoria_evaluaciones_seq OWNER TO postgres;

--
-- Name: sgd_categoria_evaluaciones_id_categoria_evaluaciones_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sgd_categoria_evaluaciones_id_categoria_evaluaciones_seq OWNED BY public.sgd_categoria_evaluaciones.id_categoria_evaluaciones;


--
-- Name: sgd_categoria_periodo_evaluaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sgd_categoria_periodo_evaluaciones (
    id_categoria_periodo_evaluaciones integer NOT NULL,
    categoria_evaluacion_id integer NOT NULL,
    periodo_evaluacion_id integer NOT NULL,
    fecha_inicio date NOT NULL,
    fecha_fin date NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user bigint NOT NULL,
    created_date timestamp without time zone NOT NULL,
    updated_user bigint NOT NULL,
    updated_date timestamp without time zone NOT NULL,
    CONSTRAINT sgd_categoria_periodo_fechas_check CHECK ((fecha_fin >= fecha_inicio))
);


ALTER TABLE public.sgd_categoria_periodo_evaluaciones OWNER TO postgres;

--
-- Name: sgd_categoria_periodo_evaluac_id_categoria_periodo_evaluaci_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sgd_categoria_periodo_evaluac_id_categoria_periodo_evaluaci_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sgd_categoria_periodo_evaluac_id_categoria_periodo_evaluaci_seq OWNER TO postgres;

--
-- Name: sgd_categoria_periodo_evaluac_id_categoria_periodo_evaluaci_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sgd_categoria_periodo_evaluac_id_categoria_periodo_evaluaci_seq OWNED BY public.sgd_categoria_periodo_evaluaciones.id_categoria_periodo_evaluaciones;


--
-- Name: sgd_dimension_evaluaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sgd_dimension_evaluaciones (
    id_dimension_evaluaciones integer NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    imagen text NOT NULL,
    fondo text NOT NULL,
    categoria_evaluacion_id integer NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user bigint NOT NULL,
    created_date timestamp without time zone NOT NULL,
    updated_user bigint NOT NULL,
    updated_date timestamp without time zone NOT NULL
);


ALTER TABLE public.sgd_dimension_evaluaciones OWNER TO postgres;

--
-- Name: sgd_dimension_evaluaciones_id_dimension_evaluaciones_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sgd_dimension_evaluaciones_id_dimension_evaluaciones_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sgd_dimension_evaluaciones_id_dimension_evaluaciones_seq OWNER TO postgres;

--
-- Name: sgd_dimension_evaluaciones_id_dimension_evaluaciones_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sgd_dimension_evaluaciones_id_dimension_evaluaciones_seq OWNED BY public.sgd_dimension_evaluaciones.id_dimension_evaluaciones;


--
-- Name: sgd_opcion_respuesta; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sgd_opcion_respuesta (
    id_opcion_respuesta integer NOT NULL,
    pregunta_evaluacion_id integer NOT NULL,
    nombre character varying(150) NOT NULL,
    descripcion text,
    valor double precision DEFAULT 0 NOT NULL,
    orden integer DEFAULT 1 NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user bigint NOT NULL,
    created_date timestamp without time zone NOT NULL,
    updated_user bigint NOT NULL,
    updated_date timestamp without time zone NOT NULL,
    CONSTRAINT sgd_opcion_orden_check CHECK ((orden > 0)),
    CONSTRAINT sgd_opcion_valor_check CHECK ((valor >= (0)::double precision))
);


ALTER TABLE public.sgd_opcion_respuesta OWNER TO postgres;

--
-- Name: sgd_opcion_respuesta_id_opcion_respuesta_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sgd_opcion_respuesta_id_opcion_respuesta_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sgd_opcion_respuesta_id_opcion_respuesta_seq OWNER TO postgres;

--
-- Name: sgd_opcion_respuesta_id_opcion_respuesta_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sgd_opcion_respuesta_id_opcion_respuesta_seq OWNED BY public.sgd_opcion_respuesta.id_opcion_respuesta;


--
-- Name: sgd_periodo_evaluaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sgd_periodo_evaluaciones (
    id_periodo_evaluaciones integer NOT NULL,
    nombre character varying(100) NOT NULL,
    fecha_inicio date NOT NULL,
    fecha_fin date NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user uuid NOT NULL,
    created_date timestamp without time zone NOT NULL,
    updated_user uuid NOT NULL,
    updated_date timestamp without time zone NOT NULL,
    CONSTRAINT sgd_periodo_fechas_check CHECK ((fecha_fin >= fecha_inicio))
);


ALTER TABLE public.sgd_periodo_evaluaciones OWNER TO postgres;

--
-- Name: sgd_periodo_evaluaciones_id_periodo_evaluaciones_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sgd_periodo_evaluaciones_id_periodo_evaluaciones_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sgd_periodo_evaluaciones_id_periodo_evaluaciones_seq OWNER TO postgres;

--
-- Name: sgd_periodo_evaluaciones_id_periodo_evaluaciones_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sgd_periodo_evaluaciones_id_periodo_evaluaciones_seq OWNED BY public.sgd_periodo_evaluaciones.id_periodo_evaluaciones;


--
-- Name: sgd_pregunta_evaluaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sgd_pregunta_evaluaciones (
    id_pregunta_evaluaciones integer NOT NULL,
    texto text NOT NULL,
    descripcion text,
    peso double precision NOT NULL,
    dimension_evaluacion_id integer NOT NULL,
    nivel_contribucion_id integer,
    activo boolean DEFAULT true NOT NULL,
    created_user bigint NOT NULL,
    created_date timestamp without time zone NOT NULL,
    updated_user bigint NOT NULL,
    updated_date timestamp without time zone NOT NULL,
    CONSTRAINT sgd_pregunta_peso_check CHECK ((peso >= (0)::double precision))
);


ALTER TABLE public.sgd_pregunta_evaluaciones OWNER TO postgres;

--
-- Name: sgd_pregunta_evaluaciones_id_pregunta_evaluaciones_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sgd_pregunta_evaluaciones_id_pregunta_evaluaciones_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sgd_pregunta_evaluaciones_id_pregunta_evaluaciones_seq OWNER TO postgres;

--
-- Name: sgd_pregunta_evaluaciones_id_pregunta_evaluaciones_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sgd_pregunta_evaluaciones_id_pregunta_evaluaciones_seq OWNED BY public.sgd_pregunta_evaluaciones.id_pregunta_evaluaciones;


--
-- Name: sgd_tipo_evaluaciones; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sgd_tipo_evaluaciones (
    id_tipo_evaluaciones integer NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    imagen text NOT NULL,
    fondo text NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_user bigint NOT NULL,
    created_date timestamp without time zone NOT NULL,
    updated_user bigint NOT NULL,
    updated_date timestamp without time zone NOT NULL
);


ALTER TABLE public.sgd_tipo_evaluaciones OWNER TO postgres;

--
-- Name: sgd_tipo_evaluaciones_id_tipo_evaluaciones_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sgd_tipo_evaluaciones_id_tipo_evaluaciones_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sgd_tipo_evaluaciones_id_tipo_evaluaciones_seq OWNER TO postgres;

--
-- Name: sgd_tipo_evaluaciones_id_tipo_evaluaciones_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sgd_tipo_evaluaciones_id_tipo_evaluaciones_seq OWNED BY public.sgd_tipo_evaluaciones.id_tipo_evaluaciones;


--
-- Name: cfg_categorias id_categoria; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_categorias ALTER COLUMN id_categoria SET DEFAULT nextval('public.cfg_categorias_id_categoria_seq'::regclass);


--
-- Name: cfg_ciudades id_ciudad; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_ciudades ALTER COLUMN id_ciudad SET DEFAULT nextval('public.cfg_ciudades_id_ciudad_seq'::regclass);


--
-- Name: cfg_departamentos id_departamento; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_departamentos ALTER COLUMN id_departamento SET DEFAULT nextval('public.cfg_departamentos_id_departamento_seq'::regclass);


--
-- Name: cfg_lista_valores id_valor; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_lista_valores ALTER COLUMN id_valor SET DEFAULT nextval('public.cfg_lista_valores_id_valor_seq'::regclass);


--
-- Name: cfg_paises id_pais; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_paises ALTER COLUMN id_pais SET DEFAULT nextval('public.cfg_paises_id_pais_seq'::regclass);


--
-- Name: hcm_cargos id_cargo; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_cargos ALTER COLUMN id_cargo SET DEFAULT nextval('public.hcm_cargos_id_cargo_seq'::regclass);


--
-- Name: hcm_contratos id_contrato; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_contratos ALTER COLUMN id_contrato SET DEFAULT nextval('public.hcm_contratos_id_contrato_seq'::regclass);


--
-- Name: hcm_correos id_correo; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_correos ALTER COLUMN id_correo SET DEFAULT nextval('public.hcm_correos_id_correo_seq'::regclass);


--
-- Name: hcm_direcciones id_direccion; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_direcciones ALTER COLUMN id_direccion SET DEFAULT nextval('public.hcm_direcciones_id_direccion_seq'::regclass);


--
-- Name: hcm_identificaciones id_identificacion; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_identificaciones ALTER COLUMN id_identificacion SET DEFAULT nextval('public.hcm_identificaciones_id_identificacion_seq'::regclass);


--
-- Name: hcm_nivel_contribuciones id_nivel_contribucion; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_nivel_contribuciones ALTER COLUMN id_nivel_contribucion SET DEFAULT nextval('public.hcm_nivel_contribuciones_id_nivel_contribucion_seq'::regclass);


--
-- Name: hcm_telefonos id_telefono; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_telefonos ALTER COLUMN id_telefono SET DEFAULT nextval('public.hcm_telefonos_id_telefono_seq'::regclass);


--
-- Name: hcm_unidades id_unidad; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_unidades ALTER COLUMN id_unidad SET DEFAULT nextval('public.hcm_unidades_id_unidad_seq'::regclass);


--
-- Name: iam_modulos id_modulos; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_modulos ALTER COLUMN id_modulos SET DEFAULT nextval('public.iam_modulos_id_modulos_seq'::regclass);


--
-- Name: iam_permisos id_permisos; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_permisos ALTER COLUMN id_permisos SET DEFAULT nextval('public.iam_permisos_id_permisos_seq'::regclass);


--
-- Name: iam_rol_permisos id_rol_permisos; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_rol_permisos ALTER COLUMN id_rol_permisos SET DEFAULT nextval('public.iam_rol_permisos_id_rol_permisos_seq'::regclass);


--
-- Name: iam_roles id_rol; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_roles ALTER COLUMN id_rol SET DEFAULT nextval('public.iam_roles_id_rol_seq'::regclass);


--
-- Name: iam_usuario_roles id_usuario_rol; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_usuario_roles ALTER COLUMN id_usuario_rol SET DEFAULT nextval('public.iam_usuario_roles_id_usuario_rol_seq'::regclass);


--
-- Name: sgd_ayuda_pregunta_evaluaciones id_ayuda_pregunta_evaluaciones; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_ayuda_pregunta_evaluaciones ALTER COLUMN id_ayuda_pregunta_evaluaciones SET DEFAULT nextval('public.sgd_ayuda_pregunta_evaluacion_id_ayuda_pregunta_evaluacione_seq'::regclass);


--
-- Name: sgd_categoria_evaluaciones id_categoria_evaluaciones; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_categoria_evaluaciones ALTER COLUMN id_categoria_evaluaciones SET DEFAULT nextval('public.sgd_categoria_evaluaciones_id_categoria_evaluaciones_seq'::regclass);


--
-- Name: sgd_categoria_periodo_evaluaciones id_categoria_periodo_evaluaciones; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_categoria_periodo_evaluaciones ALTER COLUMN id_categoria_periodo_evaluaciones SET DEFAULT nextval('public.sgd_categoria_periodo_evaluac_id_categoria_periodo_evaluaci_seq'::regclass);


--
-- Name: sgd_dimension_evaluaciones id_dimension_evaluaciones; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_dimension_evaluaciones ALTER COLUMN id_dimension_evaluaciones SET DEFAULT nextval('public.sgd_dimension_evaluaciones_id_dimension_evaluaciones_seq'::regclass);


--
-- Name: sgd_opcion_respuesta id_opcion_respuesta; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_opcion_respuesta ALTER COLUMN id_opcion_respuesta SET DEFAULT nextval('public.sgd_opcion_respuesta_id_opcion_respuesta_seq'::regclass);


--
-- Name: sgd_periodo_evaluaciones id_periodo_evaluaciones; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_periodo_evaluaciones ALTER COLUMN id_periodo_evaluaciones SET DEFAULT nextval('public.sgd_periodo_evaluaciones_id_periodo_evaluaciones_seq'::regclass);


--
-- Name: sgd_pregunta_evaluaciones id_pregunta_evaluaciones; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_pregunta_evaluaciones ALTER COLUMN id_pregunta_evaluaciones SET DEFAULT nextval('public.sgd_pregunta_evaluaciones_id_pregunta_evaluaciones_seq'::regclass);


--
-- Name: sgd_tipo_evaluaciones id_tipo_evaluaciones; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_tipo_evaluaciones ALTER COLUMN id_tipo_evaluaciones SET DEFAULT nextval('public.sgd_tipo_evaluaciones_id_tipo_evaluaciones_seq'::regclass);


--
-- Data for Name: cfg_categorias; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.cfg_categorias VALUES (1, 'TIPO_ID', 'Tipo de identificación', NULL, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_categorias VALUES (2, 'GENERO', 'Género', NULL, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_categorias VALUES (3, 'GS_RH', 'Grupo sanguíneo y RH', NULL, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_categorias VALUES (5, 'TIPO_CORREO', 'Tipo de correo', NULL, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:04:48.321042', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:04:48.321042');
INSERT INTO public.cfg_categorias VALUES (6, 'TIPO_CONTRATO', 'Tipo de contrato', NULL, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918');
INSERT INTO public.cfg_categorias VALUES (7, 'TIPO_TELEFONO', 'Tipo de teléfono', NULL, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393');
INSERT INTO public.cfg_categorias VALUES (8, 'TIPO_DIRECCION', 'Tipo de dirección', NULL, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393');
INSERT INTO public.cfg_categorias VALUES (4, 'ESTADO_CIVIL', 'Estado civil', 'ejemplo', true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 09:05:53.090595');
INSERT INTO public.cfg_categorias VALUES (9, 'SIST-001', 'ejemplo', 'esto es ejemplo', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 09:08:49.993211', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 14:17:34.647099');


--
-- Data for Name: cfg_ciudades; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.cfg_ciudades VALUES (1, 1, 'ejemplo', 'SIST-', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 15:41:01.267038', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 15:41:18.259749');
INSERT INTO public.cfg_ciudades VALUES (2, 3, 'Abejorral', '05002', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (3, 24, 'Abrego', '54003', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (4, 3, 'Abriaquí', '05004', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (5, 22, 'Acacías', '50006', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (6, 14, 'Acandí', '27006', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (7, 19, 'Acevedo', '41006', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (8, 7, 'Achí', '13006', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (9, 19, 'Agrado', '41013', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (10, 16, 'Agua de Dios', '25001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (11, 13, 'Aguachica', '20011', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (12, 29, 'Aguada', '68013', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (13, 9, 'Aguadas', '17013', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (14, 11, 'Aguazul', '85010', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (15, 13, 'Agustín Codazzi', '20013', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (16, 19, 'Aipe', '41016', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (17, 16, 'Albán', '25019', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (18, 23, 'Albán', '52019', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (19, 10, 'Albania', '18029', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (20, 29, 'Albania', '68020', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (21, 20, 'Albania', '44035', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (22, 32, 'Alcalá', '76020', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (23, 23, 'Aldana', '52022', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (24, 3, 'Alejandría', '05021', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (25, 21, 'Algarrobo', '47030', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (26, 19, 'Algeciras', '41020', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (27, 12, 'Almaguer', '19022', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (28, 8, 'Almeida', '15022', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (29, 31, 'Alpujarra', '73024', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (30, 19, 'Altamira', '41026', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (31, 14, 'Alto Baudo', '27025', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (32, 7, 'Altos del Rosario', '13030', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (33, 31, 'Alvarado', '73026', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (34, 3, 'Amagá', '05030', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (35, 3, 'Amalfi', '05031', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (36, 31, 'Ambalema', '73030', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (37, 16, 'Anapoima', '25035', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (38, 23, 'Ancuyá', '52036', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (39, 32, 'Andalucía', '76036', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (40, 3, 'Andes', '05034', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (41, 3, 'Angelópolis', '05036', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (42, 3, 'Angostura', '05038', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (43, 16, 'Anolaima', '25040', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (44, 3, 'Anorí', '05040', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (45, 9, 'Anserma', '17042', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (46, 32, 'Ansermanuevo', '76041', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (47, 3, 'Anza', '05044', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (48, 31, 'Anzoátegui', '73043', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (49, 3, 'Apartadó', '05045', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (50, 27, 'Apía', '66045', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (51, 16, 'Apulo', '25599', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (52, 8, 'Aquitania', '15047', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (53, 21, 'Aracataca', '47053', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (54, 9, 'Aranzazu', '17050', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (55, 29, 'Aratoca', '68051', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (56, 4, 'Arauca', '81001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (57, 4, 'Arauquita', '81065', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (58, 16, 'Arbeláez', '25053', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (59, 23, 'Arboleda', '52051', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (60, 24, 'Arboledas', '54051', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (61, 3, 'Arboletes', '05051', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (62, 8, 'Arcabuco', '15051', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (63, 7, 'Arenal', '13042', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (64, 32, 'Argelia', '76054', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (65, 12, 'Argelia', '19050', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (66, 3, 'Argelia', '05055', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (67, 21, 'Ariguaní', '47058', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (68, 7, 'Arjona', '13052', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (69, 3, 'Armenia', '05059', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (70, 26, 'Armenia', '63001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (71, 31, 'Armero', '73055', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (72, 7, 'Arroyohondo', '13062', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (73, 13, 'Astrea', '20032', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (74, 31, 'Ataco', '73067', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (75, 14, 'Atrato', '27050', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (76, 15, 'Ayapel', '23068', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (77, 14, 'Bagadó', '27073', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (78, 14, 'Bahía Solano', '27075', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (79, 14, 'Bajo Baudó', '27077', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (80, 12, 'Balboa', '19075', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (81, 27, 'Balboa', '66075', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (82, 5, 'Baranoa', '08078', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (83, 19, 'Baraya', '41078', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (84, 23, 'Barbacoas', '52079', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (85, 3, 'Barbosa', '05079', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (86, 29, 'Barbosa', '68077', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (87, 29, 'Barichara', '68079', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (88, 22, 'Barranca de Upía', '50110', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (89, 29, 'Barrancabermeja', '68081', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (90, 20, 'Barrancas', '44078', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (91, 7, 'Barranco de Loba', '13074', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (92, 17, 'Barranco Minas', '94343', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (93, 5, 'Barranquilla', '08001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (94, 13, 'Becerril', '20045', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (95, 9, 'Belalcázar', '17088', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (96, 23, 'Belén', '52083', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (97, 8, 'Belén', '15087', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (98, 14, 'Belén de Bajirá', '27086', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (99, 10, 'Belén de los Andaquies', '18094', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (100, 27, 'Belén de Umbría', '66088', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (101, 3, 'Bello', '05088', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (102, 3, 'Belmira', '05086', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (103, 16, 'Beltrán', '25086', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (104, 8, 'Berbeo', '15090', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (105, 3, 'Betania', '05091', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (106, 8, 'Betéitiva', '15092', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (107, 29, 'Betulia', '68092', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (108, 3, 'Betulia', '05093', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (109, 16, 'Bituima', '25095', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (110, 8, 'Boavita', '15097', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (111, 24, 'Bochalema', '54099', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (112, 6, 'Bogotá, D.C.', '11001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (113, 16, 'Bojacá', '25099', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (114, 14, 'Bojaya', '27099', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (115, 29, 'Bolívar', '68101', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (116, 32, 'Bolívar', '76100', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (117, 12, 'Bolívar', '19100', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (118, 13, 'Bosconia', '20060', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (119, 8, 'Boyacá', '15104', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (120, 8, 'Briceño', '15106', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (121, 3, 'Briceño', '05107', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (122, 29, 'Bucaramanga', '68001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (123, 24, 'Bucarasica', '54109', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (124, 32, 'Buenaventura', '76109', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (125, 15, 'Buenavista', '23079', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (126, 26, 'Buenavista', '63111', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (127, 30, 'Buenavista', '70110', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (128, 8, 'Buenavista', '15109', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (129, 12, 'Buenos Aires', '19110', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (130, 23, 'Buesaco', '52110', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (131, 32, 'Bugalagrande', '76113', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (132, 3, 'Buriticá', '05113', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (133, 8, 'Busbanzá', '15114', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (134, 29, 'Cabrera', '68121', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (135, 16, 'Cabrera', '25120', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (136, 22, 'Cabuyaro', '50124', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (137, 3, 'Cáceres', '05120', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (138, 16, 'Cachipay', '25123', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (139, 24, 'Cachirá', '54128', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (140, 24, 'Cácota', '54125', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (141, 3, 'Caicedo', '05125', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (142, 32, 'Caicedonia', '76122', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (143, 30, 'Caimito', '70124', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (144, 31, 'Cajamarca', '73124', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (145, 12, 'Cajibío', '19130', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (146, 16, 'Cajicá', '25126', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (147, 7, 'Calamar', '13140', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (148, 18, 'Calamar', '95015', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (149, 26, 'Calarca', '63130', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (150, 8, 'Caldas', '15131', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (151, 3, 'Caldas', '05129', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (152, 12, 'Caldono', '19137', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (153, 32, 'Cali', '76001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (154, 29, 'California', '68132', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (155, 32, 'Calima', '76126', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (156, 12, 'Caloto', '19142', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (157, 3, 'Campamento', '05134', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (158, 5, 'Campo de la Cruz', '08137', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (159, 19, 'Campoalegre', '41132', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (160, 8, 'Campohermoso', '15135', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (161, 15, 'Canalete', '23090', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (162, 5, 'Candelaria', '08141', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (163, 32, 'Candelaria', '76130', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (164, 7, 'Cantagallo', '13160', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (165, 3, 'Cañasgordas', '05138', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (166, 16, 'Caparrapí', '25148', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (167, 29, 'Capitanejo', '68147', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (168, 16, 'Caqueza', '25151', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (169, 3, 'Caracolí', '05142', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (170, 3, 'Caramanta', '05145', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (171, 29, 'Carcasí', '68152', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (172, 3, 'Carepa', '05147', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (173, 31, 'Carmen de Apicalá', '73148', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (174, 16, 'Carmen de Carupa', '25154', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (175, 14, 'Carmen del Darien', '27150', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (176, 3, 'Carolina', '05150', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (177, 7, 'Cartagena', '13001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (178, 10, 'Cartagena del Chairá', '18150', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (179, 32, 'Cartago', '76147', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (180, 33, 'Caruru', '97161', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (181, 31, 'Casabianca', '73152', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (182, 22, 'Castilla la Nueva', '50150', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (183, 3, 'Caucasia', '05154', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (184, 29, 'Cepitá', '68160', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (185, 15, 'Cereté', '23162', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (186, 8, 'Cerinza', '15162', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (187, 29, 'Cerrito', '68162', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (188, 21, 'Cerro San Antonio', '47161', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (189, 14, 'Cértegui', '27160', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (190, 23, 'Chachagüí', '52240', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (191, 16, 'Chaguaní', '25168', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (192, 30, 'Chalán', '70230', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (193, 11, 'Chameza', '85015', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (194, 31, 'Chaparral', '73168', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (195, 29, 'Charalá', '68167', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (196, 29, 'Charta', '68169', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (197, 16, 'Chía', '25175', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (198, 21, 'Chibolo', '47170', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (199, 3, 'Chigorodó', '05172', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (200, 29, 'Chima', '68176', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (201, 15, 'Chimá', '23168', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (202, 13, 'Chimichagua', '20175', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (203, 24, 'Chinácota', '54172', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (204, 8, 'Chinavita', '15172', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (205, 9, 'Chinchiná', '17174', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (206, 15, 'Chinœ', '23182', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (207, 16, 'Chipaque', '25178', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (208, 29, 'Chipatá', '68179', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (209, 8, 'Chiquinquirá', '15176', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (210, 8, 'Chíquiza', '15232', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (211, 13, 'Chiriguaná', '20178', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (212, 8, 'Chiscas', '15180', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (213, 8, 'Chita', '15183', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (214, 24, 'Chitagá', '54174', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (215, 8, 'Chitaraque', '15185', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (216, 8, 'Chivatá', '15187', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (217, 8, 'Chivor', '15236', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (218, 16, 'Choachí', '25181', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (219, 16, 'Chocontá', '25183', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (220, 7, 'Cicuco', '13188', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (221, 21, 'Ciénaga', '47189', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (222, 15, 'Ciénaga de Oro', '23189', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (223, 8, 'Ciénega', '15189', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (224, 29, 'Cimitarra', '68190', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (225, 26, 'Circasia', '63190', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (226, 3, 'Cisneros', '05190', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (227, 3, 'Ciudad Bolívar', '05101', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (228, 7, 'Clemencia', '13222', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (229, 3, 'Cocorná', '05197', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (230, 31, 'Coello', '73200', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (231, 16, 'Cogua', '25200', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (232, 19, 'Colombia', '41206', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (233, 23, 'Colón', '52203', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (234, 25, 'Colón', '86219', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (235, 30, 'Coloso', '70204', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (236, 8, 'Cómbita', '15204', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (237, 29, 'Concepción', '68207', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (238, 3, 'Concepción', '05206', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (239, 3, 'Concordia', '05209', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (240, 21, 'Concordia', '47205', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (241, 14, 'Condoto', '27205', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (242, 29, 'Confines', '68209', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (243, 23, 'Consaca', '52207', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (244, 23, 'Contadero', '52210', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (245, 29, 'Contratación', '68211', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (246, 24, 'Convención', '54206', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (247, 3, 'Copacabana', '05212', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (248, 8, 'Coper', '15212', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (249, 26, 'Córdoba', '63212', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (250, 23, 'Córdoba', '52215', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (251, 7, 'Córdoba', '13212', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (252, 12, 'Corinto', '19212', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (253, 29, 'Coromoro', '68217', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (254, 30, 'Corozal', '70215', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (255, 8, 'Corrales', '15215', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (256, 16, 'Cota', '25214', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (257, 15, 'Cotorra', '23300', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (258, 8, 'Covarachía', '15218', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (259, 30, 'Coveñas', '70221', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (260, 31, 'Coyaima', '73217', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (261, 4, 'Cravo Norte', '81220', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (262, 23, 'Cuaspud', '52224', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (263, 8, 'Cubará', '15223', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (264, 22, 'Cubarral', '50223', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (265, 8, 'Cucaita', '15224', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (266, 16, 'Cucunubá', '25224', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (267, 24, 'Cœcuta', '54001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (268, 24, 'Cucutilla', '54223', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (269, 8, 'Cuítiva', '15226', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (270, 22, 'Cumaral', '50226', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (271, 34, 'Cumaribo', '99773', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (272, 23, 'Cumbal', '52227', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (273, 23, 'Cumbitara', '52233', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (274, 31, 'Cunday', '73226', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (275, 10, 'Curillo', '18205', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (276, 29, 'Curití', '68229', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (277, 13, 'Curumaní', '20228', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (278, 3, 'Dabeiba', '05234', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (279, 32, 'Dagua', '76233', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (280, 20, 'Dibulla', '44090', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (281, 20, 'Distracción', '44098', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (282, 31, 'Dolores', '73236', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (283, 3, 'Don Matías', '05237', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (284, 27, 'Dosquebradas', '66170', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (285, 8, 'Duitama', '15238', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (286, 24, 'Durania', '54239', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (287, 3, 'Ebéjico', '05240', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (288, 32, 'El çguila', '76243', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (289, 3, 'El Bagre', '05250', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (290, 21, 'El Banco', '47245', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (291, 32, 'El Cairo', '76246', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (292, 22, 'El Calvario', '50245', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (293, 14, 'El Cantón del San Pablo', '27135', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (294, 24, 'El Carmen', '54245', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (295, 14, 'El Carmen de Atrato', '27245', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (296, 7, 'El Carmen de Bolívar', '13244', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (297, 29, 'El Carmen de Chucurí', '68235', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (298, 3, 'El Carmen de Viboral', '05148', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (299, 22, 'El Castillo', '50251', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (300, 32, 'El Cerrito', '76248', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (301, 23, 'El Charco', '52250', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (302, 8, 'El Cocuy', '15244', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (303, 16, 'El Colegio', '25245', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (304, 13, 'El Copey', '20238', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (305, 10, 'El Doncello', '18247', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (306, 22, 'El Dorado', '50270', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (307, 32, 'El Dovio', '76250', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (308, 2, 'El Encanto', '91263', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (309, 8, 'El Espino', '15248', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (310, 29, 'El Guacamayo', '68245', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (311, 7, 'El Guamo', '13248', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (312, 14, 'El Litoral del San Juan', '27250', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (313, 20, 'El Molino', '44110', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (314, 13, 'El Paso', '20250', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (315, 10, 'El Paujil', '18256', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (316, 23, 'El Peñol', '52254', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (317, 29, 'El Peñón', '68250', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (318, 7, 'El Peñón', '13268', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (319, 16, 'El Peñón', '25258', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (320, 21, 'El Piñon', '47258', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (321, 29, 'El Playón', '68255', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (322, 21, 'El Retén', '47268', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (323, 18, 'El Retorno', '95025', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (324, 30, 'El Roble', '70233', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (325, 16, 'El Rosal', '25260', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (326, 23, 'El Rosario', '52256', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (327, 3, 'El Santuario', '05697', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (328, 23, 'El Tablón de Gómez', '52258', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (329, 12, 'El Tambo', '19256', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (330, 23, 'El Tambo', '52260', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (331, 24, 'El Tarra', '54250', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (332, 24, 'El Zulia', '54261', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (333, 19, 'Elías', '41244', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (334, 29, 'Encino', '68264', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (335, 29, 'Enciso', '68266', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (336, 3, 'Entrerrios', '05264', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (337, 3, 'Envigado', '05266', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (338, 31, 'Espinal', '73268', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (339, 16, 'Facatativá', '25269', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (340, 31, 'Falan', '73270', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (341, 9, 'Filadelfia', '17272', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (342, 26, 'Filandia', '63272', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (343, 8, 'Firavitoba', '15272', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (344, 31, 'Flandes', '73275', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (345, 10, 'Florencia', '18001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (346, 12, 'Florencia', '19290', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (347, 8, 'Floresta', '15276', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (348, 29, 'Florián', '68271', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (349, 32, 'Florida', '76275', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (350, 29, 'Floridablanca', '68276', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (351, 16, 'Fomeque', '25279', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (352, 20, 'Fonseca', '44279', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (353, 4, 'Fortul', '81300', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (354, 16, 'Fosca', '25281', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (355, 23, 'Francisco Pizarro', '52520', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (356, 3, 'Fredonia', '05282', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (357, 31, 'Fresno', '73283', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (358, 3, 'Frontino', '05284', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (359, 22, 'Fuente de Oro', '50287', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (360, 21, 'Fundación', '47288', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (361, 23, 'Funes', '52287', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (362, 16, 'Funza', '25286', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (363, 16, 'Fœquene', '25288', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (364, 16, 'Fusagasugá', '25290', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (365, 16, 'Gachala', '25293', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (366, 16, 'Gachancipá', '25295', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (367, 8, 'Gachantivá', '15293', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (368, 16, 'Gachetá', '25297', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (369, 29, 'Galán', '68296', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (370, 5, 'Galapa', '08296', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (371, 30, 'Galeras', '70235', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (372, 16, 'Gama', '25299', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (373, 13, 'Gamarra', '20295', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (374, 29, 'Gambita', '68298', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (375, 8, 'Gameza', '15296', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (376, 8, 'Garagoa', '15299', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (377, 19, 'Garzón', '41298', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (378, 26, 'Génova', '63302', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (379, 19, 'Gigante', '41306', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (380, 32, 'Ginebra', '76306', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (381, 3, 'Giraldo', '05306', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (382, 16, 'Girardot', '25307', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (383, 3, 'Girardota', '05308', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (384, 29, 'Girón', '68307', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (385, 3, 'Gómez Plata', '05310', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (386, 13, 'González', '20310', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (387, 24, 'Gramalote', '54313', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (388, 3, 'Granada', '05313', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (389, 16, 'Granada', '25312', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (390, 22, 'Granada', '50313', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (391, 29, 'Guaca', '68318', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (392, 8, 'Guacamayas', '15317', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (393, 32, 'Guacarí', '76318', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (394, 12, 'Guachené', '19300', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (395, 16, 'Guachetá', '25317', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (396, 23, 'Guachucal', '52317', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (397, 32, 'Guadalajara de Buga', '76111', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (398, 3, 'Guadalupe', '05315', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (399, 29, 'Guadalupe', '68320', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (400, 19, 'Guadalupe', '41319', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (401, 16, 'Guaduas', '25320', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (402, 23, 'Guaitarilla', '52320', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (403, 23, 'Gualmatán', '52323', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (404, 21, 'Guamal', '47318', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (405, 22, 'Guamal', '50318', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (406, 31, 'Guamo', '73319', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (407, 12, 'Guapi', '19318', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (408, 29, 'Guapotá', '68322', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (409, 30, 'Guaranda', '70265', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (410, 3, 'Guarne', '05318', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (411, 16, 'Guasca', '25322', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (412, 3, 'Guatape', '05321', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (413, 16, 'Guataquí', '25324', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (414, 16, 'Guatavita', '25326', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (415, 8, 'Guateque', '15322', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (416, 27, 'Guática', '66318', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (417, 29, 'Guavatá', '68324', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (418, 16, 'Guayabal de Siquima', '25328', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (419, 16, 'Guayabetal', '25335', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (420, 8, 'Guayatá', '15325', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (421, 29, 'Güepsa', '68327', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (422, 8, 'Güicán', '15332', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (423, 16, 'Gutiérrez', '25339', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (424, 24, 'Hacarí', '54344', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (425, 7, 'Hatillo de Loba', '13300', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (426, 29, 'Hato', '68344', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (427, 11, 'Hato Corozal', '85125', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (428, 20, 'Hatonuevo', '44378', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (429, 3, 'Heliconia', '05347', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (430, 24, 'Herrán', '54347', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (431, 31, 'Herveo', '73347', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (432, 3, 'Hispania', '05353', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (433, 19, 'Hobo', '41349', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (434, 31, 'Honda', '73349', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (435, 31, 'Ibagué', '73001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (436, 31, 'Icononzo', '73352', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (437, 23, 'Iles', '52352', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (438, 23, 'Imués', '52354', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (439, 17, 'Inírida', '94001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (440, 12, 'Inzá', '19355', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (441, 23, 'Ipiales', '52356', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (442, 19, 'Iquira', '41357', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (443, 19, 'Isnos', '41359', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (444, 14, 'Istmina', '27361', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (445, 3, 'Itagui', '05360', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (446, 3, 'Ituango', '05361', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (447, 8, 'Iza', '15362', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (448, 12, 'Jambaló', '19364', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (449, 32, 'Jamundí', '76364', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (450, 3, 'Jardín', '05364', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (451, 8, 'Jenesano', '15367', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (452, 3, 'Jericó', '05368', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (453, 8, 'Jericó', '15368', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (454, 16, 'Jerusalén', '25368', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (455, 29, 'Jesœs María', '68368', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (456, 29, 'Jordán', '68370', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (457, 5, 'Juan de Acosta', '08372', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (458, 16, 'Junín', '25372', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (459, 14, 'Juradó', '27372', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (460, 15, 'La Apartada', '23350', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (461, 19, 'La Argentina', '41378', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (462, 29, 'La Belleza', '68377', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (463, 16, 'La Calera', '25377', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (464, 8, 'La Capilla', '15380', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (465, 3, 'La Ceja', '05376', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (466, 27, 'La Celia', '66383', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (467, 2, 'La Chorrera', '91405', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (468, 23, 'La Cruz', '52378', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (469, 32, 'La Cumbre', '76377', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (470, 9, 'La Dorada', '17380', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (471, 24, 'La Esperanza', '54385', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (472, 3, 'La Estrella', '05380', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (473, 23, 'La Florida', '52381', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (474, 13, 'La Gloria', '20383', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (475, 13, 'La Jagua de Ibirico', '20400', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (476, 20, 'La Jagua del Pilar', '44420', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (477, 23, 'La Llanada', '52385', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (478, 22, 'La Macarena', '50350', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (479, 9, 'La Merced', '17388', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (480, 16, 'La Mesa', '25386', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (481, 10, 'La Montañita', '18410', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (482, 16, 'La Palma', '25394', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (483, 13, 'La Paz', '20621', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (484, 29, 'La Paz', '68397', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (485, 2, 'La Pedrera', '91407', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (486, 16, 'La Peña', '25398', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (487, 3, 'La Pintada', '05390', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (488, 19, 'La Plata', '41396', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (489, 24, 'La Playa', '54398', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (490, 34, 'La Primavera', '99524', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (491, 11, 'La Salina', '85136', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (492, 12, 'La Sierra', '19392', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (493, 26, 'La Tebaida', '63401', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (494, 23, 'La Tola', '52390', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (495, 32, 'La Unión', '76400', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (496, 23, 'La Unión', '52399', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (497, 3, 'La Unión', '05400', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (498, 30, 'La Unión', '70400', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (499, 8, 'La Uvita', '15403', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (500, 12, 'La Vega', '19397', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (501, 16, 'La Vega', '25402', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (502, 8, 'La Victoria', '15401', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (503, 32, 'La Victoria', '76403', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (504, 2, 'La Victoria', '91430', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (505, 27, 'La Virginia', '66400', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (506, 24, 'Labateca', '54377', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (507, 8, 'Labranzagrande', '15377', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (508, 29, 'Landázuri', '68385', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (509, 29, 'Lebríja', '68406', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (510, 25, 'Leguízamo', '86573', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (511, 23, 'Leiva', '52405', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (512, 22, 'Lejanías', '50400', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (513, 16, 'Lenguazaque', '25407', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (514, 31, 'Lérida', '73408', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (515, 2, 'Leticia', '91001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (516, 31, 'Líbano', '73411', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (517, 3, 'Liborina', '05411', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (518, 23, 'Linares', '52411', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (519, 14, 'Lloró', '27413', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (520, 12, 'López', '19418', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (521, 15, 'Lorica', '23417', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (522, 23, 'Los Andes', '52418', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (523, 15, 'Los Córdobas', '23419', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (524, 30, 'Los Palmitos', '70418', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (525, 24, 'Los Patios', '54405', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (526, 29, 'Los Santos', '68418', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (527, 24, 'Lourdes', '54418', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (528, 5, 'Luruaco', '08421', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (529, 8, 'Macanal', '15425', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (530, 29, 'Macaravita', '68425', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (531, 3, 'Maceo', '05425', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (532, 16, 'Macheta', '25426', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (533, 16, 'Madrid', '25430', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (534, 7, 'Magangué', '13430', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (535, 23, 'Magüi', '52427', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (536, 7, 'Mahates', '13433', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (537, 20, 'Maicao', '44430', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (538, 30, 'Majagual', '70429', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (539, 29, 'Málaga', '68432', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (540, 5, 'Malambo', '08433', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (541, 23, 'Mallama', '52435', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (542, 5, 'Manatí', '08436', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (543, 13, 'Manaure', '20443', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (544, 20, 'Manaure', '44560', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (545, 11, 'Maní', '85139', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (546, 9, 'Manizales', '17001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (547, 16, 'Manta', '25436', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (548, 9, 'Manzanares', '17433', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (549, 22, 'Mapiripán', '50325', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (550, 17, 'Mapiripana', '94663', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (551, 7, 'Margarita', '13440', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (552, 7, 'María la Baja', '13442', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (553, 3, 'Marinilla', '05440', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (554, 8, 'Maripí', '15442', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (555, 31, 'Mariquita', '73443', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (556, 9, 'Marmato', '17442', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (557, 9, 'Marquetalia', '17444', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (558, 27, 'Marsella', '66440', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (559, 9, 'Marulanda', '17446', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (560, 29, 'Matanza', '68444', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (561, 3, 'Medellín', '05001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (562, 16, 'Medina', '25438', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (563, 14, 'Medio Atrato', '27425', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (564, 14, 'Medio Baudó', '27430', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (565, 14, 'Medio San Juan', '27450', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (566, 31, 'Melgar', '73449', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (567, 12, 'Mercaderes', '19450', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (568, 22, 'Mesetas', '50330', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (569, 10, 'Milán', '18460', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (570, 8, 'Miraflores', '15455', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (571, 18, 'Miraflores', '95200', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (572, 12, 'Miranda', '19455', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (573, 2, 'Miriti - Paraná', '91460', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (574, 27, 'Mistrató', '66456', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (575, 33, 'Mitœ', '97001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (576, 25, 'Mocoa', '86001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (577, 29, 'Mogotes', '68464', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (578, 29, 'Molagavita', '68468', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (579, 15, 'Momil', '23464', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (580, 7, 'Mompós', '13468', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (581, 8, 'Mongua', '15464', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (582, 8, 'Monguí', '15466', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (583, 8, 'Moniquirá', '15469', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (584, 3, 'Montebello', '05467', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (585, 7, 'Montecristo', '13458', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (586, 15, 'Montelíbano', '23466', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (587, 26, 'Montenegro', '63470', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (588, 15, 'Montería', '23001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (589, 11, 'Monterrey', '85162', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (590, 15, 'Moñitos', '23500', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (591, 12, 'Morales', '19473', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (592, 7, 'Morales', '13473', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (593, 10, 'Morelia', '18479', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (594, 30, 'Morroa', '70473', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (595, 23, 'Mosquera', '52473', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (596, 16, 'Mosquera', '25473', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (597, 8, 'Motavita', '15476', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (598, 31, 'Murillo', '73461', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (599, 3, 'Murindó', '05475', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (600, 3, 'Mutatá', '05480', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (601, 24, 'Mutiscua', '54480', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (602, 8, 'Muzo', '15480', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (603, 3, 'Nariño', '05483', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (604, 23, 'Nariño', '52480', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (605, 16, 'Nariño', '25483', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (606, 19, 'Nátaga', '41483', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (607, 31, 'Natagaima', '73483', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (608, 3, 'Nechí', '05495', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (609, 3, 'Necoclí', '05490', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (610, 9, 'Neira', '17486', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (611, 19, 'Neiva', '41001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (612, 16, 'Nemocón', '25486', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (613, 16, 'Nilo', '25488', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (614, 16, 'Nimaima', '25489', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (615, 8, 'Nobsa', '15491', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (616, 16, 'Nocaima', '25491', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (617, 9, 'Norcasia', '17495', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (618, 7, 'Norosí', '13490', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (619, 14, 'Nóvita', '27491', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (620, 21, 'Nueva Granada', '47460', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (621, 8, 'Nuevo Colón', '15494', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (622, 11, 'Nunchía', '85225', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (623, 14, 'Nuquí', '27495', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (624, 32, 'Obando', '76497', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (625, 29, 'Ocamonte', '68498', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (626, 24, 'Ocaña', '54498', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (627, 29, 'Oiba', '68500', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (628, 8, 'Oicatá', '15500', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (629, 3, 'Olaya', '05501', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (630, 23, 'Olaya Herrera', '52490', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (631, 29, 'Onzaga', '68502', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (632, 19, 'Oporapa', '41503', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (633, 25, 'Orito', '86320', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (634, 11, 'Orocué', '85230', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (635, 31, 'Ortega', '73504', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (636, 23, 'Ospina', '52506', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (637, 8, 'Otanche', '15507', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (638, 30, 'Ovejas', '70508', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (639, 8, 'Pachavita', '15511', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (640, 16, 'Pacho', '25513', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (641, 9, 'Pácora', '17513', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (642, 12, 'Padilla', '19513', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (643, 12, 'Paez', '19517', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (644, 8, 'Páez', '15514', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (645, 19, 'Paicol', '41518', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (646, 13, 'Pailitas', '20517', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (647, 16, 'Paime', '25518', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (648, 8, 'Paipa', '15516', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (649, 8, 'Pajarito', '15518', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (650, 19, 'Palermo', '41524', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (651, 19, 'Palestina', '41530', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (652, 9, 'Palestina', '17524', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (653, 29, 'Palmar', '68522', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (654, 5, 'Palmar de Varela', '08520', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (655, 29, 'Palmas del Socorro', '68524', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (656, 32, 'Palmira', '76520', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (657, 30, 'Palmito', '70523', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (658, 31, 'Palocabildo', '73520', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (659, 24, 'Pamplona', '54518', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (660, 24, 'Pamplonita', '54520', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (661, 16, 'Pandi', '25524', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (662, 8, 'Panqueba', '15522', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (663, 29, 'Páramo', '68533', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (664, 16, 'Paratebueno', '25530', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (665, 16, 'Pasca', '25535', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (666, 23, 'Pasto', '52001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (667, 12, 'Patía', '19532', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (668, 8, 'Pauna', '15531', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (669, 8, 'Paya', '15533', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (670, 11, 'Paz de Ariporo', '85250', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (671, 8, 'Paz de Río', '15537', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (672, 21, 'Pedraza', '47541', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (673, 13, 'Pelaya', '20550', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (674, 9, 'Pensilvania', '17541', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (675, 3, 'Peñol', '05541', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (676, 3, 'Peque', '05543', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (677, 27, 'Pereira', '66001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (678, 8, 'Pesca', '15542', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (679, 12, 'Piamonte', '19533', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (680, 29, 'Piedecuesta', '68547', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (681, 31, 'Piedras', '73547', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (682, 12, 'Piendamó', '19548', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (683, 26, 'Pijao', '63548', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (684, 21, 'Pijiño del Carmen', '47545', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (685, 29, 'Pinchote', '68549', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (686, 7, 'Pinillos', '13549', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (687, 5, 'Piojó', '08549', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (688, 8, 'Pisba', '15550', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (689, 19, 'Pital', '41548', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (690, 19, 'Pitalito', '41551', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (691, 21, 'Pivijay', '47551', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (692, 31, 'Planadas', '73555', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (693, 15, 'Planeta Rica', '23555', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (694, 21, 'Plato', '47555', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (695, 23, 'Policarpa', '52540', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (696, 5, 'Polonuevo', '08558', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (697, 5, 'Ponedera', '08560', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (698, 12, 'Popayán', '19001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (699, 11, 'Pore', '85263', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (700, 23, 'Potosí', '52560', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (701, 32, 'Pradera', '76563', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (702, 31, 'Prado', '73563', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (703, 23, 'Providencia', '52565', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (704, 28, 'Providencia', '88564', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (705, 13, 'Pueblo Bello', '20570', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (706, 15, 'Pueblo Nuevo', '23570', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (707, 27, 'Pueblo Rico', '66572', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (708, 3, 'Pueblorrico', '05576', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (709, 21, 'Puebloviejo', '47570', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (710, 29, 'Puente Nacional', '68572', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (711, 23, 'Puerres', '52573', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (712, 2, 'Puerto Alegría', '91530', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (713, 2, 'Puerto Arica', '91536', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (714, 25, 'Puerto Asís', '86568', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (715, 3, 'Puerto Berrío', '05579', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (716, 8, 'Puerto Boyacá', '15572', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (717, 25, 'Puerto Caicedo', '86569', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (718, 34, 'Puerto Carreño', '99001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (719, 5, 'Puerto Colombia', '08573', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (720, 22, 'Puerto Concordia', '50450', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (721, 15, 'Puerto Escondido', '23574', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (722, 22, 'Puerto Gaitán', '50568', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (723, 25, 'Puerto Guzmán', '86571', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (724, 15, 'Puerto Libertador', '23580', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (725, 22, 'Puerto Lleras', '50577', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (726, 22, 'Puerto López', '50573', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (727, 3, 'Puerto Nare', '05585', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (728, 2, 'Puerto Nariño', '91540', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (729, 29, 'Puerto Parra', '68573', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (730, 22, 'Puerto Rico', '50590', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (731, 10, 'Puerto Rico', '18592', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (732, 4, 'Puerto Rondón', '81591', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (733, 16, 'Puerto Salgar', '25572', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (734, 24, 'Puerto Santander', '54553', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (735, 2, 'Puerto Santander', '91669', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (736, 12, 'Puerto Tejada', '19573', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (737, 3, 'Puerto Triunfo', '05591', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (738, 29, 'Puerto Wilches', '68575', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (739, 16, 'Pulí', '25580', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (740, 23, 'Pupiales', '52585', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (741, 12, 'Puracé', '19585', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (742, 31, 'Purificación', '73585', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (743, 15, 'Purísima', '23586', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (744, 16, 'Quebradanegra', '25592', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (745, 16, 'Quetame', '25594', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (746, 14, 'Quibdó', '27001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (747, 26, 'Quimbaya', '63594', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (748, 27, 'Quinchía', '66594', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (749, 8, 'Quípama', '15580', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (750, 16, 'Quipile', '25596', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (751, 24, 'Ragonvalia', '54599', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (752, 8, 'Ramiriquí', '15599', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (753, 8, 'Ráquira', '15600', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (754, 11, 'Recetor', '85279', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (755, 7, 'Regidor', '13580', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (756, 3, 'Remedios', '05604', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (757, 21, 'Remolino', '47605', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (758, 5, 'Repelón', '08606', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (759, 32, 'Restrepo', '76606', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (760, 22, 'Restrepo', '50606', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (761, 3, 'Retiro', '05607', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (762, 16, 'Ricaurte', '25612', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (763, 23, 'Ricaurte', '52612', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (764, 13, 'Río de Oro', '20614', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (765, 14, 'Río Iro', '27580', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (766, 14, 'Río Quito', '27600', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (767, 7, 'Río Viejo', '13600', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (768, 31, 'Rioblanco', '73616', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (769, 32, 'Riofrío', '76616', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (770, 20, 'Riohacha', '44001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (771, 29, 'Rionegro', '68615', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (772, 3, 'Rionegro', '05615', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (773, 14, 'Riosucio', '27615', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (774, 9, 'Riosucio', '17614', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (775, 9, 'Risaralda', '17616', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (776, 19, 'Rivera', '41615', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (777, 23, 'Roberto Payán', '52621', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (778, 32, 'Roldanillo', '76622', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (779, 31, 'Roncesvalles', '73622', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (780, 8, 'Rondón', '15621', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (781, 12, 'Rosas', '19622', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (782, 31, 'Rovira', '73624', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (783, 29, 'Sabana de Torres', '68655', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (784, 5, 'Sabanagrande', '08634', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (785, 11, 'Sabanalarga', '85300', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (786, 3, 'Sabanalarga', '05628', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (787, 5, 'Sabanalarga', '08638', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (788, 21, 'Sabanas de San Angel', '47660', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (789, 3, 'Sabaneta', '05631', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (790, 8, 'Saboyá', '15632', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (791, 11, 'Sácama', '85315', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (792, 8, 'Sáchica', '15638', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (793, 15, 'Sahagœn', '23660', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (794, 19, 'Saladoblanco', '41660', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (795, 9, 'Salamina', '17653', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (796, 21, 'Salamina', '47675', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (797, 24, 'Salazar', '54660', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (798, 31, 'Saldaña', '73671', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (799, 26, 'Salento', '63690', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (800, 3, 'Salgar', '05642', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (801, 8, 'Samacá', '15646', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (802, 9, 'Samaná', '17662', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (803, 23, 'Samaniego', '52678', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (804, 30, 'Sampués', '70670', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (805, 19, 'San Agustín', '41668', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (806, 13, 'San Alberto', '20710', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (807, 29, 'San Andrés', '68669', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (808, 28, 'San Andrés', '88001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (809, 3, 'San Andrés de Cuerquía', '05647', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (810, 23, 'San Andres de Tumaco', '52835', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (811, 15, 'San Andrés Sotavento', '23670', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (812, 15, 'San Antero', '23672', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (813, 31, 'San Antonio', '73675', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (814, 16, 'San Antonio del Tequendama', '25645', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (815, 29, 'San Benito', '68673', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (816, 30, 'San Benito Abad', '70678', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (817, 23, 'San Bernardo', '52685', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (818, 16, 'San Bernardo', '25649', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (819, 15, 'San Bernardo del Viento', '23675', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (820, 24, 'San Calixto', '54670', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (821, 15, 'San Carlos', '23678', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (822, 3, 'San Carlos', '05649', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (823, 22, 'San Carlos de Guaroa', '50680', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (824, 24, 'San Cayetano', '54673', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (825, 16, 'San Cayetano', '25653', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (826, 7, 'San Cristóbal', '13620', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (827, 13, 'San Diego', '20750', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (828, 8, 'San Eduardo', '15660', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (829, 7, 'San Estanislao', '13647', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (830, 7, 'San Fernando', '13650', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (831, 16, 'San Francisco', '25658', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (832, 3, 'San Francisco', '05652', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (833, 25, 'San Francisco', '86755', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (834, 29, 'San Gil', '68679', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (835, 7, 'San Jacinto', '13654', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (836, 7, 'San Jacinto del Cauca', '13655', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (837, 3, 'San Jerónimo', '05656', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (838, 29, 'San Joaquín', '68682', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (839, 9, 'San José', '17665', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (840, 3, 'San José de la Montaña', '05658', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (841, 29, 'San José de Miranda', '68684', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (842, 8, 'San José de Pare', '15664', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (843, 15, 'San José de Uré', '23682', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (844, 10, 'San José del Fragua', '18610', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (845, 18, 'San José del Guaviare', '95001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (846, 14, 'San José del Palmar', '27660', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (847, 22, 'San Juan de Arama', '50683', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (848, 30, 'San Juan de Betulia', '70702', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (849, 16, 'San Juan de Río Seco', '25662', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (850, 3, 'San Juan de Urabá', '05659', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (851, 20, 'San Juan del Cesar', '44650', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (852, 7, 'San Juan Nepomuceno', '13657', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (853, 22, 'San Juanito', '50686', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (854, 23, 'San Lorenzo', '52687', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (855, 31, 'San Luis', '73678', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (856, 3, 'San Luis', '05660', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (857, 8, 'San Luis de Gaceno', '15667', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (858, 11, 'San Luis de Palenque', '85325', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (859, 30, 'San Luis de Sincé', '70742', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (860, 30, 'San Marcos', '70708', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (861, 22, 'San Martín', '50689', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (862, 13, 'San Martín', '20770', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (863, 7, 'San Martín de Loba', '13667', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (864, 8, 'San Mateo', '15673', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (865, 29, 'San Miguel', '68686', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (866, 25, 'San Miguel', '86757', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (867, 8, 'San Miguel de Sema', '15676', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (868, 30, 'San Onofre', '70713', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (869, 7, 'San Pablo', '13670', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (870, 23, 'San Pablo', '52693', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (871, 8, 'San Pablo de Borbur', '15681', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (872, 30, 'San Pedro', '70717', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (873, 32, 'San Pedro', '76670', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (874, 3, 'San Pedro', '05664', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (875, 23, 'San Pedro de Cartago', '52694', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (876, 3, 'San Pedro de Uraba', '05665', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (877, 15, 'San Pelayo', '23686', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (878, 3, 'San Rafael', '05667', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (879, 3, 'San Roque', '05670', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (880, 12, 'San Sebastián', '19693', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (881, 21, 'San Sebastián de Buenavista', '47692', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (882, 3, 'San Vicente', '05674', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (883, 29, 'San Vicente de Chucurí', '68689', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (884, 10, 'San Vicente del Caguán', '18753', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (885, 21, 'San Zenón', '47703', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (886, 23, 'Sandoná', '52683', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (887, 21, 'Santa Ana', '47707', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (888, 3, 'Santa Bárbara', '05679', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (889, 29, 'Santa Bárbara', '68705', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (890, 23, 'Santa Bárbara', '52696', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (891, 21, 'Santa Bárbara de Pinto', '47720', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (892, 7, 'Santa Catalina', '13673', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (893, 29, 'Santa Helena del Opón', '68720', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (894, 31, 'Santa Isabel', '73686', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (895, 5, 'Santa Lucía', '08675', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (896, 19, 'Santa María', '41676', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (897, 8, 'Santa María', '15690', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (898, 21, 'Santa Marta', '47001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (899, 7, 'Santa Rosa', '13683', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (900, 12, 'Santa Rosa', '19701', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (901, 27, 'Santa Rosa de Cabal', '66682', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (902, 3, 'Santa Rosa de Osos', '05686', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (903, 8, 'Santa Rosa de Viterbo', '15693', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (904, 7, 'Santa Rosa del Sur', '13688', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (905, 34, 'Santa Rosalía', '99624', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (906, 8, 'Santa Sofía', '15696', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (907, 23, 'Santacruz', '52699', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (908, 3, 'Santafé de Antioquia', '05042', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (909, 8, 'Santana', '15686', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (910, 12, 'Santander de Quilichao', '19698', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (911, 24, 'Santiago', '54680', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (912, 25, 'Santiago', '86760', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (913, 30, 'Santiago de Tolœ', '70820', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (914, 3, 'Santo Domingo', '05690', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (915, 5, 'Santo Tomás', '08685', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (916, 27, 'Santuario', '66687', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (917, 23, 'Sapuyes', '52720', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (918, 4, 'Saravena', '81736', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (919, 24, 'Sardinata', '54720', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (920, 16, 'Sasaima', '25718', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (921, 8, 'Sativanorte', '15720', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (922, 8, 'Sativasur', '15723', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (923, 3, 'Segovia', '05736', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (924, 16, 'Sesquilé', '25736', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (925, 32, 'Sevilla', '76736', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (926, 8, 'Siachoque', '15740', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (927, 16, 'Sibaté', '25740', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (928, 25, 'Sibundoy', '86749', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (929, 24, 'Silos', '54743', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (930, 16, 'Silvania', '25743', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (931, 12, 'Silvia', '19743', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (932, 29, 'Simacota', '68745', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (933, 16, 'Simijaca', '25745', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (934, 7, 'Simití', '13744', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (935, 30, 'Sincelejo', '70001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (936, 14, 'Sipí', '27745', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (937, 21, 'Sitionuevo', '47745', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (938, 16, 'Soacha', '25754', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (939, 8, 'Soatá', '15753', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (940, 8, 'Socha', '15757', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (941, 29, 'Socorro', '68755', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (942, 8, 'Socotá', '15755', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (943, 8, 'Sogamoso', '15759', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (944, 10, 'Solano', '18756', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (945, 5, 'Soledad', '08758', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (946, 10, 'Solita', '18785', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (947, 8, 'Somondoco', '15761', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (948, 3, 'Sonson', '05756', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (949, 3, 'Sopetrán', '05761', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (950, 7, 'Soplaviento', '13760', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (951, 16, 'Sopó', '25758', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (952, 8, 'Sora', '15762', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (953, 8, 'Soracá', '15764', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (954, 8, 'Sotaquirá', '15763', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (955, 12, 'Sotara', '19760', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (956, 29, 'Suaita', '68770', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (957, 5, 'Suan', '08770', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (958, 12, 'Suárez', '19780', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (959, 31, 'Suárez', '73770', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (960, 19, 'Suaza', '41770', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (961, 16, 'Subachoque', '25769', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (962, 30, 'Sucre', '70771', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (963, 29, 'Sucre', '68773', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (964, 12, 'Sucre', '19785', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (965, 16, 'Suesca', '25772', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (966, 16, 'Supatá', '25777', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (967, 9, 'Supía', '17777', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (968, 29, 'Suratá', '68780', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (969, 16, 'Susa', '25779', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (970, 8, 'Susacón', '15774', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (971, 8, 'Sutamarchán', '15776', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (972, 16, 'Sutatausa', '25781', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (973, 8, 'Sutatenza', '15778', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (974, 16, 'Tabio', '25785', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (975, 14, 'Tadó', '27787', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (976, 7, 'Talaigua Nuevo', '13780', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (977, 13, 'Tamalameque', '20787', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (978, 11, 'Támara', '85400', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (979, 4, 'Tame', '81794', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (980, 3, 'Támesis', '05789', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (981, 23, 'Taminango', '52786', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (982, 23, 'Tangua', '52788', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (983, 33, 'Taraira', '97666', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (984, 2, 'Tarapacá', '91798', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (985, 3, 'Tarazá', '05790', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (986, 19, 'Tarqui', '41791', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (987, 3, 'Tarso', '05792', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (988, 8, 'Tasco', '15790', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (989, 11, 'Tauramena', '85410', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (990, 16, 'Tausa', '25793', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (991, 19, 'Tello', '41799', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (992, 16, 'Tena', '25797', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (993, 21, 'Tenerife', '47798', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (994, 16, 'Tenjo', '25799', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (995, 8, 'Tenza', '15798', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (996, 24, 'Teorama', '54800', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (997, 19, 'Teruel', '41801', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (998, 19, 'Tesalia', '41797', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (999, 16, 'Tibacuy', '25805', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1000, 8, 'Tibaná', '15804', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1001, 8, 'Tibasosa', '15806', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1002, 16, 'Tibirita', '25807', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1003, 24, 'Tibœ', '54810', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1004, 15, 'Tierralta', '23807', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1005, 19, 'Timaná', '41807', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1006, 12, 'Timbío', '19807', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1007, 12, 'Timbiquí', '19809', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1008, 8, 'Tinjacá', '15808', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1009, 8, 'Tipacoque', '15810', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1010, 7, 'Tiquisio', '13810', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1011, 3, 'Titiribí', '05809', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1012, 8, 'Toca', '15814', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1013, 16, 'Tocaima', '25815', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1014, 16, 'Tocancipá', '25817', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1015, 8, 'Togüí', '15816', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1016, 24, 'Toledo', '54820', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1017, 3, 'Toledo', '05819', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1018, 30, 'Tolœ Viejo', '70823', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1019, 29, 'Tona', '68820', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1020, 8, 'Tópaga', '15820', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1021, 16, 'Topaipí', '25823', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1022, 12, 'Toribio', '19821', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1023, 32, 'Toro', '76823', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1024, 8, 'Tota', '15822', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1025, 12, 'Totoró', '19824', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1026, 11, 'Trinidad', '85430', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1027, 32, 'Trujillo', '76828', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1028, 5, 'Tubará', '08832', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1029, 15, 'Tuchín', '23815', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1030, 32, 'Tuluá', '76834', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1031, 8, 'Tunja', '15001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1032, 8, 'Tununguá', '15832', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1033, 23, 'Tœquerres', '52838', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1034, 7, 'Turbaco', '13836', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1035, 7, 'Turbaná', '13838', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1036, 3, 'Turbo', '05837', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1037, 8, 'Turmequé', '15835', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1038, 8, 'Tuta', '15837', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1039, 8, 'Tutazá', '15839', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1040, 16, 'Ubalá', '25839', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1041, 16, 'Ubaque', '25841', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1042, 32, 'Ulloa', '76845', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1043, 8, 'Umbita', '15842', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1044, 16, 'Une', '25845', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1045, 14, 'Unguía', '27800', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1046, 14, 'Unión Panamericana', '27810', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1047, 3, 'Uramita', '05842', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1048, 22, 'Uribe', '50370', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1049, 20, 'Uribia', '44847', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1050, 3, 'Urrao', '05847', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1051, 20, 'Urumita', '44855', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1052, 5, 'Usiacurí', '08849', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1053, 16, 'òtica', '25851', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1054, 3, 'Valdivia', '05854', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1055, 15, 'Valencia', '23855', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1056, 29, 'Valle de San José', '68855', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1057, 31, 'Valle de San Juan', '73854', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1058, 25, 'Valle del Guamuez', '86865', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1059, 13, 'Valledupar', '20001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1060, 3, 'Valparaíso', '05856', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1061, 10, 'Valparaíso', '18860', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1062, 3, 'Vegachí', '05858', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1063, 29, 'Vélez', '68861', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1064, 31, 'Venadillo', '73861', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1065, 3, 'Venecia', '05861', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1066, 16, 'Venecia', '25506', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1067, 8, 'Ventaquemada', '15861', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1068, 16, 'Vergara', '25862', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1069, 32, 'Versalles', '76863', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1070, 29, 'Vetas', '68867', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1071, 16, 'Vianí', '25867', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1072, 9, 'Victoria', '17867', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1073, 3, 'Vigía del Fuerte', '05873', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1074, 32, 'Vijes', '76869', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1075, 24, 'Villa Caro', '54871', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1076, 8, 'Villa de Leyva', '15407', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1077, 16, 'Villa de San Diego de Ubate', '25843', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1078, 24, 'Villa del Rosario', '54874', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1079, 12, 'Villa Rica', '19845', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1080, 25, 'Villagarzón', '86885', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1081, 16, 'Villagómez', '25871', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1082, 31, 'Villahermosa', '73870', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1083, 9, 'Villamaría', '17873', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1084, 20, 'Villanueva', '44874', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1085, 7, 'Villanueva', '13873', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1086, 11, 'Villanueva', '85440', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1087, 29, 'Villanueva', '68872', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1088, 16, 'Villapinzón', '25873', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1089, 31, 'Villarrica', '73873', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1090, 22, 'Villavicencio', '50001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1091, 19, 'Villavieja', '41872', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1092, 16, 'Villeta', '25875', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1093, 16, 'Viotá', '25878', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1094, 8, 'Viracachá', '15879', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1095, 22, 'Vistahermosa', '50711', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1096, 9, 'Viterbo', '17877', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1097, 16, 'Yacopí', '25885', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1098, 23, 'Yacuanquer', '52885', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1099, 19, 'Yaguará', '41885', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1100, 3, 'Yalí', '05885', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1101, 3, 'Yarumal', '05887', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1102, 3, 'Yolombó', '05890', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1103, 3, 'Yondó', '05893', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1104, 11, 'Yopal', '85001', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1105, 32, 'Yotoco', '76890', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1106, 32, 'Yumbo', '76892', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1107, 7, 'Zambrano', '13894', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1108, 29, 'Zapatoca', '68895', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1109, 21, 'Zapayán', '47960', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1110, 3, 'Zaragoza', '05895', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1111, 32, 'Zarzal', '76895', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1112, 8, 'Zetaquira', '15897', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1113, 16, 'Zipacón', '25898', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1114, 16, 'Zipaquirá', '25899', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');
INSERT INTO public.cfg_ciudades VALUES (1115, 21, 'Zona Bananera', '47980', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-02 10:15:23.793462');


--
-- Data for Name: cfg_departamentos; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.cfg_departamentos VALUES (2, 1, 'Amazonas', '91', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (3, 1, 'Antioquia', '05', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (4, 1, 'Arauca', '81', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (5, 1, 'Atlántico', '08', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (6, 1, 'Bogotá D.C.', '11', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (7, 1, 'Bolívar', '13', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (8, 1, 'Boyacá', '15', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (9, 1, 'Caldas', '17', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (10, 1, 'Caquetá', '18', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (11, 1, 'Casanare', '85', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (12, 1, 'Cauca', '19', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (13, 1, 'Cesar', '20', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (14, 1, 'Chocó', '27', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (15, 1, 'Córdoba', '23', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (16, 1, 'Cundinamarca', '25', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (17, 1, 'Guainía', '94', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (18, 1, 'Guaviare', '95', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (19, 1, 'Huila', '41', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (20, 1, 'La Guajira', '44', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (21, 1, 'Magdalena', '47', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (22, 1, 'Meta', '50', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (23, 1, 'Nariño', '52', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (24, 1, 'Norte de Santander', '54', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (25, 1, 'Putumayo', '86', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (26, 1, 'Quindío', '63', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (27, 1, 'Risaralda', '66', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (28, 1, 'San Andrés', '88', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (29, 1, 'Santander', '68', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (30, 1, 'Sucre', '70', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (31, 1, 'Tolima', '73', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (32, 1, 'Valle del Cauca', '76', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (33, 1, 'Vaupés', '97', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (34, 1, 'Vichada', '99', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:17:55.668483');
INSERT INTO public.cfg_departamentos VALUES (35, 2, 'ejemplo', 'ee', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:47:16.721654', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 16:47:16.721654');
INSERT INTO public.cfg_departamentos VALUES (36, 1, 'ejemplo', 'ee', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 15:31:34.841691', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 15:31:34.841691');
INSERT INTO public.cfg_departamentos VALUES (1, 1, 'Amazona', '98', false, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 15:04:21.228774', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-07 15:39:55.347476');


--
-- Data for Name: cfg_lista_valores; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.cfg_lista_valores VALUES (1, 1, 'PAS', 'Pasaporte', NULL, 4, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (2, 1, 'TI', 'Tarjeta de identidad', NULL, 3, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (3, 1, 'CE', 'Cédula de extranjería', NULL, 2, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (4, 1, 'CC', 'Cédula de ciudadanía', NULL, 1, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (5, 2, 'F', 'Femenino', NULL, 2, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (6, 2, 'M', 'Masculino', NULL, 1, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (7, 3, 'AB-', 'AB negativo', NULL, 8, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (8, 3, 'AB+', 'AB positivo', NULL, 7, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (9, 3, 'B-', 'B negativo', NULL, 6, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (10, 3, 'B+', 'B positivo', NULL, 5, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (12, 3, 'A+', 'A positivo', NULL, 3, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (13, 3, 'O-', 'O negativo', NULL, 2, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (14, 3, 'O+', 'O positivo', NULL, 1, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (15, 4, 'VIU', 'Viudo(a)', NULL, 5, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (16, 4, 'SEP', 'Separado(a)', NULL, 4, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (17, 4, 'UL', 'Unión libre', NULL, 3, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (18, 4, 'CAS', 'Casado(a)', NULL, 2, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (19, 4, 'SOL', 'Soltero(a)', NULL, 1, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.cfg_lista_valores VALUES (20, 5, 'LAB', 'Laboral', NULL, 3, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:04:48.321042', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:04:48.321042');
INSERT INTO public.cfg_lista_valores VALUES (21, 5, 'INS', 'Institucional', NULL, 2, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:04:48.321042', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:04:48.321042');
INSERT INTO public.cfg_lista_valores VALUES (22, 5, 'PER', 'Personal', NULL, 1, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:04:48.321042', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:04:48.321042');
INSERT INTO public.cfg_lista_valores VALUES (23, 6, 'AP', 'Aprendizaje', NULL, 5, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918');
INSERT INTO public.cfg_lista_valores VALUES (24, 6, 'PS', 'Prestación de servicios', NULL, 4, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918');
INSERT INTO public.cfg_lista_valores VALUES (25, 6, 'OL', 'Obra o labor', NULL, 3, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918');
INSERT INTO public.cfg_lista_valores VALUES (26, 6, 'TI', 'Término indefinido', NULL, 2, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918');
INSERT INTO public.cfg_lista_valores VALUES (27, 6, 'TF', 'Término fijo', NULL, 1, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:11:11.521918');
INSERT INTO public.cfg_lista_valores VALUES (28, 7, 'EMG', 'Emergencia', NULL, 4, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393');
INSERT INTO public.cfg_lista_valores VALUES (29, 7, 'LAB', 'Laboral', NULL, 3, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393');
INSERT INTO public.cfg_lista_valores VALUES (30, 7, 'FIJ', 'Fijo', NULL, 2, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393');
INSERT INTO public.cfg_lista_valores VALUES (31, 7, 'MOV', 'Móvil', NULL, 1, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393');
INSERT INTO public.cfg_lista_valores VALUES (32, 8, 'COR', 'Correspondencia', NULL, 3, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393');
INSERT INTO public.cfg_lista_valores VALUES (33, 8, 'LAB', 'Laboral', NULL, 2, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393');
INSERT INTO public.cfg_lista_valores VALUES (34, 8, 'RES', 'Residencia', NULL, 1, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393', '00000000-0000-0000-0000-000000000000', '2026-11-19 16:14:14.282393');
INSERT INTO public.cfg_lista_valores VALUES (11, 3, 'A-', 'A negativo', NULL, 4, true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 09:47:55.470532');
INSERT INTO public.cfg_lista_valores VALUES (35, 9, 'SIST-001', 'ejemplo', '888', 8, true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 09:48:38.717904', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 09:48:38.717904');


--
-- Data for Name: cfg_paises; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.cfg_paises VALUES (1, 'Colombia', 'CO', 'COL', '170', '57', '🇨🇴', true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 13:39:18.861197');
INSERT INTO public.cfg_paises VALUES (2, 'Venezuela', 'VE', 'VEN', '862', '+58', '🇻🇪 (ve)', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 13:41:03.6768', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 13:41:03.6768');
INSERT INTO public.cfg_paises VALUES (3, 'ejemplos', 'dd', 'ddd', 'ddd', 'dddd', 'dddd', false, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 13:47:40.506305', '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-01 13:56:00.109251');
INSERT INTO public.cfg_paises VALUES (4, 'Juan', NULL, NULL, NULL, NULL, NULL, true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 11:09:12.410603', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 11:09:12.410603');


--
-- Data for Name: hcm_cargos; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: hcm_contratos; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: hcm_correos; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: hcm_direcciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: hcm_identificaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: hcm_nivel_contribuciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: hcm_personas; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.hcm_personas VALUES ('a809bd3d-644c-426c-b4f0-7a31194eedf7', 'Juan Carlos Pérez Gómez', 'Juan', 'Carlos', 'Pérez', 'Gómez', '1990-05-20', 1, 6, 14, 19, true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-09 14:56:23.15285', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 15:14:59.760169');


--
-- Data for Name: hcm_telefonos; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: hcm_unidades; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: iam_modulos; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.iam_modulos VALUES (64, 'units', 'Units', 'extension', 'list_units', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:28:47.459914');
INSERT INTO public.iam_modulos VALUES (62, 'periods', 'Periods', 'extension', 'list_periods', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:28:55.874756');
INSERT INTO public.iam_modulos VALUES (65, '*', 'Permisos globales', 'public', '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:31:01.246364');
INSERT INTO public.iam_modulos VALUES (67, 'people', 'People', 'extension', 'list_people', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:37.089626');
INSERT INTO public.iam_modulos VALUES (58, 'departamentos', 'Departamentos', 'extension', 'list_departamentos', false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 09:56:00.197504');
INSERT INTO public.iam_modulos VALUES (60, 'modulos', 'Modulos', 'extension', 'list_modulos', false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 09:56:00.197504');
INSERT INTO public.iam_modulos VALUES (61, 'paises', 'Paises', 'extension', 'list_paises', false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 09:56:00.197504');
INSERT INTO public.iam_modulos VALUES (63, 'roles', 'Roles', 'extension', 'list_roles', false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 09:56:00.197504');
INSERT INTO public.iam_modulos VALUES (66, 'usuarios', 'Usuarios', 'extension', 'list_usuarios', false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:29:11.581048', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 09:56:00.197504');
INSERT INTO public.iam_modulos VALUES (59, 'lista_valores', 'Lista Valores', 'extension', 'create_valor', false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 09:57:01.196852');
INSERT INTO public.iam_modulos VALUES (68, 'configuracion', 'Configuracion', 'extension', 'categorias.create_categoria', false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 09:50:28.970099', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 10:14:01.35097');
INSERT INTO public.iam_modulos VALUES (57, 'ciudades', 'Ciudades', 'extension', 'list_ciudades', false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 10:17:30.833307');
INSERT INTO public.iam_modulos VALUES (56, 'categorias', 'Categorias', 'extension', 'list_categorias', false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:22:49.794702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 10:17:35.504853');


--
-- Data for Name: iam_permisos; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.iam_permisos VALUES (495, 68, 'create_categoria', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 10:14:01.35097', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 10:14:01.35097');
INSERT INTO public.iam_permisos VALUES (496, 68, 'edit_categoria', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 10:14:01.35097', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 10:14:01.35097');
INSERT INTO public.iam_permisos VALUES (497, 68, 'list_categorias', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 10:14:01.35097', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 10:14:01.35097');
INSERT INTO public.iam_permisos VALUES (395, 56, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (396, 56, 'create_categoria', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (397, 56, 'edit_categoria', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (398, 56, 'list_categorias', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (399, 57, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (400, 57, 'create_ciudad', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (401, 57, 'edit_ciudad', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (402, 57, 'list_ciudades', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (403, 58, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (404, 58, 'create_departamento', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (405, 58, 'edit_departamento', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (406, 58, 'list_departamentos', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (407, 59, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (408, 59, 'create_valor', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (409, 59, 'editar_valor', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (410, 59, 'lista_valores', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (411, 60, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (412, 60, 'edit_modulo', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (413, 60, 'list_modulos', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (414, 60, 'sync_modules', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (415, 61, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (416, 61, 'create_pais', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (417, 61, 'edit_pais', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (418, 61, 'list_paises', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (419, 62, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (420, 62, 'create_period', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (421, 62, 'edit_period', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (422, 62, 'list_periods', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (423, 63, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (424, 63, 'edit_rol', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (425, 63, 'list_roles', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (426, 64, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (427, 64, 'create_unidad', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (428, 64, 'edit_unidad', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (429, 64, 'list_units', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (430, 65, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:25:13.684618');
INSERT INTO public.iam_permisos VALUES (431, 66, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:29:11.581048', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:29:11.581048');
INSERT INTO public.iam_permisos VALUES (432, 66, 'create_usuario', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:29:11.581048', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:29:11.581048');
INSERT INTO public.iam_permisos VALUES (433, 66, 'edit_usuario', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:29:11.581048', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:29:11.581048');
INSERT INTO public.iam_permisos VALUES (434, 66, 'list_usuarios', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:29:11.581048', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:29:11.581048');
INSERT INTO public.iam_permisos VALUES (435, 67, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833');
INSERT INTO public.iam_permisos VALUES (436, 67, 'change_person_status', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833');
INSERT INTO public.iam_permisos VALUES (437, 67, 'create_person', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833');
INSERT INTO public.iam_permisos VALUES (438, 67, 'edit_person', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833');
INSERT INTO public.iam_permisos VALUES (439, 67, 'list_people', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 11:57:19.439833');
INSERT INTO public.iam_permisos VALUES (440, 68, '*', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 09:50:28.970099', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-10 09:50:28.970099');


--
-- Data for Name: iam_rol_permisos; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.iam_rol_permisos VALUES (36, 5, 426, true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:26:20.176051', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:26:20.176051');
INSERT INTO public.iam_rol_permisos VALUES (37, 5, 419, true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:26:20.176051', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:26:20.176051');
INSERT INTO public.iam_rol_permisos VALUES (38, 4, 430, true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 11:41:24.3434', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 11:41:24.3434');
INSERT INTO public.iam_rol_permisos VALUES (39, 4, 407, false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 11:43:18.571257', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 16:15:22.780019');


--
-- Data for Name: iam_roles; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.iam_roles VALUES (3, 'ESTUDIANTE', 'Estudiante', true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384');
INSERT INTO public.iam_roles VALUES (1, 'ADMIN', 'Administrador del sistema', true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 09:54:01.84235');
INSERT INTO public.iam_roles VALUES (5, 'RRHH', 'Esto es un ejemplo', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:26:20.176051', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:26:20.176051');
INSERT INTO public.iam_roles VALUES (4, 'TIC', 'SOPORTE', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 11:30:50.785817', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 11:41:24.3434');
INSERT INTO public.iam_roles VALUES (2, 'DOCENTE', 'Docente', true, '00000000-0000-0000-0000-000000000000', '2026-11-19 15:56:06.269384', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 11:53:52.95891');


--
-- Data for Name: iam_usuario_roles; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.iam_usuario_roles VALUES (1, '6fc71baa-4506-4def-88ed-95c234df510a', 4, false, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-03 15:12:13.257491', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 09:54:15.543222');
INSERT INTO public.iam_usuario_roles VALUES (2, '6fc71baa-4506-4def-88ed-95c234df510a', 3, false, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-04 09:46:02.435896', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 09:54:15.543222');
INSERT INTO public.iam_usuario_roles VALUES (5, '6fc71baa-4506-4def-88ed-95c234df510a', 5, true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:26:28.757778', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:26:28.757778');
INSERT INTO public.iam_usuario_roles VALUES (4, '6fc71baa-4506-4def-88ed-95c234df510a', 1, false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 09:54:15.543222', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 10:27:23.301876');
INSERT INTO public.iam_usuario_roles VALUES (3, '4656760c-0716-43f4-920e-3772c4956de8', 4, true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-04 09:50:14.565936', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 15:55:34.47');
INSERT INTO public.iam_usuario_roles VALUES (6, 'b68c89b0-61d2-489d-97b8-b7e55f6e1131', 2, true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 16:01:28.782541', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 16:01:28.782541');
INSERT INTO public.iam_usuario_roles VALUES (7, '4656760c-0716-43f4-920e-3772c4956de8', 1, false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-07 15:32:28.720382', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 09:14:27.07877');


--
-- Data for Name: iam_usuarios; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.iam_usuarios VALUES ('4656760c-0716-43f4-920e-3772c4956de8', 'soporte.sgd', '$2b$12$/zkCZYY.n2Brn6lE2raJAOsIFNLxa0jKmPCvGBSTad7N0Bet7ufY6', 'Soporte', 'aprendiz.sgd@usbmed.edu.co', 'avatar/b48838e7bc3047dcbfaaa5c764a366f0.jpg', NULL, NULL, NULL, 'ImFwcmVuZGl6LnNnZEB1c2JtZWQuZWR1LmNvIg.axcY6g.ajvaX4kBAoKBLAdYeSa8cM5PFnY', '2026-12-07 16:36:58', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-12-04 09:49:21.268743', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 09:14:47.118882');
INSERT INTO public.iam_usuarios VALUES ('ebbcc9a4-29f9-4990-b64f-67056c23d2c5', 'ejemplo.sgd', 'scrypt:32768:8:1$RsgjpJhbMfms2AsK$ec90e5b0950304af21cc9b5c7b9704a83a90718b21650529476369c8c07ccb00b99a977efc6264d757e5d1f31af677e03b7567355382dc69ef0081a971fdad9b', 'Juan Carlos Pérez Gómez', 'ejemplo@gmail.com', 'avatar/avatar.png', 'a809bd3d-644c-426c-b4f0-7a31194eedf7', NULL, NULL, NULL, NULL, true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 14:17:15.167531', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 15:10:51.17596');
INSERT INTO public.iam_usuarios VALUES ('f444cb9d-4a18-4efd-992c-dc855bbd9cad', 'ejemplo', 'scrypt:32768:8:1$s5rAI15NWabQMZ1h$dc2e1dfc596ba1e0579ac7594dc6f4e9578eb9fe2abe193b4239bf5af1f21c82b15659256febdff44b228463bcf7d1c4c11c8e76c562e056d8c24c83102bdd8f', 'ejplo', 'ejem@gmail.com', 'avatar/avatar.png', NULL, NULL, NULL, NULL, NULL, true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 15:42:41.958743', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 15:42:41.958743');
INSERT INTO public.iam_usuarios VALUES ('b68c89b0-61d2-489d-97b8-b7e55f6e1131', 'pedro.pedro', 'scrypt:32768:8:1$frvT1MRSRbD4PxQp$e35c4030fd24bff92376dcee9d34d7e7cbb152b76382d9b68261f48f16f594cd5910262ec62265ed304ba47bbae623e8c3edf2021d0001f46b54a2c47eb1a34d', 'Pedros Hernan Games', 'pedro@pedro.com', 'avatar/avatar.png', NULL, NULL, NULL, NULL, NULL, false, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 16:01:28.782541', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-04 16:02:43.442552');
INSERT INTO public.iam_usuarios VALUES ('6fc71baa-4506-4def-88ed-95c234df510a', 'juan.cardenas', '$2b$12$em14NDnUF/1ENUlJCJsGaeo1pme2IKWgxAb9JBnOXFQwQOnHkyckS', 'Juan Guillermo Cardenas Miranda', 'aprendiz.sgd@usbmed.ed', 'avatar/386a7ea77de7483fb2c84955607d3608.jpg', NULL, NULL, NULL, 'ImFwcmVuZGl6LnNnZEB1c2JtZWQuZWR1LmNvIg.axGktQ.VKfH2Y02M9MZ2qwrN0ULXLXTiVA', '2026-12-03 13:19:49', true, '6fc71baa-4506-4def-88ed-95c234df510a', '2026-11-26 16:07:29.213702', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-07 15:30:41.169425');


--
-- Data for Name: sgd_ayuda_pregunta_evaluaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: sgd_categoria_evaluaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: sgd_categoria_periodo_evaluaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: sgd_dimension_evaluaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: sgd_opcion_respuesta; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: sgd_periodo_evaluaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--

INSERT INTO public.sgd_periodo_evaluaciones VALUES (2, 'ejemplo', '2026-12-29', '2026-12-31', true, '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 09:10:56.381953', '4656760c-0716-43f4-920e-3772c4956de8', '2026-12-09 09:10:56.381953');


--
-- Data for Name: sgd_pregunta_evaluaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Data for Name: sgd_tipo_evaluaciones; Type: TABLE DATA; Schema: public; Owner: postgres
--



--
-- Name: cfg_categorias_id_categoria_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cfg_categorias_id_categoria_seq', 9, true);


--
-- Name: cfg_ciudades_id_ciudad_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cfg_ciudades_id_ciudad_seq', 1115, true);


--
-- Name: cfg_departamentos_id_departamento_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cfg_departamentos_id_departamento_seq', 36, true);


--
-- Name: cfg_lista_valores_id_valor_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cfg_lista_valores_id_valor_seq', 35, true);


--
-- Name: cfg_paises_id_pais_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cfg_paises_id_pais_seq', 4, true);


--
-- Name: hcm_cargos_id_cargo_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.hcm_cargos_id_cargo_seq', 1, false);


--
-- Name: hcm_contratos_id_contrato_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.hcm_contratos_id_contrato_seq', 1, false);


--
-- Name: hcm_correos_id_correo_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.hcm_correos_id_correo_seq', 1, false);


--
-- Name: hcm_direcciones_id_direccion_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.hcm_direcciones_id_direccion_seq', 1, false);


--
-- Name: hcm_identificaciones_id_identificacion_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.hcm_identificaciones_id_identificacion_seq', 1, false);


--
-- Name: hcm_nivel_contribuciones_id_nivel_contribucion_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.hcm_nivel_contribuciones_id_nivel_contribucion_seq', 1, false);


--
-- Name: hcm_telefonos_id_telefono_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.hcm_telefonos_id_telefono_seq', 1, false);


--
-- Name: hcm_unidades_id_unidad_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.hcm_unidades_id_unidad_seq', 1, false);


--
-- Name: iam_modulos_id_modulos_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.iam_modulos_id_modulos_seq', 76, true);


--
-- Name: iam_permisos_id_permisos_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.iam_permisos_id_permisos_seq', 497, true);


--
-- Name: iam_rol_permisos_id_rol_permisos_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.iam_rol_permisos_id_rol_permisos_seq', 39, true);


--
-- Name: iam_roles_id_rol_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.iam_roles_id_rol_seq', 5, true);


--
-- Name: iam_usuario_roles_id_usuario_rol_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.iam_usuario_roles_id_usuario_rol_seq', 7, true);


--
-- Name: sgd_ayuda_pregunta_evaluacion_id_ayuda_pregunta_evaluacione_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sgd_ayuda_pregunta_evaluacion_id_ayuda_pregunta_evaluacione_seq', 1, false);


--
-- Name: sgd_categoria_evaluaciones_id_categoria_evaluaciones_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sgd_categoria_evaluaciones_id_categoria_evaluaciones_seq', 1, false);


--
-- Name: sgd_categoria_periodo_evaluac_id_categoria_periodo_evaluaci_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sgd_categoria_periodo_evaluac_id_categoria_periodo_evaluaci_seq', 1, false);


--
-- Name: sgd_dimension_evaluaciones_id_dimension_evaluaciones_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sgd_dimension_evaluaciones_id_dimension_evaluaciones_seq', 1, false);


--
-- Name: sgd_opcion_respuesta_id_opcion_respuesta_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sgd_opcion_respuesta_id_opcion_respuesta_seq', 1, false);


--
-- Name: sgd_periodo_evaluaciones_id_periodo_evaluaciones_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sgd_periodo_evaluaciones_id_periodo_evaluaciones_seq', 2, true);


--
-- Name: sgd_pregunta_evaluaciones_id_pregunta_evaluaciones_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sgd_pregunta_evaluaciones_id_pregunta_evaluaciones_seq', 1, false);


--
-- Name: sgd_tipo_evaluaciones_id_tipo_evaluaciones_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.sgd_tipo_evaluaciones_id_tipo_evaluaciones_seq', 1, false);


--
-- Name: cfg_categorias cfg_categorias_codigo_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_categorias
    ADD CONSTRAINT cfg_categorias_codigo_key UNIQUE (codigo);


--
-- Name: cfg_categorias cfg_categorias_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_categorias
    ADD CONSTRAINT cfg_categorias_nombre_key UNIQUE (nombre);


--
-- Name: cfg_categorias cfg_categorias_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_categorias
    ADD CONSTRAINT cfg_categorias_pkey PRIMARY KEY (id_categoria);


--
-- Name: cfg_ciudades cfg_ciudades_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_ciudades
    ADD CONSTRAINT cfg_ciudades_pkey PRIMARY KEY (id_ciudad);


--
-- Name: cfg_departamentos cfg_departamentos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_departamentos
    ADD CONSTRAINT cfg_departamentos_pkey PRIMARY KEY (id_departamento);


--
-- Name: cfg_lista_valores cfg_lista_valores_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_lista_valores
    ADD CONSTRAINT cfg_lista_valores_pkey PRIMARY KEY (id_valor);


--
-- Name: cfg_paises cfg_paises_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_paises
    ADD CONSTRAINT cfg_paises_nombre_key UNIQUE (nombre);


--
-- Name: cfg_paises cfg_paises_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_paises
    ADD CONSTRAINT cfg_paises_pkey PRIMARY KEY (id_pais);


--
-- Name: hcm_cargos hcm_cargos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_cargos
    ADD CONSTRAINT hcm_cargos_pkey PRIMARY KEY (id_cargo);


--
-- Name: hcm_contratos hcm_contratos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_contratos
    ADD CONSTRAINT hcm_contratos_pkey PRIMARY KEY (id_contrato);


--
-- Name: hcm_correos hcm_correos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_correos
    ADD CONSTRAINT hcm_correos_pkey PRIMARY KEY (id_correo);


--
-- Name: hcm_direcciones hcm_direcciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_direcciones
    ADD CONSTRAINT hcm_direcciones_pkey PRIMARY KEY (id_direccion);


--
-- Name: hcm_identificaciones hcm_identificaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_identificaciones
    ADD CONSTRAINT hcm_identificaciones_pkey PRIMARY KEY (id_identificacion);


--
-- Name: hcm_nivel_contribuciones hcm_nivel_contribuciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_nivel_contribuciones
    ADD CONSTRAINT hcm_nivel_contribuciones_pkey PRIMARY KEY (id_nivel_contribucion);


--
-- Name: hcm_personas hcm_personas_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_personas
    ADD CONSTRAINT hcm_personas_pkey PRIMARY KEY (id_persona);


--
-- Name: hcm_telefonos hcm_telefonos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_telefonos
    ADD CONSTRAINT hcm_telefonos_pkey PRIMARY KEY (id_telefono);


--
-- Name: hcm_unidades hcm_unidades_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_unidades
    ADD CONSTRAINT hcm_unidades_pkey PRIMARY KEY (id_unidad);


--
-- Name: iam_modulos iam_modulos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_modulos
    ADD CONSTRAINT iam_modulos_pkey PRIMARY KEY (id_modulos);


--
-- Name: iam_permisos iam_permisos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_permisos
    ADD CONSTRAINT iam_permisos_pkey PRIMARY KEY (id_permisos);


--
-- Name: iam_rol_permisos iam_rol_permisos_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_rol_permisos
    ADD CONSTRAINT iam_rol_permisos_pkey PRIMARY KEY (id_rol_permisos);


--
-- Name: iam_roles iam_roles_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_roles
    ADD CONSTRAINT iam_roles_nombre_key UNIQUE (nombre);


--
-- Name: iam_roles iam_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_roles
    ADD CONSTRAINT iam_roles_pkey PRIMARY KEY (id_rol);


--
-- Name: iam_usuario_roles iam_usuario_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_usuario_roles
    ADD CONSTRAINT iam_usuario_roles_pkey PRIMARY KEY (id_usuario_rol);


--
-- Name: iam_usuarios iam_usuarios_correo_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_usuarios
    ADD CONSTRAINT iam_usuarios_correo_key UNIQUE (correo);


--
-- Name: iam_usuarios iam_usuarios_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_usuarios
    ADD CONSTRAINT iam_usuarios_pkey PRIMARY KEY (id_usuario);


--
-- Name: iam_usuarios iam_usuarios_usuario_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_usuarios
    ADD CONSTRAINT iam_usuarios_usuario_key UNIQUE (usuario);


--
-- Name: sgd_ayuda_pregunta_evaluaciones sgd_ayuda_pregunta_evaluaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_ayuda_pregunta_evaluaciones
    ADD CONSTRAINT sgd_ayuda_pregunta_evaluaciones_pkey PRIMARY KEY (id_ayuda_pregunta_evaluaciones);


--
-- Name: sgd_categoria_evaluaciones sgd_categoria_evaluaciones_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_categoria_evaluaciones
    ADD CONSTRAINT sgd_categoria_evaluaciones_nombre_key UNIQUE (nombre);


--
-- Name: sgd_categoria_evaluaciones sgd_categoria_evaluaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_categoria_evaluaciones
    ADD CONSTRAINT sgd_categoria_evaluaciones_pkey PRIMARY KEY (id_categoria_evaluaciones);


--
-- Name: sgd_categoria_periodo_evaluaciones sgd_categoria_periodo_evaluaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_categoria_periodo_evaluaciones
    ADD CONSTRAINT sgd_categoria_periodo_evaluaciones_pkey PRIMARY KEY (id_categoria_periodo_evaluaciones);


--
-- Name: sgd_categoria_periodo_evaluaciones sgd_categoria_periodo_unique; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_categoria_periodo_evaluaciones
    ADD CONSTRAINT sgd_categoria_periodo_unique UNIQUE (categoria_evaluacion_id, periodo_evaluacion_id);


--
-- Name: sgd_dimension_evaluaciones sgd_dimension_evaluaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_dimension_evaluaciones
    ADD CONSTRAINT sgd_dimension_evaluaciones_pkey PRIMARY KEY (id_dimension_evaluaciones);


--
-- Name: sgd_dimension_evaluaciones sgd_dimension_nombre_categoria_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_dimension_evaluaciones
    ADD CONSTRAINT sgd_dimension_nombre_categoria_key UNIQUE (nombre, categoria_evaluacion_id);


--
-- Name: sgd_opcion_respuesta sgd_opcion_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_opcion_respuesta
    ADD CONSTRAINT sgd_opcion_nombre_key UNIQUE (pregunta_evaluacion_id, nombre);


--
-- Name: sgd_opcion_respuesta sgd_opcion_respuesta_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_opcion_respuesta
    ADD CONSTRAINT sgd_opcion_respuesta_pkey PRIMARY KEY (id_opcion_respuesta);


--
-- Name: sgd_periodo_evaluaciones sgd_periodo_evaluaciones_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_periodo_evaluaciones
    ADD CONSTRAINT sgd_periodo_evaluaciones_nombre_key UNIQUE (nombre);


--
-- Name: sgd_periodo_evaluaciones sgd_periodo_evaluaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_periodo_evaluaciones
    ADD CONSTRAINT sgd_periodo_evaluaciones_pkey PRIMARY KEY (id_periodo_evaluaciones);


--
-- Name: sgd_pregunta_evaluaciones sgd_pregunta_evaluaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_pregunta_evaluaciones
    ADD CONSTRAINT sgd_pregunta_evaluaciones_pkey PRIMARY KEY (id_pregunta_evaluaciones);


--
-- Name: sgd_tipo_evaluaciones sgd_tipo_evaluaciones_nombre_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_tipo_evaluaciones
    ADD CONSTRAINT sgd_tipo_evaluaciones_nombre_key UNIQUE (nombre);


--
-- Name: sgd_tipo_evaluaciones sgd_tipo_evaluaciones_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_tipo_evaluaciones
    ADD CONSTRAINT sgd_tipo_evaluaciones_pkey PRIMARY KEY (id_tipo_evaluaciones);


--
-- Name: hcm_cargos uq_cargo_codigo; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_cargos
    ADD CONSTRAINT uq_cargo_codigo UNIQUE (codigo);


--
-- Name: cfg_ciudades uq_ciudad_depto_nombre; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_ciudades
    ADD CONSTRAINT uq_ciudad_depto_nombre UNIQUE (id_departamento, nombre);


--
-- Name: hcm_contratos uq_contrato_codigo; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_contratos
    ADD CONSTRAINT uq_contrato_codigo UNIQUE (codigo_contrato);


--
-- Name: hcm_correos uq_correo; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_correos
    ADD CONSTRAINT uq_correo UNIQUE (correo);


--
-- Name: cfg_departamentos uq_departamento_pais_nombre; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_departamentos
    ADD CONSTRAINT uq_departamento_pais_nombre UNIQUE (id_pais, nombre);


--
-- Name: hcm_identificaciones uq_identificacion_tipo_num; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_identificaciones
    ADD CONSTRAINT uq_identificacion_tipo_num UNIQUE (tipo, identificacion);


--
-- Name: hcm_nivel_contribuciones uq_nivel_contribucion_nombre; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_nivel_contribuciones
    ADD CONSTRAINT uq_nivel_contribucion_nombre UNIQUE (nombre);


--
-- Name: hcm_telefonos uq_telefono_persona; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_telefonos
    ADD CONSTRAINT uq_telefono_persona UNIQUE (id_persona, id_pais, numero);


--
-- Name: hcm_unidades uq_unidad_codigo; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_unidades
    ADD CONSTRAINT uq_unidad_codigo UNIQUE (codigo);


--
-- Name: iam_usuario_roles uq_usuario_rol; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_usuario_roles
    ADD CONSTRAINT uq_usuario_rol UNIQUE (id_usuario, id_rol);


--
-- Name: cfg_lista_valores uq_valor_categoria_codigo; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_lista_valores
    ADD CONSTRAINT uq_valor_categoria_codigo UNIQUE (id_categoria, codigo);


--
-- Name: idx_cargos_nivel; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_cargos_nivel ON public.hcm_cargos USING btree (id_nivel_contribucion);


--
-- Name: idx_ciudades_depto; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_ciudades_depto ON public.cfg_ciudades USING btree (id_departamento);


--
-- Name: idx_contratos_cargo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_contratos_cargo ON public.hcm_contratos USING btree (id_cargo);


--
-- Name: idx_contratos_nivel_contribucion; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_contratos_nivel_contribucion ON public.hcm_contratos USING btree (id_nivel_contribucion);


--
-- Name: idx_contratos_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_contratos_persona ON public.hcm_contratos USING btree (id_persona);


--
-- Name: idx_contratos_tipo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_contratos_tipo ON public.hcm_contratos USING btree (tipo);


--
-- Name: idx_contratos_unidad; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_contratos_unidad ON public.hcm_contratos USING btree (id_unidad);


--
-- Name: idx_correos_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_correos_persona ON public.hcm_correos USING btree (id_persona);


--
-- Name: idx_correos_tipo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_correos_tipo ON public.hcm_correos USING btree (tipo_correo);


--
-- Name: idx_deptos_pais; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_deptos_pais ON public.cfg_departamentos USING btree (id_pais);


--
-- Name: idx_direcciones_ciudad; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_direcciones_ciudad ON public.hcm_direcciones USING btree (id_ciudad);


--
-- Name: idx_direcciones_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_direcciones_persona ON public.hcm_direcciones USING btree (id_persona);


--
-- Name: idx_direcciones_tipo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_direcciones_tipo ON public.hcm_direcciones USING btree (tipo_direccion);


--
-- Name: idx_ident_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_ident_persona ON public.hcm_identificaciones USING btree (id_persona);


--
-- Name: idx_personas_lnac; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_personas_lnac ON public.hcm_personas USING btree (l_nacimiento);


--
-- Name: idx_sgd_ayuda_pregunta; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_sgd_ayuda_pregunta ON public.sgd_ayuda_pregunta_evaluaciones USING btree (pregunta_evaluaciones_id);


--
-- Name: idx_sgd_categoria_periodo_categoria; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_sgd_categoria_periodo_categoria ON public.sgd_categoria_periodo_evaluaciones USING btree (categoria_evaluacion_id);


--
-- Name: idx_sgd_categoria_periodo_periodo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_sgd_categoria_periodo_periodo ON public.sgd_categoria_periodo_evaluaciones USING btree (periodo_evaluacion_id);


--
-- Name: idx_sgd_categoria_tipo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_sgd_categoria_tipo ON public.sgd_categoria_evaluaciones USING btree (tipo_evaluacion_id);


--
-- Name: idx_sgd_dimension_categoria; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_sgd_dimension_categoria ON public.sgd_dimension_evaluaciones USING btree (categoria_evaluacion_id);


--
-- Name: idx_sgd_opcion_pregunta; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_sgd_opcion_pregunta ON public.sgd_opcion_respuesta USING btree (pregunta_evaluacion_id);


--
-- Name: idx_sgd_pregunta_dimension; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_sgd_pregunta_dimension ON public.sgd_pregunta_evaluaciones USING btree (dimension_evaluacion_id);


--
-- Name: idx_telefonos_pais; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_telefonos_pais ON public.hcm_telefonos USING btree (id_pais);


--
-- Name: idx_telefonos_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_telefonos_persona ON public.hcm_telefonos USING btree (id_persona);


--
-- Name: idx_telefonos_tipo; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_telefonos_tipo ON public.hcm_telefonos USING btree (tipo_telefono);


--
-- Name: idx_unidades_supervisor; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_unidades_supervisor ON public.hcm_unidades USING btree (id_supervisor);


--
-- Name: idx_ur_rol; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_ur_rol ON public.iam_usuario_roles USING btree (id_rol);


--
-- Name: idx_usuarios_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_usuarios_persona ON public.iam_usuarios USING btree (id_persona);


--
-- Name: idx_valores_categoria; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_valores_categoria ON public.cfg_lista_valores USING btree (id_categoria);


--
-- Name: uq_correo_principal_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_correo_principal_persona ON public.hcm_correos USING btree (id_persona) WHERE principal;


--
-- Name: uq_direccion_principal_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_direccion_principal_persona ON public.hcm_direcciones USING btree (id_persona) WHERE principal;


--
-- Name: uq_ident_principal_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_ident_principal_persona ON public.hcm_identificaciones USING btree (id_persona) WHERE principal;


--
-- Name: uq_telefono_principal_persona; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX uq_telefono_principal_persona ON public.hcm_telefonos USING btree (id_persona) WHERE principal;


--
-- Name: cfg_categorias trg_cfg_categorias_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_cfg_categorias_updated BEFORE UPDATE ON public.cfg_categorias FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: cfg_ciudades trg_cfg_ciudades_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_cfg_ciudades_updated BEFORE UPDATE ON public.cfg_ciudades FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: cfg_departamentos trg_cfg_departamentos_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_cfg_departamentos_updated BEFORE UPDATE ON public.cfg_departamentos FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: cfg_lista_valores trg_cfg_lista_valores_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_cfg_lista_valores_updated BEFORE UPDATE ON public.cfg_lista_valores FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: cfg_paises trg_cfg_paises_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_cfg_paises_updated BEFORE UPDATE ON public.cfg_paises FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_cargos trg_hcm_cargos_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_cargos_updated BEFORE UPDATE ON public.hcm_cargos FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_contratos trg_hcm_contratos_limite; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_contratos_limite BEFORE INSERT OR UPDATE ON public.hcm_contratos FOR EACH ROW EXECUTE FUNCTION public.fn_limite_contratos_activos();


--
-- Name: hcm_contratos trg_hcm_contratos_unidad_nivel; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_contratos_unidad_nivel BEFORE INSERT OR UPDATE ON public.hcm_contratos FOR EACH ROW EXECUTE FUNCTION public.fn_contrato_misma_unidad_nivel();


--
-- Name: hcm_contratos trg_hcm_contratos_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_contratos_updated BEFORE UPDATE ON public.hcm_contratos FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_correos trg_hcm_correos_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_correos_updated BEFORE UPDATE ON public.hcm_correos FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_direcciones trg_hcm_direcciones_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_direcciones_updated BEFORE UPDATE ON public.hcm_direcciones FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_identificaciones trg_hcm_identificaciones_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_identificaciones_updated BEFORE UPDATE ON public.hcm_identificaciones FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_nivel_contribuciones trg_hcm_nivel_contribuciones_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_nivel_contribuciones_updated BEFORE UPDATE ON public.hcm_nivel_contribuciones FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_personas trg_hcm_personas_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_personas_updated BEFORE UPDATE ON public.hcm_personas FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_telefonos trg_hcm_telefonos_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_telefonos_updated BEFORE UPDATE ON public.hcm_telefonos FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_unidades trg_hcm_unidades_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_hcm_unidades_updated BEFORE UPDATE ON public.hcm_unidades FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: iam_modulos trg_iam_modulos_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_iam_modulos_updated BEFORE UPDATE ON public.iam_modulos FOR EACH ROW EXECUTE FUNCTION public.set_updated_date();


--
-- Name: iam_permisos trg_iam_permisos_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_iam_permisos_updated BEFORE UPDATE ON public.iam_permisos FOR EACH ROW EXECUTE FUNCTION public.set_updated_date();


--
-- Name: iam_rol_permisos trg_iam_rol_permisos_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_iam_rol_permisos_updated BEFORE UPDATE ON public.iam_rol_permisos FOR EACH ROW EXECUTE FUNCTION public.set_updated_date();


--
-- Name: iam_roles trg_iam_roles_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_iam_roles_updated BEFORE UPDATE ON public.iam_roles FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: iam_usuario_roles trg_iam_usuario_roles_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_iam_usuario_roles_updated BEFORE UPDATE ON public.iam_usuario_roles FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: iam_usuarios trg_iam_usuarios_updated; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_iam_usuarios_updated BEFORE UPDATE ON public.iam_usuarios FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_date();


--
-- Name: hcm_cargos fk_cargo_nivel; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_cargos
    ADD CONSTRAINT fk_cargo_nivel FOREIGN KEY (id_nivel_contribucion) REFERENCES public.hcm_nivel_contribuciones(id_nivel_contribucion);


--
-- Name: cfg_ciudades fk_ciudad_depto; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_ciudades
    ADD CONSTRAINT fk_ciudad_depto FOREIGN KEY (id_departamento) REFERENCES public.cfg_departamentos(id_departamento);


--
-- Name: hcm_contratos fk_contrato_cargo; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_contratos
    ADD CONSTRAINT fk_contrato_cargo FOREIGN KEY (id_cargo) REFERENCES public.hcm_cargos(id_cargo);


--
-- Name: hcm_contratos fk_contrato_nivel_contribucion; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_contratos
    ADD CONSTRAINT fk_contrato_nivel_contribucion FOREIGN KEY (id_nivel_contribucion) REFERENCES public.hcm_nivel_contribuciones(id_nivel_contribucion);


--
-- Name: hcm_contratos fk_contrato_persona; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_contratos
    ADD CONSTRAINT fk_contrato_persona FOREIGN KEY (id_persona) REFERENCES public.hcm_personas(id_persona);


--
-- Name: hcm_contratos fk_contrato_tipo; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_contratos
    ADD CONSTRAINT fk_contrato_tipo FOREIGN KEY (tipo) REFERENCES public.cfg_lista_valores(id_valor);


--
-- Name: hcm_contratos fk_contrato_unidad; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_contratos
    ADD CONSTRAINT fk_contrato_unidad FOREIGN KEY (id_unidad) REFERENCES public.hcm_unidades(id_unidad);


--
-- Name: hcm_correos fk_correo_persona; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_correos
    ADD CONSTRAINT fk_correo_persona FOREIGN KEY (id_persona) REFERENCES public.hcm_personas(id_persona);


--
-- Name: hcm_correos fk_correo_tipo; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_correos
    ADD CONSTRAINT fk_correo_tipo FOREIGN KEY (tipo_correo) REFERENCES public.cfg_lista_valores(id_valor);


--
-- Name: cfg_departamentos fk_depto_pais; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_departamentos
    ADD CONSTRAINT fk_depto_pais FOREIGN KEY (id_pais) REFERENCES public.cfg_paises(id_pais);


--
-- Name: hcm_direcciones fk_direccion_ciudad; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_direcciones
    ADD CONSTRAINT fk_direccion_ciudad FOREIGN KEY (id_ciudad) REFERENCES public.cfg_ciudades(id_ciudad);


--
-- Name: hcm_direcciones fk_direccion_persona; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_direcciones
    ADD CONSTRAINT fk_direccion_persona FOREIGN KEY (id_persona) REFERENCES public.hcm_personas(id_persona);


--
-- Name: hcm_direcciones fk_direccion_tipo; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_direcciones
    ADD CONSTRAINT fk_direccion_tipo FOREIGN KEY (tipo_direccion) REFERENCES public.cfg_lista_valores(id_valor);


--
-- Name: hcm_identificaciones fk_ident_lexpedicion; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_identificaciones
    ADD CONSTRAINT fk_ident_lexpedicion FOREIGN KEY (l_expedicion) REFERENCES public.cfg_ciudades(id_ciudad);


--
-- Name: hcm_identificaciones fk_ident_persona; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_identificaciones
    ADD CONSTRAINT fk_ident_persona FOREIGN KEY (id_persona) REFERENCES public.hcm_personas(id_persona);


--
-- Name: hcm_identificaciones fk_ident_tipo; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_identificaciones
    ADD CONSTRAINT fk_ident_tipo FOREIGN KEY (tipo) REFERENCES public.cfg_lista_valores(id_valor);


--
-- Name: hcm_personas fk_persona_ecivil; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_personas
    ADD CONSTRAINT fk_persona_ecivil FOREIGN KEY (estado_civil) REFERENCES public.cfg_lista_valores(id_valor);


--
-- Name: hcm_personas fk_persona_genero; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_personas
    ADD CONSTRAINT fk_persona_genero FOREIGN KEY (genero) REFERENCES public.cfg_lista_valores(id_valor);


--
-- Name: hcm_personas fk_persona_gsrh; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_personas
    ADD CONSTRAINT fk_persona_gsrh FOREIGN KEY (gs_rh) REFERENCES public.cfg_lista_valores(id_valor);


--
-- Name: hcm_personas fk_persona_lnacimiento; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_personas
    ADD CONSTRAINT fk_persona_lnacimiento FOREIGN KEY (l_nacimiento) REFERENCES public.cfg_ciudades(id_ciudad);


--
-- Name: hcm_telefonos fk_telefono_pais; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_telefonos
    ADD CONSTRAINT fk_telefono_pais FOREIGN KEY (id_pais) REFERENCES public.cfg_paises(id_pais);


--
-- Name: hcm_telefonos fk_telefono_persona; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_telefonos
    ADD CONSTRAINT fk_telefono_persona FOREIGN KEY (id_persona) REFERENCES public.hcm_personas(id_persona);


--
-- Name: hcm_telefonos fk_telefono_tipo; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_telefonos
    ADD CONSTRAINT fk_telefono_tipo FOREIGN KEY (tipo_telefono) REFERENCES public.cfg_lista_valores(id_valor);


--
-- Name: hcm_unidades fk_unidad_supervisor; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hcm_unidades
    ADD CONSTRAINT fk_unidad_supervisor FOREIGN KEY (id_supervisor) REFERENCES public.hcm_personas(id_persona);


--
-- Name: iam_usuario_roles fk_ur_rol; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_usuario_roles
    ADD CONSTRAINT fk_ur_rol FOREIGN KEY (id_rol) REFERENCES public.iam_roles(id_rol);


--
-- Name: iam_usuario_roles fk_ur_usuario; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_usuario_roles
    ADD CONSTRAINT fk_ur_usuario FOREIGN KEY (id_usuario) REFERENCES public.iam_usuarios(id_usuario);


--
-- Name: iam_usuarios fk_usuario_persona; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_usuarios
    ADD CONSTRAINT fk_usuario_persona FOREIGN KEY (id_persona) REFERENCES public.hcm_personas(id_persona);


--
-- Name: cfg_lista_valores fk_valor_categoria; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cfg_lista_valores
    ADD CONSTRAINT fk_valor_categoria FOREIGN KEY (id_categoria) REFERENCES public.cfg_categorias(id_categoria);


--
-- Name: iam_permisos iam_permisos_modulo_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_permisos
    ADD CONSTRAINT iam_permisos_modulo_id_fkey FOREIGN KEY (modulo_id) REFERENCES public.iam_modulos(id_modulos);


--
-- Name: iam_rol_permisos iam_rol_permisos_permiso_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_rol_permisos
    ADD CONSTRAINT iam_rol_permisos_permiso_id_fkey FOREIGN KEY (permiso_id) REFERENCES public.iam_permisos(id_permisos);


--
-- Name: iam_rol_permisos iam_rol_permisos_rol_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.iam_rol_permisos
    ADD CONSTRAINT iam_rol_permisos_rol_id_fkey FOREIGN KEY (rol_id) REFERENCES public.iam_roles(id_rol);


--
-- Name: sgd_ayuda_pregunta_evaluaciones sgd_ayuda_pregunta_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_ayuda_pregunta_evaluaciones
    ADD CONSTRAINT sgd_ayuda_pregunta_fkey FOREIGN KEY (pregunta_evaluaciones_id) REFERENCES public.sgd_pregunta_evaluaciones(id_pregunta_evaluaciones) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sgd_categoria_periodo_evaluaciones sgd_categoria_periodo_categoria_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_categoria_periodo_evaluaciones
    ADD CONSTRAINT sgd_categoria_periodo_categoria_fkey FOREIGN KEY (categoria_evaluacion_id) REFERENCES public.sgd_categoria_evaluaciones(id_categoria_evaluaciones) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sgd_categoria_periodo_evaluaciones sgd_categoria_periodo_periodo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_categoria_periodo_evaluaciones
    ADD CONSTRAINT sgd_categoria_periodo_periodo_fkey FOREIGN KEY (periodo_evaluacion_id) REFERENCES public.sgd_periodo_evaluaciones(id_periodo_evaluaciones) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sgd_categoria_evaluaciones sgd_categoria_tipo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_categoria_evaluaciones
    ADD CONSTRAINT sgd_categoria_tipo_fkey FOREIGN KEY (tipo_evaluacion_id) REFERENCES public.sgd_tipo_evaluaciones(id_tipo_evaluaciones) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sgd_dimension_evaluaciones sgd_dimension_categoria_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_dimension_evaluaciones
    ADD CONSTRAINT sgd_dimension_categoria_fkey FOREIGN KEY (categoria_evaluacion_id) REFERENCES public.sgd_categoria_evaluaciones(id_categoria_evaluaciones) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sgd_opcion_respuesta sgd_opcion_pregunta_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_opcion_respuesta
    ADD CONSTRAINT sgd_opcion_pregunta_fkey FOREIGN KEY (pregunta_evaluacion_id) REFERENCES public.sgd_pregunta_evaluaciones(id_pregunta_evaluaciones) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- Name: sgd_pregunta_evaluaciones sgd_pregunta_dimension_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sgd_pregunta_evaluaciones
    ADD CONSTRAINT sgd_pregunta_dimension_fkey FOREIGN KEY (dimension_evaluacion_id) REFERENCES public.sgd_dimension_evaluaciones(id_dimension_evaluaciones) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

\unrestrict VsHtWdDgqG24CH8ox6inekpo6b5dHq0Hlw2vGdG7kW7G8FdfzCbnuGVp272EJWH

