<?php
declare(strict_types=1);

namespace App\Classes;

use PDO;
use PDOException;

final class Database
{
    /** @var array<string, mixed> */
    private array $settings;
    private ?PDO $connection = null;

    /** @var array<string, array<string, true>>|null */
    private ?array $schemaColumns = null;
    private bool $schemaCacheFailed = false;

    /** @param array<string, mixed> $settings */
    public function __construct(array $settings)
    {
        $this->settings = $settings;
    }

    /**
     * لقطة واحدة لكل أعمدة مخطط قاعدة البيانات في الطلب الحالي. تُستخدم بدل تكرار
     * استعلامات SHOW COLUMNS البطيئة عند كل إنشاء خدمة، ما يقلّل زمن الاستجابة بشكل كبير.
     */
    private function loadSchemaCache(): void
    {
        if ($this->schemaColumns !== null || $this->schemaCacheFailed) {
            return;
        }

        $this->schemaColumns = [];

        try {
            $rows = $this->pdo()->query(
                'SELECT TABLE_NAME AS table_name, COLUMN_NAME AS column_name FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE()'
            )->fetchAll();
        } catch (\Throwable) {
            $this->schemaCacheFailed = true;
            $this->schemaColumns = null;
            return;
        }

        foreach ($rows as $row) {
            $table = strtolower((string) ($row['table_name'] ?? ''));
            $column = strtolower((string) ($row['column_name'] ?? ''));
            if ($table !== '' && $column !== '') {
                $this->schemaColumns[$table][$column] = true;
            }
        }
    }

    public function hasColumn(string $table, string $column): bool
    {
        $this->loadSchemaCache();

        if ($this->schemaColumns === null) {
            return $this->pdo()->query("SHOW COLUMNS FROM `{$table}` LIKE " . $this->pdo()->quote($column))->fetchColumn() !== false;
        }

        return isset($this->schemaColumns[strtolower($table)][strtolower($column)]);
    }

    public function hasTable(string $table): bool
    {
        $this->loadSchemaCache();

        if ($this->schemaColumns === null) {
            return (bool) $this->pdo()->query('SHOW TABLES LIKE ' . $this->pdo()->quote($table))->fetchColumn();
        }

        return isset($this->schemaColumns[strtolower($table)]);
    }

    /**
     * يضيف العمود إن لم يكن موجودًا، ويحدّث اللقطة المحلية لتفادي تكرار التنفيذ في الطلب نفسه.
     */
    public function ensureColumn(string $table, string $column, string $alterSql): void
    {
        if ($this->hasColumn($table, $column)) {
            return;
        }

        $this->pdo()->exec($alterSql);

        if ($this->schemaColumns !== null) {
            $this->schemaColumns[strtolower($table)][strtolower($column)] = true;
        }
    }

    public function pdo(): PDO
    {
        if ($this->connection instanceof PDO) {
            return $this->connection;
        }

        $charset = (string) ($this->settings['charset'] ?? 'utf8mb4');
        $host = (string) $this->settings['host'];
        $port = (int) ($this->settings['port'] ?? 3306);
        $name = (string) $this->settings['name'];
        $dsn = "mysql:host={$host};port={$port};dbname={$name};charset={$charset}";

        try {
            $this->connection = new PDO($dsn, (string) $this->settings['username'], (string) $this->settings['password'], [
                PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                PDO::ATTR_EMULATE_PREPARES => false,
                PDO::MYSQL_ATTR_INIT_COMMAND => "SET NAMES {$charset}",
            ]);
        } catch (PDOException $exception) {
            throw new PDOException('تعذر الاتصال بقاعدة البيانات. تحقق من إعدادات الاتصال.', 0, $exception);
        }

        return $this->connection;
    }

    /** @template T @param callable(PDO):T $callback @return T */
    public function transaction(callable $callback): mixed
    {
        $pdo = $this->pdo();
        $pdo->beginTransaction();

        try {
            $result = $callback($pdo);
            $pdo->commit();
            return $result;
        } catch (\Throwable $exception) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            throw $exception;
        }
    }
}
