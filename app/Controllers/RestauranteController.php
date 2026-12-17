<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Auth;
use App\Core\HttpException;
use App\Core\View;
use App\Models\Aporte;
use App\Models\Establecimiento;
use App\Models\Resena;
use App\Models\Restriccion;
use App\Models\Usuario;

/** Módulo 7: Restaurantes. Directorio público; sugerir requiere sesión. */
final class RestauranteController
{
    private Establecimiento $lugares;

    public function __construct()
    {
        $this->lugares = new Establecimiento();
    }

    public function index(): void
    {
        $restr = new Restriccion();
        $base = filtros_perfil(array_keys($restr->nombres()));
        $nivel = get_texto('seguridad');
        $filtros = [
            'restricciones' => $base['restricciones'],
            'desde_perfil' => $base['desde_perfil'] && $base['restricciones'],
            'q' => get_texto('q', 100),
            'provincia' => in_array(get_texto('provincia'), Establecimiento::PROVINCIAS, true) ? get_texto('provincia') : '',
            'tipo_comida' => get_texto('tipo_comida', 60),
            'seguridad' => isset(Establecimiento::SEGURIDAD[$nivel]) ? $nivel : '',
            'info_nutricional' => isset($_GET['info_nutricional']),
        ];
        $resenas = new Resena();
        $lista = array_map(fn($r) => $r + ['resumen' => Resena::resumen($resenas->de('restaurante', (int) $r['id']))],
            $this->lugares->buscarRestaurantes($filtros));
        View::render('restaurantes/index', [
            'restaurantes' => $lista,
            'filtros' => $filtros,
            'tiposComida' => $this->lugares->tiposComida(),
            'restricciones' => $restr->todas(),
            'nombresRestr' => $restr->nombres(),
        ], 'Restaurantes');
    }

    public function detalle(): void
    {
        $r = $this->lugares->obtener(identificador());
        if (!$r || $r['tipo'] !== 'restaurante' || !$r['publicado']) throw new HttpException(404, 'El restaurante solicitado no existe.');
        $perfil = Auth::perfil();
        $resenas = new Resena();
        $faltan = $perfil ? array_values(array_diff($perfil['restricciones'], $r['restricciones'])) : [];
        View::render('restaurantes/detalle', [
            'r' => $r,
            'perfil' => $perfil,
            'faltan' => $faltan,
            'nombresRestr' => (new Restriccion())->nombres(),
            'resenas' => $lista = $resenas->de('restaurante', $r['id']),
            'resumen' => Resena::resumen($lista),
            'favorito' => (new Usuario())->esFavorito($perfil, 'restaurante', $r['id']),
        ], $r['nombre']);
    }

    public function sugerir(): void
    {
        Auth::requerirSesion();
        $id = get_entero('id');
        $actual = $id ? $this->publicado($id) : null;
        if ($id && !$actual) throw new HttpException(404, 'El restaurante solicitado no existe.');
        $this->formulario($actual ?? self::vacio(), [], $actual ? $id : 0);
    }

    public function enviarSugerencia(): void
    {
        Auth::requerirSesion();
        csrf_comprobar();
        [$datos, $errores] = self::leerFormulario();
        $corrige = (int) post_texto('corrige_id');
        if ($corrige < 0 || ($corrige > 0 && !$this->publicado($corrige))) {
            $errores[] = 'El restaurante que intenta actualizar no existe.';
            $corrige = 0;
        }
        if ($errores) {
            http_response_code(422);
            $this->formulario($datos, $errores, $corrige);
            return;
        }
        // La propuesta se guarda oculta (publicado = 0) y el aporte apunta a ella.
        $propuesta = $this->lugares->guardar(0, $datos, false);
        (new Aporte())->proponer(Auth::id(), 'restaurante', $propuesta, $corrige, ($corrige ? 'Actualización: ' : '') . $datos['nombre']);
        aviso('¡Gracias! El restaurante quedó pendiente de revisión.');
        redirigir('aportes');
    }

    /** Solo se actualizan restaurantes publicados: las propuestas pendientes no se muestran a otras personas. */
    private function publicado(int $id): ?array
    {
        $r = $this->lugares->obtener($id);
        return ($r && $r['tipo'] === 'restaurante' && $r['publicado']) ? $r : null;
    }

    private function formulario(array $datos, array $errores, int $corrige): void
    {
        View::render('restaurantes/formulario', [
            'datos' => $datos, 'errores' => $errores,
            'accionForm' => 'restaurante_sugerir_enviar', 'ocultos' => ['corrige_id' => $corrige],
            'encabezado' => $corrige ? 'Actualizar restaurante' : 'Sugerir restaurante',
            'aviso' => 'Tu aporte queda pendiente de revisión antes de publicarse.',
            'boton' => 'Enviar a revisión', 'volver' => ruta('restaurantes'),
            'restricciones' => (new Restriccion())->todas(),
            'provincias' => Establecimiento::PROVINCIAS,
            'distritos' => $this->lugares->distritos(),
        ], 'Sugerir restaurante');
    }

    public static function vacio(): array
    {
        return ['nombre' => '', 'provincia' => '', 'distrito_id' => 0, 'direccion' => '', 'telefono' => '', 'tipo_comida' => '', 'horario' => '',
            'descripcion' => '', 'niveles' => [], 'info_nutricional' => false, 'restricciones' => [], 'opciones' => []];
    }

    /** Lee y valida el formulario (también lo usa AdminController). Devuelve [datos, errores]. */
    public static function leerFormulario(): array
    {
        $err = [];
        $restricciones = (new Restriccion())->nombres();
        $niveles = $_POST['niveles'] ?? array_fill_keys(post_lista('restricciones'), post_texto('seguridad'));
        $d = [
            'nombre' => validar_texto('nombre', 'Nombre', 150, $err),
            'tipo' => 'restaurante',
            'provincia' => in_array(post_texto('provincia'), Establecimiento::PROVINCIAS, true) ? post_texto('provincia') : '',
            'direccion' => validar_texto('direccion', 'Dirección', 250, $err),
            'telefono' => validar_texto('telefono', 'Teléfono', 20, $err),
            'tipo_comida' => validar_texto('tipo_comida', 'Tipo de comida', 60, $err),
            'horario' => validar_texto('horario', 'Horario', 100, $err, false),
            'descripcion' => validar_texto('descripcion', 'Descripción', 500, $err, false),
            'niveles' => [],
            'info_nutricional' => post_texto('info_nutricional') === '1',
            'restricciones' => [],
            'opciones' => lineas(post_texto('opciones')),
        ];
        foreach ($restricciones as $clave => $nombre) {
            $nivel = is_array($niveles) ? ($niveles[$clave] ?? '') : '';
            if ($nivel === '') continue;
            if (!is_string($nivel) || ($nivel !== 'sin_informar' && !isset(Establecimiento::SEGURIDAD[$nivel]))) {
                $err[] = 'Indique un nivel válido para «' . $nombre . '».';
                continue;
            }
            $d['restricciones'][] = $clave;
            $d['niveles'][$clave] = $nivel === 'sin_informar' ? '' : $nivel;
        }
        $d['distrito_id'] = (new Establecimiento())->distritoDe((int) post_texto('distrito_id'), $d['provincia']);
        if ($d['provincia'] === '') $err[] = 'Seleccione una provincia.';
        elseif ($d['distrito_id'] === 0) $err[] = 'Seleccione un distrito de la provincia indicada.';
        if ($d['telefono'] !== '' && !preg_match('/\A[0-9 +\-]{8,20}\z/', $d['telefono'])) $err[] = 'El teléfono solo admite números, espacios, + y guiones.';
        if (!$d['restricciones']) $err[] = 'Seleccione al menos una restricción atendida.';
        return [$d, $err];
    }
}
