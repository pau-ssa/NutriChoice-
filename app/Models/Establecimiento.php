<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;
use App\Core\Procedimientos;
use PDO;

/** Supermercados, tiendas y restaurantes. */
final class Establecimiento
{
    private PDO $db;

    public function __construct()
    {
        $this->db = Database::obtener();
    }

    /** El orden coincide con los id de la tabla provincias (1 = San José ... 7 = Limón). */
    public const PROVINCIAS = ['San José', 'Alajuela', 'Cartago', 'Heredia', 'Guanacaste', 'Puntarenas', 'Limón'];
    public const SEGURIDAD = [
        'cocina_separada' => 'Cocina separada',
        'opciones_adaptadas' => 'Opciones adaptadas',
    ];

    private static function normalizar(array $f): array
    {
        $f['restricciones'] = lista_csv($f['restricciones']);
        $f['opciones'] = $f['opciones'] === '' ? [] : explode("\n", $f['opciones']);
        $f['info_nutricional'] = (bool) $f['info_nutricional'];
        $f['publicado'] = (bool) $f['publicado'];
        $f['distrito_id'] = (int) $f['distrito_id'];
        $f['provincia'] = (string) $f['provincia'];
        $f['direccion'] = (string) $f['direccion'];
        $f['niveles'] = [];
        foreach (lista_csv($f['seguridad']) as $par) {
            [$clave, $nivel] = array_pad(explode(':', $par, 2), 2, '');
            $f['niveles'][$clave] = $nivel;
        }
        unset($f['seguridad']);
        $f['ubicacion'] = implode(', ', array_filter([$f['distrito'] ?? '', $f['canton'] ?? '', $f['provincia']]));
        return $f;
    }

    /** Id de la provincia a partir de su nombre (0 = todas). */
    public static function idProvincia(string $nombre): int
    {
        $i = array_search($nombre, self::PROVINCIAS, true);
        return $i === false ? 0 : $i + 1;
    }

    /** Parámetros de sp_establecimiento_consultar: id, tipo, texto, provincia, tipo_comida, seguridad, info, requeridas. */
    private function consultar(int $id, string $tipo, array $f = []): array
    {
        return array_map([self::class, 'normalizar'], Procedimientos::filas($this->db, 'sp_establecimiento_consultar', [
            $id, $tipo, $f['q'] ?? '', self::idProvincia($f['provincia'] ?? ''), $f['tipo_comida'] ?? '', $f['seguridad'] ?? '',
            !empty($f['info_nutricional']) ? 1 : 0, implode(',', $f['restricciones'] ?? []),
        ]));
    }

    /** $tipo: null todos | 'comercio' (supermercados y tiendas) | 'restaurante' */
    public function listar(?string $tipo = null): array
    {
        return $this->consultar(0, $tipo ?? '');
    }

    /** Lugares de compra como id => nombre. */
    public function comercios(): array
    {
        return array_column($this->listar('comercio'), 'nombre', 'id');
    }

    /** Restaurantes que cumplen los filtros; deben atender TODAS las restricciones pedidas. */
    public function buscarRestaurantes(array $f): array
    {
        $restaurantes = $this->consultar(0, 'restaurante', $f);
        $nivel = $f['seguridad'] ?? '';
        $requeridas = $f['restricciones'] ?? [];
        if ($nivel === '' || !$requeridas) return $restaurantes;

        return array_values(array_filter($restaurantes, function (array $restaurante) use ($nivel, $requeridas): bool {
            $restriccionesConNivel = array_keys($restaurante['niveles'], $nivel, true);
            return !array_diff($requeridas, $restriccionesConNivel);
        }));
    }

    public function tiposComida(): array
    {
        $tipos = array_unique(array_filter(array_column($this->listar('restaurante'), 'tipo_comida')));
        sort($tipos);
        return $tipos;
    }

    /** Distritos con su cantón y provincia, para el selector de ubicación. */
    public function distritos(): array
    {
        $cantones = array_column(Procedimientos::filas($this->db, 'sp_catalogo_consultar', ['cantones', 0]), null, 'id');
        $lista = [];
        foreach (Procedimientos::filas($this->db, 'sp_catalogo_consultar', ['distritos', 0]) as $d) {
            $canton = $cantones[$d['canton_id']] ?? null;
            if (!$canton) continue;
            $lista[] = ['id' => (int) $d['id'], 'nombre' => $d['nombre'], 'canton' => $canton['nombre'],
                'provincia' => self::PROVINCIAS[(int) $canton['provincia_id'] - 1] ?? ''];
        }
        usort($lista, fn($a, $b) => [$a['provincia'], $a['canton'], $a['nombre']] <=> [$b['provincia'], $b['canton'], $b['nombre']]);
        return $lista;
    }

    /** Distrito válido de la provincia indicada (0 si no corresponde). */
    public function distritoDe(int $distritoId, string $provincia): int
    {
        foreach ($this->distritos() as $d) {
            if ($d['id'] === $distritoId && $d['provincia'] === $provincia) return $distritoId;
        }
        return 0;
    }

    public function obtener(int $id): ?array
    {
        return $this->consultar($id, '')[0] ?? null;
    }

    /** $publicado = false guarda una propuesta de la comunidad, oculta hasta su aprobación. */
    public function guardar(int $id, array $d, bool $publicado = true): int
    {
        // Cada restricción atendida lleva su nivel de seguridad: el propio si ya lo tenía, o el general del formulario.
        $restricciones = array_map(function (string $clave) use ($d) {
            $nivel = $d['niveles'][$clave] ?? ($d['seguridad'] ?? '');
            return $nivel !== '' ? $clave . ':' . $nivel : $clave;
        }, $d['tipo'] === 'restaurante' ? ($d['restricciones'] ?? []) : []);
        return Procedimientos::id($this->db, 'sp_establecimiento_guardar', [
            $id, $d['nombre'], $d['tipo'], (int) $d['distrito_id'], $d['direccion'], $d['telefono'] ?? '',
            $d['tipo_comida'] ?? '', !empty($d['info_nutricional']) ? 1 : 0,
            $d['horario'] ?? '', $d['descripcion'] ?? '', implode(',', $restricciones),
            implode("\n", $d['opciones'] ?? []), $publicado ? 1 : 0,
        ]);
    }

    /** Borra el registro. Lanza PDOException 23000 si está en uso (llave foránea RESTRICT). */
    public function eliminar(int $id): void
    {
        Procedimientos::uno($this->db, 'sp_eliminar', ['establecimientos', $id]);
    }
}
