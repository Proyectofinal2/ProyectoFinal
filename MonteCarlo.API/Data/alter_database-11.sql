USE MonteCarlo;
GO

/* Roles: General -> Administrador, Regular -> Operador. Incremental, idempotente y
   seguro de repetir desde cualquier estado anterior.
   - Usuario.Rol: valores, CHECK CK_Usuario_Rol y DEFAULT.
   - HistorialUsuario: ValorAnterior/ValorNuevo de las filas del campo Rol.
   Orden: se suelta el CHECK antes de actualizar y se recrea al final (si no, el CHECK
   rechazaria los valores nuevos). El resto del esquema no cambia. */
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRY
    IF OBJECT_ID('dbo.Usuario', 'U') IS NULL OR OBJECT_ID('dbo.HistorialUsuario', 'U') IS NULL
        THROW 50000, N'Faltan las tablas Usuario o HistorialUsuario. No se aplicaron cambios.', 1;

    BEGIN TRANSACTION;

    -- 1) Soltar el CHECK y el DEFAULT actuales de Rol (el DEFAULT no tiene nombre fijo).
    IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_Usuario_Rol' AND parent_object_id = OBJECT_ID('dbo.Usuario'))
        ALTER TABLE dbo.Usuario DROP CONSTRAINT CK_Usuario_Rol;

    DECLARE @df SYSNAME, @sql NVARCHAR(400);
    SELECT @df = dc.name
    FROM sys.default_constraints dc
    JOIN sys.columns c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
    WHERE dc.parent_object_id = OBJECT_ID('dbo.Usuario') AND c.name = 'Rol';
    IF @df IS NOT NULL
    BEGIN
        SET @sql = N'ALTER TABLE dbo.Usuario DROP CONSTRAINT ' + QUOTENAME(@df);
        EXEC sys.sp_executesql @sql;
    END

    -- 2) Datos: cuentas e historial.
    UPDATE dbo.Usuario SET Rol = 'Administrador' WHERE Rol = 'General';
    UPDATE dbo.Usuario SET Rol = 'Operador' WHERE Rol = 'Regular';

    UPDATE dbo.HistorialUsuario SET ValorAnterior = 'Administrador' WHERE Campo = 'Rol' AND ValorAnterior = 'General';
    UPDATE dbo.HistorialUsuario SET ValorAnterior = 'Operador' WHERE Campo = 'Rol' AND ValorAnterior = 'Regular';
    UPDATE dbo.HistorialUsuario SET ValorNuevo = 'Administrador' WHERE Campo = 'Rol' AND ValorNuevo = 'General';
    UPDATE dbo.HistorialUsuario SET ValorNuevo = 'Operador' WHERE Campo = 'Rol' AND ValorNuevo = 'Regular';

    -- 3) Recrear DEFAULT y CHECK con los nombres nuevos.
    ALTER TABLE dbo.Usuario ADD DEFAULT 'Operador' FOR Rol;
    ALTER TABLE dbo.Usuario ADD CONSTRAINT CK_Usuario_Rol CHECK (Rol IN ('Administrador', 'Operador'));

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
