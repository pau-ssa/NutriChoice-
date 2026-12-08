USE `nutrichoice`;
SET NAMES utf8mb4;

-- =====================================================================
-- NutriChoice | Datos de prueba para el modelo normalizado
-- Mismos registros de la versión anterior, adaptados a las tablas nuevas.
-- Importar DESPUÉS de nutrichoice.sql (los catálogos fijos ya vienen ahí).
-- Estados: 1 activo, 2 inactivo, 3 pendiente, 4 aprobado, 5 rechazado, 6 bloqueado, 7 completado
-- =====================================================================

-- ---------- Ubicación (cantones y distritos usados por los establecimientos) ----------
INSERT INTO cantones (id, provincia_id, nombre) VALUES
  (1, 1, 'San José'), (2, 1, 'Escazú'), (3, 1, 'Montes de Oca'), (4, 1, 'Curridabat'), (5, 1, 'Alajuelita'),
  (6, 2, 'Alajuela'), (7, 2, 'San Ramón'),
  (8, 3, 'Cartago'), (9, 3, 'Paraíso'),
  (10, 4, 'Heredia'), (11, 4, 'Santo Domingo'),
  (12, 5, 'Liberia'), (13, 5, 'Nicoya'),
  (14, 6, 'Puntarenas'), (15, 6, 'Garabito'),
  (16, 7, 'Limón'), (17, 7, 'Talamanca');

INSERT INTO distritos (id, canton_id, nombre) VALUES
  (1, 1, 'Carmen'), (2, 1, 'Catedral'), (3, 1, 'Hospital'),
  (4, 2, 'Escazú'), (5, 2, 'San Rafael'), (6, 2, 'San Antonio'),
  (7, 3, 'San Pedro'), (8, 3, 'Sabanilla'),
  (9, 4, 'Curridabat'), (10, 4, 'Granadilla'),
  (11, 5, 'Alajuelita'), (12, 5, 'San Felipe'),
  (13, 6, 'Alajuela'), (14, 6, 'San José'),
  (15, 7, 'San Ramón'),
  (16, 8, 'Oriental'), (17, 8, 'Occidental'),
  (18, 9, 'Paraíso'), (19, 9, 'Orosi'),
  (20, 10, 'Heredia'), (21, 10, 'Mercedes'),
  (22, 11, 'Santo Domingo'),
  (23, 12, 'Liberia'), (24, 13, 'Nicoya'),
  (25, 14, 'Puntarenas'), (26, 15, 'Jacó'),
  (27, 16, 'Limón'), (28, 17, 'Cahuita');

-- ---------- Catálogos del proyecto ----------
INSERT INTO tipos_comida (id, nombre) VALUES
  (1, 'Comida típica'), (2, 'Vegetariana'), (3, 'Italiana'), (4, 'Mariscos'), (5, 'Cafetería');

INSERT INTO categorias_productos (id, nombre) VALUES
  (1, 'Panadería y harinas'),
  (2, 'Lácteos y alternativas'),
  (3, 'Snacks'),
  (4, 'Granos y pastas'),
  (5, 'Bebidas'),
  (6, 'Endulzantes');

INSERT INTO categorias_recetas (id, nombre) VALUES
  (1, 'Desayuno'),
  (2, 'Plato fuerte'),
  (3, 'Repostería'),
  (4, 'Merienda');

-- Características alimentarias. Tipos: 1 Alergia, 2 Intolerancia, 3 Estilo de alimentación, 4 Condición de salud.
-- evitar_trazas = 1: el filtro también excluye los productos que "pueden contener" (guía 2.1).
INSERT INTO restricciones (id, clave, nombre, descripcion, tipo_restriccion_id, evitar_trazas) VALUES
  (1, 'gluten', 'Sin gluten', 'Enfermedad celíaca o sensibilidad al gluten (trigo, cebada, centeno).', 2, 1),
  (2, 'lactosa', 'Sin lactosa', 'Intolerancia a la lactosa o alergia a la proteína de la leche.', 2, 0),
  (3, 'mani', 'Sin maní', 'Alergia al maní (cacahuate).', 1, 1),
  (4, 'nueces', 'Sin nueces', 'Alergia a frutos de cáscara: almendra, marañón, nuez, avellana.', 1, 1),
  (5, 'huevo', 'Sin huevo', 'Alergia al huevo.', 1, 1),
  (6, 'soya', 'Sin soya', 'Alergia a la soya.', 1, 1),
  (7, 'mariscos', 'Sin mariscos', 'Alergia a crustáceos y moluscos.', 1, 1),
  (8, 'diabetes', 'Diabetes', 'Control de carbohidratos y azúcares por porción.', 4, 0);

-- Ingredientes (1-24 de la versión anterior; 25-38 salen de las etiquetas de los productos)
INSERT INTO ingredientes (id, nombre, disponible_cr) VALUES
  (1, 'Harina de arroz', 1),
  (2, 'Harina de trigo', 1),
  (3, 'Fécula de yuca', 1),
  (4, 'Masa de maíz', 1),
  (5, 'Leche de vaca', 1),
  (6, 'Bebida de avena sin gluten', 1),
  (7, 'Huevo', 1),
  (8, 'Queso turrialba', 1),
  (9, 'Frijoles negros', 1),
  (10, 'Arroz', 1),
  (11, 'Plátano maduro', 1),
  (12, 'Zanahoria', 1),
  (13, 'Eritritol', 1),
  (14, 'Azúcar', 1),
  (15, 'Mantequilla de maní', 1),
  (16, 'Aceite de coco', 1),
  (17, 'Chayote', 1),
  (18, 'Pollo', 1),
  (19, 'Culantro', 1),
  (20, 'Semillas de chía', 1),
  (21, 'Salsa de soya', 1),
  (22, 'Almendras', 1),
  (23, 'Canela', 1),
  (24, 'Cebolla', 1),
  (25, 'Avena certificada sin gluten', 1),
  (26, 'Maní', 1),
  (27, 'Cacao', 1),
  (28, 'Lecitina de soya', 1),
  (29, 'Leche descremada deslactosada', 1),
  (30, 'Arroz integral', 1),
  (31, 'Fécula de papa', 1),
  (32, 'Goma xantana', 1),
  (33, 'Pulpa de cas', 1),
  (34, 'Sucralosa', 1),
  (35, 'Marañón', 1),
  (36, 'Semillas de girasol', 1),
  (37, 'Semillas de calabaza', 1),
  (38, 'Aceite de girasol', 1);

INSERT INTO ingrediente_restricciones (ingrediente_id, restriccion_id) VALUES
  (2, 1),
  (5, 2),
  (7, 5),
  (8, 2),
  (15, 3),
  (21, 6),
  (21, 1),
  (22, 4),
  (26, 3),
  (28, 6),
  (35, 4);

-- ---------- Supermercados, tiendas y restaurantes ----------
-- Tipos: 1 supermercado, 2 tienda, 3 restaurante
INSERT INTO establecimientos (id, nombre, tipo_establecimiento_id, tipo_comida_id, info_nutricional, horario, descripcion, estado_id) VALUES
  (1, 'MasxMenos', 1, NULL, 0, '', '', 1),
  (2, 'MegaSuper', 1, NULL, 0, '', '', 1),
  (3, 'Naturista Vida Sana', 2, NULL, 0, '', '', 1),
  (4, 'Mercado del Valle', 1, NULL, 0, '', '', 1),
  (5, 'Club Mayoreo', 1, NULL, 0, '', '', 1),
  (101, 'Soda La Libre', 3, 1, 1, 'L-S 7:00 a 17:00', 'Soda con cocina 100 % libre de gluten y menú adaptado para diabetes.', 1),
  (102, 'Verde Bistró', 3, 2, 1, 'M-D 11:00 a 21:00', 'Opciones veganas marcadas en el menú; la cocina es compartida.', 1),
  (103, 'Pizzería Masa Madre', 3, 3, 0, 'M-D 12:00 a 22:00', 'Horno exclusivo para masas sin gluten.', 1),
  (104, 'Mar y Tierra Puntarenas', 3, 4, 0, 'M-D 10:00 a 20:00', 'Personal capacitado para pedidos sin gluten; consultar contacto cruzado.', 1),
  (105, 'Café Equilibrio', 3, 5, 1, 'L-S 6:30 a 18:00', 'Carta con conteo de carbohidratos por porción.', 1),
  (106, 'Soda El Maicito', 3, 1, 0, '', '', 2);

INSERT INTO direcciones (establecimiento_id, distrito_id, detalle, estado_id) VALUES
  (1, 9, '200 m este de la rotonda', 1),
  (2, 20, 'Heredia centro, frente al parque', 1),
  (3, 1, 'Barrio Escalante, calle 33', 1),
  (4, 16, 'Contiguo a las ruinas', 1),
  (5, 13, 'Autopista General Cañas', 1),
  (101, 7, '100 m norte de la iglesia', 1),
  (102, 22, 'Plaza Las Flores, local 4', 1),
  (103, 4, 'Avenida Escazú, local 12', 1),
  (104, 25, 'Paseo de los Turistas, 300 m oeste del muelle', 1),
  (105, 18, 'Frente a la plaza', 1),
  (106, 27, 'Limón centro (dirección sin verificar)', 1);

INSERT INTO telefonos (establecimiento_id, telefono, estado_id) VALUES
  (1, '2222-1001', 1),
  (2, '2260-2002', 1),
  (3, '2280-3003', 1),
  (4, '2551-4004', 1),
  (5, '2440-5005', 1),
  (101, '2225-1101', 1),
  (102, '2244-1102', 1),
  (103, '2288-1103', 1),
  (104, '2661-1104', 1),
  (105, '2575-1105', 1);

-- Nivel de seguridad: 1 cocina separada, 2 opciones adaptadas (antes era uno solo por restaurante)
INSERT INTO restaurante_restricciones (establecimiento_id, restriccion_id, nivel_seguridad_id) VALUES
  (101, 1, 1),
  (101, 2, 1),
  (101, 3, 1),
  (101, 8, 2),
  (102, 2, 2),
  (102, 5, 2),
  (102, 7, 2),
  (103, 1, 1),
  (104, 1, 2),
  (104, 2, 2),
  (105, 1, 2),
  (105, 3, 2),
  (105, 4, 2),
  (105, 8, 2);

INSERT INTO restaurante_opciones (establecimiento_id, orden, opcion) VALUES
  (101, 1, 'Casado con tortilla de maíz'),
  (101, 2, 'Gallo pinto sin natilla'),
  (101, 3, 'Picadillo de arracache'),
  (102, 1, 'Bowl de quinoa'),
  (102, 2, 'Tacos de hongos'),
  (102, 3, 'Postre de chía sin azúcar'),
  (103, 1, 'Pizza con masa de yuca'),
  (103, 2, 'Pasta de arroz al pomodoro'),
  (104, 1, 'Pescado a la plancha con ensalada'),
  (104, 2, 'Ceviche sin galletas'),
  (105, 1, 'Queque de zanahoria sin azúcar'),
  (105, 2, 'Pan de yuca'),
  (105, 3, 'Café con bebida de avena');

-- ---------- Usuarios de laboratorio (contraseñas en el README; solo localhost) ----------
-- Roles: 1 usuario, 2 colaborador, 3 admin
INSERT INTO usuarios (id, nombre, primer_apellido, segundo_apellido, clave_hash, rol_id, estado_id, creado_en) VALUES
  (1, 'Pepe', 'Administrador', '', '$2y$10$ehtuETqcgpdlTSRa3oynTu3NnW6OEwP7VJQ09lwed7QZ0M0RZYbZa', 3, 1, '2026-10-01 08:00:00'),
  (2, 'Ana', 'Colaboradora', '', '$2y$10$iAIYz53F83NPcGJQ7mh4z.axZnPsKtQZLc27yA.S6ux8Yo3LdhUIC', 2, 1, '2026-10-03 08:00:00'),
  (3, 'Carlos', 'Usuario', '', '$2y$10$jbmzc2CqsnVxwTrcC2uB/O4.2eUwxS0odubmaG3hUgF941MEHPRmW', 1, 1, '2026-10-10 08:00:00');

INSERT INTO correos (usuario_id, correo, estado_id) VALUES
  (1, 'admin@nutrichoice.com', 1),
  (2, 'colaborador@nutrichoice.com', 1),
  (3, 'carlosusuario@gmail.com', 1);

-- Ana: sin gluten (exclusión). Carlos: sin lactosa + diabetes con límites (antes condición "ambas").
INSERT INTO usuario_restricciones (usuario_id, restriccion_id, carb_max, azucar_max) VALUES
  (2, 1, NULL, NULL),
  (3, 2, NULL, NULL),
  (3, 8, 30, 6);

-- ---------- Productos (valores por porción) ----------
-- alergenos_verificados = 0 en el refresco y en la propuesta pendiente: datos de etiqueta sin verificar.
INSERT INTO productos (id, nombre, marca, categoria_id, precio, ingredientes_etiqueta, alergenos_verificados, porcion_g, calorias, carbohidratos, azucares, fibra, proteina, grasa, sodio, estado_id, creado_en) VALUES
  (1, 'Pan de molde sin gluten', 'Molino Libre', 1, 3850, 'Harina de arroz, fécula de yuca, agua, aceite vegetal, huevo, levadura, sal.', 1, 50, 120, 22, 2.5, 3, 2, 3, 190, 1, '2026-10-28 08:00:00'),
  (2, 'Bebida de avena sin azúcar', 'Finca Celeste', 2, 2450, 'Agua, avena certificada sin gluten, aceite de girasol, carbonato de calcio, sal.', 1, 240, 90, 14, 3, 2, 2, 3, 100, 1, '2026-10-30 08:00:00'),
  (3, 'Tortillas de maíz amarillo', 'Doña Tica', 1, 1200, 'Maíz nixtamalizado, agua, cal.', 1, 60, 130, 27, 0.5, 3, 3, 1.5, 20, 1, '2026-10-15 08:00:00'),
  (4, 'Galletas de chocolate con maní', 'Crujitos', 3, 1650, 'Harina de trigo, azúcar, maní, cacao, aceite de palma, lecitina de soya.', 1, 30, 150, 19, 9, 1, 3, 7, 95, 1, '2026-09-20 08:00:00'),
  (5, 'Yogur griego natural deslactosado', 'Lácteos del Valle', 2, 1900, 'Leche descremada deslactosada, cultivos lácticos, enzima lactasa.', 1, 150, 110, 6, 5, 0, 15, 3, 60, 1, '2026-11-02 08:00:00'),
  (6, 'Pasta de arroz integral', 'Tierra Verde', 4, 2700, 'Arroz integral, agua.', 1, 56, 200, 43, 0, 2, 4, 1.5, 0, 1, '2026-10-05 08:00:00'),
  (7, 'Eritritol granulado', 'DulceZero', 6, 4200, 'Eritritol.', 1, 5, 0, 5, 0, 0, 0, 0, 0, 1, '2026-11-06 08:00:00'),
  (8, 'Harina multiuso sin gluten', 'Molino Libre', 1, 3300, 'Harina de arroz, fécula de papa, fécula de yuca, goma xantana.', 1, 30, 105, 24, 0, 1, 1.5, 0.5, 5, 1, '2026-11-08 08:00:00'),
  (9, 'Refresco de cas sin azúcar', 'Frutal CR', 5, 950, 'Agua, pulpa de cas, ácido cítrico, sucralosa.', 0, 250, 15, 4, 3, 0, 0, 0, 15, 1, '2026-10-20 08:00:00'),
  (10, 'Mezcla de nueces y semillas', 'Tierra Verde', 3, 3950, 'Almendras, marañón, semillas de marañón, semillas de girasol, semillas de calabaza.', 1, 30, 180, 6, 1.5, 3, 6, 15, 0, 1, '2026-11-09 08:00:00'),
  (11, 'Galletas de arroz sabor natural', 'Crujitos', 3, 1350, 'Arroz integral, sal.', 0, 18, 70, 15, 0, 0.5, 1.5, 0.5, 30, 3, '2026-11-09 08:00:00');

INSERT INTO producto_ingredientes (producto_id, ingrediente_id) VALUES
  (1, 1), (1, 3), (1, 7),
  (2, 25), (2, 38),
  (3, 4),
  (4, 2), (4, 14), (4, 26), (4, 27), (4, 28),
  (5, 29),
  (6, 30),
  (7, 13),
  (8, 1), (8, 3), (8, 31), (8, 32),
  (9, 33), (9, 34),
  (10, 22), (10, 35), (10, 36), (10, 37),
  (11, 30);

-- Niveles de presencia: 1 contiene, 2 trazas
INSERT INTO producto_alergenos (producto_id, restriccion_id, nivel_presencia_id) VALUES
  (1, 5, 1),
  (1, 6, 2),
  (4, 1, 1),
  (4, 3, 1),
  (4, 6, 1),
  (4, 4, 2),
  (4, 2, 2),
  (10, 4, 1),
  (10, 3, 2);

-- Precio por comercio (guía 2.4). NULL: se vende ahí, pero se usa el precio de referencia.
INSERT INTO producto_tiendas (producto_id, establecimiento_id, precio) VALUES
  (1, 1, 3850),
  (1, 3, 3990),
  (2, 1, 2450),
  (2, 2, 2390),
  (2, 4, NULL),
  (3, 1, 1200),
  (3, 2, NULL),
  (3, 4, NULL),
  (3, 5, 1100),
  (4, 2, NULL),
  (4, 5, NULL),
  (5, 1, 1900),
  (5, 2, NULL),
  (5, 4, NULL),
  (6, 1, 2700),
  (6, 3, 2850),
  (7, 3, 4200),
  (7, 1, NULL),
  (8, 1, 3300),
  (8, 3, NULL),
  (8, 5, 3150),
  (9, 2, NULL),
  (9, 4, NULL),
  (9, 5, NULL),
  (10, 3, 3950),
  (10, 5, NULL),
  (11, 2, NULL);

-- ---------- Recetas (nutrición total de la receta) ----------
-- Dificultad: 1 Fácil, 2 Media, 3 Alta
INSERT INTO recetas (id, titulo, categoria_id, descripcion, tiempo_min, porciones, dificultad_id, calorias, carbohidratos, azucares, fibra, proteina, grasa, usuario_id, estado_id, creado_en) VALUES
  (1, 'Gallo pinto con tortilla de maíz', 1, 'El desayuno tico de siempre, naturalmente sin gluten.', 20, 4, 1, 1200, 220, 6, 40, 44, 18, 2, 1, '2026-10-25 08:00:00'),
  (2, 'Queque de zanahoria sin azúcar', 3, 'Endulzado con eritritol y harina de arroz: apto para diabetes y celiaquía.', 60, 10, 2, 2100, 290, 25, 18, 32, 120, 3, 1, '2026-11-03 08:00:00'),
  (3, 'Picadillo de chayote con pollo', 2, 'Plato fuerte bajo en carbohidratos y sin alérgenos comunes.', 35, 4, 1, 900, 36, 14, 12, 110, 30, 2, 1, '2026-11-07 08:00:00'),
  (4, 'Pudín de chía con bebida de avena', 4, 'Merienda sin lactosa, alta en fibra. Refrigerar toda la noche.', 10, 2, 1, 380, 38, 4, 20, 10, 18, 3, 1, '2026-11-01 08:00:00'),
  (5, 'Arepas de plátano maduro', 1, 'Sin harina de trigo; dulces de forma natural.', 15, 2, 1, 520, 72, 26, 5, 20, 16, 2, 1, '2026-10-18 08:00:00');

-- Unidades: 1 g, 2 kg, 3 ml, 4 l, 5 taza, 6 cucharada, 7 cucharadita, 8 unidad, 9 pizca, 10 al gusto
INSERT INTO receta_ingredientes (receta_id, ingrediente_id, cantidad, unidad_id, orden) VALUES
  (1, 10, 2, 5, 1),
  (1, 9, 1.5, 5, 2),
  (1, 24, 0.5, 8, 3),
  (1, 19, 2, 6, 4),
  (1, 4, 4, 8, 5),
  (2, 1, 2, 5, 1),
  (2, 12, 2, 5, 2),
  (2, 7, 3, 8, 3),
  (2, 13, 0.75, 5, 4),
  (2, 16, 0.5, 5, 5),
  (2, 23, 1, 7, 6),
  (3, 17, 3, 8, 1),
  (3, 18, 400, 1, 2),
  (3, 24, 1, 8, 3),
  (3, 19, NULL, 10, 4),
  (4, 20, 4, 6, 1),
  (4, 6, 1, 5, 2),
  (4, 23, 1, 9, 3),
  (4, 13, 1, 7, 4),
  (5, 11, 1, 8, 1),
  (5, 7, 2, 8, 2),
  (5, 1, 3, 6, 3),
  (5, 15, 1, 6, 4);

INSERT INTO receta_pasos (receta_id, orden, texto) VALUES
  (1, 1, 'Sofría la cebolla en una cucharada de aceite.'),
  (1, 2, 'Agregue los frijoles con un poco de su caldo y deje reducir.'),
  (1, 3, 'Incorpore el arroz y mezcle hasta integrar.'),
  (1, 4, 'Termine con culantro picado y sirva con tortillas de maíz calientes.'),
  (2, 1, 'Precaliente el horno a 180 °C.'),
  (2, 2, 'Bata los huevos con el eritritol y el aceite de coco.'),
  (2, 3, 'Agregue la zanahoria y la canela.'),
  (2, 4, 'Incorpore la harina de arroz cernida.'),
  (2, 5, 'Hornee 40 minutos en molde engrasado.'),
  (3, 1, 'Pele y corte el chayote en cubos pequeños.'),
  (3, 2, 'Sofría la cebolla, agregue el pollo y el chayote.'),
  (3, 3, 'Tape y cocine 15 minutos a fuego bajo.'),
  (3, 4, 'Ajuste la sal y termine con culantro.'),
  (4, 1, 'Mezcle la chía con la bebida de avena.'),
  (4, 2, 'Agregue canela y endulzante.'),
  (4, 3, 'Refrigere al menos 4 horas.'),
  (5, 1, 'Machaque el plátano.'),
  (5, 2, 'Mezcle con huevo y harina de arroz.'),
  (5, 3, 'Cocine porciones pequeñas en sartén antiadherente.');

-- ---------- Sustituciones (catálogo general) ----------
INSERT INTO sustituciones (id, grupo, original, sustituto, uso) VALUES
  (1, 'Harinas', 'Harina de trigo', 'Harina de arroz + fécula de yuca (70/30)', 'Queques, panes y repostería'),
  (2, 'Harinas', 'Pan rallado', 'Harina de maíz o tortilla molida', 'Empanizados'),
  (3, 'Harinas', 'Pasta de trigo', 'Pasta de arroz o de maíz', 'Platos fuertes'),
  (4, 'Lácteos', 'Leche de vaca', 'Bebida de avena, arroz o coco', 'Batidos, café, repostería'),
  (5, 'Lácteos', 'Natilla', 'Yogur griego deslactosado', 'Acompañamiento de gallo pinto'),
  (6, 'Lácteos', 'Mantequilla', 'Aceite de coco', 'Horneado'),
  (7, 'Azúcares', 'Azúcar blanca', 'Eritritol o stevia', 'Bebidas y repostería'),
  (8, 'Azúcares', 'Tapa de dulce', 'Canela y vainilla para aromatizar', 'Agua dulce, café'),
  (9, 'Azúcares', 'Arroz blanco', 'Arroz de coliflor o mitad arroz / mitad vegetales', 'Casado'),
  (10, 'Otros', 'Huevo (para ligar)', '1 cda de chía + 3 cdas de agua', 'Queques y panqueques'),
  (11, 'Otros', 'Mantequilla de maní', 'Pasta de semillas de girasol', 'Untables y batidos'),
  (12, 'Otros', 'Salsa inglesa', 'Salsa inglesa certificada sin gluten', 'Aderezos y guisos'),
  (13, 'Otros', 'Mantequilla de maní', 'Semillas de chía', 'Arepas y batidos');

INSERT INTO sustitucion_restricciones (sustitucion_id, restriccion_id) VALUES
  (1, 1), (2, 1), (3, 1),
  (4, 2), (5, 2), (6, 2),
  (7, 8), (8, 8), (9, 8),
  (10, 5), (11, 3), (12, 1), (13, 3);

-- Sustituciones sugeridas en cada receta (antes guardaban el texto; ahora apuntan al catálogo)
INSERT INTO receta_sustituciones (receta_id, sustitucion_id, motivo) VALUES
  (1, 12, 'Algunas marcas contienen malta de cebada.'),
  (2, 7, 'Reduce los azúcares por porción sin afectar la glucosa.'),
  (2, 1, 'Libre de gluten.'),
  (4, 4, 'Sin lactosa.'),
  (5, 13, 'Para personas con alergia al maní.');

-- ---------- Comunidad ----------
INSERT INTO resenas_productos (producto_id, usuario_id, puntaje, comentario, creado_en) VALUES
  (1, 2, 5, 'Suave y no se desmorona. El mejor pan sin gluten que he probado en el país.', '2026-11-01 08:00:00'),
  (1, 3, 4, 'Buen sabor; tostado queda excelente.', '2026-11-04 08:00:00');

INSERT INTO resenas_recetas (receta_id, usuario_id, puntaje, comentario, creado_en) VALUES
  (2, 2, 5, 'Quedó húmedo y nadie notó que era sin azúcar.', '2026-11-05 08:00:00');

INSERT INTO resenas_establecimientos (establecimiento_id, usuario_id, puntaje, comentario, creado_en) VALUES
  (101, 2, 5, 'Cocina realmente separada; el personal conoce la celiaquía.', '2026-10-29 08:00:00'),
  (102, 3, 4, 'Muchas opciones sin lácteos y con información nutricional.', '2026-11-02 08:00:00'),
  (105, 3, 5, 'Indican los carbohidratos de cada postre. ¡Muy útil!', '2026-11-06 08:00:00');

INSERT INTO favoritos_productos (usuario_id, producto_id) VALUES (3, 2);
INSERT INTO favoritos_recetas (usuario_id, receta_id) VALUES (3, 2);
INSERT INTO favoritos_establecimientos (usuario_id, establecimiento_id) VALUES (3, 105);

-- Aportes. Tipos: 1 nuevo, 2 correccion, 3 reporte. Estados: 3 pendiente, 4 aprobado, 5 rechazado.
-- La propuesta rechazada (106) queda inactiva, igual que lo haría sp_aporte_guardar.
INSERT INTO aportes (id, usuario_id, tipo_aporte_id, producto_id, receta_id, establecimiento_id, titulo, descripcion, estado_id, motivo, creado_en) VALUES
  (1, 2, 1, 11, NULL, NULL, 'Galletas de arroz sabor natural', '', 3, '', '2026-11-09 08:00:00'),
  (2, 3, 3, 1, NULL, NULL, 'Precio desactualizado: Pan de molde sin gluten', 'En La Cosecha de Curridabat ahora cuesta ₡3 990.', 3, '', '2026-11-10 08:00:00'),
  (3, 2, 1, NULL, NULL, 106, 'Soda El Maicito', '', 5, 'No se pudo verificar la dirección ni el teléfono.', '2026-10-20 08:00:00'),
  (4, 3, 1, NULL, 4, NULL, 'Pudín de chía con bebida de avena', '', 4, '', '2026-10-31 08:00:00');

-- Lista de compras (3 pendiente, 7 completado)
INSERT INTO lista_compras (usuario_id, texto, receta_id, estado_id) VALUES
  (3, 'Bebida de avena sin azúcar', NULL, 3);

-- ---------- Primeros pasos ----------
INSERT INTO guias (clave, titulo, resumen, orden) VALUES
  ('celiaquia', 'Enfermedad celíaca', 'Una dieta sin gluten estricta y de por vida.', 1),
  ('diabetes', 'Diabetes', 'Conteo de carbohidratos, porciones y elecciones informadas.', 2),
  ('alergias', 'Alergias e intolerancias', 'Identificar alérgenos y evitar el contacto cruzado.', 3);

INSERT INTO guia_secciones (id, guia_clave, orden, titulo) VALUES
  (1, 'celiaquia', 1, 'Cómo leer etiquetas'),
  (2, 'celiaquia', 2, 'Qué evitar o vigilar'),
  (3, 'celiaquia', 3, 'Organizar la cocina'),
  (4, 'celiaquia', 4, 'Comer fuera de casa'),
  (5, 'diabetes', 1, 'Cómo leer etiquetas'),
  (6, 'diabetes', 2, 'Qué vigilar'),
  (7, 'diabetes', 3, 'Organizar la cocina'),
  (8, 'diabetes', 4, 'Comer fuera de casa'),
  (9, 'alergias', 1, 'Cómo leer etiquetas'),
  (10, 'alergias', 2, 'Qué evitar o vigilar'),
  (11, 'alergias', 3, 'Organizar la cocina'),
  (12, 'alergias', 4, 'Comer fuera de casa');

INSERT INTO guia_puntos (seccion_id, orden, texto) VALUES
  (1, 1, 'Busque trigo, cebada, centeno, malta y avena no certificada en la lista de ingredientes.'),
  (1, 2, 'Revise las leyendas "puede contener" o "elaborado en líneas que procesan trigo".'),
  (1, 3, 'Prefiera productos con sello o declaración "sin gluten".'),
  (2, 1, 'Pan, pastas, galletas y empanizados de trigo.'),
  (2, 2, 'Salsas espesadas con harina, salsa de soya y salsa inglesa.'),
  (2, 3, 'Cervezas de malta.'),
  (3, 1, 'Use tostadora, tablas y coladores exclusivos.'),
  (3, 2, 'Guarde los productos sin gluten en estantes superiores.'),
  (3, 3, 'Limpie superficies antes de cocinar.'),
  (4, 1, 'Pregunte por cocina separada y aceite exclusivo para freír.'),
  (4, 2, 'Consulte el directorio de restaurantes con nivel de seguridad.'),
  (4, 3, 'Lleve una tarjeta que explique su condición.'),
  (5, 1, 'Fíjese primero en el tamaño de la porción.'),
  (5, 2, 'Revise carbohidratos totales y azúcares por porción.'),
  (5, 3, 'La fibra ayuda a moderar la absorción de los carbohidratos.'),
  (6, 1, 'Bebidas azucaradas, refrescos naturales con azúcar añadida y repostería.'),
  (6, 2, 'Porciones grandes de arroz, pan y tortillas.'),
  (6, 3, 'Productos "light" que no reducen carbohidratos.'),
  (7, 1, 'Use el método del plato: ½ vegetales, ¼ proteína, ¼ carbohidratos.'),
  (7, 2, 'Tenga a mano medidores de taza y una balanza.'),
  (7, 3, 'Planifique meriendas con proteína y fibra.'),
  (8, 1, 'Pida el casado con más ensalada y menos arroz.'),
  (8, 2, 'Prefiera restaurantes que publican información nutricional.'),
  (8, 3, 'Defina con su profesional de salud sus rangos personales.'),
  (9, 1, 'Los alérgenos suelen aparecer en negrita o en la sección "Contiene".'),
  (9, 2, 'Revise cada compra: las fórmulas cambian.'),
  (9, 3, 'Atención a nombres alternos: caseína y suero (leche), albúmina (huevo).'),
  (10, 1, 'Productos a granel sin etiqueta.'),
  (10, 2, 'Salsas, aderezos y postres de origen desconocido.'),
  (10, 3, 'Leyendas de trazas cuando la alergia es severa.'),
  (11, 1, 'Rotule recipientes.'),
  (11, 2, 'Cocine primero los platos sin alérgenos.'),
  (11, 3, 'Lave utensilios con agua y jabón.'),
  (12, 1, 'Informe su alergia al ordenar, no solo al mesero sino a cocina.'),
  (12, 2, 'Lleve consigo la medicación indicada por su médico.'),
  (12, 3, 'Consulte las reseñas de otras personas con su misma restricción.');
