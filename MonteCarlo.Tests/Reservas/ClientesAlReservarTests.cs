using Microsoft.EntityFrameworkCore;
using MonteCarlo.API.DTOs;
using MonteCarlo.Tests.Builders;
using MonteCarlo.Tests.Infra;

namespace MonteCarlo.Tests.Reservas;

// Al reservar se reutiliza un cliente solo si coinciden el telefono y el nombre completo.
public class ClientesAlReservarTests(SqlServerFixture fixture) : PruebaSql(fixture)
{
    private static int _telefono = Random.Shared.Next(1_000_000, 9_000_000);

    private static string TelefonoNuevo() => $"6{Interlocked.Increment(ref _telefono):D7}";

    private CrearReservaRequest Solicitud(string telefono, string nombre, string apellido, string? correo, int dias) => new()
    {
        Nombre = nombre, Apellido = apellido, Telefono = telefono, CorreoElectronico = correo,
        FechaReserva = Mundo.Hoy.AddDays(dias), HoraReserva = new TimeOnly(13, 0), CantidadPersonas = 2
    };

    private async Task<List<MonteCarlo.API.Data.Entities.Cliente>> ClientesAsync(string telefono)
    {
        await using var db = Mundo.NuevoContexto();
        return await db.Clientes.AsNoTracking().Where(c => c.Telefono == telefono).OrderBy(c => c.IdCliente).ToListAsync();
    }

    [SqlFact]
    [Trait("HU", "RES-003"), Trait("Regla", "cliente")]
    public async Task Crear_mismoTelefonoYOtroNombre_registraUnClienteNuevo()
    {
        Mundo.CrearMesa(capacidad: 2);
        var telefono = TelefonoNuevo();

        var primera = await S.Reservas.CrearAsync(Solicitud(telefono, "Ana", "Mora", null, 40));
        using var otra = Mundo.NuevaSesion();
        var segunda = await otra.Reservas.CrearAsync(Solicitud(telefono, "Luis", "Rojas", null, 41));

        Assert.True(primera.Success, primera.Message);
        Assert.True(segunda.Success, segunda.Message);
        Assert.Equal("Luis Rojas", segunda.Data!.NombreCliente);
        Assert.Equal(["Ana", "Luis"], (await ClientesAsync(telefono)).Select(c => c.Nombre));
    }

    [SqlFact]
    [Trait("HU", "RES-003"), Trait("Regla", "cliente")]
    public async Task Crear_mismoTelefonoYNombre_reutilizaElClienteYActualizaElCorreo()
    {
        Mundo.CrearMesa(capacidad: 2);
        var telefono = TelefonoNuevo();

        var primera = await S.Reservas.CrearAsync(Solicitud(telefono, "Ana", "Mora", "ana@prueba.test", 42));
        using var otra = Mundo.NuevaSesion();
        var segunda = await otra.Reservas.CrearAsync(Solicitud(telefono, "  ANA ", "mora", "ana.nueva@prueba.test", 43));

        Assert.True(primera.Success, primera.Message);
        Assert.True(segunda.Success, segunda.Message);
        var cliente = Assert.Single(await ClientesAsync(telefono));
        Assert.Equal("ana.nueva@prueba.test", cliente.CorreoElectronico);
    }
}
