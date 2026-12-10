<?php
declare(strict_types=1);
namespace App\Models;

use App\Core\Database;
use App\Core\Procedimientos;
use PDO;

/** Cuentas, perfil alimentario, favoritos y lista de compras. */
final class Usuario
{
    private PDO $db;

    public function __construct()
    {
        $this->db = Database::obtener();
    }

    // El rol se guarda y se administra; su validación se agregará en el avance final.
    public const ROLES = ['usuario' => 'Usuario', 'colaborador' => 'Colaborador', 'admin' => 'Administrador'];
    public const CONDICIONES = [
        'exclusion' => 'Restricción por exclusión',
        'diabetes' => 'Diabetes',
        'ambas' => 'Ambas',
        'ninguna' => 'Sin condición registrada',
    ];

    private static function normalizar(array $u): array
    {
        $u = con_decimales($u, ['carb_max', 'azucar_max']);
        $u['bloqueado'] = (bool) $u['bloqueado'];
        // La base guarda nombre y apellidos por separado; la interfaz muestra el nombre completo.
        $u['nombre_pila'] = $u['nombre'];
        $u['nombre'] = $u['nombre_completo'];
        // Solo las restricciones por exclusión filtran el catálogo; las de control (diabetes) definen la condición.
        $u['restricciones'] = (new Restriccion())->soloExclusion(lista_csv($u['restricciones']));
        $u['favoritos'] = array_map(function (string $f) {
            [$tipo, $ref] = explode(':', $f);
            return ['tipo' => $tipo, 'ref_id' => (int) $ref];
        }, lista_csv($u['favoritos']));
        return $u;
    }

    public function listar(): array
    {
        return array_map([self::class, 'normalizar'], Procedimientos::filas($this->db, 'sp_usuario_consultar', [0, '']));
    }

    /** Perfil completo: restricciones, rangos, favoritos y lista de compras. */
    public function obtener(int $id): ?array
    {
        $u = Procedimientos::uno($this->db, 'sp_usuario_consultar', [$id, '']);
        if (!$u) return null;
        $u = self::normalizar($u);
        $u['compras'] = array_map(fn($c) => ['hecho' => (bool) $c['hecho'],
            'origen' => $c['receta_id'] ? 'Receta: ' . $c['origen'] : '—'] + $c, $this->compras('listar', $id));
        return $u;
    }

    /** Incluye clave_hash: usar solo para autenticar. */
    public function buscarPorCorreo(string $correo): ?array
    {
        return Procedimientos::uno($this->db, 'sp_usuario_consultar', [0, $correo]);
    }

    public function iniciarRecuperacion(string $correo, string $hashToken): bool
    {
        $solicitud = Procedimientos::uno($this->db, 'sp_recuperacion_crear', [
            $correo, $hashToken, 30,
        ]);

        return $solicitud !== null;
    }

    public function recuperacionVigente(string $hashToken): bool
    {
        $solicitud = Procedimientos::uno($this->db, 'sp_recuperacion_validar', [
            $hashToken,
        ]);

        return $solicitud !== null;
    }

    public function restablecerClave(string $hashToken, string $hashClave): bool
    {
        $resultado = Procedimientos::uno($this->db, 'sp_recuperacion_usar', [
            $hashToken, $hashClave,
        ]);
        return (int) ($resultado['filas'] ?? 0) === 1;
    }

    /** Separa "Nombre Apellido1 Apellido2" en sus tres partes. */
    private static function separarNombre(string $completo): array
    {
        $partes = preg_split('/\s+/u', trim($completo)) ?: [];
        $nombre = array_shift($partes) ?? '';
        $primero = array_shift($partes) ?? '';
        return [$nombre, $primero, implode(' ', $partes)];
    }

    /**
     * Inserta (id = 0) o actualiza. $d necesita todos los campos del usuario.
     * La condición ya no se guarda: diabetes es una restricción de control que se agrega a la lista.
     */
    private function guardar(int $id, array $d): int
    {
        [$nombre, $primero, $segundo] = isset($d['primer_apellido'])
            ? [$d['nombre_pila'] ?? $d['nombre'], $d['primer_apellido'], $d['segundo_apellido'] ?? '']
            : self::separarNombre($d['nombre']);
        $restricciones = (new Restriccion())->soloExclusion($d['restricciones']);
        if (($d['condicion'] ?? '') === 'diabetes') $restricciones = [];
        if (in_array($d['condicion'] ?? '', ['diabetes', 'ambas'], true)) {
            $restricciones = array_merge($restricciones, (new Restriccion())->clavesControl());
        }
        return Procedimientos::id($this->db, 'sp_usuario_guardar', [
            $id, $nombre, $primero, $segundo, $d['email'], $d['clave_hash'] ?? null, $d['rol'] ?? 'usuario',
            decimal_o_nulo($d['carb_max']), decimal_o_nulo($d['azucar_max']),
            !empty($d['bloqueado']) ? 1 : 0, implode(',', $restricciones),
        ]);
    }

    public function crear(array $d): int
    {
        return $this->guardar(0, $d);
    }

    /** Actualiza solo las claves recibidas, conservando el resto de los datos actuales. */
    public function actualizar(int $id, array $cambios): void
    {
        $actual = $this->obtener($id);
        if ($actual) {
            // Si el cambio no trae un nombre nuevo, se conservan nombre y apellidos tal como están guardados.
            if (!isset($cambios['nombre'])) $actual['nombre'] = $actual['nombre_pila'];
            else unset($actual['primer_apellido'], $actual['segundo_apellido']);
            $this->guardar($id, ['clave_hash' => null] + $cambios + $actual);
        }
    }

    // ----- Favoritos -----
    public function esFavorito(?array $u, string $tipo, int $refId): bool
    {
        foreach ($u['favoritos'] ?? [] as $f) {
            if ($f['tipo'] === $tipo && $f['ref_id'] === $refId) return true;
        }
        return false;
    }

    /** Agrega o quita un favorito; devuelve true si quedó agregado. */
    public function alternarFavorito(int $id, string $tipo, int $refId): bool
    {
        return (bool) (Procedimientos::uno($this->db, 'sp_favorito_alternar', [$id, $tipo, $refId])['agregado'] ?? false);
    }

    // ----- Lista de compras (un solo procedimiento con acciones) -----
    private function compras(string $accion, int $usuario, int $compraId = 0, string $texto = '', int $recetaId = 0): array
    {
        return Procedimientos::filas($this->db, 'sp_compra_gestionar', [$accion, $usuario, $compraId, $texto, $recetaId]);
    }

    /** Devuelve cuántos artículos nuevos se agregaron (los repetidos se ignoran). $recetaId = 0: no salen de una receta. */
    public function agregarCompras(int $id, array $textos, int $recetaId = 0): int
    {
        $n = 0;
        foreach ($textos as $t) {
            if ($t === '') continue;
            $n += (int) ($this->compras('agregar', $id, 0, cortar_utf8($t, 160), $recetaId)[0]['filas'] ?? 0);
        }
        return $n;
    }

    public function marcarCompra(int $id, int $compraId): void { $this->compras('marcar', $id, $compraId); }
    public function quitarCompra(int $id, int $compraId): void { $this->compras('quitar', $id, $compraId); }
    public function vaciarCompras(int $id, bool $soloHechos): void { $this->compras($soloHechos ? 'vaciar_hechos' : 'vaciar', $id); }

    // ---------- Perfil alimentario (flujo A → B) ----------

    public static function tieneDiabetes(?array $u): bool
    {
        return in_array($u['condicion'] ?? '', ['diabetes', 'ambas'], true);
    }

    /**
     * Compara un producto o receta con el perfil de la persona.
     * $valores: ['carbohidratos' => x, 'azucares' => y] por porción.
     * Política de la guía 2.1: las trazas cuentan como conflicto si la restricción exige evitarlas,
     * y un producto con alérgenos sin verificar no se recomienda como seguro.
     * @return array{apto:bool, conflictos:array, trazas:array, excede:array, evaluado:bool, sin_verificar:bool}
     */
    public static function aptitud(?array $perfil, array $contiene, array $trazas, array $valores, bool $verificado = true): array
    {
        if ($perfil === null) {
            return ['apto' => true, 'conflictos' => [], 'trazas' => [], 'excede' => [], 'evaluado' => false, 'sin_verificar' => false];
        }
        $restr = $perfil['restricciones'];
        $excede = [];
        if ($perfil['carb_max'] !== null && $valores['carbohidratos'] > $perfil['carb_max']) {
            $excede[] = 'carbohidratos (' . gramos($valores['carbohidratos']) . ' > ' . gramos($perfil['carb_max']) . ')';
        }
        if ($perfil['azucar_max'] !== null && $valores['azucares'] > $perfil['azucar_max']) {
            $excede[] = 'azúcares (' . gramos($valores['azucares']) . ' > ' . gramos($perfil['azucar_max']) . ')';
        }
        $evitarTrazas = array_column(array_filter((new Restriccion())->todas(), fn($r) => $r['evitar_trazas']), 'clave');
        $trazasPerfil = array_values(array_intersect($restr, $trazas));
        $conflictos = array_values(array_unique(array_merge(
            array_intersect($restr, $contiene), array_intersect($trazasPerfil, $evitarTrazas))));
        $sinVerificar = !$verificado && $restr !== [];
        return [
            'apto' => !$conflictos && !$excede && !$sinVerificar,
            'conflictos' => $conflictos,
            'trazas' => array_values(array_diff($trazasPerfil, $conflictos)),
            'excede' => $excede,
            'evaluado' => true,
            'sin_verificar' => $sinVerificar,
        ];
    }
}
