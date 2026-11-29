namespace MonteCarlo.API;

/// <summary>
/// Roles de las cuentas administrativas (valor guardado en Usuario.Rol y en el claim de rol del JWT).
/// Administrador: gestiona cuentas, configuracion, horarios, cierres y historiales. Operador: opera reservas, mesas, ventas y catalogo.
/// </summary>
public static class Roles
{
    public const string Administrador = "Administrador";
    public const string Operador = "Operador";

    /// <summary>Para [Authorize(Roles = ...)]: cualquier cuenta administrativa.</summary>
    public const string AdministradorYOperador = Administrador + "," + Operador;
}
