using MonteCarlo.API.Data.Entities;

namespace MonteCarlo.API.Data.Repositories.Interfaces;

public interface IClientesRepository
{
    /// <summary>
    /// Busca un cliente por teléfono para reutilizarlo en reservas
    /// subsecuentes del mismo número (HU-RES-003).
    /// </summary>
    Task<Cliente?> ObtenerPorTelefonoAsync(string telefono);

    // Cliente con el mismo telefono, nombre y apellido (sin importar mayusculas ni espacios extremos).
    Task<Cliente?> ObtenerPorTelefonoYNombreAsync(string telefono, string nombre, string? apellido);

    void Agregar(Cliente cliente);

    Task GuardarCambiosAsync();
}