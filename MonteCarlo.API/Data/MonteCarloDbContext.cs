using Microsoft.EntityFrameworkCore;
using MonteCarlo.API.Data.Entities;

namespace MonteCarlo.API.Data;

/// <summary>
/// Contexto de Entity Framework Core del sistema de reservas Mirador Monte Carlo.
/// El mapeo refleja el esquema definido en Data/database.sql.
/// </summary>
public class MonteCarloDbContext : DbContext
{
    public MonteCarloDbContext(DbContextOptions<MonteCarloDbContext> options)
        : base(options)
    {
    }

    public DbSet<EstadoReserva> EstadosReserva => Set<EstadoReserva>();
    public DbSet<Cliente> Clientes => Set<Cliente>();
    public DbSet<Mesa> Mesas => Set<Mesa>();
    public DbSet<Usuario> Usuarios => Set<Usuario>();
    public DbSet<HorarioOperacion> HorariosOperacion => Set<HorarioOperacion>();
    public DbSet<HistorialHorarioOperacion> HistorialHorariosOperacion => Set<HistorialHorarioOperacion>();
    public DbSet<MetodoPago> MetodosPago => Set<MetodoPago>();
    public DbSet<HistorialMetodoPago> HistorialMetodosPago => Set<HistorialMetodoPago>();
    public DbSet<CategoriaProducto> CategoriasProducto => Set<CategoriaProducto>();
    public DbSet<Producto> Productos => Set<Producto>();
    public DbSet<HistorialCatalogo> HistorialCatalogo => Set<HistorialCatalogo>();
    public DbSet<HistorialUsuario> HistorialUsuarios => Set<HistorialUsuario>();
    public DbSet<CierreFijo> CierresFijos => Set<CierreFijo>();
    public DbSet<CierreEventual> CierresEventuales => Set<CierreEventual>();
    public DbSet<Reserva> Reservas => Set<Reserva>();
    public DbSet<ReservaMesa> ReservasMesa => Set<ReservaMesa>();
    public DbSet<Notificacion> Notificaciones => Set<Notificacion>();
    public DbSet<HistorialCierre> HistorialCierres => Set<HistorialCierre>();
    public DbSet<ConfiguracionSistema> ConfiguracionesSistema => Set<ConfiguracionSistema>();
    public DbSet<TokenRecuperacionContrasena> TokensRecuperacionContrasena => Set<TokenRecuperacionContrasena>();
    public DbSet<Venta> Ventas => Set<Venta>();
    public DbSet<PedidoVenta> PedidosVenta => Set<PedidoVenta>();
    public DbSet<DetalleVenta> DetallesVenta => Set<DetalleVenta>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // Todas las tablas viven en el esquema dbo y conservan el nombre singular del script.
        modelBuilder.HasDefaultSchema("dbo");

        ConfigurarEstadoReserva(modelBuilder);
        ConfigurarCliente(modelBuilder);
        ConfigurarMesa(modelBuilder);
        ConfigurarUsuario(modelBuilder);
        ConfigurarHorarioOperacion(modelBuilder);
        ConfigurarHistorialHorarioOperacion(modelBuilder);
        ConfigurarMetodoPago(modelBuilder);
        ConfigurarHistorialMetodoPago(modelBuilder);
        ConfigurarCategoriaProducto(modelBuilder);
        ConfigurarProducto(modelBuilder);
        ConfigurarHistorialCatalogo(modelBuilder);
        ConfigurarHistorialUsuario(modelBuilder);
        ConfigurarCierreFijo(modelBuilder);
        ConfigurarCierreEventual(modelBuilder);
        ConfigurarReserva(modelBuilder);
        ConfigurarReservaMesa(modelBuilder);
        ConfigurarNotificacion(modelBuilder);
        ConfigurarHistorialCierre(modelBuilder);
        ConfigurarConfiguracionSistema(modelBuilder);
        ConfigurarTokenRecuperacionContrasena(modelBuilder);
        ConfigurarVenta(modelBuilder);
        ConfigurarPedidoVenta(modelBuilder);
        ConfigurarDetalleVenta(modelBuilder);
    }

    private static void ConfigurarEstadoReserva(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<EstadoReserva>(entity =>
        {
            entity.ToTable("EstadoReserva");
            entity.HasKey(e => e.IdEstadoReserva).HasName("PK_EstadoReserva");
            entity.HasIndex(e => e.Nombre).IsUnique().HasDatabaseName("UQ_EstadoReserva_Nombre");

            entity.Property(e => e.Nombre).HasMaxLength(30).IsRequired();
            entity.Property(e => e.Descripcion).HasMaxLength(200);
        });
    }

    private static void ConfigurarCliente(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Cliente>(entity =>
        {
            entity.ToTable("Cliente");
            entity.HasKey(e => e.IdCliente).HasName("PK_Cliente");

            entity.Property(e => e.Nombre).HasMaxLength(80).IsRequired();
            entity.Property(e => e.Apellido).HasMaxLength(80);
            entity.Property(e => e.Telefono).HasMaxLength(20).IsRequired();
            entity.Property(e => e.CorreoElectronico).HasMaxLength(120);
            entity.Property(e => e.FechaCreacion).HasDefaultValueSql("SYSDATETIME()");
        });
    }

    private static void ConfigurarMesa(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Mesa>(entity =>
        {
            entity.ToTable("Mesa", t => t.HasCheckConstraint("CK_Mesa_Capacidad", "Capacidad > 0"));
            entity.HasKey(e => e.IdMesa).HasName("PK_Mesa");
            entity.HasIndex(e => e.NumeroMesa).IsUnique().HasDatabaseName("UQ_Mesa_Numero");

            entity.Property(e => e.Estado).HasMaxLength(20).IsRequired().HasDefaultValue("Disponible");
            entity.Property(e => e.PosX).HasDefaultValue(0);
            entity.Property(e => e.PosY).HasDefaultValue(0);
        });
    }

    private static void ConfigurarUsuario(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Usuario>(entity =>
        {
            entity.ToTable("Usuario", t => t.HasCheckConstraint(
                "CK_Usuario_Rol", "Rol IN ('Administrador', 'Operador')"));
            entity.HasKey(e => e.IdUsuario).HasName("PK_Usuario");
            entity.HasIndex(e => e.NombreUsuario).IsUnique().HasDatabaseName("UQ_Usuario_NombreUsuario");
            entity.HasIndex(e => e.CorreoElectronico).IsUnique().HasDatabaseName("UQ_Usuario_Correo");

            entity.Property(e => e.NombreUsuario).HasMaxLength(50).IsRequired();
            entity.Property(e => e.NombreCompleto).HasMaxLength(120).IsRequired();
            entity.Property(e => e.CorreoElectronico).HasMaxLength(120).IsRequired();
            entity.Property(e => e.CorreoPersonal).HasMaxLength(120).IsRequired(false);
            entity.Property(e => e.Rol).HasMaxLength(20).IsRequired().HasDefaultValue(Roles.Operador);
            entity.Property(e => e.ContrasenaHash).HasMaxLength(255).IsRequired();
            entity.Property(e => e.Activo).HasDefaultValue(true);
            entity.Property(e => e.IntentosFallidos).HasDefaultValue(0);
            entity.Property(e => e.FechaCreacion).HasDefaultValueSql("SYSDATETIME()");
        });
    }

    private static void ConfigurarHorarioOperacion(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<HorarioOperacion>(entity =>
        {
            entity.ToTable("HorarioOperacion", t =>
            {
                t.HasCheckConstraint("CK_HorarioOperacion_Rango", "HoraCierre > HoraApertura");
                t.HasCheckConstraint("CK_HorarioOperacion_Dia", "DiaSemana BETWEEN 0 AND 6");
            });
            entity.HasKey(e => e.IdHorarioOperacion).HasName("PK_HorarioOperacion");

            entity.Property(e => e.Activo).HasDefaultValue(true);
        });
    }

    private static void ConfigurarHistorialHorarioOperacion(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<HistorialHorarioOperacion>(entity =>
        {
            entity.ToTable("HistorialHorarioOperacion", t =>
            {
                t.HasCheckConstraint("CK_HistorialHorarioOperacion_Dia", "DiaSemana BETWEEN 0 AND 6");
                t.HasCheckConstraint("CK_HistorialHorarioOperacion_Accion", "Accion IN ('Creado', 'Modificado')");
                t.HasCheckConstraint("CK_HistorialHorarioOperacion_RangoNuevo", "HoraCierreNuevo > HoraAperturaNueva");
                t.HasCheckConstraint("CK_HistorialHorarioOperacion_ValoresAnteriores",
                    "(Accion = 'Creado' AND HoraAperturaAnterior IS NULL AND HoraCierreAnterior IS NULL AND ActivoAnterior IS NULL) OR " +
                    "(Accion = 'Modificado' AND HoraAperturaAnterior IS NOT NULL AND HoraCierreAnterior IS NOT NULL AND " +
                    "ActivoAnterior IS NOT NULL AND HoraCierreAnterior > HoraAperturaAnterior)");
                t.HasCheckConstraint("CK_HistorialHorarioOperacion_CambioEfectivo",
                    "Accion = 'Creado' OR HoraAperturaAnterior <> HoraAperturaNueva OR " +
                    "HoraCierreAnterior <> HoraCierreNuevo OR ActivoAnterior <> ActivoNuevo");
            });
            entity.HasKey(e => e.IdHistorialHorarioOperacion).HasName("PK_HistorialHorarioOperacion");
            entity.HasIndex(e => new { e.Fecha, e.IdHistorialHorarioOperacion })
                .IsDescending().HasDatabaseName("IX_HistorialHorarioOperacion_Fecha");
            entity.HasIndex(e => new { e.DiaSemana, e.Fecha })
                .IsDescending(false, true).HasDatabaseName("IX_HistorialHorarioOperacion_Dia_Fecha");
            entity.HasIndex(e => new { e.IdUsuario, e.Fecha })
                .IsDescending(false, true).HasDatabaseName("IX_HistorialHorarioOperacion_Usuario_Fecha");
            entity.HasIndex(e => new { e.IdOperacion, e.Fecha })
                .IsDescending(false, true).HasDatabaseName("IX_HistorialHorarioOperacion_Operacion");

            entity.Property(e => e.Accion).HasMaxLength(20).IsRequired();
            entity.Property(e => e.Fecha).HasColumnType("datetime2").HasDefaultValueSql("SYSDATETIME()");

            entity.HasOne(e => e.HorarioOperacion)
                .WithMany(h => h.Historial)
                .HasForeignKey(e => e.IdHorarioOperacion)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialHorarioOperacion_Horario");

            entity.HasOne(e => e.Usuario)
                .WithMany(u => u.HistorialHorariosOperacion)
                .HasForeignKey(e => e.IdUsuario)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialHorarioOperacion_Usuario");
        });
    }

    private static void ConfigurarMetodoPago(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<MetodoPago>(entity =>
        {
            entity.ToTable("MetodoPago");
            entity.HasKey(e => e.IdMetodoPago).HasName("PK_MetodoPago");
            entity.HasIndex(e => e.Nombre).IsUnique().HasDatabaseName("UQ_MetodoPago_Nombre");

            entity.Property(e => e.Nombre).HasMaxLength(30).IsRequired();
            entity.Property(e => e.Activo).HasDefaultValue(true);
        });
    }

    private static void ConfigurarHistorialMetodoPago(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<HistorialMetodoPago>(entity =>
        {
            entity.ToTable("HistorialMetodoPago", t =>
            {
                t.HasCheckConstraint("CK_HistorialMetodoPago_Accion", "Accion IN ('Creado', 'Modificado')");
                t.HasCheckConstraint("CK_HistorialMetodoPago_ValoresAnteriores",
                    "(Accion = 'Creado' AND NombreAnterior IS NULL AND ActivoAnterior IS NULL) OR " +
                    "(Accion = 'Modificado' AND NombreAnterior IS NOT NULL AND ActivoAnterior IS NOT NULL)");
                t.HasCheckConstraint("CK_HistorialMetodoPago_CambioEfectivo",
                    "Accion = 'Creado' OR NombreAnterior <> NombreNuevo OR ActivoAnterior <> ActivoNuevo");
            });
            entity.HasKey(e => e.IdHistorialMetodoPago).HasName("PK_HistorialMetodoPago");
            entity.HasIndex(e => new { e.Fecha, e.IdHistorialMetodoPago })
                .IsDescending().HasDatabaseName("IX_HistorialMetodoPago_Fecha");
            entity.HasIndex(e => new { e.IdMetodoPago, e.Fecha })
                .IsDescending(false, true).HasDatabaseName("IX_HistorialMetodoPago_Metodo_Fecha");
            entity.HasIndex(e => new { e.IdUsuario, e.Fecha })
                .IsDescending(false, true).HasDatabaseName("IX_HistorialMetodoPago_Usuario_Fecha");
            entity.HasIndex(e => new { e.Accion, e.Fecha })
                .IsDescending(false, true).HasDatabaseName("IX_HistorialMetodoPago_Accion_Fecha");

            entity.Property(e => e.Accion).HasMaxLength(20).IsRequired();
            entity.Property(e => e.NombreAnterior).HasMaxLength(30);
            entity.Property(e => e.NombreNuevo).HasMaxLength(30).IsRequired();
            entity.Property(e => e.Fecha).HasColumnType("datetime2").HasDefaultValueSql("SYSDATETIME()");

            entity.HasOne(e => e.MetodoPago)
                .WithMany(m => m.Historial)
                .HasForeignKey(e => e.IdMetodoPago)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialMetodoPago_Metodo");

            entity.HasOne(e => e.Usuario)
                .WithMany(u => u.HistorialMetodosPago)
                .HasForeignKey(e => e.IdUsuario)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialMetodoPago_Usuario");
        });
    }

    private static void ConfigurarProducto(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Producto>(entity =>
        {
            entity.ToTable("Producto", t => t.HasCheckConstraint("CK_Producto_Precio", "Precio >= 0"));
            entity.HasKey(e => e.IdProducto).HasName("PK_Producto");

            entity.Property(e => e.Nombre).HasMaxLength(100).IsRequired();
            entity.HasIndex(e => e.Nombre).IsUnique().HasDatabaseName("UQ_Producto_Nombre");
            entity.HasIndex(e => e.IdCategoria).HasDatabaseName("IX_Producto_Categoria");
            entity.Property(e => e.Precio).HasColumnType("decimal(10,2)");
            entity.Property(e => e.Disponible).HasDefaultValue(true);
            entity.Property(e => e.FechaCreacion).HasDefaultValueSql("SYSDATETIME()");

            entity.HasOne(e => e.Categoria)
                .WithMany(c => c.Productos)
                .HasForeignKey(e => e.IdCategoria)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_Producto_Categoria");
        });
    }

    private static void ConfigurarCategoriaProducto(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<CategoriaProducto>(entity =>
        {
            entity.ToTable("CategoriaProducto", t => t.HasCheckConstraint("CK_CategoriaProducto_Orden", "Orden > 0"));
            entity.HasKey(e => e.IdCategoria).HasName("PK_CategoriaProducto");
            entity.HasIndex(e => e.Nombre).IsUnique().HasDatabaseName("UQ_CategoriaProducto_Nombre");
            entity.HasIndex(e => e.Orden).HasDatabaseName("IX_CategoriaProducto_Orden");

            entity.Property(e => e.Nombre).HasMaxLength(50).IsRequired();
            entity.Property(e => e.Activa).HasDefaultValue(true);
            entity.Property(e => e.FechaCreacion).HasDefaultValueSql("SYSDATETIME()");
        });
    }

    private static void ConfigurarHistorialCatalogo(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<HistorialCatalogo>(entity =>
        {
            entity.ToTable("HistorialCatalogo", t =>
            {
                t.HasCheckConstraint("CK_HistorialCatalogo_Tipo", "TipoElemento IN ('Producto', 'Categoria')");
                t.HasCheckConstraint("CK_HistorialCatalogo_Accion", "Accion IN ('Creado', 'Editado', 'Reordenado', 'Habilitado', 'Deshabilitado', 'Eliminado')");
                t.HasCheckConstraint("CK_HistorialCatalogo_Elemento",
                    "(TipoElemento = 'Producto' AND (IdProducto IS NOT NULL OR NombreElemento IS NOT NULL) AND IdCategoria IS NULL) OR " +
                    "(TipoElemento = 'Categoria' AND (IdCategoria IS NOT NULL OR NombreElemento IS NOT NULL) AND IdProducto IS NULL)");
                t.HasCheckConstraint("CK_HistorialCatalogo_Campo",
                    "(Accion IN ('Editado', 'Reordenado') AND Campo IS NOT NULL) OR (Accion NOT IN ('Editado', 'Reordenado'))");
            });
            entity.HasKey(e => e.IdHistorialCatalogo).HasName("PK_HistorialCatalogo");
            entity.HasIndex(e => e.Fecha).IsDescending().HasDatabaseName("IX_HistorialCatalogo_Fecha");
            entity.HasIndex(e => e.IdUsuario).HasDatabaseName("IX_HistorialCatalogo_Usuario");

            entity.Property(e => e.TipoElemento).HasMaxLength(10).IsRequired();
            entity.Property(e => e.Accion).HasMaxLength(20).IsRequired();
            entity.Property(e => e.NombreElemento).HasMaxLength(100);
            entity.Property(e => e.Campo).HasMaxLength(30);
            entity.Property(e => e.ValorAnterior).HasMaxLength(200);
            entity.Property(e => e.ValorNuevo).HasMaxLength(200);
            entity.Property(e => e.Motivo).HasMaxLength(300);
            entity.Property(e => e.Fecha).HasDefaultValueSql("SYSDATETIME()");

            entity.HasOne(e => e.Producto)
                .WithMany(p => p.Historial)
                .HasForeignKey(e => e.IdProducto)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_HistorialCatalogo_Producto");

            entity.HasOne(e => e.Categoria)
                .WithMany(c => c.Historial)
                .HasForeignKey(e => e.IdCategoria)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialCatalogo_Categoria");

            entity.HasOne(e => e.Usuario)
                .WithMany(u => u.HistorialCatalogos)
                .HasForeignKey(e => e.IdUsuario)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialCatalogo_Usuario");
        });
    }

    private static void ConfigurarHistorialUsuario(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<HistorialUsuario>(entity =>
        {
            entity.ToTable("HistorialUsuario", t =>
            {
                t.HasCheckConstraint("CK_HistorialUsuario_Accion", "Accion IN ('Creada', 'Editada', 'Deshabilitada', 'Habilitada')");
                t.HasCheckConstraint("CK_HistorialUsuario_Campo",
                    "(Accion = 'Editada' AND Campo IS NOT NULL) OR (Accion <> 'Editada')");
            });
            entity.HasKey(e => e.IdHistorialUsuario).HasName("PK_HistorialUsuario");
            entity.HasIndex(e => e.Fecha).IsDescending().HasDatabaseName("IX_HistorialUsuario_Fecha");
            entity.HasIndex(e => e.IdUsuarioAfectado).HasDatabaseName("IX_HistorialUsuario_Afectado");
            entity.HasIndex(e => e.IdUsuario).HasDatabaseName("IX_HistorialUsuario_Usuario");

            entity.Property(e => e.NombreUsuarioAfectado).HasMaxLength(120).IsRequired();
            entity.Property(e => e.Accion).HasMaxLength(20).IsRequired();
            entity.Property(e => e.Campo).HasMaxLength(30);
            entity.Property(e => e.ValorAnterior).HasMaxLength(200);
            entity.Property(e => e.ValorNuevo).HasMaxLength(200);
            entity.Property(e => e.Motivo).HasMaxLength(300);
            entity.Property(e => e.Fecha).HasDefaultValueSql("SYSDATETIME()");

            entity.HasOne(e => e.UsuarioAfectado)
                .WithMany(u => u.HistorialUsuariosRecibidos)
                .HasForeignKey(e => e.IdUsuarioAfectado)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialUsuario_Afectado");

            entity.HasOne(e => e.Usuario)
                .WithMany(u => u.HistorialUsuariosRealizados)
                .HasForeignKey(e => e.IdUsuario)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialUsuario_Usuario");
        });
    }

    private static void ConfigurarCierreFijo(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<CierreFijo>(entity =>
        {
            entity.ToTable("CierreFijo", t => t.HasCheckConstraint(
                "CK_CierreFijo_Dia", "DiaSemana BETWEEN 0 AND 6"));
            entity.HasKey(e => e.IdCierreFijo).HasName("PK_CierreFijo");
            entity.HasIndex(e => e.DiaSemana).IsUnique().HasFilter("[Activo] = 1").HasDatabaseName("UQ_CierreFijo_Dia");
            entity.HasQueryFilter(e => e.Activo);

            entity.Property(e => e.FechaCreacion).HasDefaultValueSql("SYSDATETIME()");
            entity.Property(e => e.Activo).HasDefaultValue(true);

            entity.HasOne(e => e.UsuarioCreacion)
                .WithMany(u => u.CierresFijos)
                .HasForeignKey(e => e.IdUsuarioCreacion)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_CierreFijo_Usuario");

            entity.HasOne(e => e.UsuarioEliminacion)
                .WithMany()
                .HasForeignKey(e => e.IdUsuarioEliminacion)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_CierreFijo_UsuarioEliminacion");
        });
    }

    private static void ConfigurarCierreEventual(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<CierreEventual>(entity =>
        {
            entity.ToTable("CierreEventual");
            entity.HasKey(e => e.IdCierreEventual).HasName("PK_CierreEventual");
            entity.HasIndex(e => e.Fecha).IsUnique().HasFilter("[Activo] = 1").HasDatabaseName("UQ_CierreEventual_Fecha");
            entity.HasQueryFilter(e => e.Activo);

            entity.Property(e => e.Motivo).HasMaxLength(300).IsRequired();
            entity.Property(e => e.FechaCreacion).HasDefaultValueSql("SYSDATETIME()");
            entity.Property(e => e.Activo).HasDefaultValue(true);

            entity.HasOne(e => e.UsuarioCreacion)
                .WithMany(u => u.CierresEventuales)
                .HasForeignKey(e => e.IdUsuarioCreacion)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_CierreEventual_Usuario");

            entity.HasOne(e => e.UsuarioEliminacion)
                .WithMany()
                .HasForeignKey(e => e.IdUsuarioEliminacion)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_CierreEventual_UsuarioEliminacion");
        });
    }

    private static void ConfigurarReserva(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Reserva>(entity =>
        {
            entity.ToTable("Reserva", t => t.HasCheckConstraint(
                "CK_Reserva_CantidadPersonas", "CantidadPersonas > 0"));
            entity.HasKey(e => e.IdReserva).HasName("PK_Reserva");
            // Filtrado: un walk-in (EsWalkIn) no tiene CodigoReserva, y SQL Server solo
            // permite un NULL en un indice unico comun -- el filtro deja pasar varios walk-ins.
            entity.HasIndex(e => e.CodigoReserva).IsUnique()
                .HasFilter("[CodigoReserva] IS NOT NULL")
                .HasDatabaseName("UQ_Reserva_Codigo");
            entity.HasIndex(e => new { e.FechaReserva, e.HoraReserva }).HasDatabaseName("IX_Reserva_FechaHora");

            entity.Property(e => e.CodigoReserva).HasMaxLength(10);
            entity.Property(e => e.RequiereAsignacionManual).HasDefaultValue(false);
            entity.Property(e => e.EsWalkIn).HasDefaultValue(false);
            entity.Property(e => e.MotivoCancelacion).HasMaxLength(100);
            entity.Property(e => e.Observaciones).HasMaxLength(300);
            entity.Property(e => e.FechaCreacion).HasDefaultValueSql("SYSDATETIME()");

            entity.HasOne(e => e.Cliente)
                .WithMany(c => c.Reservas)
                .HasForeignKey(e => e.IdCliente)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Reserva_Cliente");

            entity.HasOne(e => e.EstadoReserva)
                .WithMany(s => s.Reservas)
                .HasForeignKey(e => e.IdEstadoReserva)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Reserva_EstadoReserva");

            entity.HasOne(e => e.CierreEventual)
                .WithMany(c => c.ReservasCanceladas)
                .HasForeignKey(e => e.IdCierreEventual)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Reserva_CierreEventual");
        });
    }

    private static void ConfigurarReservaMesa(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<ReservaMesa>(entity =>
        {
            entity.ToTable("ReservaMesa");
            entity.HasKey(e => new { e.IdReserva, e.IdMesa }).HasName("PK_ReservaMesa");
            entity.HasIndex(e => e.IdMesa).HasDatabaseName("IX_ReservaMesa_Mesa");

            entity.HasOne(e => e.Reserva)
                .WithMany(r => r.ReservaMesas)
                .HasForeignKey(e => e.IdReserva)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_ReservaMesa_Reserva");

            entity.HasOne(e => e.Mesa)
                .WithMany(m => m.ReservaMesas)
                .HasForeignKey(e => e.IdMesa)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_ReservaMesa_Mesa");
        });
    }

    private static void ConfigurarNotificacion(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Notificacion>(entity =>
        {
            entity.ToTable("Notificacion");
            entity.HasKey(e => e.IdNotificacion).HasName("PK_Notificacion");
            entity.HasIndex(e => e.IdReserva).HasDatabaseName("IX_Notificacion_Reserva");

            entity.Property(e => e.TipoNotificacion).HasMaxLength(30).IsRequired();
            entity.Property(e => e.Canal).HasMaxLength(20).IsRequired();
            entity.Property(e => e.Destinatario).HasMaxLength(120).IsRequired();
            entity.Property(e => e.Mensaje).HasMaxLength(500);
            entity.Property(e => e.EstadoEnvio).HasMaxLength(20).IsRequired().HasDefaultValue("Pendiente");
            entity.Property(e => e.DetalleError).HasMaxLength(300);
            entity.Property(e => e.FechaCreacion).HasDefaultValueSql("SYSDATETIME()");

            entity.HasOne(e => e.Reserva)
                .WithMany(r => r.Notificaciones)
                .HasForeignKey(e => e.IdReserva)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Notificacion_Reserva");
        });
    }

    private static void ConfigurarHistorialCierre(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<HistorialCierre>(entity =>
        {
            entity.ToTable("HistorialCierre", t =>
            {
                t.HasCheckConstraint("CK_HistorialCierre_Tipo", "TipoCierre IN ('Fijo', 'Eventual')");
                t.HasCheckConstraint("CK_HistorialCierre_Accion", "Accion IN ('Registrado', 'Eliminado')");
            });
            entity.HasKey(e => e.IdHistorialCierre).HasName("PK_HistorialCierre");
            entity.HasIndex(e => e.Fecha).HasDatabaseName("IX_HistorialCierre_Fecha");
            entity.HasIndex(e => e.TipoCierre).HasDatabaseName("IX_HistorialCierre_Tipo");
            entity.HasIndex(e => e.IdUsuario).HasDatabaseName("IX_HistorialCierre_Usuario");

            entity.Property(e => e.TipoCierre).HasMaxLength(10).IsRequired();
            entity.Property(e => e.Accion).HasMaxLength(20).IsRequired();
            entity.Property(e => e.Motivo).HasMaxLength(300);
            entity.Property(e => e.Fecha).HasDefaultValueSql("SYSDATETIME()");

            entity.HasOne(e => e.Usuario)
                .WithMany(u => u.HistorialCierres)
                .HasForeignKey(e => e.IdUsuario)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialCierre_Usuario");

            entity.HasOne(e => e.CierreEventual)
                .WithMany(c => c.HistorialCierres)
                .HasForeignKey(e => e.IdCierreEventual)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_HistorialCierre_CierreEventual");
        });
    }

    private static void ConfigurarConfiguracionSistema(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<ConfiguracionSistema>(entity =>
        {
            entity.ToTable("ConfiguracionSistema");
            entity.HasKey(e => e.Clave).HasName("PK_ConfiguracionSistema");

            entity.Property(e => e.Clave).HasMaxLength(50);
            entity.Property(e => e.Valor).HasMaxLength(200).IsRequired();
            entity.Property(e => e.Etiqueta).HasMaxLength(150);
            entity.Property(e => e.Descripcion).HasMaxLength(300);
            entity.Property(e => e.FechaModificacion).HasDefaultValueSql("SYSDATETIME()");

            entity.HasOne(e => e.UsuarioModificacion)
                .WithMany(u => u.ConfiguracionesModificadas)
                .HasForeignKey(e => e.IdUsuarioModificacion)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_ConfiguracionSistema_Usuario");
        });
    }

    private static void ConfigurarTokenRecuperacionContrasena(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<TokenRecuperacionContrasena>(entity =>
        {
            entity.ToTable("TokenRecuperacionContrasena");
            entity.HasKey(e => e.IdToken).HasName("PK_TokenRecuperacionContrasena");
            entity.HasIndex(e => e.TokenHash).IsUnique().HasDatabaseName("UQ_TokenRecuperacion_Hash");

            entity.Property(e => e.TokenHash).HasMaxLength(255).IsRequired();
            entity.Property(e => e.FechaCreacion).HasDefaultValueSql("SYSDATETIME()");
            entity.Property(e => e.Utilizado).HasDefaultValue(false);

            entity.HasOne(e => e.Usuario)
                .WithMany(u => u.TokensRecuperacion)
                .HasForeignKey(e => e.IdUsuario)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_TokenRecuperacion_Usuario");
        });
    }

    private static void ConfigurarVenta(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Venta>(entity =>
        {
            entity.ToTable("Venta", t =>
            {
                t.HasCheckConstraint("CK_Venta_Tipo", "TipoVenta IN ('Consumo', 'Takeout')");
                t.HasCheckConstraint("CK_Venta_Estado", "Estado IN ('Abierta', 'Cobrada', 'Anulada', 'Abandonada')");
                t.HasCheckConstraint("CK_Venta_Total", "Total >= 0");
                t.HasCheckConstraint(
                    "CK_Venta_TipoReserva",
                    "(TipoVenta = 'Consumo' AND IdReserva IS NOT NULL) OR (TipoVenta = 'Takeout' AND IdReserva IS NULL)");
                t.HasCheckConstraint(
                    "CK_Venta_Abierta",
                    "Estado <> 'Abierta' OR (TipoVenta = 'Consumo' AND IdMetodoPago IS NULL AND FechaCobro IS NULL AND IdUsuarioCobro IS NULL)");
                t.HasCheckConstraint(
                    "CK_Venta_Abandonada",
                    "Estado <> 'Abandonada' OR (TipoVenta = 'Consumo' AND IdMetodoPago IS NULL AND FechaCobro IS NULL AND IdUsuarioCobro IS NULL)");
                t.HasCheckConstraint(
                    "CK_Venta_Cobro",
                    "Estado IN ('Abierta', 'Abandonada') OR (FechaCobro IS NOT NULL AND IdUsuarioCobro IS NOT NULL AND (Total = 0 OR IdMetodoPago IS NOT NULL))");
                t.HasCheckConstraint(
                    "CK_Venta_Anulacion",
                    "(Estado IN ('Anulada', 'Abandonada') AND MotivoAnulacion IS NOT NULL AND FechaAnulacion IS NOT NULL AND IdUsuarioAnulacion IS NOT NULL) OR " +
                    "(Estado NOT IN ('Anulada', 'Abandonada') AND MotivoAnulacion IS NULL AND FechaAnulacion IS NULL AND IdUsuarioAnulacion IS NULL)");
            });
            entity.HasKey(e => e.IdVenta).HasName("PK_Venta");
            entity.HasIndex(e => e.FechaVenta).HasDatabaseName("IX_Venta_Fecha");
            entity.HasIndex(e => e.TipoVenta).HasDatabaseName("IX_Venta_Tipo");

            // Una sola venta (cuenta) por reserva.
            entity.HasIndex(e => e.IdReserva).IsUnique().HasFilter("[IdReserva] IS NOT NULL").HasDatabaseName("UQ_Venta_Reserva");

            // Reportes de ingresos: solo ventas cobradas, por fecha de cobro.
            entity.HasIndex(e => e.FechaCobro)
                .HasFilter("[Estado] = 'Cobrada'")
                .IncludeProperties(e => new { e.Total, e.TipoVenta, e.IdMetodoPago })
                .HasDatabaseName("IX_Venta_Cobrada_Fecha");

            entity.Property(e => e.TipoVenta).HasMaxLength(20).IsRequired();
            entity.Property(e => e.Estado).HasMaxLength(10).IsRequired();
            entity.Property(e => e.Total).HasColumnType("decimal(10,2)").HasDefaultValue(0m);
            entity.Property(e => e.Subtotal).HasColumnType("decimal(10,2)");
            entity.Property(e => e.TasaIvaAplicada).HasColumnType("decimal(5,2)");
            entity.Property(e => e.ImporteIva).HasColumnType("decimal(10,2)");
            entity.Property(e => e.FechaVenta).HasDefaultValueSql("SYSDATETIME()");
            entity.Property(e => e.MotivoAnulacion).HasMaxLength(300);

            // rowversion: la base de datos lo genera; EF lo usa como token de concurrencia.
            entity.Property(e => e.RowVersion).IsRowVersion();

            entity.HasOne(e => e.Reserva)
                .WithMany(r => r.Ventas)
                .HasForeignKey(e => e.IdReserva)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Venta_Reserva");

            entity.HasOne(e => e.MetodoPago)
                .WithMany(m => m.Ventas)
                .HasForeignKey(e => e.IdMetodoPago)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Venta_MetodoPago");

            entity.HasOne(e => e.UsuarioRegistro)
                .WithMany(u => u.VentasRegistradas)
                .HasForeignKey(e => e.IdUsuarioRegistro)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Venta_Usuario");

            entity.HasOne(e => e.UsuarioCobro)
                .WithMany()
                .HasForeignKey(e => e.IdUsuarioCobro)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Venta_UsuarioCobro");

            entity.HasOne(e => e.UsuarioAnulacion)
                .WithMany()
                .HasForeignKey(e => e.IdUsuarioAnulacion)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_Venta_UsuarioAnulacion");
        });
    }

    private static void ConfigurarPedidoVenta(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<PedidoVenta>(entity =>
        {
            entity.ToTable("PedidoVenta");
            entity.HasKey(e => e.IdPedido).HasName("PK_PedidoVenta");

            // Permite que DetalleVenta apunte a (IdPedido, IdVenta): linea y pedido de la misma cuenta.
            entity.HasAlternateKey(e => new { e.IdPedido, e.IdVenta }).HasName("UQ_PedidoVenta_Pedido_Venta");

            entity.HasIndex(e => e.ClaveIdempotencia)
                .IsUnique()
                .HasFilter("[ClaveIdempotencia] IS NOT NULL")
                .HasDatabaseName("UQ_PedidoVenta_Clave");
            entity.HasIndex(e => e.IdVenta).HasDatabaseName("IX_PedidoVenta_Venta");

            entity.Property(e => e.Fecha).HasDefaultValueSql("SYSDATETIME()");
            entity.Property(e => e.Nota).HasMaxLength(200);

            entity.HasOne(e => e.Venta)
                .WithMany(v => v.Pedidos)
                .HasForeignKey(e => e.IdVenta)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_PedidoVenta_Venta");

            entity.HasOne(e => e.Usuario)
                .WithMany()
                .HasForeignKey(e => e.IdUsuario)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_PedidoVenta_Usuario");
        });
    }

    private static void ConfigurarDetalleVenta(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<DetalleVenta>(entity =>
        {
            entity.ToTable("DetalleVenta", t =>
            {
                t.HasCheckConstraint("CK_DetalleVenta_Cantidad", "Cantidad > 0");
                t.HasCheckConstraint("CK_DetalleVenta_Precio", "PrecioUnitario >= 0");
                t.HasCheckConstraint(
                    "CK_DetalleVenta_Anulacion",
                    "(Anulado = 1 AND FechaAnulacion IS NOT NULL AND IdUsuarioAnulacion IS NOT NULL) OR " +
                    "(Anulado = 0 AND MotivoAnulacion IS NULL AND FechaAnulacion IS NULL AND IdUsuarioAnulacion IS NULL)");
            });
            entity.HasKey(e => e.IdDetalleVenta).HasName("PK_DetalleVenta");
            entity.HasIndex(e => e.IdVenta).HasDatabaseName("IX_DetalleVenta_Venta");
            entity.HasIndex(e => e.IdProducto).HasDatabaseName("IX_DetalleVenta_Producto");
            entity.HasIndex(e => e.IdPedido).HasDatabaseName("IX_DetalleVenta_Pedido");

            // Lineas activas de una cuenta: total y numero de productos sin recorrer las anuladas.
            entity.HasIndex(e => e.IdVenta)
                .HasFilter("[Anulado] = 0")
                .IncludeProperties(e => new { e.Cantidad, e.Subtotal })
                .HasDatabaseName("IX_DetalleVenta_Venta_Activo");

            entity.Property(e => e.PrecioUnitario).HasColumnType("decimal(10,2)");
            entity.Property(e => e.Anulado).HasDefaultValue(false);
            entity.Property(e => e.MotivoAnulacion).HasMaxLength(200);

            // Columna calculada PERSISTED: la base de datos la genera, EF solo la lee.
            entity.Property(e => e.Subtotal)
                .HasColumnType("decimal(21,2)")
                .HasComputedColumnSql("(Cantidad * PrecioUnitario)", stored: true);

            entity.HasOne(e => e.Venta)
                .WithMany(v => v.Detalles)
                .HasForeignKey(e => e.IdVenta)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_DetalleVenta_Venta");

            // Linea y pedido de la misma cuenta: FK compuesta (IdPedido, IdVenta).
            entity.HasOne(e => e.Pedido)
                .WithMany(p => p.Detalles)
                .HasForeignKey(e => new { e.IdPedido, e.IdVenta })
                .HasPrincipalKey(p => new { p.IdPedido, p.IdVenta })
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_DetalleVenta_Pedido");

            entity.HasOne(e => e.UsuarioAnulacion)
                .WithMany()
                .HasForeignKey(e => e.IdUsuarioAnulacion)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_DetalleVenta_UsuarioAnulacion");

            entity.HasOne(e => e.Producto)
                .WithMany(p => p.DetallesVenta)
                .HasForeignKey(e => e.IdProducto)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("FK_DetalleVenta_Producto");
        });
    }
}
