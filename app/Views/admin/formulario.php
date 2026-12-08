<?php
/** Formulario de catálogos simples: ingredientes, categorías, características y supermercados/tiendas. */
use App\Controllers\AdminController;
?>
<div class="contenedor">
  <p class="migas"><a href="<?= e(ruta('admin')) ?>">Administración</a> › <a href="<?= e(ruta('catalogo', null, ['tipo' => $tipo])) ?>"><?= e(AdminController::CATALOGOS[$tipo]) ?></a> › <?= $id ? 'Editar' : 'Nuevo' ?></p>
  <h1><?= e($encabezado) ?></h1>
  <div class="lateral-layout">
    <aside class="lateral">
      <ul class="lateral__lista">
        <?= sub_link($sub, 'panel', ruta('admin'), 'Panel y moderación') ?>
        <?= sub_link($sub, 'usuarios', ruta('usuarios'), 'Gestión de usuarios') ?>
        <?= sub_link($sub, 'catalogos', ruta('catalogo'), 'Restricciones y catálogos') ?>
      </ul>
    </aside>
    <form class="panel formulario" method="post" action="<?= e(ruta($accionForm)) ?>" data-validar novalidate>
      <?= csrf_campo() ?>
      <?php foreach ($ocultos as $nombre => $valor): ?><input type="hidden" name="<?= e($nombre) ?>" value="<?= e($valor) ?>"><?php endforeach; ?>
      <?php if ($errores): ?>
        <div class="alerta alerta--error" role="alert"><?php foreach ($errores as $error): ?><?= e($error) ?><br><?php endforeach; ?></div>
      <?php endif; ?>
      <div class="campo">
        <label class="campo__etiqueta" for="nombre"><?= $tipo === 'caracteristicas' ? 'Etiqueta visible (p. ej. «Sin gluten»)' : 'Nombre' ?> *</label>
        <input class="campo__control" id="nombre" name="nombre" required maxlength="120" value="<?= e($datos['nombre']) ?>">
      </div>
      <?php if ($tipo === 'ingredientes'): ?>
        <div class="campo">
          <span class="campo__etiqueta">Incumple las restricciones (contiene)</span>
          <div class="chips">
            <?php foreach ($restricciones as $r): $sel = in_array($r['clave'], $datos['contiene'], true); ?>
              <label class="chip<?= $sel ? ' chip--activo' : '' ?>"><input class="sr-only" type="checkbox" name="contiene[]" value="<?= e($r['clave']) ?>"<?= marcado($sel) ?>> <?= e(str_replace('Sin ', '', $r['nombre'])) ?></label>
            <?php endforeach; ?>
          </div>
        </div>
        <label class="opcion"><input type="checkbox" name="disponible_cr" value="1"<?= marcado(!empty($datos['disponible_cr'])) ?>> Disponible en Costa Rica</label>
      <?php elseif ($tipo === 'categorias'): ?>
        <div class="campo">
          <span class="campo__etiqueta">Clasifica</span>
          <label class="opcion"><input type="radio" name="tipo_categoria" value="producto"<?= marcado($datos['tipo'] === 'producto') ?><?= $id ? ' disabled' : '' ?>> Productos</label>
          <label class="opcion"><input type="radio" name="tipo_categoria" value="receta"<?= marcado($datos['tipo'] === 'receta') ?><?= $id ? ' disabled' : '' ?>> Recetas</label>
          <?php if ($id): ?>
            <input type="hidden" name="tipo_categoria" value="<?= e($datos['tipo']) ?>">
            <span class="campo__ayuda">Una categoría existente no cambia de tipo: productos y recetas usan tablas distintas.</span>
          <?php endif; ?>
        </div>
      <?php elseif ($tipo === 'caracteristicas'): ?>
        <div class="campo">
          <label class="campo__etiqueta" for="clave">Clave interna *</label>
          <input class="campo__control" id="clave" name="clave" required pattern="[a-z_]{3,30}" maxlength="30" value="<?= e($datos['clave']) ?>">
          <span class="campo__ayuda">Minúsculas sin espacios, p. ej. sesamo.</span>
        </div>
        <div class="campo">
          <label class="campo__etiqueta" for="descripcion">Descripción</label>
          <textarea class="campo__control" id="descripcion" name="descripcion" maxlength="300"><?= e($datos['descripcion']) ?></textarea>
        </div>
        <div class="campo">
          <label class="campo__etiqueta" for="tipo_restriccion_id">Tipo *</label>
          <select class="campo__control" id="tipo_restriccion_id" name="tipo_restriccion_id" required>
            <?php foreach ($tiposRestr as $v => $t): ?><option value="<?= (int) $v ?>"<?= marcado((int) ($datos['tipo_restriccion_id'] ?? 1) === $v, 'selected') ?>><?= e($t) ?></option><?php endforeach; ?>
          </select>
          <span class="campo__ayuda">Las condiciones de salud (p. ej. diabetes) se controlan con rangos; las demás excluyen productos.</span>
        </div>
        <label class="opcion"><input type="checkbox" name="evitar_trazas" value="1"<?= marcado(!empty($datos['evitar_trazas'])) ?>> También excluir productos que «pueden contener» trazas</label>
      <?php else: ?>
        <div class="formulario__fila">
          <div class="campo">
            <label class="campo__etiqueta" for="tipo_comercio">Tipo</label>
            <select class="campo__control" id="tipo_comercio" name="tipo_comercio">
              <option value="supermercado"<?= marcado(($datos['tipo'] ?? '') === 'supermercado', 'selected') ?>>Supermercado</option>
              <option value="tienda"<?= marcado(($datos['tipo'] ?? '') === 'tienda', 'selected') ?>>Tienda</option>
            </select>
          </div>
          <div class="campo">
            <label class="campo__etiqueta" for="provincia">Provincia *</label>
            <select class="campo__control" id="provincia" name="provincia" required>
              <option value="">Seleccione…</option>
              <?php foreach ($provincias as $pr): ?><option<?= marcado($datos['provincia'] === $pr, 'selected') ?>><?= e($pr) ?></option><?php endforeach; ?>
            </select>
          </div>
        </div>
        <div class="formulario__fila">
          <div class="campo">
            <label class="campo__etiqueta" for="distrito_id">Distrito *</label>
            <select class="campo__control" id="distrito_id" name="distrito_id" required data-distritos-de="provincia">
              <option value="">Seleccione…</option>
              <?php foreach ($distritos as $di): ?>
                <option value="<?= (int) $di['id'] ?>" data-provincia="<?= e($di['provincia']) ?>"<?= marcado((int) ($datos['distrito_id'] ?? 0) === $di['id'], 'selected') ?>><?= e($di['canton'] . ' · ' . $di['nombre']) ?></option>
              <?php endforeach; ?>
            </select>
          </div>
          <div class="campo">
            <label class="campo__etiqueta" for="direccion">Dirección exacta (señas) *</label>
            <input class="campo__control" id="direccion" name="direccion" required maxlength="250" value="<?= e($datos['direccion']) ?>">
          </div>
        </div>
        <div class="formulario__fila">
          <div class="campo">
            <label class="campo__etiqueta" for="telefono">Teléfono</label>
            <input class="campo__control" id="telefono" name="telefono" type="tel" maxlength="20" value="<?= e($datos['telefono']) ?>">
          </div>
        </div>
      <?php endif; ?>
      <div class="formulario__acciones">
        <a class="btn btn--secundario" href="<?= e($volver) ?>">Cancelar</a>
        <button type="submit" class="btn btn--primario"><?= e($boton) ?></button>
      </div>
    </form>
  </div>
</div>
