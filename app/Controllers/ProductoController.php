<?php
declare(strict_types=1);
namespace App\Controllers;

use App\Core\Auth;
use App\Core\HttpException;
use App\Core\View;
use App\Models\Aporte;
use App\Models\Categoria;
use App\Models\Establecimiento;
use App\Models\Ingrediente;
use App\Models\Producto;
use App\Models\Resena;
use App\Models\Restriccion;
use App\Models\Usuario;

/** Módulo 5: Productos. Buscar y detalle son públicos; sugerir requiere sesión. */
final class ProductoController
{
    private Producto $productos;

    public function __construct()
    {
        $this->productos = new Producto();
    }

    public function index(): void
    {
        $restr = new Restriccion();
        $base = filtros_perfil(array_keys($restr->nombres()));
        $filtros = $base + [
            'q' => get_texto('q', 100),
            'categoria' => get_entero('categoria'),
            'marca' => get_texto('marca', 100),
            'tienda' => get_entero('tienda'),
            'precio_max' => get_decimal('precio_max'),
            'orden' => get_texto('orden', 20) ?: 'nombre',
        ];
        View::render('productos/index', [
            'productos' => $this->productos->buscar($filtros),
            'filtros' => $filtros,
            'categorias' => (new Categoria())->listar('producto'),
            'nombresCat' => (new Categoria())->nombres('producto'),
            'marcas' => $this->productos->marcas(),
            'tiendas' => (new Establecimiento())->comercios(),
            'restricciones' => $restr->listar(),
            'perfil' => Auth::perfil(),
        ], 'Productos');
    }

    public function detalle(): void
    {
        $p = $this->productos->obtener(identificador());
        if (!$p || !$p['publicado']) throw new HttpException(404, 'El producto solicitado no existe.');
        $perfil = Auth::perfil();
        $lista = (new Resena())->de('producto', $p['id']);
        $lugares = new Establecimiento();
        View::render('productos/detalle', [
            'p' => $p,
            'categoria' => $p['categoria'],
            'etiquetas' => Producto::etiquetas($p),
            'aptitud' => Usuario::aptitud(
                $perfil, array_merge($p['contiene'], $p['contiene_ingredientes']), $p['trazas'], $p, $p['alergenos_verificados']
            ),
            'nombresRestr' => (new Restriccion())->nombres(),
            'tiendas' => array_filter(array_map(fn($id) => $lugares->obtener((int) $id), $p['tiendas'])),
            'resenas' => $lista,
            'resumen' => Resena::resumen($lista),
            'favorito' => (new Usuario())->esFavorito($perfil, 'producto', $p['id']),
        ], $p['nombre']);
    }

    public function sugerir(): void
    {
        Auth::requerirSesion();
        // Con ?id= se propone una corrección de un producto existente.
        $id = get_entero('id');
        $actual = $id ? $this->publicado($id) : null;
        if ($id && !$actual) throw new HttpException(404, 'El producto solicitado no existe.');
        $this->formulario($actual ?? $this->vacio(), [], $actual ? $id : 0);
    }

    public function enviarSugerencia(): void
    {
        Auth::requerirSesion();
        csrf_comprobar();
        [$datos, $errores] = self::leerFormulario();
        $corrige = (int) post_texto('corrige_id');
        if ($corrige < 0 || ($corrige > 0 && !$this->publicado($corrige))) {
            $errores[] = 'El producto que intenta corregir no existe.';
            $corrige = 0;
        }
        if ($errores) {
            http_response_code(422);
            $this->formulario($datos, $errores, $corrige);
            return;
        }
        // La propuesta se guarda oculta (publicado = 0) y el aporte apunta a ella.
        $propuesta = $this->productos->guardar(0, $datos, false);
        (new Aporte())->proponer(Auth::id(), 'producto', $propuesta, $corrige, ($corrige ? 'Corrección: ' : '') . $datos['nombre']);
        aviso('¡Gracias! Tu sugerencia quedó pendiente de revisión.');
        redirigir('aportes');
    }

    /** Solo se corrigen productos publicados: las propuestas pendientes no se muestran a otras personas. */
    private function publicado(int $id): ?array
    {
        $p = $this->productos->obtener($id);
        return ($p && $p['publicado']) ? $p : null;
    }

    private function formulario(array $datos, array $errores, int $corrige): void
    {
        View::render('productos/formulario', [
            'datos' => $datos, 'errores' => $errores,
            'accionForm' => 'producto_sugerir_enviar', 'ocultos' => ['corrige_id' => $corrige],
            'encabezado' => $corrige ? 'Corregir producto' : 'Sugerir producto',
            'aviso' => 'Tu aporte queda pendiente de revisión antes de publicarse.',
            'boton' => 'Enviar a revisión', 'volver' => ruta('productos'),
            'categorias' => (new Categoria())->listar('producto'),
            'tiendas' => (new Establecimiento())->comercios(),
            'restricciones' => (new Restriccion())->listar(),
            'ingredientesCat' => (new Ingrediente())->listar(),
        ], 'Sugerir producto');
    }

    public static function vacio(): array
    {
        return ['nombre' => '', 'marca' => '', 'categoria_id' => 0, 'precio' => '', 'porcion_g' => '',
            'calorias' => '', 'carbohidratos' => '', 'azucares' => '', 'fibra' => '', 'proteina' => '', 'grasa' => '', 'sodio' => '',
            'ingredientes' => '', 'ingredientes_ids' => [], 'contiene' => [], 'trazas' => [], 'alergenos_verificados' => false,
            'tiendas' => [], 'precios_tienda' => []];
    }

    /** Lee y valida el formulario (también lo usa AdminController). Devuelve [datos, errores]. */
    public static function leerFormulario(): array
    {
        $err = [];
        $claves = array_column((new Restriccion())->listar(), 'clave');
        $comercios = array_keys((new Establecimiento())->comercios());
        $d = [
            'nombre' => validar_texto('nombre', 'Nombre', 150, $err),
            'marca' => validar_texto('marca', 'Marca', 100, $err),
            'categoria_id' => validar_categoria('producto', $err),
            'precio' => validar_numero('precio', 'Precio', 0, 1000000, $err),
            'porcion_g' => validar_numero('porcion_g', 'Porción', 1, 2000, $err),
        ];
        $d += validar_nutricion(['calorias', 'carbohidratos', 'azucares', 'fibra', 'proteina', 'grasa', 'sodio'], $err);
        $d['ingredientes'] = validar_texto('ingredientes', 'Ingredientes', 1000, $err);
        $d['ingredientes_ids'] = array_values(array_intersect(array_keys((new Ingrediente())->porId()), array_map('intval', post_lista('ingredientes_ids'))));
        $d['alergenos_verificados'] = post_texto('alergenos_verificados') === '1';
        $d['contiene'] = array_values(array_intersect($claves, post_lista('contiene')));
        $d['trazas'] = array_values(array_diff(array_intersect($claves, post_lista('trazas')), $d['contiene']));
        $d['tiendas'] = array_values(array_intersect($comercios, array_map('intval', post_lista('tiendas'))));
        if (!$d['tiendas']) $err[] = 'Seleccione al menos un lugar de compra.';
        // Precio opcional en cada comercio marcado (guía 2.4).
        $precios = is_array($_POST['precio_tienda'] ?? null) ? $_POST['precio_tienda'] : [];
        $d['precios_tienda'] = [];
        foreach ($d['tiendas'] as $tienda) {
            $valor = is_string($precios[$tienda] ?? null) ? trim($precios[$tienda]) : '';
            if ($valor === '') continue;
            if (!is_numeric($valor) || (float) $valor < 0 || (float) $valor > 1000000) {
                $err[] = 'Los precios por comercio deben ser números entre 0 y 1 000 000.';
                break;
            }
            $d['precios_tienda'][$tienda] = (float) $valor;
        }
        return [$d, $err];
    }
}
