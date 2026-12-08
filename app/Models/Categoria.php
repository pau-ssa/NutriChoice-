<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;
use App\Core\Procedimientos;
use PDO;

/** Clasificación de productos y recetas. */
final class Categoria
{
    private PDO $db;

    /**
     * Las categorías de productos y de recetas viven en tablas separadas y sus id se repiten,
     * por eso las operaciones por id necesitan saber de qué tipo es la categoría.
     */
    public function __construct(private string $tipo = 'producto')
    {
        $this->db = Database::obtener();
        if (!in_array($this->tipo, ['producto', 'receta'], true)) $this->tipo = 'producto';
    }

    public function listar(?string $tipo = null): array
    {
        return Procedimientos::filas($this->db, 'sp_categoria_consultar', [0, $tipo ?? '']);
    }

    /** Mapa id => nombre de un tipo de categoría. */
    public function nombres(?string $tipo = null): array
    {
        return array_column($this->listar($tipo ?? $this->tipo), 'nombre', 'id');
    }

    public function obtener(int $id): ?array
    {
        return Procedimientos::uno($this->db, 'sp_categoria_consultar', [$id, $this->tipo]);
    }

    public function guardar(int $id, array $d): int
    {
        return Procedimientos::id($this->db, 'sp_categoria_guardar', [$id, $d['nombre'], $d['tipo']]);
    }

    /** Borra el registro. Lanza PDOException 23000 si está en uso (llave foránea RESTRICT). */
    public function eliminar(int $id): void
    {
        $tabla = $this->tipo === 'receta' ? 'categorias_recetas' : 'categorias_productos';
        Procedimientos::uno($this->db, 'sp_eliminar', [$tabla, $id]);
    }
}
