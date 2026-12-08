-- This script runs only the first time the PostgreSQL data volume is initialized.
CREATE DATABASE stock_control;
CREATE DATABASE metabase_app;

\connect stock_control

CREATE TABLE products (
    product_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sku              VARCHAR(40) NOT NULL UNIQUE,
    name             VARCHAR(160) NOT NULL,
    category         VARCHAR(80) NOT NULL,
    unit             VARCHAR(20) NOT NULL DEFAULT 'unidad',
    minimum_stock    NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (minimum_stock >= 0),
    active           BOOLEAN NOT NULL DEFAULT TRUE,
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE stock_movements (
    movement_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id       BIGINT NOT NULL REFERENCES products(product_id),
    movement_type    VARCHAR(10) NOT NULL CHECK (movement_type IN ('entrada', 'salida')),
    quantity         NUMERIC(12, 2) NOT NULL CHECK (quantity > 0),
    unit_cost        NUMERIC(12, 2) CHECK (unit_cost IS NULL OR unit_cost >= 0),
    reference        VARCHAR(120),
    notes            TEXT,
    moved_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_stock_movements_product_date
    ON stock_movements (product_id, moved_at DESC);

CREATE VIEW current_stock AS
SELECT
    p.product_id,
    p.sku,
    p.name,
    p.category,
    p.unit,
    p.minimum_stock,
    COALESCE(SUM(
        CASE sm.movement_type
            WHEN 'entrada' THEN sm.quantity
            WHEN 'salida' THEN -sm.quantity
        END
    ), 0)::NUMERIC(12, 2) AS current_quantity,
    p.active
FROM products p
LEFT JOIN stock_movements sm ON sm.product_id = p.product_id
GROUP BY p.product_id;

CREATE VIEW stock_alerts AS
SELECT *,
       CASE
           WHEN current_quantity <= 0 THEN 'sin_stock'
           WHEN current_quantity <= minimum_stock THEN 'reponer'
           ELSE 'normal'
       END AS stock_status
FROM current_stock
WHERE active = TRUE
  AND current_quantity <= minimum_stock;

INSERT INTO products (sku, name, category, unit, minimum_stock) VALUES
    ('CAF-001', 'Café molido 500 g', 'Almacén', 'unidad', 8),
    ('YER-001', 'Yerba mate 1 kg', 'Almacén', 'unidad', 12),
    ('ARR-001', 'Arroz largo fino 1 kg', 'Almacén', 'unidad', 10),
    ('ACE-001', 'Aceite de girasol 900 ml', 'Almacén', 'unidad', 10),
    ('LEC-001', 'Leche entera 1 l', 'Lácteos', 'unidad', 15),
    ('QUE-001', 'Queso cremoso', 'Lácteos', 'kg', 5),
    ('JAB-001', 'Jabón líquido 500 ml', 'Limpieza', 'unidad', 6),
    ('LAV-001', 'Lavandina 1 l', 'Limpieza', 'unidad', 8),
    ('GAL-001', 'Galletitas de agua', 'Almacén', 'paquete', 10),
    ('AZU-001', 'Azúcar 1 kg', 'Almacén', 'unidad', 8);

INSERT INTO stock_movements (product_id, movement_type, quantity, unit_cost, reference, moved_at)
SELECT p.product_id, seed.movement_type, seed.quantity, seed.unit_cost, seed.reference,
       NOW() - seed.days_ago * INTERVAL '1 day'
FROM (VALUES
    ('CAF-001', 'entrada', 20, 3200, 'COMP-1001', 12), ('CAF-001', 'salida', 14, NULL, 'VENTA-501', 3),
    ('YER-001', 'entrada', 30, 2100, 'COMP-1002', 11), ('YER-001', 'salida', 19, NULL, 'VENTA-502', 2),
    ('ARR-001', 'entrada', 25, 1300, 'COMP-1003', 10), ('ARR-001', 'salida', 16, NULL, 'VENTA-503', 1),
    ('ACE-001', 'entrada', 18, 2500, 'COMP-1004', 9), ('ACE-001', 'salida', 10, NULL, 'VENTA-504', 1),
    ('LEC-001', 'entrada', 24, 1100, 'COMP-1005', 8), ('LEC-001', 'salida', 13, NULL, 'VENTA-505', 1),
    ('QUE-001', 'entrada', 12, 6800, 'COMP-1006', 7), ('QUE-001', 'salida', 8, NULL, 'VENTA-506', 1),
    ('JAB-001', 'entrada', 15, 1900, 'COMP-1007', 6), ('JAB-001', 'salida', 8, NULL, 'VENTA-507', 1),
    ('LAV-001', 'entrada', 20, 950, 'COMP-1008', 5), ('LAV-001', 'salida', 11, NULL, 'VENTA-508', 1),
    ('GAL-001', 'entrada', 18, 750, 'COMP-1009', 4), ('GAL-001', 'salida', 9, NULL, 'VENTA-509', 1),
    ('AZU-001', 'entrada', 16, 1200, 'COMP-1010', 3), ('AZU-001', 'salida', 9, NULL, 'VENTA-510', 1)
) AS seed(sku, movement_type, quantity, unit_cost, reference, days_ago)
JOIN products p ON p.sku = seed.sku;
