UPDATE price_observations
SET 
    multibuy_quantity = (substring(promotion_description FROM '(\d+)')::numeric),
    multibuy_price_total = (substring(promotion_description FROM '£(\d+\.?\d*)')::numeric),
    multibuy_price_per_unit = ROUND(
        (substring(promotion_description FROM '£(\d+\.?\d*)')::numeric) / 
        NULLIF((substring(promotion_description FROM '(\d+)')::numeric), 0), 
        2
    )
WHERE
    promotion_description IS NOT NULL
    AND promotion_description LIKE '%for%';

UPDATE price_observations
SET 
    multibuy_quantity = 2,
    multibuy_price_total = shelf_price * 1.5,
    multibuy_price_per_unit = ROUND(shelf_price * 3 / 4, 2)
WHERE
    promotion_description = 'Buy 1 add 1 half price';

UPDATE price_observations
SET 
    multibuy_quantity = 2,
    multibuy_price_total = shelf_price,
    multibuy_price_per_unit = ROUND(shelf_price / 2, 2)
WHERE
    promotion_description = 'Buy Any One, Add Any One Free';
