CREATE TABLE products_raw (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    "date"          DATE NOT NULL,
    retailer        VARCHAR(100) NOT NULL,
    ean             VARCHAR(20) NOT NULL,
    category        VARCHAR(200) NOT NULL,
    manufacturer    VARCHAR(255) NOT NULL,
    brand           VARCHAR(255) NOT NULL,
    product_title   VARCHAR(255) NOT NULL,
    "image"         VARCHAR(255),
    on_promotion    BOOLEAN NOT NULL DEFAULT FALSE,
    promotion_description TEXT,
    base_price      NUMERIC(10, 2) NOT NULL,
    shelf_price     NUMERIC(10, 2) NOT NULL,
    promoted_price  NUMERIC(10, 2) NOT NULL
);

\copy products_raw (date, retailer, ean, category, manufacturer, brand, product_title, image, on_promotion, promotion_description, base_price, shelf_price, promoted_price) FROM 'sample-data.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- psql -h 127.0.0.1 -U postgres -c "SELECT * FROM products_raw";