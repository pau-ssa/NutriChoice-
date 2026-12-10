<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;
use App\Core\Procedimientos;
use PDO;

/** Catálogo local de productos de supermercado. Valores nutricionales por porción. */
final class Producto
{
    private PDO $db;
    private ?array $ingredientesPorId = null;

    public function __construct()
    {
        $this->db = Database::obtener();
    }

    private const DECIMALES = ['precio', 'precio_tienda', 'porcion_g', 'calorias', 'carbohidratos', 'azucares', 'fibra', 'proteina', 'grasa', 'sodio'];
    private const SIN_FILTROS = ['q' => '', 'categoria' => 0, 'marca' => '', 'tienda' => 0, 'precio_max' => null,
        'restricciones' => [], 'carb_max' => null, 'azucar_max' => null, 'orden' => 'nombre'];

    private function normalizar(array $f): array
    {
        $f = con_decimales($f, self::DECIMALES);
        $f['contiene'] = lista_csv($f['contiene']);
        $f['trazas'] = lista_csv($f['trazas']);
        $f['tiendas'] = array_map('intval', lista_csv($f['tiendas']));
        $f['publicado'] = (bool) $f['publicado'];
        $f['alergenos_verificados'] = (bool) $f['alergenos_verificados'];
        // "ingredientes" es el texto de la etiqueta; los ingredientes del catálogo van aparte (guía 2.2).
        $f['ingredientes_catalogo'] = $f['ingredientes'];
        $f['ingredientes'] = $f['ingredientes_etiqueta'];
        $f['ingredientes_ids'] = array_map('intval', lista_csv($f['ingredientes_ids']));
        $detectados = [];
        if ($f['ingredientes_ids']) {
            $this->ingredientesPorId ??= (new Ingrediente())->porId();
            foreach ($f['ingredientes_ids'] as $id) {
                $detectados = array_merge($detectados, $this->ingredientesPorId[$id]['contiene'] ?? []);
            }
        }
        $f['contiene_ingredientes'] = array_values(array_diff(array_unique($detectados), $f['contiene']));
        // Precio en cada comercio (guía 2.4): id del comercio => precio, o null si no se conoce.
        $precios = [];
        foreach (lista_csv($f['precios_tienda']) as $par) {
            [$tienda, $precio] = array_pad(explode(':', $par, 2), 2, '');
            $precios[(int) $tienda] = $precio === '' ? null : (float) $precio;
        }
        $f['precios_tienda'] = $precios;
        return $f;
    }

    private function consultar(int $id, array $f): array
    {
        return array_map([$this, 'normalizar'], Procedimientos::filas($this->db, 'sp_producto_consultar', [
            $id, $f['q'], $f['categoria'], $f['marca'], $f['tienda'], decimal_o_nulo($f['precio_max']),
            implode(',', $f['restricciones']), decimal_o_nulo($f['carb_max']),
            decimal_o_nulo($f['azucar_max']), $f['orden'],
        ]));
    }

    /**
     * Búsqueda filtrada en MySQL: q, categoria, marca, tienda, precio_max,
     * restricciones (claves a excluir), carb_max y azucar_max (g por porción), orden.
     */
    public function buscar(array $f): array
    {
        return $this->consultar(0, $f + self::SIN_FILTROS);
    }

    public function listar(): array
    {
        return $this->buscar([]);
    }

    public function recientes(int $cantidad = 4): array
    {
        return array_slice($this->buscar(['orden' => 'recientes']), 0, $cantidad);
    }

    public function marcas(): array
    {
        $marcas = array_unique(array_column($this->listar(), 'marca'));
        sort($marcas);
        return $marcas;
    }

    public function obtener(int $id): ?array
    {
        return $this->consultar($id, self::SIN_FILTROS)[0] ?? null;
    }

    /** $publicado = false guarda una propuesta de la comunidad, oculta hasta su aprobación. */
    public function guardar(int $id, array $d, bool $publicado = true): int
    {
        return Procedimientos::id($this->db, 'sp_producto_guardar', [
            $id, $d['nombre'], $d['marca'], (int) $d['categoria_id'], (string) $d['precio'], (string) $d['porcion_g'],
            (string) $d['calorias'], (string) $d['carbohidratos'], (string) $d['azucares'], (string) $d['fibra'],
            (string) $d['proteina'], (string) $d['grasa'], (string) $d['sodio'],
            implode(',', $d['ingredientes_ids'] ?? []), $d['ingredientes'],
            implode(',', $d['contiene']), implode(',', $d['trazas']), !empty($d['alergenos_verificados']) ? 1 : 0,
            implode(',', array_map(function ($tienda) use ($d) {
                $precio = $d['precios_tienda'][$tienda] ?? null;
                return $precio === null ? (string) $tienda : $tienda . ':' . $precio;
            }, $d['tiendas'])),
            $publicado ? 1 : 0,
        ]);
    }

    /** Borra el registro. Lanza PDOException 23000 si está en uso (llave foránea RESTRICT). */
    public function eliminar(int $id): void
    {
        Procedimientos::uno($this->db, 'sp_eliminar', ['productos', $id]);
    }

    // ---------- Etiquetas visuales calculadas a partir de los datos ----------
    // Umbrales de referencia por 100 g/ml.
    public const AZUCAR_BAJO_100G = 5.0;
    public const CARBOS_BAJO_100G = 10.0;
    public const FIBRA_ALTA_100G = 6.0;

    /** Valor por 100 g a partir del valor por porción. */
    public static function por100(float|int $valor, float|int $porcion): float
    {
        return $porcion > 0 ? round($valor * 100 / $porcion, 1) : 0.0;
    }

    /** @return list<array{texto:string,clase:string}> "Sin gluten", "Bajo en azúcar"... */
    public static function etiquetas(array $p): array
    {
        $e = [];
        if (!empty($p['alergenos_verificados'])) {
            $presentes = array_merge($p['contiene'], $p['trazas'], $p['contiene_ingredientes'] ?? []);
            if (!in_array('gluten', $presentes, true)) $e[] = ['texto' => 'Gluten no declarado', 'clase' => ''];
            if (!in_array('lactosa', $presentes, true)) $e[] = ['texto' => 'Lactosa no declarada', 'clase' => ''];
        } else {
            $e[] = ['texto' => 'Alérgenos sin verificar', 'clase' => 'etiqueta--pendiente'];
        }
        if ((float) $p['azucares'] == 0.0) {
            $e[] = ['texto' => 'Sin azúcar', 'clase' => 'etiqueta--nutricional'];
        } elseif (self::por100($p['azucares'], $p['porcion_g']) <= self::AZUCAR_BAJO_100G) {
            $e[] = ['texto' => 'Bajo en azúcar', 'clase' => 'etiqueta--nutricional'];
        }
        if (self::por100($p['carbohidratos'], $p['porcion_g']) <= self::CARBOS_BAJO_100G) {
            $e[] = ['texto' => 'Bajo en carbohidratos', 'clase' => 'etiqueta--nutricional'];
        }
        if (self::por100($p['fibra'], $p['porcion_g']) >= self::FIBRA_ALTA_100G) {
            $e[] = ['texto' => 'Alto en fibra', 'clase' => 'etiqueta--nutricional'];
        }
        return $e;
    }
}
