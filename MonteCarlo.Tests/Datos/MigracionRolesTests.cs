using MonteCarlo.Tests.Infra;

namespace MonteCarlo.Tests.Datos;

public class MigracionRolesTests
{
    [SqlFact]
    public async Task Alter11RenombraRolesYSeRepiteSinCambios()
    {
        var temporal = new SqlServerFixture();
        try
        {
            await temporal.InitializeAsync();
            void Ejecutar(string sql) => SqlServerFixture.EjecutarLotes(temporal.CadenaConexion,
                ScriptsSql.Transformar(sql, temporal.NombreBase));

            // Estado anterior: roles General/Regular, con su CHECK, su DEFAULT y filas de historial de rol.
            Ejecutar("""
                DECLARE @df SYSNAME = (SELECT dc.name FROM sys.default_constraints dc
                    JOIN sys.columns c ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
                    WHERE dc.parent_object_id = OBJECT_ID('dbo.Usuario') AND c.name = 'Rol');
                EXEC('ALTER TABLE dbo.Usuario DROP CONSTRAINT ' + @df);
                ALTER TABLE dbo.Usuario DROP CONSTRAINT CK_Usuario_Rol;
                UPDATE dbo.Usuario SET Rol = 'General';
                ALTER TABLE dbo.Usuario ADD DEFAULT 'Regular' FOR Rol;
                ALTER TABLE dbo.Usuario ADD CONSTRAINT CK_Usuario_Rol CHECK (Rol IN ('General', 'Regular'));
                INSERT INTO dbo.Usuario (NombreUsuario, NombreCompleto, CorreoElectronico, ContrasenaHash)
                    VALUES ('rol_regular', 'Rol Regular', 'rol.regular@prueba.local', 'x');
                INSERT INTO dbo.HistorialUsuario (IdUsuarioAfectado, NombreUsuarioAfectado, Accion, Campo, ValorAnterior, ValorNuevo, IdUsuario)
                    SELECT u.IdUsuario, u.NombreCompleto, 'Editada', 'Rol', 'Regular', 'General', (SELECT MIN(IdUsuario) FROM dbo.Usuario)
                    FROM dbo.Usuario u WHERE u.NombreUsuario = 'rol_regular';
                """);
            Ejecutar("""
                IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE NombreUsuario = 'rol_regular' AND Rol = 'Regular')
                    THROW 50000, 'El estado anterior no se armo como se esperaba', 1;
                """);

            var alter = ScriptsSql.Leer("alter_database-11.sql");
            Ejecutar(alter);
            Ejecutar(alter);

            Ejecutar("""
                IF EXISTS (SELECT 1 FROM dbo.Usuario WHERE Rol NOT IN ('Administrador', 'Operador'))
                    THROW 50001, 'Quedaron roles con el nombre anterior', 1;
                IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE NombreUsuario = 'rol_regular' AND Rol = 'Operador')
                    THROW 50002, 'Regular no paso a Operador', 1;
                IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE NombreUsuario = 'admin' AND Rol = 'Administrador')
                    THROW 50003, 'General no paso a Administrador', 1;
                IF NOT EXISTS (SELECT 1 FROM dbo.HistorialUsuario WHERE Campo = 'Rol' AND ValorAnterior = 'Operador' AND ValorNuevo = 'Administrador')
                    THROW 50004, 'El historial de roles no se migro', 1;
                IF EXISTS (SELECT 1 FROM dbo.HistorialUsuario WHERE Campo = 'Rol' AND (ValorAnterior IN ('General', 'Regular') OR ValorNuevo IN ('General', 'Regular')))
                    THROW 50005, 'Quedaron nombres anteriores en el historial', 1;
                IF (SELECT COUNT(*) FROM sys.check_constraints WHERE name = 'CK_Usuario_Rol' AND parent_object_id = OBJECT_ID('dbo.Usuario')
                    AND definition LIKE '%Administrador%' AND definition LIKE '%Operador%' AND definition NOT LIKE '%General%') <> 1
                    THROW 50006, 'El CHECK de rol no coincide con el esquema esperado', 1;
                IF (SELECT COUNT(*) FROM sys.default_constraints dc JOIN sys.columns c
                        ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
                    WHERE dc.parent_object_id = OBJECT_ID('dbo.Usuario') AND c.name = 'Rol' AND dc.definition LIKE '%Operador%') <> 1
                    THROW 50007, 'El DEFAULT de rol no coincide con el esquema esperado', 1;
                """);
        }
        finally
        {
            await temporal.DisposeAsync();
        }
    }
}
