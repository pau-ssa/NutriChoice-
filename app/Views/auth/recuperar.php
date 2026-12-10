<div class="contenedor">
  <section class="seccion panel" style="max-width: 460px; margin: 0 auto">
    <h1>Recuperar contraseña</h1>
    <p class="texto-suave">Prueba local. Use el correo de una cuenta de demostración.</p>
    <div class="alerta <?= $error ? 'alerta--error' : 'alerta--exito' ?>" id="resultado-recuperacion" role="status"<?= $mensaje === '' ? ' hidden' : '' ?>><?= e($mensaje) ?></div>
    <form class="formulario" id="form-recuperacion" method="post" action="<?= e(ruta('recuperar_enviar')) ?>" data-validar>
      <?= csrf_campo() ?>
      <div class="campo">
        <label class="campo__etiqueta" for="email">Correo electrónico</label>
        <input class="campo__control" id="email" type="email" name="email" autocomplete="email" required maxlength="190" value="<?= e($email) ?>">
      </div>
      <div class="formulario__acciones">
        <a class="btn btn--secundario" href="<?= e(ruta('login')) ?>">Volver a iniciar sesión</a>
        <button class="btn btn--primario" type="submit">Solicitar enlace</button>
      </div>
    </form>
  </section>
</div>
