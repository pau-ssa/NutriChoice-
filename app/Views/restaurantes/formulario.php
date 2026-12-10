<?php /** Formulario de restaurante: lo usan "Sugerir restaurante" (comunidad) y Administración. */ ?>
<div class="contenedor">
  <h1><?= e($encabezado) ?></h1>
  <?php if ($aviso !== ''): ?><div class="alerta alerta--info"><?= e($aviso) ?></div><?php endif; ?>
  <?php if ($errores): ?>
    <div class="alerta alerta--error" role="alert"><strong>Revise los siguientes datos:</strong>
      <ul><?php foreach ($errores as $error): ?><li><?= e($error) ?></li><?php endforeach; ?></ul></div>
  <?php endif; ?>
  <form class="panel formulario" method="post" action="<?= e(ruta($accionForm)) ?>" data-validar novalidate>
    <?= csrf_campo() ?>
    <?php foreach ($ocultos as $nombre => $valor): ?><input type="hidden" name="<?= e($nombre) ?>" value="<?= e($valor) ?>"><?php endforeach; ?>
    <h2>Datos del establecimiento</h2>
    <div class="formulario__fila">
      <div class="campo">
        <label class="campo__etiqueta" for="nombre">Nombre *</label>
        <input class="campo__control" id="nombre" name="nombre" required maxlength="150" value="<?= e($datos['nombre']) ?>">
      </div>
      <div class="campo">
        <label class="campo__etiqueta" for="tipo_comida">Tipo de comida *</label>
        <input class="campo__control" id="tipo_comida" name="tipo_comida" required maxlength="60" list="tipos-comida" value="<?= e($datos['tipo_comida']) ?>">
        <datalist id="tipos-comida">
          <?php foreach (['Comida típica', 'Vegetariana', 'Italiana', 'Mariscos', 'Cafetería', 'Asiática', 'Comida rápida'] as $t): ?><option value="<?= e($t) ?>"><?php endforeach; ?>
        </datalist>
      </div>
    </div>
    <div class="formulario__fila">
      <div class="campo">
        <label class="campo__etiqueta" for="provincia">Provincia *</label>
        <select class="campo__control" id="provincia" name="provincia" required>
          <option value="">Seleccione…</option>
          <?php foreach ($provincias as $pr): ?><option<?= marcado($datos['provincia'] === $pr, 'selected') ?>><?= e($pr) ?></option><?php endforeach; ?>
        </select>
      </div>
      <div class="campo">
        <label class="campo__etiqueta" for="telefono">Teléfono *</label>
        <input class="campo__control" id="telefono" name="telefono" type="tel" required maxlength="20" pattern="[0-9 +\-]{8,20}" placeholder="2222-0000" value="<?= e($datos['telefono']) ?>">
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
        <label class="campo__etiqueta" for="horario">Horario</label>
        <input class="campo__control" id="horario" name="horario" maxlength="100" placeholder="L-S 8:00 a 18:00" value="<?= e($datos['horario'] ?? '') ?>">
      </div>
      <div class="campo">
        <label class="campo__etiqueta" for="descripcion">Descripción</label>
        <input class="campo__control" id="descripcion" name="descripcion" maxlength="500" value="<?= e($datos['descripcion'] ?? '') ?>">
      </div>
    </div>

    <h2>Seguridad alimentaria</h2>
    <div class="campo">
      <label class="opcion"><input type="checkbox" name="info_nutricional" value="1"<?= marcado(!empty($datos['info_nutricional'])) ?>> Ofrece información nutricional</label>
    </div>
    <fieldset class="campo">
      <legend class="campo__etiqueta">Nivel por restricción atendida</legend>
      <?php foreach ($restricciones as $r): ?>
        <?php
        $clave = $r['clave'];
        $nivel = $datos['niveles'][$clave] ?? '';
        $atiende = in_array($clave, $datos['restricciones'], true);
        ?>
        <div class="formulario__fila">
          <label class="campo__etiqueta" for="nivel-<?= e($clave) ?>"><?= e($r['nombre']) ?></label>
          <select class="campo__control" id="nivel-<?= e($clave) ?>" name="niveles[<?= e($clave) ?>]">
            <option value="">No declara atender</option>
            <option value="sin_informar"<?= marcado($atiende && $nivel === '', 'selected') ?>>Atiende, nivel sin informar</option>
            <?php foreach (\App\Models\Establecimiento::SEGURIDAD as $valor => $texto): ?>
              <option value="<?= e($valor) ?>"<?= marcado($nivel === $valor, 'selected') ?>><?= e($texto) ?></option>
            <?php endforeach; ?>
          </select>
        </div>
      <?php endforeach; ?>
    </fieldset>
    <div class="campo">
      <label class="campo__etiqueta" for="opciones">Platos u opciones declaradas (uno por línea)</label>
      <textarea class="campo__control" id="opciones" name="opciones"><?= e(implode("\n", $datos['opciones'])) ?></textarea>
    </div>
    <div class="formulario__acciones">
      <a class="btn btn--secundario" href="<?= e($volver) ?>">Cancelar</a>
      <button type="submit" class="btn btn--primario"><?= e($boton) ?></button>
    </div>
  </form>
</div>
