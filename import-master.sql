DROP VIEW  IF EXISTS price_trends;
DROP VIEW  IF EXISTS flattened_categories;
DROP VIEW  IF EXISTS flattened_observations;
DROP VIEW  IF EXISTS flattened_products;
DROP TABLE IF EXISTS price_observations CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS brands CASCADE;
DROP TABLE IF EXISTS manufacturers CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS retailers CASCADE;
DROP TABLE IF EXISTS sql_insights CASCADE;

-- =============================================================================
-- DIMENSION TABLES (reference data, UUID primary keys)
-- =============================================================================

CREATE TABLE retailers (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name        VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE categories (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    parent_id   UUID REFERENCES categories(id),
    name        VARCHAR(200) NOT NULL UNIQUE
);

CREATE TABLE manufacturers (
    id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name        VARCHAR(255) NOT NULL UNIQUE
);

CREATE TABLE brands (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    manufacturer_id UUID NOT NULL REFERENCES manufacturers(id),
    name            VARCHAR(255) NOT NULL,
    UNIQUE (name, manufacturer_id)
);

CREATE TABLE products (
    id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ean              VARCHAR(20) NOT NULL UNIQUE,
    category_id      UUID NOT NULL REFERENCES categories(id),
    manufacturer_id  UUID NOT NULL REFERENCES manufacturers(id),
    brand_id         UUID NOT NULL REFERENCES brands(id),
    product_title    VARCHAR(255) NOT NULL,
    image_url        VARCHAR(512),
    updated_at       TIMESTAMPTZ DEFAULT now()
);

-- =============================================================================
-- FACT TABLE (one row per product per retailer per date)
-- =============================================================================

CREATE TABLE price_observations (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id              UUID NOT NULL REFERENCES products(id),
    retailer_id             UUID NOT NULL REFERENCES retailers(id),
    "year"                  INTEGER NOT NULL,
    "month"                 INTEGER NOT NULL,
    "day"                   INTEGER NOT NULL,
    "date"                  DATE NOT NULL,
    base_price              NUMERIC(10, 2) NOT NULL,
    shelf_price             NUMERIC(10, 2) NOT NULL,
    promoted_price          NUMERIC(10, 2) NOT NULL,
    on_promotion            BOOLEAN NOT NULL DEFAULT FALSE,
    multibuy_quantity       INTEGER DEFAULT NULL,
    multibuy_price_total    NUMERIC(10, 2) DEFAULT NULL,
    multibuy_price_per_unit NUMERIC(10, 2) DEFAULT NULL,
    promotion_description   TEXT,
    UNIQUE (product_id, retailer_id, date)
);

-- =============================================================================
-- SQL INSIGHTS TABLE (one row per insight)
-- =============================================================================

CREATE TABLE public.sql_insights (
    "id"          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "serial"      SERIAL UNIQUE,
    "description" VARCHAR(1000),
    "sql"         TEXT
);

-- =============================================================================
-- INDEXES
-- =============================================================================

CREATE INDEX idx_price_obs_date ON price_observations (date);
CREATE INDEX idx_price_obs_retailer_date ON price_observations (retailer_id, date);
CREATE INDEX idx_price_obs_product ON price_observations (product_id);
CREATE INDEX idx_products_category ON products (category_id);
CREATE INDEX idx_products_ean ON products (ean);
CREATE INDEX idx_price_obs_product_date ON price_observations (product_id, "date");
CREATE INDEX idx_products_manufacturer ON products (manufacturer_id);
CREATE INDEX idx_products_brand ON products (brand_id);
CREATE INDEX idx_brands_manufacturer ON brands (manufacturer_id);
CREATE INDEX idx_categories_parent ON categories (parent_id);

-- =============================================================================
-- INSERT DATA
-- =============================================================================

INSERT INTO retailers (name) SELECT DISTINCT retailer FROM products_raw ON CONFLICT (name) DO NOTHING;

INSERT INTO categories (name) SELECT DISTINCT category FROM products_raw ON CONFLICT (name) DO NOTHING;

INSERT INTO manufacturers (name) SELECT DISTINCT manufacturer FROM products_raw ON CONFLICT (name) DO NOTHING;

INSERT INTO brands (manufacturer_id, name)
SELECT DISTINCT
    m.id AS manufacturer_id,
    pr.brand
FROM products_raw pr
JOIN manufacturers m ON m.name = pr.manufacturer
ON CONFLICT (manufacturer_id, name) DO NOTHING;

INSERT INTO products (ean, category_id, manufacturer_id, brand_id, product_title, image_url)
SELECT
    pr.ean,
    c.id AS category_id,
    m.id AS manufacturer_id,
    b.id AS brand_id,
    pr.product_title,
    pr.image AS image_url
FROM (
    SELECT DISTINCT ON (ean)
        ean, category, manufacturer, brand, product_title, image
    FROM products_raw
    ORDER BY ean, date DESC
) pr
JOIN categories c ON c.name = pr.category
JOIN manufacturers m ON m.name = pr.manufacturer
JOIN brands b ON b.name = pr.brand AND b.manufacturer_id = m.id
ON CONFLICT (ean) DO NOTHING;

INSERT INTO price_observations (product_id, retailer_id, "year", "month", "day", "date", base_price, shelf_price, promoted_price, on_promotion, promotion_description)
SELECT
    p.id AS product_id,
    r.id AS retailer_id,
    EXTRACT(YEAR FROM pr.date)::INTEGER AS "year",
    EXTRACT(MONTH FROM pr.date)::INTEGER AS "month",
    EXTRACT(DAY FROM pr.date)::INTEGER AS "day",
    pr.date,
    pr.base_price,
    pr.shelf_price,
    pr.promoted_price,
    pr.on_promotion,
    pr.promotion_description
FROM products_raw pr
JOIN products p ON p.ean = pr.ean
JOIN retailers r ON r.name = pr.retailer
ON CONFLICT (product_id, retailer_id, date) DO NOTHING;

-- =============================================================================
-- CREATE VIEW
-- =============================================================================

CREATE OR REPLACE VIEW public.flattened_products AS
    SELECT
        p.id,
        p.ean,
        c.name   AS category,
        m.name   AS manufacturer,
        b.name   AS brand,
        p.product_title,
        p.image_url,
        p.updated_at
    FROM public.products p
    JOIN public.categories c     ON c.id = p.category_id
    JOIN public.manufacturers m ON m.id = p.manufacturer_id
    JOIN public.brands b        ON b.id = p.brand_id;

CREATE OR REPLACE VIEW public.flattened_observations AS
    SELECT
        po.id,
        po.date,
        r.name   AS retailer,
        p.ean,
        c.name   AS category,
        m.name   AS manufacturer,
        b.name   AS brand,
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
    FROM price_observations po
    JOIN products p ON p.id = po.product_id
    JOIN retailers r ON r.id = po.retailer_id
    JOIN categories c ON c.id = p.category_id
    JOIN manufacturers m ON m.id = p.manufacturer_id
    JOIN brands b ON b.id = p.brand_id;

CREATE OR REPLACE VIEW public.flattened_categories AS
    WITH RECURSIVE cat_tree AS (
        -- Base: root categories (no parent)
        SELECT
            id,
            name,
            1 AS level,
            ARRAY[name]::text[] AS path,
            parent_id,
            ARRAY[]::uuid[] AS ancestors
        FROM public.categories
        WHERE parent_id IS NULL

        UNION ALL

        -- Recursive: children
        SELECT
            c.id,
            c.name,
            ct.level + 1 AS level,
            ct.path || c.name AS path,
            c.parent_id,
            ct.ancestors || ct.id AS ancestors
        FROM public.categories c
        JOIN cat_tree ct ON c.parent_id = ct.id
        )
        SELECT
        id,
        name,
        level,
        path,
        parent_id,
        ancestors
        FROM cat_tree;

CREATE OR REPLACE VIEW public.price_trends AS
    SELECT
    product_id,
    date,
    retailer_id,
    SUM(shelf_price) AS price
    FROM public.price_observations
    GROUP BY product_id, date, retailer_id
    ORDER BY product_id, date, retailer_id;