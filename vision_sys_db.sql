-- ============================================================
--  VISION_SYS — Script de Base de Datos
--  Compatible con MySQL Workbench 8.x
--  Ejecutar en orden: schema → tablas → índices → datos demo
-- ============================================================

-- 1. CREAR Y SELECCIONAR LA BASE DE DATOS
-- ------------------------------------------------------------
CREATE DATABASE IF NOT EXISTS db_vision_history
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE db_vision_history;

-- ============================================================
-- 2. TABLA: faces
--    Almacena cada rostro analizado (foto + atributos IA)
-- ============================================================
CREATE TABLE IF NOT EXISTS faces (
    id          INT UNSIGNED     NOT NULL AUTO_INCREMENT,
    image_name  VARCHAR(255)     NOT NULL,
    age         TINYINT UNSIGNED NOT NULL DEFAULT 0,
    gender      ENUM('male','female','neutral') NOT NULL DEFAULT 'neutral',
    emotion     VARCHAR(50)      NOT NULL DEFAULT 'neutral',
    glasses     TINYINT(1)       NOT NULL DEFAULT 0,   -- 0 = No, 1 = Sí
    created_at  TIMESTAMP        NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id),
    INDEX idx_age     (age),
    INDEX idx_gender  (gender),
    INDEX idx_emotion (emotion),
    INDEX idx_glasses (glasses)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='Registro de rostros detectados y sus atributos de IA';

-- ============================================================
-- 3. TABLA: query_history
--    Historial de consultas ejecutadas desde el frontend
-- ============================================================
CREATE TABLE IF NOT EXISTS query_history (
    id             INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    query_text     TEXT          NOT NULL,
    is_valid       TINYINT(1)    NOT NULL DEFAULT 0,
    status_message VARCHAR(255)  NOT NULL DEFAULT '',
    executed_at    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id),
    INDEX idx_is_valid   (is_valid),
    INDEX idx_executed_at (executed_at)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_unicode_ci
  COMMENT='Historial de consultas FIND faces WHERE ejecutadas';

-- ============================================================
-- 4. DATOS DE EJEMPLO (opcional — comentar si no se necesitan)
-- ============================================================
INSERT INTO faces (image_name, age, gender, emotion, glasses) VALUES
    ('demo_001.jpg', 28, 'male',   'happy',   0),
    ('demo_002.jpg', 34, 'female', 'neutral', 1),
    ('demo_003.jpg', 22, 'male',   'surprised', 0),
    ('demo_004.jpg', 45, 'female', 'sad',     1),
    ('demo_005.jpg', 19, 'male',   'happy',   0);

INSERT INTO query_history (query_text, is_valid, status_message) VALUES
    ('FIND faces WHERE age >= 18',              1, '✅ Consulta válida.'),
    ('FIND faces WHERE glasses = true',         1, '✅ Consulta válida.'),
    ('SELECT * FROM faces',                     0, '⚠️ Error sintáctico: iniciar con ''FIND faces WHERE''.'),
    ('FIND faces WHERE gender = "female"',      1, '✅ Consulta válida.'),
    ('FIND faces WHERE emotion = "happy"',      1, '✅ Consulta válida.');

-- ============================================================
-- 5. USUARIO DE APLICACIÓN (opcional — ajustar según entorno)
--    Crea un usuario dedicado en vez de usar root en producción
-- ============================================================
-- CREATE USER  IF NOT EXISTS 'vision_app'@'localhost' IDENTIFIED BY 'CambiaEstaPass123!';
-- GRANT SELECT, INSERT, UPDATE, DELETE ON db_vision_history.* TO 'vision_app'@'localhost';
-- FLUSH PRIVILEGES;

-- ============================================================
-- 6. VISTAS ÚTILES (opcionales)
-- ============================================================

-- Resumen de emociones más frecuentes
CREATE OR REPLACE VIEW vw_top_emotions AS
SELECT
    emotion,
    COUNT(*) AS total,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM faces), 1) AS porcentaje
FROM faces
GROUP BY emotion
ORDER BY total DESC;

-- Distribución por género
CREATE OR REPLACE VIEW vw_gender_stats AS
SELECT
    gender,
    COUNT(*)                    AS total,
    ROUND(AVG(age), 1)          AS edad_promedio,
    SUM(glasses)                AS con_lentes,
    COUNT(*) - SUM(glasses)     AS sin_lentes
FROM faces
GROUP BY gender;

-- Historial reciente de consultas válidas
CREATE OR REPLACE VIEW vw_valid_queries AS
SELECT id, query_text, executed_at
FROM query_history
WHERE is_valid = 1
ORDER BY executed_at DESC
LIMIT 50;

-- ============================================================
-- FIN DEL SCRIPT
-- ============================================================
SELECT 'DB db_vision_history creada exitosamente ✔' AS status;
