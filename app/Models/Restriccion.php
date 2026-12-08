<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;
use App\Core\Procedimientos;
use PDO;

/** Características alimentarias: "sin gluten", "sin lactosa", etc. */
final class Restriccion
{
    private PDO $db;

    public function __construct()
    {
        $this->db = Database::obtener();
    }

    private static ?array $cache = null;

    public const TIPOS = [1 => 'Alergia', 2 => 'Intolerancia', 3 => 'Estilo de alimentación', 4 => 'Condición de salud'];

    /** Todas las restricciones, también las de control (diabetes). */
    public function todas(): array
    {
        return self::$cache ??= array_map(function (array $r) {
            $r['excluye'] = (bool) $r['excluye'];
            $r['evitar_trazas'] = (bool) $r['evitar_trazas'];
            return $r;
        }, Procedimientos::filas($this->db, 'sp_restriccion_consultar', [0]));
    }

    /** Restricciones por exclusión: las que se marcan como alérgenos y filtran el catálogo. */
    public function listar(): array
    {
        return array_values(array_filter($this->todas(), fn($r) => $r['excluye']));
    }

    /** Claves de las restricciones de control (p. ej. diabetes), que se manejan con rangos. */
    public function clavesControl(): array
    {
        return array_column(array_filter($this->todas(), fn($r) => !$r['excluye']), 'clave');
    }

    /** Quita de la lista las claves de control y las que no existen. */
    public function soloExclusion(array $claves): array
    {
        return array_values(array_intersect(array_column($this->listar(), 'clave'), $claves));
    }

    /** Mapa clave => nombre, p. ej. ['gluten' => 'Sin gluten']. */
    public function nombres(): array
    {
        return array_column($this->todas(), 'nombre', 'clave');
    }

    /** Devuelve solo las claves válidas de la lista recibida. */
    public function filtrarValidas(array $claves): array
    {
        return array_values(array_intersect(array_keys($this->nombres()), $claves));
    }

    public function obtener(int $id): ?array
    {
        $r = Procedimientos::uno($this->db, 'sp_restriccion_consultar', [$id]);
        if ($r) $r['evitar_trazas'] = (bool) $r['evitar_trazas'];
        return $r;
    }

    public function guardar(int $id, array $d): int
    {
        self::$cache = null;
        return Procedimientos::id($this->db, 'sp_restriccion_guardar', [$id, $d['clave'], $d['nombre'], $d['descripcion'],
            (int) $d['tipo_restriccion_id'], !empty($d['evitar_trazas']) ? 1 : 0]);
    }

    /** Borra el registro. Lanza PDOException 23000 si está en uso (llave foránea RESTRICT). */
    public function eliminar(int $id): void
    {
        Procedimientos::uno($this->db, 'sp_eliminar', ['restricciones', $id]);
    }

    // ---------- Primeros pasos: guía de transición por condición ----------

    /** ['celiaquia' => ['titulo', 'resumen', 'secciones' => [['titulo', 'puntos' => [...]]]]] */
    public function guias(): array
    {
        $guias = [];
        foreach (Procedimientos::filas($this->db, 'sp_guia_consultar') as $f) {
            $guias[$f['clave']]['titulo'] = $f['guia_titulo'];
            $guias[$f['clave']]['resumen'] = $f['resumen'];
            $guias[$f['clave']]['secciones'][$f['seccion_id']]['titulo'] = $f['seccion_titulo'];
            $guias[$f['clave']]['secciones'][$f['seccion_id']]['puntos'][] = $f['texto'];
        }
        foreach ($guias as $clave => $g) $guias[$clave]['secciones'] = array_values($g['secciones']);
        return $guias;
    }

    public function guia(string $clave): ?array
    {
        return $this->guias()[$clave] ?? null;
    }
}
