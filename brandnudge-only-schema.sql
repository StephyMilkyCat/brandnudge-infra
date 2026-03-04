--
-- PostgreSQL database dump
--

\restrict m4MJLuQHzYSROUvhQXKBX7QpF6FS6flaW300jhb9rookaGRJuPtgmnV63wdEPRh

-- Dumped from database version 18.3 (Debian 18.3-1.pgdg13+1)
-- Dumped by pg_dump version 18.2 (Homebrew)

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

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: brands; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.brands (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    manufacturer_id uuid NOT NULL,
    name character varying(255) NOT NULL
);


ALTER TABLE public.brands OWNER TO postgres;

--
-- Name: categories; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    parent_id uuid,
    name character varying(200) NOT NULL
);


ALTER TABLE public.categories OWNER TO postgres;

--
-- Name: flattened_categories; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.flattened_categories AS
 WITH RECURSIVE cat_tree AS (
         SELECT categories.id,
            categories.name,
            1 AS level,
            ARRAY[(categories.name)::text] AS path,
            categories.parent_id,
            ARRAY[]::uuid[] AS ancestors
           FROM public.categories
          WHERE (categories.parent_id IS NULL)
        UNION ALL
         SELECT c.id,
            c.name,
            (ct.level + 1) AS level,
            (ct.path || (c.name)::text) AS path,
            c.parent_id,
            (ct.ancestors || ct.id) AS ancestors
           FROM (public.categories c
             JOIN cat_tree ct ON ((c.parent_id = ct.id)))
        )
 SELECT id,
    name,
    level,
    path,
    parent_id,
    ancestors
   FROM cat_tree;


ALTER VIEW public.flattened_categories OWNER TO postgres;

--
-- Name: manufacturers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.manufacturers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(255) NOT NULL
);


ALTER TABLE public.manufacturers OWNER TO postgres;

--
-- Name: price_observations; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.price_observations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    product_id uuid NOT NULL,
    retailer_id uuid NOT NULL,
    year integer NOT NULL,
    month integer NOT NULL,
    day integer NOT NULL,
    date date NOT NULL,
    base_price numeric(10,2) NOT NULL,
    shelf_price numeric(10,2) NOT NULL,
    promoted_price numeric(10,2) NOT NULL,
    on_promotion boolean DEFAULT false NOT NULL,
    multibuy_quantity numeric(2,1) DEFAULT NULL::numeric,
    multibuy_price_total numeric(10,2) DEFAULT NULL::numeric,
    multibuy_price_per_unit numeric(10,2) DEFAULT NULL::numeric,
    promotion_description text
);


ALTER TABLE public.price_observations OWNER TO postgres;

--
-- Name: products; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.products (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    ean character varying(20) NOT NULL,
    category_id uuid NOT NULL,
    manufacturer_id uuid NOT NULL,
    brand_id uuid NOT NULL,
    product_title character varying(255) NOT NULL,
    image_url character varying(512),
    updated_at timestamp with time zone DEFAULT now()
);


ALTER TABLE public.products OWNER TO postgres;

--
-- Name: retailers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.retailers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(100) NOT NULL
);


ALTER TABLE public.retailers OWNER TO postgres;

--
-- Name: flattened_observations; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.flattened_observations AS
 SELECT po.id,
    po.date,
    r.name AS retailer,
    p.ean,
    c.name AS category,
    m.name AS manufacturer,
    b.name AS brand,
    p.product_title,
    p.image_url AS image,
    po.base_price,
    po.shelf_price,
    po.promoted_price,
    po.on_promotion,
    po.multibuy_quantity,
    po.multibuy_price_total,
    po.multibuy_price_per_unit,
    po.promotion_description
   FROM (((((public.price_observations po
     JOIN public.products p ON ((p.id = po.product_id)))
     JOIN public.retailers r ON ((r.id = po.retailer_id)))
     JOIN public.categories c ON ((c.id = p.category_id)))
     JOIN public.manufacturers m ON ((m.id = p.manufacturer_id)))
     JOIN public.brands b ON ((b.id = p.brand_id)));


ALTER VIEW public.flattened_observations OWNER TO postgres;

--
-- Name: flattened_products; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.flattened_products AS
 SELECT p.id,
    p.ean,
    c.name AS category,
    m.name AS manufacturer,
    b.name AS brand,
    p.product_title,
    p.image_url,
    p.updated_at
   FROM (((public.products p
     JOIN public.categories c ON ((c.id = p.category_id)))
     JOIN public.manufacturers m ON ((m.id = p.manufacturer_id)))
     JOIN public.brands b ON ((b.id = p.brand_id)));


ALTER VIEW public.flattened_products OWNER TO postgres;

--
-- Name: price_trends; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.price_trends AS
 SELECT product_id,
    date,
    retailer_id,
    sum(shelf_price) AS price
   FROM public.price_observations
  GROUP BY product_id, date, retailer_id
  ORDER BY product_id, date, retailer_id;


ALTER VIEW public.price_trends OWNER TO postgres;

--
-- Name: products_raw; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.products_raw (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    date date NOT NULL,
    retailer character varying(100) NOT NULL,
    ean character varying(20) NOT NULL,
    category character varying(200) NOT NULL,
    manufacturer character varying(255) NOT NULL,
    brand character varying(255) NOT NULL,
    product_title character varying(255) NOT NULL,
    image character varying(255),
    on_promotion boolean DEFAULT false NOT NULL,
    promotion_description text,
    base_price numeric(10,2) NOT NULL,
    shelf_price numeric(10,2) NOT NULL,
    promoted_price numeric(10,2) NOT NULL
);


ALTER TABLE public.products_raw OWNER TO postgres;

--
-- Name: sql_insights; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sql_insights (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    serial integer NOT NULL,
    description character varying(1000),
    sql text
);


ALTER TABLE public.sql_insights OWNER TO postgres;

--
-- Name: sql_insights_serial_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.sql_insights_serial_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.sql_insights_serial_seq OWNER TO postgres;

--
-- Name: sql_insights_serial_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.sql_insights_serial_seq OWNED BY public.sql_insights.serial;


--
-- Name: sql_insights serial; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sql_insights ALTER COLUMN serial SET DEFAULT nextval('public.sql_insights_serial_seq'::regclass);


--
-- Name: brands brands_name_manufacturer_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.brands
    ADD CONSTRAINT brands_name_manufacturer_id_key UNIQUE (name, manufacturer_id);


--
-- Name: brands brands_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.brands
    ADD CONSTRAINT brands_pkey PRIMARY KEY (id);


--
-- Name: categories categories_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_name_key UNIQUE (name);


--
-- Name: categories categories_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_pkey PRIMARY KEY (id);


--
-- Name: manufacturers manufacturers_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.manufacturers
    ADD CONSTRAINT manufacturers_name_key UNIQUE (name);


--
-- Name: manufacturers manufacturers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.manufacturers
    ADD CONSTRAINT manufacturers_pkey PRIMARY KEY (id);


--
-- Name: price_observations price_observations_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.price_observations
    ADD CONSTRAINT price_observations_pkey PRIMARY KEY (id);


--
-- Name: price_observations price_observations_product_id_retailer_id_date_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.price_observations
    ADD CONSTRAINT price_observations_product_id_retailer_id_date_key UNIQUE (product_id, retailer_id, date);


--
-- Name: products products_ean_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_ean_key UNIQUE (ean);


--
-- Name: products products_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (id);


--
-- Name: products_raw products_raw_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.products_raw
    ADD CONSTRAINT products_raw_pkey PRIMARY KEY (id);


--
-- Name: retailers retailers_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.retailers
    ADD CONSTRAINT retailers_name_key UNIQUE (name);


--
-- Name: retailers retailers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.retailers
    ADD CONSTRAINT retailers_pkey PRIMARY KEY (id);


--
-- Name: sql_insights sql_insights_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sql_insights
    ADD CONSTRAINT sql_insights_pkey PRIMARY KEY (id);


--
-- Name: sql_insights sql_insights_serial_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sql_insights
    ADD CONSTRAINT sql_insights_serial_key UNIQUE (serial);


--
-- Name: idx_brands_manufacturer; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_brands_manufacturer ON public.brands USING btree (manufacturer_id);


--
-- Name: idx_categories_parent; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_categories_parent ON public.categories USING btree (parent_id);


--
-- Name: idx_products_brand; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_products_brand ON public.products USING btree (brand_id);


--
-- Name: idx_products_category; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_products_category ON public.products USING btree (category_id);


--
-- Name: idx_products_ean; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_products_ean ON public.products USING btree (ean);


--
-- Name: idx_products_manufacturer; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_products_manufacturer ON public.products USING btree (manufacturer_id);


--
-- Name: brands brands_manufacturer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.brands
    ADD CONSTRAINT brands_manufacturer_id_fkey FOREIGN KEY (manufacturer_id) REFERENCES public.manufacturers(id);


--
-- Name: categories categories_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.categories(id);


--
-- Name: price_observations price_observations_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.price_observations
    ADD CONSTRAINT price_observations_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);


--
-- Name: price_observations price_observations_retailer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.price_observations
    ADD CONSTRAINT price_observations_retailer_id_fkey FOREIGN KEY (retailer_id) REFERENCES public.retailers(id);


--
-- Name: products products_brand_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_brand_id_fkey FOREIGN KEY (brand_id) REFERENCES public.brands(id);


--
-- Name: products products_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.categories(id);


--
-- Name: products products_manufacturer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_manufacturer_id_fkey FOREIGN KEY (manufacturer_id) REFERENCES public.manufacturers(id);


--
-- PostgreSQL database dump complete
--

\unrestrict m4MJLuQHzYSROUvhQXKBX7QpF6FS6flaW300jhb9rookaGRJuPtgmnV63wdEPRh

