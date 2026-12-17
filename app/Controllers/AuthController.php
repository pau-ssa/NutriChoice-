<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Auth;
use App\Core\HttpException;
use App\Core\View;
use App\Models\Restriccion;
use App\Models\Usuario;

/** Módulo 2: Acceso — registro, inicio de sesión y recuperación de contraseña. */
final class AuthController
{
    private Usuario $usuarios;

    public function __construct()
    {
        $this->usuarios = new Usuario();
    }

    public function login(): void
    {
        if (Auth::haySesion()) redirigir('perfil');
        $this->mostrarLogin('', []);
    }

    public function autenticar(): void
    {
        csrf_comprobar();
        $email = post_texto('email');
        $clave = is_string($_POST['clave'] ?? null) ? $_POST['clave'] : '';
        $ahora = time();
        // Límite: 5 intentos fallidos cada 10 minutos por sesión.
        $fallos = array_values(array_filter($_SESSION['login_fallos'] ?? [], fn($t) => is_int($t) && $t > $ahora - 600));
        if (count($fallos) >= 5) {
            $this->mostrarLogin($email, ['Demasiados intentos. Espere diez minutos e intente de nuevo.'], 429);
            return;
        }
        $u = filter_var($email, FILTER_VALIDATE_EMAIL) ? $this->usuarios->buscarPorCorreo($email) : null;
        if (!$u || !password_verify($clave, $u['clave_hash'])) {
            $fallos[] = $ahora;
            $_SESSION['login_fallos'] = $fallos;
            $this->mostrarLogin($email, ['Correo o contraseña incorrectos.'], 422);
            return;
        }
        if (!empty($u['bloqueado'])) {
            $this->mostrarLogin($email, ['La cuenta está bloqueada. Comuníquese con la administración.'], 403);
            return;
        }
        unset($_SESSION['login_fallos']);
        Auth::iniciar($u);
        aviso('¡Hola, ' . $u['nombre'] . '! Tu perfil ya se aplica a las búsquedas.');
        $destino = $_SESSION['destino'] ?? '';
        unset($_SESSION['destino']);
        if ($destino !== '' && preg_match('/\Aaccion=[a-z_]+(&[a-z_]+=[0-9a-z_]*)*\z/', $destino)) {
            header('Location: index.php?' . $destino, true, 303);
            exit;
        }
        redirigir($u['rol'] === 'admin' ? 'admin' : 'perfil');
    }

    private function mostrarLogin(string $email, array $errores, int $estado = 200): void
    {
        http_response_code($estado);
        View::render('auth/login', [
            'errores' => $errores, 'email' => $email, 'seccion' => 'acceso',
            'recuperacionDisponible' => $this->buzonLocal() !== null,
        ], 'Iniciar sesión');
    }

    public function registro(): void
    {
        if (Auth::haySesion()) redirigir('perfil');
        View::render('auth/registro', [
            'errores' => [],
            'datos' => ['nombre' => '', 'email' => '', 'condicion' => 'exclusion', 'restricciones' => [], 'carb_max' => '', 'azucar_max' => ''],
            'restricciones' => (new Restriccion())->listar(),
            'seccion' => 'registro',
        ], 'Crear cuenta');
    }

    public function registrar(): void
    {
        csrf_comprobar();
        $restr = new Restriccion();
        $clave = is_string($_POST['clave'] ?? null) ? $_POST['clave'] : '';
        $datos = [
            'nombre' => post_texto('nombre'),
            'email' => strtolower(post_texto('email')),
            'condicion' => post_texto('condicion'),
            'restricciones' => $restr->filtrarValidas(post_lista('restricciones')),
            'carb_max' => post_decimal('carb_max'),
            'azucar_max' => post_decimal('azucar_max'),
        ];
        $errores = [];
        $duplicado = false;
        if ($datos['nombre'] === '' || largo_utf8($datos['nombre']) > 120) $errores[] = 'Indique su nombre (máximo 120 caracteres).';
        if (!filter_var($datos['email'], FILTER_VALIDATE_EMAIL)) $errores[] = 'Indique un correo electrónico válido.';
        elseif ($this->usuarios->buscarPorCorreo($datos['email'])) {
            $errores[] = 'Ya existe una cuenta con ese correo.';
            $duplicado = true;
        }
        if (largo_utf8($clave) < 8 || strlen($clave) > 72 || str_contains($clave, "\0")
            || !preg_match('/[A-Za-z]/', $clave) || !preg_match('/\d/', $clave)) {
            $errores[] = 'La contraseña debe tener al menos 8 caracteres, con letras y números, y un máximo de 72 bytes.';
        }
        if ($clave !== ($_POST['clave2'] ?? null)) $errores[] = 'Las contraseñas no coinciden.';
        if (!in_array($datos['condicion'], ['exclusion', 'diabetes', 'ambas'], true)) $errores[] = 'Seleccione el tipo de condición.';
        if (in_array($datos['condicion'], ['exclusion', 'ambas'], true) && !$datos['restricciones']) {
            $errores[] = 'Seleccione al menos una restricción por exclusión.';
        }
        if ($datos['condicion'] === 'diabetes') $datos['restricciones'] = [];
        if (in_array($datos['condicion'], ['diabetes', 'ambas'], true)) {
            foreach (['carb_max' => 'carbohidratos', 'azucar_max' => 'azúcares'] as $c => $txt) {
                if ($datos[$c] !== null && ($datos[$c] < 0 || $datos[$c] > 200)) $errores[] = "El máximo de {$txt} debe estar entre 0 y 200 g.";
            }
            if ($datos['carb_max'] !== null && $datos['azucar_max'] !== null && $datos['azucar_max'] > $datos['carb_max']) {
                $errores[] = 'Los azúcares no pueden superar los carbohidratos.';
            }
        } else {
            $datos['carb_max'] = $datos['azucar_max'] = null;
        }
        if (post_texto('acepto') !== '1') $errores[] = 'Debe aceptar el aviso legal para continuar.';

        if ($errores) {
            http_response_code($duplicado && count($errores) === 1 ? 409 : 422);
            View::render('auth/registro', ['errores' => $errores, 'datos' => $datos,
                'restricciones' => $restr->listar(), 'seccion' => 'registro'], 'Crear cuenta');
            return;
        }
        $id = $this->usuarios->crear($datos + ['clave_hash' => password_hash($clave, PASSWORD_DEFAULT)]);
        Auth::iniciar($this->usuarios->obtener($id));
        aviso('Cuenta creada. Revisa tus restricciones y rangos en «Mi perfil».');
        redirigir('perfil');
    }

    public function recuperar(): void
    {
        $this->requerirBuzonLocal();
        $this->mostrarRecuperacion();
    }

    public function recuperarEnviar(): void
    {
        $archivo = $this->requerirBuzonLocal();
        csrf_comprobar();
        $correo = strtolower(post_texto('email'));
        if (strlen($correo) > 190 || !filter_var($correo, FILTER_VALIDATE_EMAIL)) {
            $this->mostrarRecuperacion('Indique un correo electrónico válido.', $correo, 422);
            return;
        }

        $token = bin2hex(random_bytes(32));
        if ($this->usuarios->iniciarRecuperacion($correo, hash('sha256', $token))) {
            $protocolo = !empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off' ? 'https' : 'http';
            $carpeta = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'] ?? '/index.php')), '/');
            $enlace = $protocolo . '://' . $_SERVER['HTTP_HOST'] . $carpeta . '/'
                . ruta('restablecer', null, ['token' => $token]);
            if (file_put_contents($archivo, $enlace . PHP_EOL, FILE_APPEND | LOCK_EX) === false) {
                error_log('NutriChoice: no se pudo guardar el enlace de recuperación local.');
            }
        }

        $this->mostrarRecuperacion(
            'Si el correo está registrado y activo, el enlace estará en el buzón de pruebas local.',
            $correo
        );
    }

    public function restablecer(): void
    {
        $this->requerirBuzonLocal();
        $token = get_texto('token', 64);
        $this->mostrarRestablecimiento($this->hashVigente($token) === null ? '' : $token);
    }

    public function restablecerGuardar(): void
    {
        $this->requerirBuzonLocal();
        csrf_comprobar();
        $token = post_texto('token');
        $hashToken = $this->hashVigente($token);
        if ($hashToken === null) {
            $this->mostrarRestablecimiento('');
            return;
        }

        $clave = is_string($_POST['clave'] ?? null) ? $_POST['clave'] : '';
        $errores = [];
        if (largo_utf8($clave) < 8 || strlen($clave) > 72 || str_contains($clave, "\0")
            || !preg_match('/[A-Za-z]/', $clave) || !preg_match('/\d/', $clave)) {
            $errores[] = 'Use al menos 8 caracteres, con letras y números, y un máximo de 72 bytes.';
        }
        if ($clave !== ($_POST['clave2'] ?? null)) {
            $errores[] = 'Las contraseñas no coinciden.';
        }
        if ($errores) {
            $this->mostrarRestablecimiento($token, $errores);
            return;
        }
        if (!$this->usuarios->restablecerClave($hashToken, password_hash($clave, PASSWORD_DEFAULT))) {
            $this->mostrarRestablecimiento('');
            return;
        }

        aviso('Contraseña actualizada. Inicie sesión con su nueva contraseña.');
        redirigir('login');
    }

    private function hashVigente(string $token): ?string
    {
        if (!preg_match('/\A[a-f0-9]{64}\z/', $token)) return null;

        $hashToken = hash('sha256', $token);
        return $this->usuarios->recuperacionVigente($hashToken) ? $hashToken : null;
    }

    private function mostrarRestablecimiento(string $token, array $errores = []): void
    {
        http_response_code($token === '' ? 400 : ($errores ? 422 : 200));
        View::render('auth/restablecer', [
            'seccion' => 'acceso', 'token' => $token, 'errores' => $errores,
        ], 'Nueva contraseña');
    }

    private function mostrarRecuperacion(string $mensaje = '', string $email = '', int $estado = 200): void
    {
        http_response_code($estado);
        if (($_SERVER['HTTP_X_REQUESTED_WITH'] ?? '') === 'XMLHttpRequest') {
            header('Content-Type: application/json; charset=UTF-8');
            echo json_encode(['mensaje' => $mensaje], JSON_THROW_ON_ERROR);
            return;
        }
        View::render('auth/recuperar', [
            'seccion' => 'acceso', 'email' => $email, 'mensaje' => $mensaje, 'error' => $estado >= 400,
        ], 'Recuperar contraseña');
    }

    private function requerirBuzonLocal(): string
    {
        header('Cache-Control: no-store');
        header('Referrer-Policy: no-referrer');
        return $this->buzonLocal() ?? throw new HttpException(404, 'La recuperación de prueba local no está disponible.');
    }

    private function buzonLocal(): ?string
    {
        $ip = $_SERVER['REMOTE_ADDR'] ?? '';
        $host = $_SERVER['HTTP_HOST'] ?? '';
        if (!in_array($ip, ['127.0.0.1', '::1'], true)
            || !preg_match('/\A(?:localhost|127\.0\.0\.1|\[::1\])(?::[0-9]{1,5})?\z/i', $host)) {
            return null;
        }

        $configurado = getenv('NUTRICHOICE_RECUPERACION_DIR');
        $raizWeb = $_SERVER['DOCUMENT_ROOT'] ?? '';
        $directorio = $configurado ? realpath($configurado) : false;
        $raizWeb = $raizWeb !== '' ? realpath($raizWeb) : false;
        if (!$directorio || !$raizWeb || !is_dir($directorio) || !is_writable($directorio)) return null;

        $ruta = rtrim(str_replace('\\', '/', $directorio), '/') . '/';
        foreach ([$raizWeb, dirname(__DIR__, 2)] as $raiz) {
            $prefijo = rtrim(str_replace('\\', '/', $raiz), '/') . '/';
            if (stripos($ruta, $prefijo) === 0) return null;
        }

        $archivo = $directorio . DIRECTORY_SEPARATOR . 'recuperacion.log';
        if (is_link($archivo) || (file_exists($archivo) && (!is_file($archivo) || !is_writable($archivo)))) {
            return null;
        }

        return $archivo;
    }

    public function salir(): void
    {
        csrf_comprobar();
        Auth::cerrar();
        aviso('Sesión cerrada.', 'info');
        redirigir();
    }
}
