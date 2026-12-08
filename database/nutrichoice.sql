SET NAMES utf8mb4;
CREATE DATABASE IF NOT EXISTS `nutrichoice` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `nutrichoice`;

-- =====================================================================
-- NutriChoice | Modelo normalizado (1FN, 2FN, 3FN)
-- Cambios principales respecto a la versión anterior:
--   * Sin ENUM ni SET: los valores fijos pasan a catálogos con FK.
--   * Estado único (estados) en lugar de publicado / bloqueado / hecho / estado.
--   * Correos, teléfonos y direcciones en tablas propias.
--   * Dirección por distrito → cantón → provincia (sin datos transitivos).
--   * Reseñas y favoritos separados por entidad: cada uno con FK real.
--   * Aportes con FK real al producto, receta o establecimiento.
--   * Restricciones clasificadas por tipo; seguridad del restaurante y
--     límites de carbohidratos/azúcar guardados por restricción.
-- Guía de mejoras del avance 2:
--   * 1.1 Recuperación de contraseña con token (solo se guarda su hash).
--   * 2.1 Política de trazas por restricción y alérgenos verificados.
--   * 2.2 producto_ingredientes + texto original de la etiqueta.
--   * 2.3 Favoritos y reseñas solo sobre registros publicados.
--   * 2.4 Precio por establecimiento en producto_tiendas.
--   * 1.3 Cuenta limitada de la aplicación (al final de este archivo).
-- =====================================================================

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS
    recuperaciones,
    -- tablas de la versión anterior que desaparecen
    resenas, favoritos, categorias,
    -- comunidad
    lista_compras, aportes,
    favoritos_productos, favoritos_recetas, favoritos_establecimientos,
    resenas_productos, resenas_recetas, resenas_establecimientos,
    -- recetas
    receta_sustituciones, sustitucion_restricciones, sustituciones,
    receta_pasos, receta_ingredientes, recetas,
    -- productos
    producto_tiendas, producto_alergenos, producto_ingredientes, productos,
    -- establecimientos
    restaurante_opciones, restaurante_restricciones, telefonos, direcciones, establecimientos,
    -- usuarios
    usuario_restricciones, correos, usuarios,
    -- restricciones e ingredientes
    ingrediente_restricciones, ingredientes, restricciones,
    -- primeros pasos
    guia_puntos, guia_secciones, guias,
    -- catálogos
    categorias_productos, categorias_recetas, tipos_aporte, unidades, dificultades,
    distritos, cantones, provincias, tipos_comida, tipos_establecimiento,
    niveles_seguridad, niveles_presencia, tipos_restriccion, roles, estados;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------- Catálogos ----------
-- Estado único para todo el sistema (ver datos iniciales abajo).
CREATE TABLE estados (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(30) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE roles (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(30) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- excluye = 1: se evita el alimento (alergia, intolerancia).
-- excluye = 0: se controla con límites (condición de salud, p. ej. diabetes).
CREATE TABLE tipos_restriccion (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(40) NOT NULL UNIQUE,
  excluye TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB;

-- Presencia de un alérgeno en un producto: 'contiene' o 'trazas'.
CREATE TABLE niveles_presencia (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(30) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- Qué tan seguro es un restaurante para una restricción concreta.
CREATE TABLE niveles_seguridad (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(30) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE tipos_establecimiento (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(30) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE tipos_comida (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(60) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE provincias (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(30) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE cantones (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  provincia_id INT UNSIGNED NOT NULL,
  nombre VARCHAR(60) NOT NULL,
  UNIQUE KEY uq_canton (provincia_id, nombre),
  CONSTRAINT fk_can_prov FOREIGN KEY (provincia_id) REFERENCES provincias(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE distritos (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  canton_id INT UNSIGNED NOT NULL,
  nombre VARCHAR(60) NOT NULL,
  UNIQUE KEY uq_distrito (canton_id, nombre),
  CONSTRAINT fk_dis_can FOREIGN KEY (canton_id) REFERENCES cantones(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE dificultades (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(20) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- Unidades de medida para los ingredientes de una receta.
CREATE TABLE unidades (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(30) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 'nuevo' (propuesta), 'correccion' o 'reporte'.
CREATE TABLE tipos_aporte (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(30) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- Categorías separadas: un producto no puede quedar con una categoría de receta.
CREATE TABLE categorias_productos (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;

CREATE TABLE categorias_recetas (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- ---------- Restricciones alimentarias e ingredientes ----------
-- Características alimentarias ("Sin gluten", "Deslactosado", "Diabetes"...).
CREATE TABLE restricciones (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  clave VARCHAR(30) NOT NULL UNIQUE,
  nombre VARCHAR(60) NOT NULL,
  descripcion VARCHAR(300) NOT NULL DEFAULT '',
  tipo_restriccion_id INT UNSIGNED NOT NULL,
  -- 1: quien la tiene también debe evitar las trazas ("puede contener"), p. ej. celiaquía o alergias.
  evitar_trazas TINYINT(1) NOT NULL DEFAULT 0,
  CONSTRAINT fk_res_tipo FOREIGN KEY (tipo_restriccion_id) REFERENCES tipos_restriccion(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Lista maestra de ingredientes.
CREATE TABLE ingredientes (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(120) NOT NULL UNIQUE,
  disponible_cr TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB;

-- Restricciones que incumple cada ingrediente.
CREATE TABLE ingrediente_restricciones (
  ingrediente_id INT UNSIGNED NOT NULL,
  restriccion_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (ingrediente_id, restriccion_id),
  CONSTRAINT fk_ir_ing FOREIGN KEY (ingrediente_id) REFERENCES ingredientes(id) ON DELETE CASCADE,
  CONSTRAINT fk_ir_res FOREIGN KEY (restriccion_id) REFERENCES restricciones(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Usuarios y perfil ----------
CREATE TABLE usuarios (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(60) NOT NULL,
  primer_apellido VARCHAR(60) NOT NULL,
  segundo_apellido VARCHAR(60) NOT NULL DEFAULT '',
  clave_hash VARCHAR(255) NOT NULL,
  rol_id INT UNSIGNED NOT NULL,
  estado_id INT UNSIGNED NOT NULL,              -- activo | bloqueado
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_usu_rol FOREIGN KEY (rol_id) REFERENCES roles(id) ON DELETE RESTRICT,
  CONSTRAINT fk_usu_est FOREIGN KEY (estado_id) REFERENCES estados(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Un usuario puede tener varios correos; el correo activo sirve para iniciar sesión.
CREATE TABLE correos (
  usuario_id INT UNSIGNED NOT NULL,
  correo VARCHAR(190) NOT NULL,
  estado_id INT UNSIGNED NOT NULL,              -- activo | inactivo
  PRIMARY KEY (usuario_id, correo),
  UNIQUE KEY uq_correo (correo),
  CONSTRAINT fk_cor_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
  CONSTRAINT fk_cor_est FOREIGN KEY (estado_id) REFERENCES estados(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Solicitudes de recuperación de contraseña: se guarda solo el hash SHA-256 del token.
CREATE TABLE recuperaciones (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  usuario_id INT UNSIGNED NOT NULL,
  token_hash CHAR(64) NOT NULL UNIQUE,
  expira_en DATETIME NOT NULL,
  usado_en DATETIME NULL,
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_recu_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
  INDEX idx_recu_usuario (usuario_id)
) ENGINE=InnoDB;

-- Restricciones del usuario. Los límites (g por porción) solo aplican a
-- restricciones de control, como diabetes (lo valida un trigger).
CREATE TABLE usuario_restricciones (
  usuario_id INT UNSIGNED NOT NULL,
  restriccion_id INT UNSIGNED NOT NULL,
  carb_max DECIMAL(6,1) NULL,
  azucar_max DECIMAL(6,1) NULL,
  PRIMARY KEY (usuario_id, restriccion_id),
  CONSTRAINT chk_ur_limites CHECK ((carb_max IS NULL OR carb_max > 0) AND (azucar_max IS NULL OR azucar_max >= 0)),
  CONSTRAINT fk_ur_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
  CONSTRAINT fk_ur_res FOREIGN KEY (restriccion_id) REFERENCES restricciones(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Establecimientos ----------
CREATE TABLE establecimientos (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(150) NOT NULL,
  tipo_establecimiento_id INT UNSIGNED NOT NULL,
  tipo_comida_id INT UNSIGNED NULL,             -- solo restaurantes
  info_nutricional TINYINT(1) NOT NULL DEFAULT 0,
  horario VARCHAR(100) NOT NULL DEFAULT '',
  descripcion VARCHAR(500) NOT NULL DEFAULT '',
  estado_id INT UNSIGNED NOT NULL,              -- activo | pendiente (propuesta de la comunidad)
  corrige_id INT UNSIGNED NULL,                 -- propuesta de corrección: registro original que corrige
  CONSTRAINT fk_est_corrige FOREIGN KEY (corrige_id) REFERENCES establecimientos(id) ON DELETE CASCADE,
  CONSTRAINT fk_est_tipo FOREIGN KEY (tipo_establecimiento_id) REFERENCES tipos_establecimiento(id) ON DELETE RESTRICT,
  CONSTRAINT fk_est_comida FOREIGN KEY (tipo_comida_id) REFERENCES tipos_comida(id) ON DELETE SET NULL,
  CONSTRAINT fk_est_est FOREIGN KEY (estado_id) REFERENCES estados(id) ON DELETE RESTRICT,
  INDEX idx_est_nombre (nombre)
) ENGINE=InnoDB;

-- El distrito determina el cantón y la provincia, por eso solo se guarda el distrito.
CREATE TABLE direcciones (
  establecimiento_id INT UNSIGNED NOT NULL PRIMARY KEY,
  distrito_id INT UNSIGNED NOT NULL,
  detalle VARCHAR(250) NOT NULL,
  estado_id INT UNSIGNED NOT NULL,
  CONSTRAINT fk_dir_est FOREIGN KEY (establecimiento_id) REFERENCES establecimientos(id) ON DELETE CASCADE,
  CONSTRAINT fk_dir_dis FOREIGN KEY (distrito_id) REFERENCES distritos(id) ON DELETE RESTRICT,
  CONSTRAINT fk_dir_estado FOREIGN KEY (estado_id) REFERENCES estados(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE telefonos (
  establecimiento_id INT UNSIGNED NOT NULL,
  telefono VARCHAR(20) NOT NULL,
  estado_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (establecimiento_id, telefono),
  CONSTRAINT fk_tel_est FOREIGN KEY (establecimiento_id) REFERENCES establecimientos(id) ON DELETE CASCADE,
  CONSTRAINT fk_tel_estado FOREIGN KEY (estado_id) REFERENCES estados(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Restricciones que atiende cada restaurante y con qué nivel de seguridad.
CREATE TABLE restaurante_restricciones (
  establecimiento_id INT UNSIGNED NOT NULL,
  restriccion_id INT UNSIGNED NOT NULL,
  nivel_seguridad_id INT UNSIGNED NULL,
  PRIMARY KEY (establecimiento_id, restriccion_id),
  CONSTRAINT fk_rr_est FOREIGN KEY (establecimiento_id) REFERENCES establecimientos(id) ON DELETE CASCADE,
  CONSTRAINT fk_rr_res FOREIGN KEY (restriccion_id) REFERENCES restricciones(id) ON DELETE RESTRICT,
  CONSTRAINT fk_rr_niv FOREIGN KEY (nivel_seguridad_id) REFERENCES niveles_seguridad(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE restaurante_opciones (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  establecimiento_id INT UNSIGNED NOT NULL,
  orden TINYINT UNSIGNED NOT NULL DEFAULT 1,
  opcion VARCHAR(150) NOT NULL,
  CONSTRAINT fk_ro_est FOREIGN KEY (establecimiento_id) REFERENCES establecimientos(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------- Productos (valores nutricionales POR PORCIÓN) ----------
CREATE TABLE productos (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(150) NOT NULL,
  marca VARCHAR(100) NOT NULL,
  categoria_id INT UNSIGNED NOT NULL,
  precio DECIMAL(10,2) NOT NULL,                -- precio de referencia; el de cada comercio está en producto_tiendas
  ingredientes_etiqueta VARCHAR(1000) NOT NULL DEFAULT '',  -- texto original de la etiqueta (informativo)
  alergenos_verificados TINYINT(1) NOT NULL DEFAULT 0,      -- 0: los alérgenos no se han verificado con la etiqueta
  porcion_g DECIMAL(7,1) NOT NULL,
  calorias DECIMAL(7,1) NOT NULL,
  carbohidratos DECIMAL(7,1) NOT NULL,
  azucares DECIMAL(7,1) NOT NULL,
  fibra DECIMAL(7,1) NOT NULL,
  proteina DECIMAL(7,1) NOT NULL,
  grasa DECIMAL(7,1) NOT NULL,
  sodio DECIMAL(8,1) NOT NULL,
  estado_id INT UNSIGNED NOT NULL,              -- activo | pendiente (propuesta de la comunidad)
  corrige_id INT UNSIGNED NULL,                 -- propuesta de corrección: producto original que corrige
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_prod_corrige FOREIGN KEY (corrige_id) REFERENCES productos(id) ON DELETE CASCADE,
  CONSTRAINT chk_prod_azucar CHECK (azucares <= carbohidratos),
  CONSTRAINT chk_prod_porcion CHECK (porcion_g > 0),
  CONSTRAINT chk_prod_precio CHECK (precio >= 0),
  CONSTRAINT fk_prod_cat FOREIGN KEY (categoria_id) REFERENCES categorias_productos(id) ON DELETE RESTRICT,
  CONSTRAINT fk_prod_est FOREIGN KEY (estado_id) REFERENCES estados(id) ON DELETE RESTRICT,
  INDEX idx_prod_nombre (nombre),
  INDEX idx_prod_marca (marca)
) ENGINE=InnoDB;

-- Ingredientes del producto (antes era un texto con la lista).
CREATE TABLE producto_ingredientes (
  producto_id INT UNSIGNED NOT NULL,
  ingrediente_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (producto_id, ingrediente_id),
  CONSTRAINT fk_pi_prod FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE CASCADE,
  CONSTRAINT fk_pi_ing FOREIGN KEY (ingrediente_id) REFERENCES ingredientes(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Alérgenos declarados en la etiqueta del producto.
CREATE TABLE producto_alergenos (
  producto_id INT UNSIGNED NOT NULL,
  restriccion_id INT UNSIGNED NOT NULL,
  nivel_presencia_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (producto_id, restriccion_id),
  CONSTRAINT fk_pa_prod FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE CASCADE,
  CONSTRAINT fk_pa_res FOREIGN KEY (restriccion_id) REFERENCES restricciones(id) ON DELETE RESTRICT,
  CONSTRAINT fk_pa_niv FOREIGN KEY (nivel_presencia_id) REFERENCES niveles_presencia(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Lugares de compra (solo supermercados y tiendas; lo valida un trigger).
-- precio NULL: el comercio vende el producto, pero no se conoce su precio (se usa el de referencia).
CREATE TABLE producto_tiendas (
  producto_id INT UNSIGNED NOT NULL,
  establecimiento_id INT UNSIGNED NOT NULL,
  precio DECIMAL(10,2) NULL,
  actualizado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (producto_id, establecimiento_id),
  CONSTRAINT chk_pt_precio CHECK (precio IS NULL OR precio >= 0),
  CONSTRAINT fk_pt_prod FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE CASCADE,
  CONSTRAINT fk_pt_est FOREIGN KEY (establecimiento_id) REFERENCES establecimientos(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Recetas (nutrición TOTAL; la porción se calcula) ----------
CREATE TABLE recetas (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  titulo VARCHAR(150) NOT NULL,
  categoria_id INT UNSIGNED NOT NULL,
  descripcion VARCHAR(500) NOT NULL,
  tiempo_min SMALLINT UNSIGNED NOT NULL,
  porciones TINYINT UNSIGNED NOT NULL,
  dificultad_id INT UNSIGNED NOT NULL,
  calorias DECIMAL(8,1) NOT NULL,
  carbohidratos DECIMAL(8,1) NOT NULL,
  azucares DECIMAL(8,1) NOT NULL,
  fibra DECIMAL(8,1) NOT NULL,
  proteina DECIMAL(8,1) NOT NULL,
  grasa DECIMAL(8,1) NOT NULL,
  usuario_id INT UNSIGNED NULL,
  estado_id INT UNSIGNED NOT NULL,              -- activo | pendiente (propuesta de la comunidad)
  corrige_id INT UNSIGNED NULL,                 -- propuesta de corrección: receta original que corrige
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rec_corrige FOREIGN KEY (corrige_id) REFERENCES recetas(id) ON DELETE CASCADE,
  CONSTRAINT chk_rec_porciones CHECK (porciones > 0),
  CONSTRAINT chk_rec_azucar CHECK (azucares <= carbohidratos),
  CONSTRAINT fk_rec_cat FOREIGN KEY (categoria_id) REFERENCES categorias_recetas(id) ON DELETE RESTRICT,
  CONSTRAINT fk_rec_dif FOREIGN KEY (dificultad_id) REFERENCES dificultades(id) ON DELETE RESTRICT,
  CONSTRAINT fk_rec_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE SET NULL,
  CONSTRAINT fk_rec_est FOREIGN KEY (estado_id) REFERENCES estados(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- La cantidad se separa en número y unidad (antes "2 tazas" en un solo campo).
CREATE TABLE receta_ingredientes (
  receta_id INT UNSIGNED NOT NULL,
  ingrediente_id INT UNSIGNED NOT NULL,
  cantidad DECIMAL(7,2) NULL,                   -- NULL para "al gusto"
  unidad_id INT UNSIGNED NULL,
  orden TINYINT UNSIGNED NOT NULL DEFAULT 1,
  PRIMARY KEY (receta_id, ingrediente_id),
  CONSTRAINT chk_ri_cantidad CHECK (cantidad IS NULL OR cantidad > 0),
  CONSTRAINT fk_ri_rec FOREIGN KEY (receta_id) REFERENCES recetas(id) ON DELETE CASCADE,
  CONSTRAINT fk_ri_ing FOREIGN KEY (ingrediente_id) REFERENCES ingredientes(id) ON DELETE RESTRICT,
  CONSTRAINT fk_ri_uni FOREIGN KEY (unidad_id) REFERENCES unidades(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE receta_pasos (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  receta_id INT UNSIGNED NOT NULL,
  orden TINYINT UNSIGNED NOT NULL,
  texto VARCHAR(600) NOT NULL,
  UNIQUE KEY uq_paso (receta_id, orden),
  CONSTRAINT fk_rp_rec FOREIGN KEY (receta_id) REFERENCES recetas(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Catálogo general de sustituciones ("leche de vaca" → "leche de almendra").
CREATE TABLE sustituciones (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  grupo VARCHAR(40) NOT NULL,
  original VARCHAR(120) NOT NULL,
  sustituto VARCHAR(160) NOT NULL,
  uso VARCHAR(120) NOT NULL,
  UNIQUE KEY uq_sustitucion (original, sustituto)
) ENGINE=InnoDB;

-- Restricciones a las que aplica cada sustitución (antes era un SET).
CREATE TABLE sustitucion_restricciones (
  sustitucion_id INT UNSIGNED NOT NULL,
  restriccion_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (sustitucion_id, restriccion_id),
  CONSTRAINT fk_sr_sus FOREIGN KEY (sustitucion_id) REFERENCES sustituciones(id) ON DELETE CASCADE,
  CONSTRAINT fk_sr_res FOREIGN KEY (restriccion_id) REFERENCES restricciones(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Sustituciones sugeridas en una receta (2FN: el texto vive en el catálogo).
CREATE TABLE receta_sustituciones (
  receta_id INT UNSIGNED NOT NULL,
  sustitucion_id INT UNSIGNED NOT NULL,
  motivo VARCHAR(250) NOT NULL DEFAULT '',
  PRIMARY KEY (receta_id, sustitucion_id),
  CONSTRAINT fk_rs_rec FOREIGN KEY (receta_id) REFERENCES recetas(id) ON DELETE CASCADE,
  CONSTRAINT fk_rs_sus FOREIGN KEY (sustitucion_id) REFERENCES sustituciones(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Comunidad ----------
-- Reseñas: una tabla por entidad para que cada una tenga su FK real.
-- Una reseña por persona y registro; si vuelve a calificar, se actualiza.
CREATE TABLE resenas_productos (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  producto_id INT UNSIGNED NOT NULL,
  usuario_id INT UNSIGNED NOT NULL,
  puntaje TINYINT UNSIGNED NOT NULL,
  comentario VARCHAR(600) NOT NULL,
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_resenas_productos (producto_id, usuario_id),
  CONSTRAINT chk_rp_puntaje CHECK (puntaje BETWEEN 1 AND 5),
  CONSTRAINT fk_rpro_prod FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE CASCADE,
  CONSTRAINT fk_rpro_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE resenas_recetas (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  receta_id INT UNSIGNED NOT NULL,
  usuario_id INT UNSIGNED NOT NULL,
  puntaje TINYINT UNSIGNED NOT NULL,
  comentario VARCHAR(600) NOT NULL,
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_resenas_recetas (receta_id, usuario_id),
  CONSTRAINT chk_rrec_puntaje CHECK (puntaje BETWEEN 1 AND 5),
  CONSTRAINT fk_rrec_rec FOREIGN KEY (receta_id) REFERENCES recetas(id) ON DELETE CASCADE,
  CONSTRAINT fk_rrec_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE resenas_establecimientos (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  establecimiento_id INT UNSIGNED NOT NULL,
  usuario_id INT UNSIGNED NOT NULL,
  puntaje TINYINT UNSIGNED NOT NULL,
  comentario VARCHAR(600) NOT NULL,
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_resenas_establecimientos (establecimiento_id, usuario_id),
  CONSTRAINT chk_rest_puntaje CHECK (puntaje BETWEEN 1 AND 5),
  CONSTRAINT fk_rest_est FOREIGN KEY (establecimiento_id) REFERENCES establecimientos(id) ON DELETE CASCADE,
  CONSTRAINT fk_rest_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Favoritos: igual que las reseñas, una tabla por entidad.
CREATE TABLE favoritos_productos (
  usuario_id INT UNSIGNED NOT NULL,
  producto_id INT UNSIGNED NOT NULL,
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (usuario_id, producto_id),
  CONSTRAINT fk_fp_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
  CONSTRAINT fk_fp_prod FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE favoritos_recetas (
  usuario_id INT UNSIGNED NOT NULL,
  receta_id INT UNSIGNED NOT NULL,
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (usuario_id, receta_id),
  CONSTRAINT fk_fr_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
  CONSTRAINT fk_fr_rec FOREIGN KEY (receta_id) REFERENCES recetas(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE favoritos_establecimientos (
  usuario_id INT UNSIGNED NOT NULL,
  establecimiento_id INT UNSIGNED NOT NULL,
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (usuario_id, establecimiento_id),
  CONSTRAINT fk_fe_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
  CONSTRAINT fk_fe_est FOREIGN KEY (establecimiento_id) REFERENCES establecimientos(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- Aportes y reportes: pendiente → aprobado | rechazado (flujo 1 → 2 → 3).
-- Apunta como máximo a UNA entidad (lo valida un trigger).
--   nuevo:      apunta a la propuesta oculta (estado pendiente).
--   correccion: apunta a la propuesta oculta; la propuesta guarda en corrige_id el registro original.
--   reporte:    apunta al registro reportado (o a ninguno si no está en el catálogo).
CREATE TABLE aportes (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  usuario_id INT UNSIGNED NOT NULL,
  tipo_aporte_id INT UNSIGNED NOT NULL,
  producto_id INT UNSIGNED NULL,
  receta_id INT UNSIGNED NULL,
  establecimiento_id INT UNSIGNED NULL,
  titulo VARCHAR(150) NOT NULL,
  descripcion VARCHAR(1000) NOT NULL DEFAULT '',
  estado_id INT UNSIGNED NOT NULL,              -- pendiente | aprobado | rechazado
  motivo VARCHAR(300) NOT NULL DEFAULT '',
  creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_aporte_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
  CONSTRAINT fk_aporte_tipo FOREIGN KEY (tipo_aporte_id) REFERENCES tipos_aporte(id) ON DELETE RESTRICT,
  CONSTRAINT fk_aporte_prod FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE CASCADE,
  CONSTRAINT fk_aporte_rec FOREIGN KEY (receta_id) REFERENCES recetas(id) ON DELETE CASCADE,
  CONSTRAINT fk_aporte_est FOREIGN KEY (establecimiento_id) REFERENCES establecimientos(id) ON DELETE CASCADE,
  CONSTRAINT fk_aporte_estado FOREIGN KEY (estado_id) REFERENCES estados(id) ON DELETE RESTRICT,
  INDEX idx_aporte_estado (estado_id)
) ENGINE=InnoDB;

-- Lista de compras; receta_id indica de qué receta salió el elemento (opcional).
CREATE TABLE lista_compras (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  usuario_id INT UNSIGNED NOT NULL,
  texto VARCHAR(160) NOT NULL,
  receta_id INT UNSIGNED NULL,
  estado_id INT UNSIGNED NOT NULL,              -- pendiente | completado
  UNIQUE KEY uq_compra (usuario_id, texto),
  CONSTRAINT fk_compra_usu FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE,
  CONSTRAINT fk_compra_rec FOREIGN KEY (receta_id) REFERENCES recetas(id) ON DELETE SET NULL,
  CONSTRAINT fk_compra_est FOREIGN KEY (estado_id) REFERENCES estados(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------- Contenido de "Primeros pasos" ----------
CREATE TABLE guias (
  clave VARCHAR(30) NOT NULL PRIMARY KEY,
  titulo VARCHAR(100) NOT NULL,
  resumen VARCHAR(300) NOT NULL,
  orden TINYINT UNSIGNED NOT NULL DEFAULT 1
) ENGINE=InnoDB;

CREATE TABLE guia_secciones (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  guia_clave VARCHAR(30) NOT NULL,
  orden TINYINT UNSIGNED NOT NULL,
  titulo VARCHAR(100) NOT NULL,
  CONSTRAINT fk_gs_guia FOREIGN KEY (guia_clave) REFERENCES guias(clave) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE TABLE guia_puntos (
  id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  seccion_id INT UNSIGNED NOT NULL,
  orden TINYINT UNSIGNED NOT NULL,
  texto VARCHAR(300) NOT NULL,
  CONSTRAINT fk_gp_sec FOREIGN KEY (seccion_id) REFERENCES guia_secciones(id) ON DELETE CASCADE
) ENGINE=InnoDB;


-- =====================================================================
-- Datos iniciales de los catálogos fijos
-- (cantones, distritos, categorías, tipos de comida, restricciones e
--  ingredientes se cargan con los datos del proyecto)
-- =====================================================================
INSERT INTO estados (id, nombre) VALUES
  (1,'activo'), (2,'inactivo'), (3,'pendiente'), (4,'aprobado'),
  (5,'rechazado'), (6,'bloqueado'), (7,'completado');

INSERT INTO roles (id, nombre) VALUES (1,'usuario'), (2,'colaborador'), (3,'admin');

INSERT INTO tipos_restriccion (id, nombre, excluye) VALUES
  (1,'Alergia',1), (2,'Intolerancia',1), (3,'Estilo de alimentación',1), (4,'Condición de salud',0);

INSERT INTO niveles_presencia (id, nombre) VALUES (1,'contiene'), (2,'trazas');

INSERT INTO niveles_seguridad (id, nombre) VALUES (1,'cocina_separada'), (2,'opciones_adaptadas');

INSERT INTO tipos_establecimiento (id, nombre) VALUES (1,'supermercado'), (2,'tienda'), (3,'restaurante');

INSERT INTO provincias (id, nombre) VALUES
  (1,'San José'), (2,'Alajuela'), (3,'Cartago'), (4,'Heredia'),
  (5,'Guanacaste'), (6,'Puntarenas'), (7,'Limón');

INSERT INTO dificultades (id, nombre) VALUES (1,'Fácil'), (2,'Media'), (3,'Alta');

INSERT INTO unidades (nombre) VALUES
  ('g'), ('kg'), ('ml'), ('l'), ('taza'), ('cucharada'), ('cucharadita'),
  ('unidad'), ('pizca'), ('al gusto');

INSERT INTO tipos_aporte (id, nombre) VALUES (1,'nuevo'), (2,'correccion'), (3,'reporte');


-- =====================================================================
-- NutriChoice | Funciones y triggers de integridad
-- =====================================================================
DELIMITER $$

-- Devuelve el id de un estado por su nombre ('activo', 'pendiente'...).
DROP FUNCTION IF EXISTS fn_estado$$
CREATE FUNCTION fn_estado(p_nombre VARCHAR(30)) RETURNS INT UNSIGNED
READS SQL DATA
BEGIN
    RETURN (SELECT id FROM estados WHERE nombre = p_nombre);
END$$

-- Solo los restaurantes pueden atender restricciones y tener opciones.
DROP TRIGGER IF EXISTS trg_rr_solo_restaurante$$
CREATE TRIGGER trg_rr_solo_restaurante BEFORE INSERT ON restaurante_restricciones
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM establecimientos e JOIN tipos_establecimiento t ON t.id = e.tipo_establecimiento_id
                   WHERE e.id = NEW.establecimiento_id AND t.nombre = 'restaurante') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo un restaurante puede atender restricciones.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_ro_solo_restaurante$$
CREATE TRIGGER trg_ro_solo_restaurante BEFORE INSERT ON restaurante_opciones
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM establecimientos e JOIN tipos_establecimiento t ON t.id = e.tipo_establecimiento_id
                   WHERE e.id = NEW.establecimiento_id AND t.nombre = 'restaurante') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo un restaurante puede tener opciones aptas.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_rr_solo_restaurante_upd$$
CREATE TRIGGER trg_rr_solo_restaurante_upd BEFORE UPDATE ON restaurante_restricciones
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM establecimientos e JOIN tipos_establecimiento t ON t.id = e.tipo_establecimiento_id
                   WHERE e.id = NEW.establecimiento_id AND t.nombre = 'restaurante') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo un restaurante puede atender restricciones.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_ro_solo_restaurante_upd$$
CREATE TRIGGER trg_ro_solo_restaurante_upd BEFORE UPDATE ON restaurante_opciones
FOR EACH ROW
BEGIN
    IF NOT EXISTS (SELECT 1 FROM establecimientos e JOIN tipos_establecimiento t ON t.id = e.tipo_establecimiento_id
                   WHERE e.id = NEW.establecimiento_id AND t.nombre = 'restaurante') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo un restaurante puede tener opciones aptas.';
    END IF;
END$$

-- Los productos solo se venden en supermercados y tiendas.
DROP TRIGGER IF EXISTS trg_pt_solo_comercio$$
CREATE TRIGGER trg_pt_solo_comercio BEFORE INSERT ON producto_tiendas
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM establecimientos e JOIN tipos_establecimiento t ON t.id = e.tipo_establecimiento_id
               WHERE e.id = NEW.establecimiento_id AND t.nombre = 'restaurante') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un restaurante no puede ser lugar de compra de productos.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_pt_solo_comercio_upd$$
CREATE TRIGGER trg_pt_solo_comercio_upd BEFORE UPDATE ON producto_tiendas
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM establecimientos e JOIN tipos_establecimiento t ON t.id = e.tipo_establecimiento_id
               WHERE e.id = NEW.establecimiento_id AND t.nombre = 'restaurante') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un restaurante no puede ser lugar de compra de productos.';
    END IF;
END$$

-- Los límites de carbohidratos y azúcar solo aplican a restricciones de control (diabetes).
DROP TRIGGER IF EXISTS trg_ur_limites_ins$$
CREATE TRIGGER trg_ur_limites_ins BEFORE INSERT ON usuario_restricciones
FOR EACH ROW
BEGIN
    IF (NEW.carb_max IS NOT NULL OR NEW.azucar_max IS NOT NULL)
       AND (SELECT t.excluye FROM restricciones r JOIN tipos_restriccion t ON t.id = r.tipo_restriccion_id
            WHERE r.id = NEW.restriccion_id) = 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Los límites solo aplican a condiciones de salud.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_ur_limites_upd$$
CREATE TRIGGER trg_ur_limites_upd BEFORE UPDATE ON usuario_restricciones
FOR EACH ROW
BEGIN
    IF (NEW.carb_max IS NOT NULL OR NEW.azucar_max IS NOT NULL)
       AND (SELECT t.excluye FROM restricciones r JOIN tipos_restriccion t ON t.id = r.tipo_restriccion_id
            WHERE r.id = NEW.restriccion_id) = 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Los límites solo aplican a condiciones de salud.';
    END IF;
END$$

-- Un aporte apunta como máximo a un producto, una receta o un establecimiento.
DROP TRIGGER IF EXISTS trg_aporte_ref_ins$$
CREATE TRIGGER trg_aporte_ref_ins BEFORE INSERT ON aportes
FOR EACH ROW
BEGIN
    IF (NEW.producto_id IS NOT NULL) + (NEW.receta_id IS NOT NULL) + (NEW.establecimiento_id IS NOT NULL) > 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un aporte solo puede referirse a una entidad.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_aporte_ref_upd$$
CREATE TRIGGER trg_aporte_ref_upd BEFORE UPDATE ON aportes
FOR EACH ROW
BEGIN
    IF (NEW.producto_id IS NOT NULL) + (NEW.receta_id IS NOT NULL) + (NEW.establecimiento_id IS NOT NULL) > 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un aporte solo puede referirse a una entidad.';
    END IF;
END$$

DELIMITER ;


-- =====================================================================
-- NutriChoice | Procedimientos almacenados
-- =====================================================================
USE `nutrichoice`;
SET NAMES utf8mb4;
DELIMITER $$

-- --------------------------- CATÁLOGOS ---------------------------
-- p_catalogo: estados | roles | tipos_restriccion | niveles_presencia | niveles_seguridad |
--             tipos_establecimiento | tipos_comida | provincias | cantones | distritos |
--             dificultades | unidades | tipos_aporte
-- p_padre: provincia para 'cantones', cantón para 'distritos' (0 = todos).
DROP PROCEDURE IF EXISTS sp_catalogo_consultar$$
CREATE PROCEDURE sp_catalogo_consultar(IN p_catalogo VARCHAR(30), IN p_padre INT)
BEGIN
    CASE p_catalogo
        WHEN 'estados' THEN SELECT id, nombre FROM estados ORDER BY id;
        WHEN 'roles' THEN SELECT id, nombre FROM roles ORDER BY id;
        WHEN 'tipos_restriccion' THEN SELECT id, nombre, excluye FROM tipos_restriccion ORDER BY id;
        WHEN 'niveles_presencia' THEN SELECT id, nombre FROM niveles_presencia ORDER BY id;
        WHEN 'niveles_seguridad' THEN SELECT id, nombre FROM niveles_seguridad ORDER BY id;
        WHEN 'tipos_establecimiento' THEN SELECT id, nombre FROM tipos_establecimiento ORDER BY id;
        WHEN 'tipos_comida' THEN SELECT id, nombre FROM tipos_comida ORDER BY nombre;
        WHEN 'provincias' THEN SELECT id, nombre FROM provincias ORDER BY id;
        WHEN 'cantones' THEN SELECT id, nombre, provincia_id FROM cantones
                             WHERE p_padre = 0 OR provincia_id = p_padre ORDER BY nombre;
        WHEN 'distritos' THEN SELECT id, nombre, canton_id FROM distritos
                              WHERE p_padre = 0 OR canton_id = p_padre ORDER BY nombre;
        WHEN 'dificultades' THEN SELECT id, nombre FROM dificultades ORDER BY id;
        WHEN 'unidades' THEN SELECT id, nombre FROM unidades ORDER BY id;
        WHEN 'tipos_aporte' THEN SELECT id, nombre FROM tipos_aporte ORDER BY id;
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Catálogo no permitido.';
    END CASE;
END$$

-- ------------------------- RESTRICCIONES -------------------------
DROP PROCEDURE IF EXISTS sp_restriccion_consultar$$
CREATE PROCEDURE sp_restriccion_consultar(IN p_id INT)
BEGIN
    SELECT r.id, r.clave, r.nombre, r.descripcion, r.tipo_restriccion_id, t.nombre AS tipo, t.excluye, r.evitar_trazas
    FROM restricciones r JOIN tipos_restriccion t ON t.id = r.tipo_restriccion_id
    WHERE p_id = 0 OR r.id = p_id ORDER BY r.id;
END$$

DROP PROCEDURE IF EXISTS sp_restriccion_guardar$$
CREATE PROCEDURE sp_restriccion_guardar(IN p_id INT, IN p_clave VARCHAR(30), IN p_nombre VARCHAR(60),
                                        IN p_descripcion VARCHAR(300), IN p_tipo INT, IN p_evitar_trazas TINYINT)
BEGIN
    IF p_id = 0 THEN
        INSERT INTO restricciones (clave, nombre, descripcion, tipo_restriccion_id, evitar_trazas)
        VALUES (p_clave, p_nombre, p_descripcion, p_tipo, p_evitar_trazas);
        SET p_id = LAST_INSERT_ID();
    ELSE
        UPDATE restricciones SET clave = p_clave, nombre = p_nombre, descripcion = p_descripcion,
                                 tipo_restriccion_id = p_tipo, evitar_trazas = p_evitar_trazas
        WHERE id = p_id;
    END IF;
    SELECT p_id AS id;
END$$

-- --------------------------- CATEGORÍAS --------------------------
-- p_tipo: 'producto' | 'receta' | '' (ambas)
DROP PROCEDURE IF EXISTS sp_categoria_consultar$$
CREATE PROCEDURE sp_categoria_consultar(IN p_id INT, IN p_tipo VARCHAR(20))
BEGIN
    -- Los id se repiten entre las dos tablas: para buscar por id hay que indicar el tipo.
    IF p_id > 0 AND p_tipo = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Indique el tipo de categoría para consultar por id.';
    END IF;
    SELECT c.id, c.nombre, c.tipo FROM (
        SELECT id, nombre, 'producto' AS tipo FROM categorias_productos
        UNION ALL
        SELECT id, nombre, 'receta' AS tipo FROM categorias_recetas
    ) c
    WHERE (p_id = 0 OR c.id = p_id) AND (p_tipo = '' OR c.tipo = p_tipo)
    ORDER BY c.nombre;
END$$

DROP PROCEDURE IF EXISTS sp_categoria_guardar$$
CREATE PROCEDURE sp_categoria_guardar(IN p_id INT, IN p_nombre VARCHAR(100), IN p_tipo VARCHAR(20))
BEGIN
    CASE p_tipo
        WHEN 'producto' THEN
            IF p_id = 0 THEN
                INSERT INTO categorias_productos (nombre) VALUES (p_nombre);
                SET p_id = LAST_INSERT_ID();
            ELSE
                UPDATE categorias_productos SET nombre = p_nombre WHERE id = p_id;
            END IF;
        WHEN 'receta' THEN
            IF p_id = 0 THEN
                INSERT INTO categorias_recetas (nombre) VALUES (p_nombre);
                SET p_id = LAST_INSERT_ID();
            ELSE
                UPDATE categorias_recetas SET nombre = p_nombre WHERE id = p_id;
            END IF;
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de categoría no válido.';
    END CASE;
    SELECT p_id AS id;
END$$

-- -------------------------- INGREDIENTES -------------------------
DROP PROCEDURE IF EXISTS sp_ingrediente_consultar$$
CREATE PROCEDURE sp_ingrediente_consultar(IN p_id INT)
BEGIN
    SELECT i.id, i.nombre, i.disponible_cr,
           COALESCE((SELECT GROUP_CONCAT(r.clave ORDER BY r.id) FROM ingrediente_restricciones ir
                     JOIN restricciones r ON r.id = ir.restriccion_id WHERE ir.ingrediente_id = i.id), '') AS contiene
    FROM ingredientes i
    WHERE p_id = 0 OR i.id = p_id
    ORDER BY i.nombre;
END$$

DROP PROCEDURE IF EXISTS sp_ingrediente_guardar$$
CREATE PROCEDURE sp_ingrediente_guardar(IN p_id INT, IN p_nombre VARCHAR(120), IN p_disponible TINYINT, IN p_contiene VARCHAR(255))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    IF p_id = 0 THEN
        INSERT INTO ingredientes (nombre, disponible_cr) VALUES (p_nombre, p_disponible);
        SET p_id = LAST_INSERT_ID();
    ELSE
        UPDATE ingredientes SET nombre = p_nombre, disponible_cr = p_disponible WHERE id = p_id;
    END IF;
    DELETE FROM ingrediente_restricciones WHERE ingrediente_id = p_id;
    INSERT INTO ingrediente_restricciones (ingrediente_id, restriccion_id)
        SELECT p_id, id FROM restricciones WHERE FIND_IN_SET(clave, p_contiene);
    COMMIT;
    SELECT p_id AS id;
END$$

-- ------------------------ ESTABLECIMIENTOS -----------------------
-- p_tipo: '' todos | 'comercio' (supermercados y tiendas) | 'supermercado' | 'tienda' | 'restaurante'
-- p_provincia: id de la provincia (0 = todas)
-- p_seguridad: nombre del nivel ('cocina_separada'...); '' = cualquiera
-- p_requeridas: el restaurante debe atender TODAS esas restricciones.
DROP PROCEDURE IF EXISTS sp_establecimiento_consultar$$
CREATE PROCEDURE sp_establecimiento_consultar(
    IN p_id INT, IN p_tipo VARCHAR(20), IN p_texto VARCHAR(100), IN p_provincia INT,
    IN p_tipo_comida VARCHAR(60), IN p_seguridad VARCHAR(30), IN p_info TINYINT, IN p_requeridas VARCHAR(255))
BEGIN
    DECLARE v_n INT DEFAULT IF(p_requeridas = '', 0,
        CHAR_LENGTH(p_requeridas) - CHAR_LENGTH(REPLACE(p_requeridas, ',', '')) + 1);
    SELECT e.id, e.nombre, te.nombre AS tipo,
           pr.id AS provincia_id, pr.nombre AS provincia, ca.id AS canton_id, ca.nombre AS canton,
           di.id AS distrito_id, di.nombre AS distrito, d.detalle AS direccion,
           COALESCE((SELECT GROUP_CONCAT(t.telefono ORDER BY t.telefono) FROM telefonos t
                     WHERE t.establecimiento_id = e.id AND t.estado_id = fn_estado('activo')), '') AS telefono,
           tc.nombre AS tipo_comida, e.info_nutricional, e.horario, e.descripcion,
           es.nombre AS estado, (e.estado_id = fn_estado('activo')) AS publicado,
           COALESCE((SELECT GROUP_CONCAT(r.clave ORDER BY r.id) FROM restaurante_restricciones rr
                     JOIN restricciones r ON r.id = rr.restriccion_id WHERE rr.establecimiento_id = e.id), '') AS restricciones,
           -- "clave:nivel" por cada restricción atendida (ej.: gluten:cocina_separada)
           COALESCE((SELECT GROUP_CONCAT(IF(ns.id IS NULL, r.clave, CONCAT(r.clave, ':', ns.nombre)) ORDER BY r.id)
                     FROM restaurante_restricciones rr JOIN restricciones r ON r.id = rr.restriccion_id
                     LEFT JOIN niveles_seguridad ns ON ns.id = rr.nivel_seguridad_id
                     WHERE rr.establecimiento_id = e.id), '') AS seguridad,
           COALESCE((SELECT GROUP_CONCAT(o.opcion ORDER BY o.orden SEPARATOR '\n')
                     FROM restaurante_opciones o WHERE o.establecimiento_id = e.id), '') AS opciones
    FROM establecimientos e
    JOIN tipos_establecimiento te ON te.id = e.tipo_establecimiento_id
    JOIN estados es ON es.id = e.estado_id
    LEFT JOIN tipos_comida tc ON tc.id = e.tipo_comida_id
    LEFT JOIN direcciones d ON d.establecimiento_id = e.id
    LEFT JOIN distritos di ON di.id = d.distrito_id
    LEFT JOIN cantones ca ON ca.id = di.canton_id
    LEFT JOIN provincias pr ON pr.id = ca.provincia_id
    WHERE (p_id = 0 OR e.id = p_id)
      AND (p_id > 0 OR e.estado_id = fn_estado('activo'))
      AND (p_tipo = '' OR (p_tipo = 'comercio' AND te.nombre <> 'restaurante') OR te.nombre = p_tipo)
      AND (p_texto = '' OR e.nombre LIKE CONCAT('%', p_texto, '%') OR tc.nombre LIKE CONCAT('%', p_texto, '%')
           OR EXISTS (SELECT 1 FROM restaurante_opciones o WHERE o.establecimiento_id = e.id AND o.opcion LIKE CONCAT('%', p_texto, '%')))
      AND (p_provincia = 0 OR pr.id = p_provincia)
      AND (p_tipo_comida = '' OR tc.nombre = p_tipo_comida)
      AND (p_seguridad = '' OR EXISTS (SELECT 1 FROM restaurante_restricciones rr
                                       JOIN niveles_seguridad ns ON ns.id = rr.nivel_seguridad_id
                                       WHERE rr.establecimiento_id = e.id AND ns.nombre = p_seguridad))
      AND (p_info = 0 OR e.info_nutricional = 1)
      AND (v_n = 0 OR (SELECT COUNT(*) FROM restaurante_restricciones rr JOIN restricciones r ON r.id = rr.restriccion_id
                       WHERE rr.establecimiento_id = e.id AND FIND_IN_SET(r.clave, p_requeridas)) = v_n)
    ORDER BY e.nombre;
END$$

-- p_distrito:      id del distrito (determina cantón y provincia)
-- p_direccion:     señas exactas
-- p_telefonos:     separados por coma ("2222-3333,8888-9999")
-- p_tipo_comida:   texto libre; si no existe en el catálogo se agrega
-- p_restricciones: "clave" o "clave:nivel" separados por coma (ej.: "gluten:cocina_separada,mani")
-- p_opciones:      una opción apta por línea (solo restaurantes)
DROP PROCEDURE IF EXISTS sp_establecimiento_guardar$$
CREATE PROCEDURE sp_establecimiento_guardar(
    IN p_id INT, IN p_nombre VARCHAR(150), IN p_tipo VARCHAR(20), IN p_distrito INT, IN p_direccion VARCHAR(250),
    IN p_telefonos VARCHAR(255), IN p_tipo_comida VARCHAR(60), IN p_info TINYINT,
    IN p_horario VARCHAR(100), IN p_descripcion VARCHAR(500), IN p_restricciones VARCHAR(255), IN p_opciones TEXT,
    IN p_publicado TINYINT)
BEGIN
    DECLARE v_orden INT DEFAULT 0;
    DECLARE v_linea VARCHAR(150);
    DECLARE v_tipo INT;
    DECLARE v_comida INT DEFAULT NULL;
    DECLARE v_activo INT DEFAULT fn_estado('activo');
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

    SET v_tipo = (SELECT id FROM tipos_establecimiento WHERE nombre = p_tipo);
    IF v_tipo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de establecimiento no válido.';
    END IF;

    IF p_id > 0 AND p_tipo = 'restaurante'
       AND EXISTS (SELECT 1 FROM producto_tiendas WHERE establecimiento_id = p_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El comercio tiene productos a la venta; no puede pasar a restaurante.';
    END IF;

    START TRANSACTION;
    IF p_tipo = 'restaurante' AND p_tipo_comida <> '' THEN
        INSERT IGNORE INTO tipos_comida (nombre) VALUES (p_tipo_comida);
        SET v_comida = (SELECT id FROM tipos_comida WHERE nombre = p_tipo_comida);
    END IF;

    IF p_id = 0 THEN
        INSERT INTO establecimientos (nombre, tipo_establecimiento_id, tipo_comida_id, info_nutricional,
                                      horario, descripcion, estado_id)
        VALUES (p_nombre, v_tipo, v_comida, p_info, p_horario, p_descripcion,
                IF(p_publicado = 1, v_activo, fn_estado('pendiente')));
        SET p_id = LAST_INSERT_ID();
    ELSE
        UPDATE establecimientos
        SET nombre = p_nombre, tipo_establecimiento_id = v_tipo, tipo_comida_id = v_comida,
            info_nutricional = p_info, horario = p_horario, descripcion = p_descripcion
        WHERE id = p_id;
    END IF;

    -- Dirección (una por establecimiento)
    INSERT INTO direcciones (establecimiento_id, distrito_id, detalle, estado_id)
    VALUES (p_id, p_distrito, p_direccion, v_activo)
    ON DUPLICATE KEY UPDATE distrito_id = VALUES(distrito_id), detalle = VALUES(detalle);

    -- Teléfonos
    DELETE FROM telefonos WHERE establecimiento_id = p_id;
    WHILE p_telefonos <> '' DO
        SET v_linea = TRIM(SUBSTRING_INDEX(p_telefonos, ',', 1));
        SET p_telefonos = IF(LOCATE(',', p_telefonos) > 0, SUBSTRING(p_telefonos, LOCATE(',', p_telefonos) + 1), '');
        IF v_linea <> '' THEN
            INSERT IGNORE INTO telefonos (establecimiento_id, telefono, estado_id) VALUES (p_id, v_linea, v_activo);
        END IF;
    END WHILE;

    DELETE FROM restaurante_restricciones WHERE establecimiento_id = p_id;
    DELETE FROM restaurante_opciones WHERE establecimiento_id = p_id;
    IF p_tipo = 'restaurante' THEN
        -- Restricciones con su nivel de seguridad
        WHILE p_restricciones <> '' DO
            SET v_linea = TRIM(SUBSTRING_INDEX(p_restricciones, ',', 1));
            SET p_restricciones = IF(LOCATE(',', p_restricciones) > 0,
                                     SUBSTRING(p_restricciones, LOCATE(',', p_restricciones) + 1), '');
            IF v_linea <> '' THEN
                INSERT IGNORE INTO restaurante_restricciones (establecimiento_id, restriccion_id, nivel_seguridad_id)
                SELECT p_id, r.id,
                       (SELECT ns.id FROM niveles_seguridad ns
                        WHERE LOCATE(':', v_linea) > 0 AND ns.nombre = SUBSTRING_INDEX(v_linea, ':', -1))
                FROM restricciones r WHERE r.clave = SUBSTRING_INDEX(v_linea, ':', 1);
            END IF;
        END WHILE;
        -- Opciones aptas
        WHILE p_opciones <> '' DO
            SET v_linea = TRIM(SUBSTRING_INDEX(p_opciones, '\n', 1));
            SET p_opciones = IF(LOCATE('\n', p_opciones) > 0, SUBSTRING(p_opciones, LOCATE('\n', p_opciones) + 1), '');
            IF v_linea <> '' THEN
                SET v_orden = v_orden + 1;
                INSERT INTO restaurante_opciones (establecimiento_id, orden, opcion) VALUES (p_id, v_orden, v_linea);
            END IF;
        END WHILE;
    END IF;
    COMMIT;
    SELECT p_id AS id;
END$$

-- ---------------------------- PRODUCTOS --------------------------
-- Flujo A → B: p_excluir y los rangos vienen del perfil de la persona.
DROP PROCEDURE IF EXISTS sp_producto_consultar$$
CREATE PROCEDURE sp_producto_consultar(
    IN p_id INT, IN p_texto VARCHAR(100), IN p_categoria INT, IN p_marca VARCHAR(100), IN p_tienda INT,
    IN p_precio_max DECIMAL(10,2), IN p_excluir VARCHAR(255),
    IN p_carb_max DECIMAL(7,1), IN p_azucar_max DECIMAL(7,1), IN p_orden VARCHAR(20))
BEGIN
    SELECT p.id, p.nombre, p.marca, p.categoria_id, c.nombre AS categoria, p.precio, p.porcion_g, p.calorias,
           p.carbohidratos, p.azucares, p.fibra, p.proteina, p.grasa, p.sodio,
           p.ingredientes_etiqueta, p.alergenos_verificados,
           es.nombre AS estado, (p.estado_id = fn_estado('activo')) AS publicado, DATE(p.creado_en) AS creado,
           COALESCE((SELECT GROUP_CONCAT(i.nombre ORDER BY i.nombre SEPARATOR ', ') FROM producto_ingredientes pi
                     JOIN ingredientes i ON i.id = pi.ingrediente_id WHERE pi.producto_id = p.id), '') AS ingredientes,
           COALESCE((SELECT GROUP_CONCAT(pi.ingrediente_id ORDER BY pi.ingrediente_id) FROM producto_ingredientes pi
                     WHERE pi.producto_id = p.id), '') AS ingredientes_ids,
           COALESCE((SELECT GROUP_CONCAT(r.clave ORDER BY r.id) FROM producto_alergenos pa
                     JOIN restricciones r ON r.id = pa.restriccion_id JOIN niveles_presencia np ON np.id = pa.nivel_presencia_id
                     WHERE pa.producto_id = p.id AND np.nombre = 'contiene'), '') AS contiene,
           COALESCE((SELECT GROUP_CONCAT(r.clave ORDER BY r.id) FROM producto_alergenos pa
                     JOIN restricciones r ON r.id = pa.restriccion_id JOIN niveles_presencia np ON np.id = pa.nivel_presencia_id
                     WHERE pa.producto_id = p.id AND np.nombre = 'trazas'), '') AS trazas,
           COALESCE((SELECT GROUP_CONCAT(pt.establecimiento_id ORDER BY pt.establecimiento_id)
                     FROM producto_tiendas pt WHERE pt.producto_id = p.id), '') AS tiendas,
           -- "id_comercio:precio" por cada lugar de compra (precio vacío = no se conoce)
           COALESCE((SELECT GROUP_CONCAT(CONCAT(pt.establecimiento_id, ':', COALESCE(pt.precio, '')) ORDER BY pt.establecimiento_id)
                     FROM producto_tiendas pt WHERE pt.producto_id = p.id), '') AS precios_tienda,
           (SELECT COALESCE(pt.precio, p.precio) FROM producto_tiendas pt
            WHERE pt.producto_id = p.id AND pt.establecimiento_id = p_tienda) AS precio_tienda
    FROM productos p
    JOIN categorias_productos c ON c.id = p.categoria_id
    JOIN estados es ON es.id = p.estado_id
    WHERE (p_id = 0 OR p.id = p_id)
      AND (p_id > 0 OR p.estado_id = fn_estado('activo'))
      AND (p_texto = '' OR p.nombre LIKE CONCAT('%', p_texto, '%') OR p.marca LIKE CONCAT('%', p_texto, '%')
           OR EXISTS (SELECT 1 FROM producto_ingredientes pi JOIN ingredientes i ON i.id = pi.ingrediente_id
                      WHERE pi.producto_id = p.id AND i.nombre LIKE CONCAT('%', p_texto, '%')))
      AND (p_categoria = 0 OR p.categoria_id = p_categoria)
      AND (p_marca = '' OR p.marca = p_marca)
      AND (p_tienda = 0 OR EXISTS (SELECT 1 FROM producto_tiendas pt WHERE pt.producto_id = p.id AND pt.establecimiento_id = p_tienda))
      -- Con un comercio elegido se compara su precio; si no lo tiene, el de referencia.
      AND (p_precio_max IS NULL OR
           (p_tienda = 0 AND p.precio <= p_precio_max) OR
           (p_tienda > 0 AND EXISTS (SELECT 1 FROM producto_tiendas pt WHERE pt.producto_id = p.id
                                     AND pt.establecimiento_id = p_tienda AND COALESCE(pt.precio, p.precio) <= p_precio_max)))
      AND (p_carb_max IS NULL OR p.carbohidratos <= p_carb_max)
      AND (p_azucar_max IS NULL OR p.azucares <= p_azucar_max)
      -- Política de exclusión (guía 2.1):
      --   1) se excluye si la etiqueta lo declara como 'contiene';
      --   2) se excluye por 'trazas' cuando la restricción exige evitar trazas (celiaquía, alergias);
      --   3) se excluye si algún ingrediente incumple la restricción;
      --   4) con un perfil que excluye algo, no se recomienda un producto con alérgenos sin verificar.
      AND NOT EXISTS (SELECT 1 FROM producto_alergenos pa JOIN restricciones r ON r.id = pa.restriccion_id
                      JOIN niveles_presencia np ON np.id = pa.nivel_presencia_id
                      WHERE pa.producto_id = p.id AND FIND_IN_SET(r.clave, p_excluir)
                        AND (np.nombre = 'contiene' OR (np.nombre = 'trazas' AND r.evitar_trazas = 1)))
      AND NOT EXISTS (SELECT 1 FROM producto_ingredientes pi
                      JOIN ingrediente_restricciones ir ON ir.ingrediente_id = pi.ingrediente_id
                      JOIN restricciones r ON r.id = ir.restriccion_id
                      WHERE pi.producto_id = p.id AND FIND_IN_SET(r.clave, p_excluir))
      AND (p.alergenos_verificados = 1 OR NOT EXISTS (
               SELECT 1 FROM restricciones r JOIN tipos_restriccion t ON t.id = r.tipo_restriccion_id
               WHERE t.excluye = 1 AND FIND_IN_SET(r.clave, p_excluir)))
    ORDER BY
      CASE WHEN p_orden = 'precio' THEN COALESCE(precio_tienda, p.precio) END ASC,
      CASE WHEN p_orden = 'carbohidratos' THEN p.carbohidratos END ASC,
      CASE WHEN p_orden = 'recientes' THEN p.creado_en END DESC,
      p.nombre ASC;
END$$

-- p_ingredientes: ids de ingredientes separados por coma ("3,7,12")
-- p_ingredientes: ids de ingredientes separados por coma ("3,7,12")
-- p_etiqueta:     texto original de los ingredientes en la etiqueta (informativo)
-- p_verificados:  1 si los alérgenos se verificaron con la etiqueta
-- p_tiendas:      "id" o "id:precio" separados por coma ("1:3850,3,5:3990"); sin precio usa el de referencia
DROP PROCEDURE IF EXISTS sp_producto_guardar$$
CREATE PROCEDURE sp_producto_guardar(
    IN p_id INT, IN p_nombre VARCHAR(150), IN p_marca VARCHAR(100), IN p_categoria INT, IN p_precio DECIMAL(10,2),
    IN p_porcion DECIMAL(7,1), IN p_calorias DECIMAL(7,1), IN p_carbohidratos DECIMAL(7,1), IN p_azucares DECIMAL(7,1),
    IN p_fibra DECIMAL(7,1), IN p_proteina DECIMAL(7,1), IN p_grasa DECIMAL(7,1), IN p_sodio DECIMAL(8,1),
    IN p_ingredientes VARCHAR(500), IN p_etiqueta VARCHAR(1000), IN p_contiene VARCHAR(255), IN p_trazas VARCHAR(255),
    IN p_verificados TINYINT, IN p_tiendas VARCHAR(500), IN p_publicado TINYINT)
BEGIN
    DECLARE v_linea VARCHAR(40);
    DECLARE v_tienda INT;
    DECLARE v_precio VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    IF p_id = 0 THEN
        INSERT INTO productos (nombre, marca, categoria_id, precio, ingredientes_etiqueta, alergenos_verificados,
                               porcion_g, calorias, carbohidratos, azucares, fibra, proteina, grasa, sodio, estado_id)
        VALUES (p_nombre, p_marca, p_categoria, p_precio, p_etiqueta, p_verificados,
                p_porcion, p_calorias, p_carbohidratos, p_azucares, p_fibra, p_proteina, p_grasa, p_sodio,
                IF(p_publicado = 1, fn_estado('activo'), fn_estado('pendiente')));
        SET p_id = LAST_INSERT_ID();
    ELSE
        UPDATE productos
        SET nombre = p_nombre, marca = p_marca, categoria_id = p_categoria, precio = p_precio,
            ingredientes_etiqueta = p_etiqueta, alergenos_verificados = p_verificados, porcion_g = p_porcion,
            calorias = p_calorias, carbohidratos = p_carbohidratos, azucares = p_azucares, fibra = p_fibra,
            proteina = p_proteina, grasa = p_grasa, sodio = p_sodio
        WHERE id = p_id;
    END IF;
    DELETE FROM producto_ingredientes WHERE producto_id = p_id;
    DELETE FROM producto_alergenos WHERE producto_id = p_id;
    DELETE FROM producto_tiendas WHERE producto_id = p_id;
    INSERT INTO producto_ingredientes (producto_id, ingrediente_id)
        SELECT p_id, id FROM ingredientes WHERE FIND_IN_SET(id, p_ingredientes);
    INSERT INTO producto_alergenos (producto_id, restriccion_id, nivel_presencia_id)
        SELECT p_id, r.id, np.id FROM restricciones r JOIN niveles_presencia np ON np.nombre = 'contiene'
        WHERE FIND_IN_SET(r.clave, p_contiene);
    INSERT IGNORE INTO producto_alergenos (producto_id, restriccion_id, nivel_presencia_id)
        SELECT p_id, r.id, np.id FROM restricciones r JOIN niveles_presencia np ON np.nombre = 'trazas'
        WHERE FIND_IN_SET(r.clave, p_trazas);
    -- Lugares de compra con su precio (el trigger rechaza restaurantes)
    WHILE p_tiendas <> '' DO
        SET v_linea = TRIM(SUBSTRING_INDEX(p_tiendas, ',', 1));
        SET p_tiendas = IF(LOCATE(',', p_tiendas) > 0, SUBSTRING(p_tiendas, LOCATE(',', p_tiendas) + 1), '');
        IF v_linea <> '' THEN
            SET v_tienda = CAST(SUBSTRING_INDEX(v_linea, ':', 1) AS UNSIGNED);
            SET v_precio = IF(LOCATE(':', v_linea) > 0, TRIM(SUBSTRING_INDEX(v_linea, ':', -1)), '');
            INSERT INTO producto_tiendas (producto_id, establecimiento_id, precio)
            VALUES (p_id, v_tienda, NULLIF(v_precio, ''))
            ON DUPLICATE KEY UPDATE precio = VALUES(precio);
        END IF;
    END WHILE;
    COMMIT;
    SELECT p_id AS id;
END$$

-- ----------------------------- RECETAS ---------------------------
-- MySQL calcula la nutrición por porción y los alérgenos desde los ingredientes.
-- p_id = 0: un resultado (lista de recetas filtrada).
-- p_id > 0: cuatro resultados seguidos → 1) la receta, 2) ingredientes, 3) pasos, 4) sustituciones.
DROP PROCEDURE IF EXISTS sp_receta_consultar$$
CREATE PROCEDURE sp_receta_consultar(
    IN p_id INT, IN p_texto VARCHAR(100), IN p_categoria INT, IN p_tiempo_max INT, IN p_excluir VARCHAR(255),
    IN p_carb_max DECIMAL(7,1), IN p_azucar_max DECIMAL(7,1))
BEGIN
    SELECT r.id, r.titulo, r.categoria_id, c.nombre AS categoria, r.descripcion, r.tiempo_min, r.porciones,
           d.nombre AS dificultad, r.calorias, r.carbohidratos, r.azucares, r.fibra, r.proteina, r.grasa,
           r.usuario_id, es.nombre AS estado, (r.estado_id = fn_estado('activo')) AS publicado,
           DATE(r.creado_en) AS creado,
           ROUND(r.calorias / r.porciones, 1) AS porcion_calorias,
           ROUND(r.carbohidratos / r.porciones, 1) AS porcion_carbohidratos,
           ROUND(r.azucares / r.porciones, 1) AS porcion_azucares,
           ROUND(r.fibra / r.porciones, 1) AS porcion_fibra,
           ROUND(r.proteina / r.porciones, 1) AS porcion_proteina,
           ROUND(r.grasa / r.porciones, 1) AS porcion_grasa,
           COALESCE((SELECT GROUP_CONCAT(DISTINCT rs.clave ORDER BY rs.id) FROM receta_ingredientes ri
                     JOIN ingrediente_restricciones ir ON ir.ingrediente_id = ri.ingrediente_id
                     JOIN restricciones rs ON rs.id = ir.restriccion_id WHERE ri.receta_id = r.id), '') AS contiene
    FROM recetas r
    JOIN categorias_recetas c ON c.id = r.categoria_id
    JOIN dificultades d ON d.id = r.dificultad_id
    JOIN estados es ON es.id = r.estado_id
    WHERE (p_id = 0 OR r.id = p_id)
      AND (p_id > 0 OR r.estado_id = fn_estado('activo'))
      AND (p_texto = '' OR r.titulo LIKE CONCAT('%', p_texto, '%') OR r.descripcion LIKE CONCAT('%', p_texto, '%')
           OR EXISTS (SELECT 1 FROM receta_ingredientes ri JOIN ingredientes i ON i.id = ri.ingrediente_id
                      WHERE ri.receta_id = r.id AND i.nombre LIKE CONCAT('%', p_texto, '%')))
      AND (p_categoria = 0 OR r.categoria_id = p_categoria)
      AND (p_tiempo_max = 0 OR r.tiempo_min <= p_tiempo_max)
      AND (p_carb_max IS NULL OR r.carbohidratos / r.porciones <= p_carb_max)
      AND (p_azucar_max IS NULL OR r.azucares / r.porciones <= p_azucar_max)
      AND NOT EXISTS (SELECT 1 FROM receta_ingredientes ri
                      JOIN ingrediente_restricciones ir ON ir.ingrediente_id = ri.ingrediente_id
                      JOIN restricciones rs ON rs.id = ir.restriccion_id
                      WHERE ri.receta_id = r.id AND FIND_IN_SET(rs.clave, p_excluir))
    ORDER BY r.creado_en DESC, r.id DESC;

    IF p_id > 0 THEN
        -- 2) Ingredientes con las restricciones que incumple cada uno.
        SELECT ri.ingrediente_id, i.nombre, ri.cantidad, u.nombre AS unidad,
               COALESCE((SELECT GROUP_CONCAT(rs.clave ORDER BY rs.id) FROM ingrediente_restricciones ir
                         JOIN restricciones rs ON rs.id = ir.restriccion_id WHERE ir.ingrediente_id = i.id), '') AS contiene
        FROM receta_ingredientes ri
        JOIN ingredientes i ON i.id = ri.ingrediente_id
        LEFT JOIN unidades u ON u.id = ri.unidad_id
        WHERE ri.receta_id = p_id ORDER BY ri.orden;
        -- 3) Pasos.
        SELECT texto FROM receta_pasos WHERE receta_id = p_id ORDER BY orden;
        -- 4) Sustituciones (del catálogo) con el motivo propio de la receta.
        SELECT s.id AS sustitucion_id, s.original, s.sustituto, rs.motivo
        FROM receta_sustituciones rs JOIN sustituciones s ON s.id = rs.sustitucion_id
        WHERE rs.receta_id = p_id ORDER BY s.id;
    END IF;
END$$

-- Listas en texto, un elemento por línea; los campos de cada línea van separados por tab:
--   p_ingredientes:   "id_ingrediente<TAB>cantidad<TAB>unidad"   (cantidad y unidad pueden ir vacías)
--   p_pasos:          "texto del paso"
--   p_sustituciones:  "id_sustitucion<TAB>motivo"
DROP PROCEDURE IF EXISTS sp_receta_guardar$$
CREATE PROCEDURE sp_receta_guardar(
    IN p_id INT, IN p_titulo VARCHAR(150), IN p_categoria INT, IN p_descripcion VARCHAR(500), IN p_tiempo INT,
    IN p_porciones INT, IN p_dificultad VARCHAR(10), IN p_calorias DECIMAL(8,1), IN p_carbohidratos DECIMAL(8,1),
    IN p_azucares DECIMAL(8,1), IN p_fibra DECIMAL(8,1), IN p_proteina DECIMAL(8,1), IN p_grasa DECIMAL(8,1),
    IN p_usuario INT, IN p_ingredientes TEXT, IN p_pasos TEXT, IN p_sustituciones TEXT, IN p_publicado TINYINT)
BEGIN
    DECLARE v_linea VARCHAR(700);
    DECLARE v_cantidad VARCHAR(20);
    DECLARE v_unidad VARCHAR(30);
    DECLARE v_orden INT DEFAULT 0;
    DECLARE v_dificultad INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

    SET v_dificultad = (SELECT id FROM dificultades WHERE nombre = p_dificultad);
    IF v_dificultad IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Dificultad no válida.';
    END IF;

    START TRANSACTION;
    IF p_id = 0 THEN
        INSERT INTO recetas (titulo, categoria_id, descripcion, tiempo_min, porciones, dificultad_id, calorias,
                             carbohidratos, azucares, fibra, proteina, grasa, usuario_id, estado_id)
        VALUES (p_titulo, p_categoria, p_descripcion, p_tiempo, p_porciones, v_dificultad, p_calorias,
                p_carbohidratos, p_azucares, p_fibra, p_proteina, p_grasa, NULLIF(p_usuario, 0),
                IF(p_publicado = 1, fn_estado('activo'), fn_estado('pendiente')));
        SET p_id = LAST_INSERT_ID();
    ELSE
        UPDATE recetas
        SET titulo = p_titulo, categoria_id = p_categoria, descripcion = p_descripcion, tiempo_min = p_tiempo,
            porciones = p_porciones, dificultad_id = v_dificultad, calorias = p_calorias, carbohidratos = p_carbohidratos,
            azucares = p_azucares, fibra = p_fibra, proteina = p_proteina, grasa = p_grasa
        WHERE id = p_id;
    END IF;
    DELETE FROM receta_ingredientes WHERE receta_id = p_id;
    DELETE FROM receta_pasos WHERE receta_id = p_id;
    DELETE FROM receta_sustituciones WHERE receta_id = p_id;

    -- Ingredientes
    SET v_orden = 0;
    WHILE p_ingredientes <> '' DO
        SET v_linea = SUBSTRING_INDEX(p_ingredientes, '\n', 1);
        SET p_ingredientes = IF(LOCATE('\n', p_ingredientes) > 0, SUBSTRING(p_ingredientes, LOCATE('\n', p_ingredientes) + 1), '');
        IF v_linea <> '' THEN
            SET v_orden = v_orden + 1;
            SET v_cantidad = IF(LOCATE('\t', v_linea) > 0, TRIM(SUBSTRING_INDEX(SUBSTRING_INDEX(v_linea, '\t', 2), '\t', -1)), '');
            SET v_unidad = IF(CHAR_LENGTH(v_linea) - CHAR_LENGTH(REPLACE(v_linea, '\t', '')) >= 2,
                              TRIM(SUBSTRING_INDEX(v_linea, '\t', -1)), '');
            INSERT INTO receta_ingredientes (receta_id, ingrediente_id, cantidad, unidad_id, orden)
            VALUES (p_id, SUBSTRING_INDEX(v_linea, '\t', 1), NULLIF(v_cantidad, ''),
                    (SELECT id FROM unidades WHERE nombre = v_unidad), v_orden)
            ON DUPLICATE KEY UPDATE cantidad = VALUES(cantidad), unidad_id = VALUES(unidad_id);
        END IF;
    END WHILE;

    -- Pasos
    SET v_orden = 0;
    WHILE p_pasos <> '' DO
        SET v_linea = SUBSTRING_INDEX(p_pasos, '\n', 1);
        SET p_pasos = IF(LOCATE('\n', p_pasos) > 0, SUBSTRING(p_pasos, LOCATE('\n', p_pasos) + 1), '');
        IF v_linea <> '' THEN
            SET v_orden = v_orden + 1;
            INSERT INTO receta_pasos (receta_id, orden, texto) VALUES (p_id, v_orden, v_linea);
        END IF;
    END WHILE;

    -- Sustituciones
    WHILE p_sustituciones <> '' DO
        SET v_linea = SUBSTRING_INDEX(p_sustituciones, '\n', 1);
        SET p_sustituciones = IF(LOCATE('\n', p_sustituciones) > 0, SUBSTRING(p_sustituciones, LOCATE('\n', p_sustituciones) + 1), '');
        IF v_linea <> '' THEN
            INSERT INTO receta_sustituciones (receta_id, sustitucion_id, motivo)
            VALUES (p_id, SUBSTRING_INDEX(v_linea, '\t', 1),
                    IF(LOCATE('\t', v_linea) > 0, SUBSTRING_INDEX(v_linea, '\t', -1), ''))
            ON DUPLICATE KEY UPDATE motivo = VALUES(motivo);
        END IF;
    END WHILE;
    COMMIT;
    SELECT p_id AS id;
END$$

-- ----------------------------- USUARIOS --------------------------
-- p_id > 0 por id; p_email <> '' por correo activo (incluye clave_hash para autenticar); ambos vacíos: todos.
-- "condicion" ya no se guarda: se calcula a partir de las restricciones del usuario.
DROP PROCEDURE IF EXISTS sp_usuario_consultar$$
CREATE PROCEDURE sp_usuario_consultar(IN p_id INT, IN p_email VARCHAR(190))
BEGIN
    SELECT x.id, x.nombre, x.primer_apellido, x.segundo_apellido,
           CONCAT_WS(' ', x.nombre, x.primer_apellido, NULLIF(x.segundo_apellido, '')) AS nombre_completo,
           x.email, x.correos, x.clave_hash, x.rol, x.estado, x.bloqueado, x.creado,
           CASE WHEN x.n_excluye > 0 AND x.n_control > 0 THEN 'ambas'
                WHEN x.n_control > 0 THEN 'diabetes'
                WHEN x.n_excluye > 0 THEN 'exclusion'
                ELSE 'ninguna' END AS condicion,
           x.carb_max, x.azucar_max, x.restricciones, x.favoritos
    FROM (
        SELECT u.id, u.nombre, u.primer_apellido, u.segundo_apellido,
               COALESCE(NULLIF(p_email, ''),
                        (SELECT MIN(c.correo) FROM correos c WHERE c.usuario_id = u.id AND c.estado_id = fn_estado('activo'))) AS email,
               COALESCE((SELECT GROUP_CONCAT(c.correo ORDER BY c.correo) FROM correos c
                         WHERE c.usuario_id = u.id AND c.estado_id = fn_estado('activo')), '') AS correos,
               IF(p_email <> '', u.clave_hash, NULL) AS clave_hash,
               ro.nombre AS rol, es.nombre AS estado, (u.estado_id = fn_estado('bloqueado')) AS bloqueado,
               DATE(u.creado_en) AS creado,
               (SELECT COUNT(*) FROM usuario_restricciones ur JOIN restricciones r ON r.id = ur.restriccion_id
                JOIN tipos_restriccion t ON t.id = r.tipo_restriccion_id WHERE ur.usuario_id = u.id AND t.excluye = 1) AS n_excluye,
               (SELECT COUNT(*) FROM usuario_restricciones ur JOIN restricciones r ON r.id = ur.restriccion_id
                JOIN tipos_restriccion t ON t.id = r.tipo_restriccion_id WHERE ur.usuario_id = u.id AND t.excluye = 0) AS n_control,
               (SELECT MIN(ur.carb_max) FROM usuario_restricciones ur WHERE ur.usuario_id = u.id) AS carb_max,
               (SELECT MIN(ur.azucar_max) FROM usuario_restricciones ur WHERE ur.usuario_id = u.id) AS azucar_max,
               COALESCE((SELECT GROUP_CONCAT(r.clave ORDER BY r.id) FROM usuario_restricciones ur
                         JOIN restricciones r ON r.id = ur.restriccion_id WHERE ur.usuario_id = u.id), '') AS restricciones,
               COALESCE((SELECT GROUP_CONCAT(f.ref ORDER BY f.creado_en DESC) FROM (
                             SELECT usuario_id, CONCAT('producto:', producto_id) AS ref, creado_en FROM favoritos_productos
                             UNION ALL
                             SELECT usuario_id, CONCAT('receta:', receta_id), creado_en FROM favoritos_recetas
                             UNION ALL
                             SELECT usuario_id, CONCAT('restaurante:', establecimiento_id), creado_en FROM favoritos_establecimientos
                         ) f WHERE f.usuario_id = u.id), '') AS favoritos
        FROM usuarios u
        JOIN roles ro ON ro.id = u.rol_id
        JOIN estados es ON es.id = u.estado_id
        WHERE (p_id = 0 OR u.id = p_id)
          AND (p_email = '' OR EXISTS (SELECT 1 FROM correos c WHERE c.usuario_id = u.id AND c.correo = p_email
                                       AND c.estado_id = fn_estado('activo')))
    ) x
    ORDER BY x.nombre, x.primer_apellido;
END$$

-- p_hash NULL conserva la contraseña actual (al actualizar el perfil).
-- p_email: correo principal; si cambia, el anterior queda inactivo.
-- p_restricciones: claves separadas por coma; para diabetes se incluye su clave ("diabetes").
-- p_carb / p_azucar: se guardan en la restricción de control (diabetes) del usuario.
DROP PROCEDURE IF EXISTS sp_usuario_guardar$$
CREATE PROCEDURE sp_usuario_guardar(
    IN p_id INT, IN p_nombre VARCHAR(60), IN p_primer_apellido VARCHAR(60), IN p_segundo_apellido VARCHAR(60),
    IN p_email VARCHAR(190), IN p_hash VARCHAR(255), IN p_rol VARCHAR(20),
    IN p_carb DECIMAL(6,1), IN p_azucar DECIMAL(6,1), IN p_bloqueado TINYINT, IN p_restricciones VARCHAR(255))
BEGIN
    DECLARE v_rol INT;
    DECLARE v_estado INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

    SET v_rol = (SELECT id FROM roles WHERE nombre = p_rol);
    IF v_rol IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Rol no válido.';
    END IF;
    SET v_estado = IF(p_bloqueado = 1, fn_estado('bloqueado'), fn_estado('activo'));

    START TRANSACTION;
    IF p_id = 0 THEN
        INSERT INTO usuarios (nombre, primer_apellido, segundo_apellido, clave_hash, rol_id, estado_id)
        VALUES (p_nombre, p_primer_apellido, p_segundo_apellido, p_hash, v_rol, v_estado);
        SET p_id = LAST_INSERT_ID();
    ELSE
        UPDATE usuarios
        SET nombre = p_nombre, primer_apellido = p_primer_apellido, segundo_apellido = p_segundo_apellido,
            clave_hash = COALESCE(p_hash, clave_hash), rol_id = v_rol, estado_id = v_estado
        WHERE id = p_id;
    END IF;

    -- Correo principal
    INSERT INTO correos (usuario_id, correo, estado_id) VALUES (p_id, p_email, fn_estado('activo'))
    ON DUPLICATE KEY UPDATE estado_id = fn_estado('activo');
    UPDATE correos SET estado_id = fn_estado('inactivo') WHERE usuario_id = p_id AND correo <> p_email;

    -- Restricciones y límites
    DELETE FROM usuario_restricciones WHERE usuario_id = p_id;
    INSERT INTO usuario_restricciones (usuario_id, restriccion_id)
        SELECT p_id, id FROM restricciones WHERE FIND_IN_SET(clave, p_restricciones);
    UPDATE usuario_restricciones ur
    JOIN restricciones r ON r.id = ur.restriccion_id
    JOIN tipos_restriccion t ON t.id = r.tipo_restriccion_id
    SET ur.carb_max = p_carb, ur.azucar_max = p_azucar
    WHERE ur.usuario_id = p_id AND t.excluye = 0;
    COMMIT;
    SELECT p_id AS id;
END$$

-- Agrega el favorito si no existe o lo quita si existe.
-- p_tipo: 'producto' | 'receta' | 'restaurante'
-- Agrega el favorito si no existe o lo quita si existe.
-- p_tipo: 'producto' | 'receta' | 'restaurante'. Solo se agregan registros publicados (guía 2.3).
DROP PROCEDURE IF EXISTS sp_favorito_alternar$$
CREATE PROCEDURE sp_favorito_alternar(IN p_usuario INT, IN p_tipo VARCHAR(20), IN p_ref INT)
BEGIN
    DECLARE v_existe INT DEFAULT 0;
    DECLARE v_publicado INT DEFAULT 0;
    DECLARE v_activo INT DEFAULT fn_estado('activo');
    CASE p_tipo
        WHEN 'producto' THEN
            SET v_existe = (SELECT COUNT(*) FROM favoritos_productos WHERE usuario_id = p_usuario AND producto_id = p_ref);
            SET v_publicado = (SELECT COUNT(*) FROM productos WHERE id = p_ref AND estado_id = v_activo);
        WHEN 'receta' THEN
            SET v_existe = (SELECT COUNT(*) FROM favoritos_recetas WHERE usuario_id = p_usuario AND receta_id = p_ref);
            SET v_publicado = (SELECT COUNT(*) FROM recetas WHERE id = p_ref AND estado_id = v_activo);
        WHEN 'restaurante' THEN
            SET v_existe = (SELECT COUNT(*) FROM favoritos_establecimientos WHERE usuario_id = p_usuario AND establecimiento_id = p_ref);
            SET v_publicado = (SELECT COUNT(*) FROM establecimientos WHERE id = p_ref AND estado_id = v_activo);
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de favorito no válido.';
    END CASE;
    IF v_existe = 0 AND v_publicado = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro no existe o no está publicado.';
    END IF;
    CASE p_tipo
        WHEN 'producto' THEN
            IF v_existe > 0 THEN DELETE FROM favoritos_productos WHERE usuario_id = p_usuario AND producto_id = p_ref;
            ELSE INSERT INTO favoritos_productos (usuario_id, producto_id) VALUES (p_usuario, p_ref);
            END IF;
        WHEN 'receta' THEN
            IF v_existe > 0 THEN DELETE FROM favoritos_recetas WHERE usuario_id = p_usuario AND receta_id = p_ref;
            ELSE INSERT INTO favoritos_recetas (usuario_id, receta_id) VALUES (p_usuario, p_ref);
            END IF;
        ELSE
            IF v_existe > 0 THEN DELETE FROM favoritos_establecimientos WHERE usuario_id = p_usuario AND establecimiento_id = p_ref;
            ELSE INSERT INTO favoritos_establecimientos (usuario_id, establecimiento_id) VALUES (p_usuario, p_ref);
            END IF;
    END CASE;
    SELECT IF(v_existe > 0, 0, 1) AS agregado;
END$$

-- p_accion: listar | agregar | marcar | quitar | vaciar | vaciar_hechos
-- p_receta: receta de la que sale el elemento (0 = ninguna)
DROP PROCEDURE IF EXISTS sp_compra_gestionar$$
CREATE PROCEDURE sp_compra_gestionar(IN p_accion VARCHAR(20), IN p_usuario INT, IN p_id INT,
                                     IN p_texto VARCHAR(160), IN p_receta INT)
BEGIN
    DECLARE v_pendiente INT DEFAULT fn_estado('pendiente');
    DECLARE v_completado INT DEFAULT fn_estado('completado');
    CASE p_accion
        WHEN 'agregar' THEN INSERT IGNORE INTO lista_compras (usuario_id, texto, receta_id, estado_id)
                            VALUES (p_usuario, p_texto, NULLIF(p_receta, 0), v_pendiente);
        WHEN 'marcar' THEN UPDATE lista_compras SET estado_id = IF(estado_id = v_completado, v_pendiente, v_completado)
                           WHERE id = p_id AND usuario_id = p_usuario;
        WHEN 'quitar' THEN DELETE FROM lista_compras WHERE id = p_id AND usuario_id = p_usuario;
        WHEN 'vaciar' THEN DELETE FROM lista_compras WHERE usuario_id = p_usuario;
        WHEN 'vaciar_hechos' THEN DELETE FROM lista_compras WHERE usuario_id = p_usuario AND estado_id = v_completado;
        ELSE BEGIN END;
    END CASE;
    IF p_accion = 'listar' THEN
        SELECT lc.id, lc.texto, lc.receta_id, COALESCE(r.titulo, '') AS origen, (lc.estado_id = v_completado) AS hecho
        FROM lista_compras lc LEFT JOIN recetas r ON r.id = lc.receta_id
        WHERE lc.usuario_id = p_usuario ORDER BY hecho, lc.id;
    ELSE
        SELECT ROW_COUNT() AS filas;
    END IF;
END$$

-- ----------------------------- RESEÑAS ---------------------------
-- p_tipo: 'producto' | 'receta' | 'restaurante'
DROP PROCEDURE IF EXISTS sp_resena_consultar$$
CREATE PROCEDURE sp_resena_consultar(IN p_tipo VARCHAR(20), IN p_ref INT)
BEGIN
    -- Autor abreviado para proteger la identidad: "Ana C."
    SELECT re.id, re.puntaje, re.comentario, DATE(re.creado_en) AS fecha,
           CONCAT(u.nombre, ' ', LEFT(u.primer_apellido, 1), '.') AS autor
    FROM (
        SELECT id, usuario_id, puntaje, comentario, creado_en FROM resenas_productos
        WHERE p_tipo = 'producto' AND producto_id = p_ref
        UNION ALL
        SELECT id, usuario_id, puntaje, comentario, creado_en FROM resenas_recetas
        WHERE p_tipo = 'receta' AND receta_id = p_ref
        UNION ALL
        SELECT id, usuario_id, puntaje, comentario, creado_en FROM resenas_establecimientos
        WHERE p_tipo = 'restaurante' AND establecimiento_id = p_ref
    ) re
    JOIN usuarios u ON u.id = re.usuario_id
    ORDER BY re.creado_en DESC, re.id DESC;
END$$

-- Una reseña por persona y registro: si ya existe, se actualiza. Solo sobre registros publicados (guía 2.3).
DROP PROCEDURE IF EXISTS sp_resena_guardar$$
CREATE PROCEDURE sp_resena_guardar(IN p_tipo VARCHAR(20), IN p_ref INT, IN p_usuario INT, IN p_puntaje INT, IN p_comentario VARCHAR(600))
BEGIN
    DECLARE v_activo INT DEFAULT fn_estado('activo');
    DECLARE v_publicado INT DEFAULT 0;
    CASE p_tipo
        WHEN 'producto' THEN SET v_publicado = (SELECT COUNT(*) FROM productos WHERE id = p_ref AND estado_id = v_activo);
        WHEN 'receta' THEN SET v_publicado = (SELECT COUNT(*) FROM recetas WHERE id = p_ref AND estado_id = v_activo);
        WHEN 'restaurante' THEN SET v_publicado = (SELECT COUNT(*) FROM establecimientos e
                                                   JOIN tipos_establecimiento t ON t.id = e.tipo_establecimiento_id
                                                   WHERE e.id = p_ref AND e.estado_id = v_activo AND t.nombre = 'restaurante');
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de reseña no válido.';
    END CASE;
    IF v_publicado = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El registro no existe o no está publicado.';
    END IF;
    CASE p_tipo
        WHEN 'producto' THEN INSERT INTO resenas_productos (producto_id, usuario_id, puntaje, comentario)
                             VALUES (p_ref, p_usuario, p_puntaje, p_comentario)
                             ON DUPLICATE KEY UPDATE puntaje = VALUES(puntaje), comentario = VALUES(comentario), creado_en = CURRENT_TIMESTAMP;
        WHEN 'receta' THEN INSERT INTO resenas_recetas (receta_id, usuario_id, puntaje, comentario)
                           VALUES (p_ref, p_usuario, p_puntaje, p_comentario)
                           ON DUPLICATE KEY UPDATE puntaje = VALUES(puntaje), comentario = VALUES(comentario), creado_en = CURRENT_TIMESTAMP;
        ELSE INSERT INTO resenas_establecimientos (establecimiento_id, usuario_id, puntaje, comentario)
             VALUES (p_ref, p_usuario, p_puntaje, p_comentario)
             ON DUPLICATE KEY UPDATE puntaje = VALUES(puntaje), comentario = VALUES(comentario), creado_en = CURRENT_TIMESTAMP;
    END CASE;
    SELECT p_ref AS id;
END$$

-- ----------------------------- APORTES ---------------------------
-- Flujo 1 → 2 → 3. p_estado = '' todos; p_usuario = 0 de todas las personas.
DROP PROCEDURE IF EXISTS sp_aporte_consultar$$
CREATE PROCEDURE sp_aporte_consultar(IN p_id INT, IN p_estado VARCHAR(20), IN p_usuario INT)
BEGIN
    SELECT a.id, a.usuario_id, CONCAT_WS(' ', u.nombre, u.primer_apellido) AS autor, ta.nombre AS tipo,
           CASE WHEN a.producto_id IS NOT NULL THEN 'producto'
                WHEN a.receta_id IS NOT NULL THEN 'receta'
                WHEN a.establecimiento_id IS NOT NULL THEN 'restaurante' END AS entidad,
           COALESCE(a.producto_id, a.receta_id, a.establecimiento_id) AS ref_id,
           COALESCE(p.corrige_id, r.corrige_id, e.corrige_id) AS corrige_id,
           a.titulo, a.descripcion, es.nombre AS estado, a.motivo, DATE(a.creado_en) AS fecha
    FROM aportes a
    LEFT JOIN productos p ON p.id = a.producto_id
    LEFT JOIN recetas r ON r.id = a.receta_id
    LEFT JOIN establecimientos e ON e.id = a.establecimiento_id
    JOIN usuarios u ON u.id = a.usuario_id
    JOIN tipos_aporte ta ON ta.id = a.tipo_aporte_id
    JOIN estados es ON es.id = a.estado_id
    WHERE (p_id = 0 OR a.id = p_id) AND (p_estado = '' OR es.nombre = p_estado) AND (p_usuario = 0 OR a.usuario_id = p_usuario)
    ORDER BY a.creado_en DESC, a.id DESC;
END$$

-- p_id = 0 registra un aporte pendiente.
--   p_tipo:    'nuevo' | 'correccion' | 'reporte'
--   p_entidad: 'producto' | 'receta' | 'restaurante'
--   p_ref:     id de la propuesta (nuevo/correccion) o del registro reportado (0 = ninguno)
--   p_corrige: en una corrección, id del registro original (se guarda en la propuesta)
-- p_id > 0 lo resuelve (solo si sigue pendiente; devuelve filas = 0 si ya estaba resuelto).
--   Aprobar una propuesta NUEVA la publica (activo). Las correcciones las copia PHP al original
--   con sp_<entidad>_guardar; la propuesta de una corrección o de un rechazo queda inactiva.
DROP PROCEDURE IF EXISTS sp_aporte_guardar$$
CREATE PROCEDURE sp_aporte_guardar(
    IN p_id INT, IN p_usuario INT, IN p_tipo VARCHAR(20), IN p_entidad VARCHAR(20), IN p_ref INT, IN p_corrige INT,
    IN p_titulo VARCHAR(150), IN p_descripcion VARCHAR(1000), IN p_estado VARCHAR(20), IN p_motivo VARCHAR(300))
BEGIN
    DECLARE v_tipo VARCHAR(30);
    DECLARE v_producto INT;
    DECLARE v_receta INT;
    DECLARE v_establecimiento INT;
    DECLARE v_filas INT DEFAULT 1;
    DECLARE v_final INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;

    IF p_id = 0 AND p_tipo NOT IN ('nuevo', 'correccion', 'reporte') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de aporte no válido.';
    END IF;
    IF p_id = 0 AND p_tipo = 'correccion' AND p_corrige = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Una corrección debe indicar el registro original.';
    END IF;

    START TRANSACTION;
    IF p_id = 0 THEN
        INSERT INTO aportes (usuario_id, tipo_aporte_id, producto_id, receta_id, establecimiento_id,
                             titulo, descripcion, estado_id)
        VALUES (p_usuario, (SELECT id FROM tipos_aporte WHERE nombre = p_tipo),
                IF(p_entidad = 'producto', NULLIF(p_ref, 0), NULL),
                IF(p_entidad = 'receta', NULLIF(p_ref, 0), NULL),
                IF(p_entidad = 'restaurante', NULLIF(p_ref, 0), NULL),
                p_titulo, p_descripcion, fn_estado('pendiente'));
        SET p_id = LAST_INSERT_ID();
        IF p_tipo = 'correccion' THEN
            UPDATE productos SET corrige_id = p_corrige WHERE p_entidad = 'producto' AND id = p_ref;
            UPDATE recetas SET corrige_id = p_corrige WHERE p_entidad = 'receta' AND id = p_ref;
            UPDATE establecimientos SET corrige_id = p_corrige WHERE p_entidad = 'restaurante' AND id = p_ref;
        END IF;
    ELSE
        IF p_estado NOT IN ('aprobado', 'rechazado') THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Un aporte solo puede aprobarse o rechazarse.';
        END IF;
        SELECT ta.nombre, a.producto_id, a.receta_id, a.establecimiento_id
          INTO v_tipo, v_producto, v_receta, v_establecimiento
        FROM aportes a JOIN tipos_aporte ta ON ta.id = a.tipo_aporte_id
        WHERE a.id = p_id AND a.estado_id = fn_estado('pendiente');
        UPDATE aportes SET estado_id = fn_estado(p_estado), motivo = p_motivo
        WHERE id = p_id AND estado_id = fn_estado('pendiente');
        SET v_filas = ROW_COUNT();
        IF v_filas > 0 AND v_tipo IN ('nuevo', 'correccion') THEN
            -- Nueva aprobada: se publica. Corrección o rechazo: la propuesta queda inactiva.
            SET v_final = IF(p_estado = 'aprobado' AND v_tipo = 'nuevo', fn_estado('activo'), fn_estado('inactivo'));
            UPDATE productos SET estado_id = v_final WHERE id = v_producto;
            UPDATE recetas SET estado_id = v_final WHERE id = v_receta;
            UPDATE establecimientos SET estado_id = v_final WHERE id = v_establecimiento;
        END IF;
    END IF;
    COMMIT;
    -- filas = 0: el aporte no existe o ya había sido resuelto.
    SELECT p_id AS id, v_filas AS filas;
END$$

-- -------------------------- PRIMEROS PASOS -----------------------
DROP PROCEDURE IF EXISTS sp_guia_consultar$$
CREATE PROCEDURE sp_guia_consultar()
BEGIN
    SELECT g.clave, g.titulo AS guia_titulo, g.resumen, s.id AS seccion_id, s.titulo AS seccion_titulo, p.texto
    FROM guias g
    JOIN guia_secciones s ON s.guia_clave = g.clave
    JOIN guia_puntos p ON p.seccion_id = s.id
    ORDER BY g.orden, s.orden, p.orden;
END$$

DROP PROCEDURE IF EXISTS sp_sustitucion_consultar$$
CREATE PROCEDURE sp_sustitucion_consultar(IN p_grupo VARCHAR(40))
BEGIN
    SELECT s.id, s.grupo, s.original, s.sustituto, s.uso,
           COALESCE((SELECT GROUP_CONCAT(r.clave ORDER BY r.id) FROM sustitucion_restricciones sr
                     JOIN restricciones r ON r.id = sr.restriccion_id WHERE sr.sustitucion_id = s.id), '') AS aplica_a
    FROM sustituciones s
    WHERE p_grupo = '' OR s.grupo = p_grupo ORDER BY s.id;
END$$

-- p_aplica_a: claves de restricciones separadas por coma ("lactosa,diabetes")
DROP PROCEDURE IF EXISTS sp_sustitucion_guardar$$
CREATE PROCEDURE sp_sustitucion_guardar(IN p_id INT, IN p_grupo VARCHAR(40), IN p_original VARCHAR(120),
                                        IN p_sustituto VARCHAR(160), IN p_uso VARCHAR(120), IN p_aplica_a VARCHAR(255))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    IF p_id = 0 THEN
        INSERT INTO sustituciones (grupo, original, sustituto, uso) VALUES (p_grupo, p_original, p_sustituto, p_uso);
        SET p_id = LAST_INSERT_ID();
    ELSE
        UPDATE sustituciones SET grupo = p_grupo, original = p_original, sustituto = p_sustituto, uso = p_uso
        WHERE id = p_id;
    END IF;
    DELETE FROM sustitucion_restricciones WHERE sustitucion_id = p_id;
    INSERT INTO sustitucion_restricciones (sustitucion_id, restriccion_id)
        SELECT p_id, id FROM restricciones WHERE FIND_IN_SET(clave, p_aplica_a);
    COMMIT;
    SELECT p_id AS id;
END$$

-- ------------------- RECUPERACIÓN DE CONTRASEÑA ------------------
-- PHP genera el token con random_bytes(), envía el enlace por correo y aquí guarda solo hash('sha256', token).
-- Si el correo no existe no se registra nada; PHP responde igual en ambos casos (no revela cuentas).
-- Devuelve usuario_id y nombre para armar el correo; sin filas si el correo no existe o está bloqueado.
DROP PROCEDURE IF EXISTS sp_recuperacion_crear$$
CREATE PROCEDURE sp_recuperacion_crear(IN p_email VARCHAR(190), IN p_token_hash CHAR(64), IN p_minutos INT)
BEGIN
    DECLARE v_usuario INT DEFAULT NULL;
    SELECT u.id INTO v_usuario FROM usuarios u JOIN correos c ON c.usuario_id = u.id
    WHERE c.correo = p_email AND c.estado_id = fn_estado('activo') AND u.estado_id = fn_estado('activo') LIMIT 1;
    IF v_usuario IS NOT NULL THEN
        -- Una sola solicitud vigente por persona: las anteriores quedan anuladas.
        UPDATE recuperaciones SET usado_en = NOW() WHERE usuario_id = v_usuario AND usado_en IS NULL;
        INSERT INTO recuperaciones (usuario_id, token_hash, expira_en)
        VALUES (v_usuario, p_token_hash, NOW() + INTERVAL p_minutos MINUTE);
        SELECT u.id AS usuario_id, u.nombre FROM usuarios u WHERE u.id = v_usuario;
    END IF;
END$$

-- Comprueba un token sin gastarlo (para mostrar el formulario de nueva contraseña).
DROP PROCEDURE IF EXISTS sp_recuperacion_validar$$
CREATE PROCEDURE sp_recuperacion_validar(IN p_token_hash CHAR(64))
BEGIN
    SELECT r.usuario_id FROM recuperaciones r
    WHERE r.token_hash = p_token_hash AND r.usado_en IS NULL AND r.expira_en > NOW();
END$$

-- Cambia la contraseña e invalida el token. filas = 0: token inexistente, vencido o ya usado.
DROP PROCEDURE IF EXISTS sp_recuperacion_usar$$
CREATE PROCEDURE sp_recuperacion_usar(IN p_token_hash CHAR(64), IN p_hash VARCHAR(255))
BEGIN
    DECLARE v_usuario INT DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT usuario_id INTO v_usuario FROM recuperaciones
    WHERE token_hash = p_token_hash AND usado_en IS NULL AND expira_en > NOW() FOR UPDATE;
    IF v_usuario IS NOT NULL THEN
        UPDATE usuarios SET clave_hash = p_hash WHERE id = v_usuario;
        UPDATE recuperaciones SET usado_en = NOW() WHERE token_hash = p_token_hash;
    END IF;
    COMMIT;
    SELECT IF(v_usuario IS NULL, 0, 1) AS filas;
END$$

-- ---------------------- BORRADO DE CATÁLOGOS ---------------------
-- Las llaves foráneas ON DELETE RESTRICT impiden borrar registros en uso (error 23000).
DROP PROCEDURE IF EXISTS sp_eliminar$$
CREATE PROCEDURE sp_eliminar(IN p_tabla VARCHAR(30), IN p_id INT)
BEGIN
    CASE p_tabla
        WHEN 'productos' THEN DELETE FROM productos WHERE id = p_id;
        WHEN 'recetas' THEN DELETE FROM recetas WHERE id = p_id;
        WHEN 'ingredientes' THEN DELETE FROM ingredientes WHERE id = p_id;
        WHEN 'establecimientos' THEN DELETE FROM establecimientos WHERE id = p_id;
        WHEN 'categorias_productos' THEN DELETE FROM categorias_productos WHERE id = p_id;
        WHEN 'categorias_recetas' THEN DELETE FROM categorias_recetas WHERE id = p_id;
        WHEN 'restricciones' THEN DELETE FROM restricciones WHERE id = p_id;
        WHEN 'sustituciones' THEN DELETE FROM sustituciones WHERE id = p_id;
        ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tabla no permitida.';
    END CASE;
    SELECT ROW_COUNT() AS filas;
END$$

DELIMITER ;


-- =====================================================================
-- NutriChoice | Cuenta MySQL exclusiva de la aplicación (guía de mejoras 1.3)
-- Se crea al importar este archivo con una cuenta de administración (por ejemplo root en XAMPP).
--
-- La aplicación solo ejecuta procedimientos almacenados (CALL ...), por eso
-- basta con el permiso EXECUTE: no puede leer ni modificar tablas directamente,
-- eliminar tablas ni administrar usuarios del motor.
-- Los procedimientos se ejecutan con los permisos de quien los creó (SQL SECURITY DEFINER).
--
-- Cambie la contraseña antes de ejecutar y configúrela fuera del repositorio:
--   DB_USER=nutrichoice_app  DB_PASSWORD=<la contraseña elegida>
-- =====================================================================
CREATE USER IF NOT EXISTS 'nutrichoice_app'@'localhost' IDENTIFIED BY 'CAMBIAR_esta_clave_2026';
CREATE USER IF NOT EXISTS 'nutrichoice_app'@'127.0.0.1' IDENTIFIED BY 'CAMBIAR_esta_clave_2026';

GRANT EXECUTE ON `nutrichoice`.* TO 'nutrichoice_app'@'localhost';
GRANT EXECUTE ON `nutrichoice`.* TO 'nutrichoice_app'@'127.0.0.1';

FLUSH PRIVILEGES;
