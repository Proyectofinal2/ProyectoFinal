using Microsoft.EntityFrameworkCore;
using MonteCarlo.API.Data.Entities;
using MonteCarlo.API.Data.Repositories.Interfaces;

namespace MonteCarlo.API.Data.Repositories;

public class ClientesRepository(MonteCarloDbContext context) : IClientesRepository
{
    public Task<Cliente?> ObtenerPorTelefonoAsync(string telefono) =>
        context.Clientes
            .FirstOrDefaultAsync(c => c.Telefono == telefono);

    public Task<Cliente?> ObtenerPorTelefonoYNombreAsync(string telefono, string nombre, string? apellido)
    {
        var nombreBuscado = nombre.Trim().ToLower();
        var apellidoBuscado = (apellido ?? string.Empty).Trim().ToLower();

        return context.Clientes
            .Where(c => c.Telefono == telefono
                && c.Nombre.Trim().ToLower() == nombreBuscado
                && (c.Apellido ?? string.Empty).Trim().ToLower() == apellidoBuscado)
            .OrderByDescending(c => c.IdCliente)
            .FirstOrDefaultAsync();
    }

    public void Agregar(Cliente cliente) => context.Clientes.Add(cliente);

    public Task GuardarCambiosAsync() => context.SaveChangesAsync();
}