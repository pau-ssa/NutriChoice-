<div class="contenedor">
  <section class="seccion panel" style="max-width: 460px; margin: 0 auto">
    <h1>Nueva contraseña</h1>
    <?php if ($token === ''): ?>
      <div class="alerta alerta--error" role="alert">El enlace es inválido, venció o ya fue usado.</div>
      <a class="btn btn--primario" href="<?= e(ruta('recuperar')) ?>">Solicitar otro enlace</a>
    <?php else: ?>
      <?php if ($errores): ?>
        <div class="alerta alerta--error" role="alert"><?php foreach ($errores as $error): ?><?= e($error) ?><br><?php endforeach; ?></div>
      <?php endif; ?>
      <form class="formulario" method="post" action="<?= e(ruta('restablecer_guardar')) ?>" data-validar>
        <?= csrf_campo() ?>
        <input type="hidden" name="token" value="<?= e($token) ?>">
        <div class="campo">
          <label class="campo__etiqueta" for="clave">Nueva contraseña</label>
          <input class="campo__control" id="clave" type="password" name="clave" autocomplete="new-password" required minlength="8" maxlength="72" pattern="(?=.*[A-Za-z])(?=.*\d).{8,}">
          <label class="opcion campo__ayuda"><input type="checkbox" data-ver-clave="clave" aria-controls="clave"> Mostrar contraseña</label>
        </div>
        <div class="campo">
          <label class="campo__etiqueta" for="clave2">Confirmar contraseña</label>
          <input class="campo__control" id="clave2" type="password" name="clave2" autocomplete="new-password" required maxlength="72" data-igual-a="clave">
        </div>
        <button class="btn btn--primario btn--bloque" type="submit">Guardar contraseña</button>
      </form>
    <?php endif; ?>
  </section>
</div>
